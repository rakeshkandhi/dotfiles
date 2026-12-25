-- ==============================================================================
-- block.lua — the rex-top block types
-- ==============================================================================
-- "monitor" is the one to open. The probe and the link have nothing to show:
-- hosts.lua says what they are for. Rex runs this file in a process of its
-- own, declared by init.lua with rex.plugin.
-- ==============================================================================

local hosts = require("top.hosts")
local machine = require("top.machine")
local model = require("top.model")
local view = require("top.view")

local CREATOR = hosts.CREATOR
local HERE = "here" -- the ID of the machine that runs the block
-- Seconds until a probe that nobody reads closes itself, for when the block
-- that used it is gone without a word.
local UNREAD = math.max(30, 3 * rex.settings.interval)
local SAID = 6 -- seconds a message stays on the last row

local PID_ARGS = {
	type = "object",
	properties = { pid = { type = "integer" } },
	required = { "pid" },
}

-- ------------------------------------------------------------------------------
-- The blocks behind another host
-- ------------------------------------------------------------------------------

local function asked(self)
	self.asked = rex.time.monotonic()
end

rex.block_type({
	name = CREATOR .. ".probe",
	title = "rex-top probe",
	description = "Reads this machine for a rex-top block on another one.",
	create = function(self)
		machine.join(self.id, function() end)
		asked(self)
		self:every(5, function()
			if rex.time.monotonic() - self.asked > UNREAD then
				self:close()
			end
		end)
	end,
	close = function(self)
		machine.leave(self.id)
	end,
	methods = {
		read = {
			description = "Return this machine's newest reading, with its processes.",
			run = function(self)
				asked(self)
				return machine.read()
			end,
		},
		kill = {
			description = "Send a signal (TERM, KILL, INT, HUP, STOP or CONT) to a process of this machine.",
			args = {
				type = "object",
				properties = { pid = { type = "integer" }, signal = { type = "string" } },
				required = { "pid", "signal" },
			},
			run = function(self, args)
				asked(self)
				return machine.kill(args.pid, args.signal)
			end,
		},
		inspect = {
			description = "Return a process's command line, directory and start time.",
			args = PID_ARGS,
			run = function(self, args)
				asked(self)
				return machine.inspect(args.pid)
			end,
		},
		stop = {
			description = "Close this probe.",
			run = function(self)
				self:after(0, function()
					self:close()
				end)
			end,
		},
	},
	draw = function(_, frame)
		view.message(frame, "rex-top probe", "A rex-top block uses this.")
	end,
})

rex.block_type({
	name = CREATOR .. ".link",
	title = "rex-top link",
	description = "Asks another machine for a rex-top block on this one.",
	create = hosts.linked,
	close = hosts.unlinked,
	draw = function(_, frame)
		view.message(frame, "rex-top link", "A rex-top block uses this.")
	end,
})

-- ------------------------------------------------------------------------------
-- The monitor
-- ------------------------------------------------------------------------------

