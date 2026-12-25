-- ==============================================================================
-- model.lua — turns raw readings into what the screen shows
-- ==============================================================================
-- Pure Lua with no Rex calls, so test/model_test.lua can run it with plain
-- lua or luajit.
-- ==============================================================================

local M = {}

M.HISTORY = 240 -- readings kept for the graphs

-- The columns of the process table, in screen order. `down` sorts the biggest
-- first, which is what a busy-process list wants.
M.COLUMNS = {
	{ key = "pid", title = "PID", width = 7, right = true },
	{ key = "user", title = "USER", width = 10 },
	{ key = "cpu", title = "CPU%", width = 6, right = true, down = true },
	{ key = "mem", title = "MEM", width = 7, right = true, down = true },
	{ key = "time", title = "TIME", width = 8, right = true, down = true },
	{ key = "state", title = "S", width = 1 },
	{ key = "name", title = "COMMAND" },
}

M.SORTS = { "cpu", "mem", "pid", "user", "time", "name" }

-- The signals the kill menu offers, most gentle first.
M.SIGNALS = {
	{ name = "TERM", note = "ask it to quit" },
	{ name = "KILL", note = "force it to stop now" },
	{ name = "INT", note = "interrupt, like Ctrl-C" },
	{ name = "HUP", note = "hang up, often reloads" },
	{ name = "STOP", note = "pause it" },
	{ name = "CONT", note = "continue a paused one" },
}

function M.signal(name)
	for _, signal in ipairs(M.SIGNALS) do
		if signal.name == name then
			return signal
		end
	end
end

local function percent(part, whole)
	if not whole or whole <= 0 then
		return 0
	end
	return math.max(0, math.min(100, 100 * part / whole))
end

-- Makes a reading from the raw one before it and the newest, `seconds` apart.
-- CPU and network are rates, so the first reading has none on Linux.
function M.settle(before, raw, seconds)
	local now = {
		ready = true,
		host = raw.host,
		cores = raw.cores or 1,
		boot = raw.boot,
		uptime = raw.now and raw.boot and raw.now - raw.boot or 0,
		load = raw.load or { 0, 0, 0 },
		cpu = raw.cpu,
		mem = raw.mem,
		swap = raw.swap or { used = 0, total = 0 },
		disk = raw.disk,
		procs = raw.procs,
	}
	local timed = before and seconds and seconds > 0

	if raw.stat and before and before.stat then
		local percore = {}
		for name, at in pairs(raw.stat) do
			local was = before.stat[name]
			if was then
				local share = percent(at.busy - was.busy, at.total - was.total)
				local core = tonumber(name:match("^cpu(%d+)$"))
				if core then
					percore[core + 1] = share
				elseif name == "cpu" then
					now.cpu = share
				end
			end
		end
		if #percore > 0 then
			now.percore = percore
		end
	end

	if raw.net and timed and before.net then
		now.net = {
			down = math.max(0, raw.net.rx - before.net.rx) / seconds,
			up = math.max(0, raw.net.tx - before.net.tx) / seconds,
		}
	end

	-- Linux counts each program's CPU time in ticks; the share is how many of
	-- them it spent since the last reading.
	if raw.hz then
		local ticks = {}
		for _, proc in ipairs(before and before.procs or {}) do
			ticks[proc.pid] = proc.ticks
		end
		for _, proc in ipairs(raw.procs) do
			local was = ticks[proc.pid]
			proc.time = proc.ticks / raw.hz
			proc.cpu = 0
			if was and timed then
				proc.cpu = math.max(0, 100 * (proc.ticks - was) / raw.hz / seconds)
			end
		end
	end
	return now
end