-- Every machine, this one first.
local function list(self)
	local all = { self.mine }
	for _, other in ipairs(self.others.machines) do
		if not other.duplicate then
			all[#all + 1] = other
		end
	end
	return all
end

-- The machine on screen, and its place in the list. A block that was
-- restored may have to wait for that machine to turn up.
local function current(self)
	local all = list(self)
	for i, one in ipairs(all) do
		if one.id == self.ui.machine then
			return one, i, all
		end
	end
	return self.mine, 1, all
end

-- Shows a message on the last row for a few seconds.
local function say(self, text, bad)
	local status = { text = text, bad = bad }
	self.ui.status = status
	self:after(SAID, function()
		if self.ui.status == status then
			self.ui.status = nil
			self:redraw()
		end
	end)
	self:redraw()
end

-- Keeps a machine's newest reading, unless the screen is paused.
local function keep(self, one, now)
	local ui = self.ui
	if ui.paused and one.now then
		return
	end
	one.now = now
	one.history = one.history or model.history()
	model.remember(one.history, now)
	-- The details on screen follow their process, and say when it is gone.
	local modal = ui.modal
	if modal and modal.kind == "details" and modal.machine == one then
		modal.gone = true
		for _, proc in ipairs(now.procs) do
			if proc.pid == modal.proc.pid then
				modal.proc, modal.gone = proc, false
				break
			end
		end
	end
end

local function update(self)
	local mine, now = self.mine, machine.read()
	local first = not mine.now
	if now.ready then
		mine.name, mine.problem = now.host or mine.name, nil
		keep(self, mine, now)
	else
		mine.problem = now.problem
		if now.problem and not self.ui.paused then
			mine.now = nil
		end
	end
	-- The other hosts are compared with this one, so they wait for it.
	if first and (mine.now or mine.problem) then
		self.others:tick()
	end
	self:redraw()
end

local function switch(self, id)
	local ui = self.ui
	if ui.machine == id then
		return
	end
	ui.machine, self.state.machine = id, id
	ui.pid, ui.at, ui.top, ui.modal = nil, nil, 1, nil
end

local function next_machine(self, step)
	local _, at, all = current(self)
	switch(self, all[(at - 1 + step) % #all + 1].id)
end

-- Moves the selection `step` rows; the first move selects the first row.
local function move(self, step)
	local ui = self.ui
	local rows = ui.rows
	if #rows == 0 then
		return
	end
	local at = ui.pid and (model.find(rows, ui.pid) or ui.at) or nil
	at = at and at + step or (step > 0 and 1 or #rows)
	at = math.max(1, math.min(#rows, at))
	ui.at, ui.pid, ui.reveal = at, rows[at].proc.pid, true
end

-- The selected process, or nil with a hint on the last row.
local function selected(self)
	local ui = self.ui
	local at = ui.pid and model.find(ui.rows, ui.pid)
	if at then
		return ui.rows[at].proc
	end
	say(self, "Select a process first, with ↑ or ↓.")
end

local function set_sort(self, key, reverse)
	local ui, state = self.ui, self.state
	ui.sort, ui.reverse = key, reverse
	state.sort, state.reverse = key, reverse
end

local function open_kill(self, proc)
	local one = current(self)
	self.ui.modal = { kind = "kill", proc = proc, machine = one, host = one.name, at = 1 }
end

-- Asks for more about a process. The answer of another host comes later.
local function open_details(self, proc)
	local one = current(self)
	local modal = { kind = "details", proc = proc, machine = one }
	self.ui.modal = modal
	if one.id == HERE then
		modal.info = machine.inspect(proc.pid)
	else
		self.others:run(one, "inspect", { pid = proc.pid }, function(info, err)
			modal.info = info or { problem = err or "no answer" }
		end)
	end
end

-- Sends the signal the kill menu is on.
local function send(self)
	local modal = self.ui.modal
	local signal, proc, one = model.SIGNALS[modal.at].name, modal.proc, modal.machine
	self.ui.modal = nil
	local function done(result, err)
		if result and result.ok then
			say(self, ("Sent %s to %s (pid %d) on %s."):format(signal, proc.name, proc.pid, one.name))
		else
			local why = result and result.problem or err or "no answer"
			say(self, ("Couldn't send %s to %s (pid %d): %s"):format(signal, proc.name, proc.pid, why), true)
		end
	end
	if one.id == HERE then
		done(machine.kill(proc.pid, signal))
	else
		self.others:run(one, "kill", { pid = proc.pid, signal = signal }, done)
	end
end

local function pause(self)
	local ui = self.ui
	ui.paused = not ui.paused
	if not ui.paused then
		update(self)
		self.others:tick()
	end
end

local function start_filter(self)
	self.ui.field = rex.tui.field({ text = self.ui.filter })
end

local function page(step)
	return function(self)
		move(self, step * math.max(1, (self.ui.page or 10) - 1))
	end
end

local function step(by)
	return function(self)
		move(self, by)
	end
end

local function machine_step(by)
	return function(self)
		next_machine(self, by)
	end
end

local function sort_step(by)
	return function(self)
		set_sort(self, model.next_sort(self.ui.sort, by), false)
	end
end

local function kill_selected(self)
	local proc = selected(self)
	if proc then
		open_kill(self, proc)
	end
end

-- What each key does while no box or filter is open, by the name Rex gives
-- the key: "esc" and "pageup", and "G" for shift+g.
local KEYS = {
	up = step(-1),
	k = step(-1),
	down = step(1),
	j = step(1),
	pageup = page(-1),
	pagedown = page(1),
	home = step(-math.huge),
	g = step(-math.huge),
	["end"] = step(math.huge),
	G = step(math.huge),
	left = machine_step(-1),
	h = machine_step(-1),
	["shift+tab"] = machine_step(-1),
	right = machine_step(1),
	l = machine_step(1),
	tab = machine_step(1),
	s = sort_step(1),
	S = sort_step(-1),
	r = function(self)
		set_sort(self, self.ui.sort, not self.ui.reverse)
	end,
	R = function(self)
		machine.retry()
		self.others:retry()
	end,
	t = function(self)
		self.ui.tree = not self.ui.tree
		self.state.tree = self.ui.tree
	end,
	["/"] = start_filter,
	x = kill_selected,
	delete = kill_selected,
	enter = function(self)
		local proc = selected(self)
		if proc then
			open_details(self, proc)
		end
	end,
	space = pause,
	["?"] = function(self)
		self.ui.modal = { kind = "help" }
	end,
	esc = function(self)
		local ui = self.ui
		if ui.pid then
			ui.pid, ui.at, ui.top = nil, nil, 1
		else
			ui.filter = ""
		end
	end,
	q = function(self)
		self:close()
	end,
}

-- Keys while the filter is typed: the list narrows with every letter.
local function filter_key(self, ev)
	local ui = self.ui
	if ev.key == "enter" then
		ui.filter, ui.field = ui.field.text, nil
	elseif ev.key == "esc" then
		ui.filter, ui.field = "", nil
	else
		ui.field:key(ev)
		ui.filter = ui.field.text
	end
	ui.top = 1
end

-- Keys while a box is open.
local function modal_key(self, ev)
	local ui, modal, name = self.ui, self.ui.modal, ev.key
	if name == "esc" or name == "q" then
		ui.modal = nil
	elseif modal.kind == "kill" then
		if name == "up" or name == "k" then
			modal.at = math.max(1, modal.at - 1)
		elseif name == "down" or name == "j" then
			modal.at = math.min(#model.SIGNALS, modal.at + 1)
		elseif name == "enter" then
			send(self)
		end
	elseif modal.kind == "details" then
		if name == "enter" then
			ui.modal = nil
		elseif (name == "x" or name == "delete") and not modal.gone then
			open_kill(self, modal.proc)
		end
	elseif name == "enter" or name == "?" then
		ui.modal = nil
	end
end

-- What a click does, by the target's action.
local ACTIONS = {
	machine = function(self, action)
		switch(self, action.id)
	end,
	sort = function(self, action)
		local ui = self.ui
		if action.key == "state" then
			return
		end
		set_sort(self, action.key, ui.sort == action.key and not ui.reverse)
	end,
	select = function(self, action)
		local ui = self.ui
		if ui.pid == action.pid then
			local proc = selected(self)
			if proc then
				open_details(self, proc)
			end
		else
			ui.pid, ui.reveal = action.pid, true
		end
	end,
	signal = function(self, action)
		self.ui.modal.at = action.at
	end,
}

local function under(ui, event)
	for i = #ui.targets, 1, -1 do
		local target = ui.targets[i]
		if event.y == target.y and event.x >= target.x and event.x < target.x + target.width then
			return target
		end
	end
end

rex.block_type({
	name = CREATOR .. ".monitor",
	title = "rex-top",
	description = "Shows how busy your machines are and which processes use them, and can signal a process.",

	create = function(self)
		local state = self.state
		self.ui = {
			machine = state.machine or HERE,
			sort = state.sort or "cpu",
			reverse = state.reverse or false,
			tree = state.tree or false,
			filter = "",
			top = 1,
			rows = {},
			targets = {},
		}
		self.mine = { id = HERE, name = "This machine", history = model.history() }
		self.others = hosts.watch({
			block = self,
			mine = function()
				return self.mine.now
			end,
			answered = function(other, now)
				keep(self, other, now)
			end,
			changed = function()
				self:redraw()
			end,
		})
		machine.join(self.id, function()
			update(self)
		end)
		self:every(rex.settings.interval, function()
			if (self.mine.now or self.mine.problem) and not self.ui.paused then
				self.others:tick()
			end
		end)
	end,

	close = function(self)
		machine.leave(self.id)
		self.others:stop()
	end,

	key = function(self, ev)
		local ui = self.ui
		if ui.field then
			filter_key(self, ev)
		elseif ui.modal then
			modal_key(self, ev)
		elseif KEYS[ev.key] then
			KEYS[ev.key](self)
		else
			return
		end
		self:redraw()
	end,

	on = {
		mouse = function(self, event)
			local ui = self.ui
			if event.kind == "wheel" then
				if not event.dy or event.dy == 0 or ui.modal then
					return
				end
				ui.top = (ui.top or 1) + (event.dy > 0 and 3 or -3)
			elseif event.kind == "press" and event.button == "left" then
				local target = under(ui, event)
				if ui.modal and not (target and target.modal) then
					ui.modal = nil
				elseif target then
					ACTIONS[target.action.type](self, target.action)
				else
					return
				end
			else
				return
			end
			self:redraw()
		end,
	},

	methods = {
		read = {
			description = "Return the newest reading of the machine that runs this block, with its processes.",
			run = function()
				return machine.read()
			end,
		},
	},

	draw = function(self, frame)
		local one, _, all = current(self)
		self.ui.frame = frame
		view.draw(self.ui, all, one)
		self.ui.frame = nil
	end,
})