-- Adds a reading to a machine's history: { cpu, mem, down, up }, oldest first.
function M.remember(history, now)
	local function add(name, value)
		local list = history[name]
		list[#list + 1] = value or 0
		if #list > M.HISTORY then
			table.remove(list, 1)
		end
	end
	add("cpu", now.cpu)
	add("mem", now.mem and percent(now.mem.used, now.mem.total))
	add("down", now.net and now.net.down)
	add("up", now.net and now.net.up)
end

function M.history()
	return { cpu = {}, mem = {}, down = {}, up = {} }
end

local VALUE = {
	pid = function(proc)
		return proc.pid
	end,
	user = function(proc)
		return proc.user:lower()
	end,
	cpu = function(proc)
		return proc.cpu or 0
	end,
	mem = function(proc)
		return proc.rss or 0
	end,
	time = function(proc)
		return proc.time or 0
	end,
	name = function(proc)
		return proc.name:lower()
	end,
}

local function down_first(key)
	for _, column in ipairs(M.COLUMNS) do
		if column.key == key then
			return column.down or false
		end
	end
	return false
end

-- A comparison for table.sort. Equal values fall back to the PID, so that
-- rows don't swap places between readings.
local function order(key, reverse)
	if not VALUE[key] then
		key = "cpu"
	end
	local value = VALUE[key]
	local down = down_first(key) ~= (reverse or false)
	return function(a, b)
		local x, y = value(a), value(b)
		if x == y then
			return a.pid < b.pid
		end
		if down then
			return x > y
		end
		return x < y
	end
end

local function matches(proc, needle)
	return proc.name:lower():find(needle, 1, true)
		or proc.user:lower():find(needle, 1, true)
		or tostring(proc.pid):find(needle, 1, true)
end

-- The rows of the process table: { proc, prefix }.
-- opts: sort, reverse, filter (text), tree (true for parents above children).
-- A filter always gives a flat list, as a match's parents may not match.
function M.rows(procs, opts)
	local compare = order(opts.sort, opts.reverse)
	local needle = opts.filter and opts.filter ~= "" and opts.filter:lower() or nil
	local rows = {}

	if needle or not opts.tree then
		local list = {}
		for _, proc in ipairs(procs) do
			if not needle or matches(proc, needle) then
				list[#list + 1] = proc
			end
		end
		table.sort(list, compare)
		for i, proc in ipairs(list) do
			rows[i] = { proc = proc, prefix = "" }
		end
		return rows
	end

	local known, children, roots = {}, {}, {}
	for _, proc in ipairs(procs) do
		known[proc.pid] = true
	end
	for _, proc in ipairs(procs) do
		if proc.ppid and proc.ppid ~= proc.pid and known[proc.ppid] then
			children[proc.ppid] = children[proc.ppid] or {}
			table.insert(children[proc.ppid], proc)
		else
			roots[#roots + 1] = proc
		end
	end
	local function walk(list, lead, top)
		table.sort(list, compare)
		for i, proc in ipairs(list) do
			local last = i == #list
			local branch = top and "" or (last and "└─ " or "├─ ")
			rows[#rows + 1] = { proc = proc, prefix = lead .. branch }
			if children[proc.pid] then
				walk(children[proc.pid], top and "" or lead .. (last and "   " or "│  "), false)
			end
		end
	end
	walk(roots, "", true)
	return rows
end

-- The row of the PID, or nil.
function M.find(rows, pid)
	for i, row in ipairs(rows) do
		if row.proc.pid == pid then
			return i
		end
	end
end

-- The next sort key after `key`, `step` places on.
function M.next_sort(key, step)
	for i, name in ipairs(M.SORTS) do
		if name == key then
			return M.SORTS[(i - 1 + step) % #M.SORTS + 1]
		end
	end
	return M.SORTS[1]
end

-- "512", "34K", "1.2G": at most four characters before the unit.
function M.bytes(value)
	value = value or 0
	local units = { "B", "K", "M", "G", "T", "P" }
	local at = 1
	while value >= 1024 and at < #units do
		value, at = value / 1024, at + 1
	end
	if at == 1 then
		return ("%dB"):format(value)
	end
	return (value < 10 and "%.1f%s" or "%.0f%s"):format(value, units[at])
end

function M.rate(value)
	return M.bytes(value) .. "/s"
end

-- How long a machine has been up: "3d 4h", "5h 12m", "12m".
function M.uptime(seconds)
	seconds = math.max(0, math.floor(seconds or 0))
	local days = math.floor(seconds / 86400)
	local hours = math.floor(seconds % 86400 / 3600)
	local minutes = math.floor(seconds % 3600 / 60)
	if days > 0 then
		return ("%dd %dh"):format(days, hours)
	elseif hours > 0 then
		return ("%dh %dm"):format(hours, minutes)
	end
	return ("%dm"):format(minutes)
end

-- CPU time a program has used: "0:07.3", "12:34", "5h03m", "2d04h".
function M.cputime(seconds)
	seconds = seconds or 0
	if seconds < 600 then
		return ("%d:%04.1f"):format(math.floor(seconds / 60), seconds % 60)
	elseif seconds < 6000 then
		return ("%d:%02d"):format(math.floor(seconds / 60), math.floor(seconds % 60))
	elseif seconds < 86400 then
		return ("%dh%02dm"):format(math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
	end
	return ("%dd%02dh"):format(math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600))
end

local BLOCKS = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }

-- A graph of the newest `width` values, `height` rows tall, as a list of
-- strings from the top row down. `top` is the value that fills it.
function M.graph(values, width, height, top)
	top = top and top > 0 and top or 1
	local rows = {}
	for row = 1, height do
		rows[row] = {}
	end
	local first = #values - width + 1
	for column = 1, width do
		local value = values[first + column - 1]
		-- Eighths of a row to fill, with one for anything above nothing.
		local eighths = 0
		if value then
			eighths = math.floor(math.min(1, value / top) * height * 8 + 0.5)
			if value > 0 and eighths == 0 then
				eighths = 1
			end
		end
		for row = 1, height do
			local filled = eighths - (height - row) * 8
			rows[row][column] = filled <= 0 and " " or BLOCKS[math.min(8, filled)]
		end
	end
	for row = 1, height do
		rows[row] = table.concat(rows[row])
	end
	return rows
end

-- The biggest of the newest `width` values, for a graph with no fixed top.
function M.peak(values, width)
	local most = 0
	for i = math.max(1, #values - width + 1), #values do
		most = math.max(most, values[i])
	end
	return most
end

return M
