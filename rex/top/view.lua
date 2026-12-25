-- ==============================================================================
-- view.lua — draws the monitor
-- ==============================================================================
-- Nothing here changes a block or asks a machine anything. Whatever can be
-- clicked is added to ui.targets as { x, y, width, action }; block.lua carries
-- the actions out. Coordinates start at 1.
-- ==============================================================================

local model = require("top.model")

local M = {}

local settings = rex.settings
local colors = settings.colors
local text_width, truncate = rex.text.width, rex.text.truncate

-- Styles by color name ("normal", "warning", "alert", "track" or nil), weight
-- ("bold", "dim" or nil) and whether they sit on a shaded row. Colors are the
-- theme's own unless the settings say otherwise.
local styles = {}
local function look(color, weight, shaded)
	local key = (color or "") .. "|" .. (weight or "") .. "|" .. (shaded and "1" or "")
	if not styles[key] then
		styles[key] = rex.tui.style({
			fg = color and colors[color] or nil,
			bg = shaded and colors.track or nil,
			bold = weight == "bold" or nil,
			dim = weight == "dim" or nil,
		})
	end
	return styles[key]
end

local plain, bold, dim = look(), look(nil, "bold"), look(nil, "dim")

local STATES = {
	R = "running",
	S = "sleeping",
	I = "idle",
	T = "stopped",
	Z = "zombie",
	U = "waiting",
	D = "waiting on disk",
}

local function left(text, width)
	text = truncate(text, math.max(0, width))
	return text .. (" "):rep(width - text_width(text))
end

local function right(text, width)
	text = truncate(text, math.max(0, width))
	return (" "):rep(width - text_width(text)) .. text
end

-- The color for how full something is.
local function tint(share)
	share = share or 0
	return share >= settings.alert_at and "alert" or share >= settings.warn_at and "warning" or "normal"
end

local function share_of(part)
	if not part or not part.total or part.total <= 0 then
		return 0
	end
	return 100 * part.used / part.total
end

-- The part of row y that starts at x and is `width` wide, as a frame.
local function span(frame, x, y, width)
	local _, rest = frame:row(y):cut_left(x - 1)
	return (rest:cut_left(width))
end

local function bar(frame, x, y, width, share)
	local filled = math.floor(width * math.min(100, share or 0) / 100 + 0.5)
	frame:print(x, y, look(tint(share))(("█"):rep(filled)), look("track")(("█"):rep(width - filled)))
end

-- A one-row graph of the newest values, from x to the right edge.
local function trail(ui, x, y, values, top)
	local width = ui.width - x
	if width >= 8 and #values > 1 then
		ui.frame:print(x, y, dim(model.graph(values, width, 1, top or model.peak(values, width))[1]))
	end
end

local LABEL = 6 -- the width of "CPU", "MEM" and the other names

-- The bars at the top. Returns the row after them.
local function meters(ui, one, y)
	local frame, now = ui.frame, one.now
	local size = math.max(8, math.min(30, ui.width - 36))
	local x = 2 + LABEL

	frame:print(2, y, dim("CPU"))
	if now.cpu then
		bar(frame, x, y, size, now.cpu)
		local after = frame:print(x + size + 1, y, plain(("%5.1f%%"):format(now.cpu)), dim(("  %d cores"):format(now.cores)))
		trail(ui, after + 2, y, one.history.cpu, 100)
	else
		frame:print(x, y, dim("reading…"))
	end
	y = y + 1

	-- Linux tells each core apart: one block per core, taller the busier.
	if now.percore then
		local cells = {}
		for i, share in ipairs(now.percore) do
			cells[i] = look(tint(share))(model.graph({ share }, 1, 1, 100)[1])
		end
		frame:print(2, y, dim("CORES"))
		frame:print(x, y, unpack(cells))
		y = y + 1
	end

	frame:print(2, y, dim("MEM"))
	bar(frame, x, y, size, share_of(now.mem))
	local after = frame:print(
		x + size + 1,
		y,
		plain((" %s/%s"):format(model.bytes(now.mem.used), model.bytes(now.mem.total)))
	)
	if now.swap.total > 0 then
		after = frame:print(
			after,
			y,
			dim(("  swap %s/%s"):format(model.bytes(now.swap.used), model.bytes(now.swap.total)))
		)
	end
	trail(ui, after + 2, y, one.history.mem, 100)
	y = y + 1

	if now.disk then
		frame:print(2, y, dim("DISK"))
		bar(frame, x, y, size, share_of(now.disk))
		frame:print(
			x + size + 1,
			y,
			plain((" %s/%s"):format(model.bytes(now.disk.used), model.bytes(now.disk.total))),
			dim("  " .. now.disk.name)
		)
		y = y + 1
	end

	frame:print(2, y, dim("NET"))
	if now.net then
		after = frame:print(
			x,
			y,
			dim("↓ "),
			plain(left(model.rate(now.net.down), 9)),
			dim("↑ "),
			plain(left(model.rate(now.net.up), 9))
		)
		trail(ui, after + 1, y, one.history.down)
	else
		frame:print(x, y, dim("reading…"))
	end
	return y + 1
end

-- The columns that fit, and the width left for the command.
local function columns(width)
	local shown, used = {}, 1
	for _, column in ipairs(model.COLUMNS) do
		local narrow = (column.key == "user" or column.key == "time") and width < 64
			or column.key == "state" and width < 44
		if column.width and not narrow then
			shown[#shown + 1] = column
			used = used + column.width + 1
		end
	end
	shown[#shown + 1] = model.COLUMNS[#model.COLUMNS]
	return shown, math.max(4, width - used - 1)
end

local function cell(proc, key)
	if key == "pid" then
		return tostring(proc.pid)
	elseif key == "cpu" then
		return ("%.1f"):format(proc.cpu or 0)
	elseif key == "mem" then
		return model.bytes(proc.rss)
	elseif key == "time" then
		return model.cputime(proc.time)
	elseif key == "state" then
		return proc.state or "?"
	end
	return proc[key] or ""
end

-- The line above the table: how many programs, and how they are shown.
local function summary(ui, y, total)
	local frame = ui.frame
	local text = ("%d processes"):format(total)
	if ui.filter ~= "" then
		text = ('%d of %d match "%s"'):format(#ui.rows, total, ui.filter)
	end
	frame:print(2, y, bold(truncate(text, ui.width - 2)))
	local notes = { "sort " .. ui.sort .. (ui.reverse and " ▲" or " ▼") }
	if ui.tree and ui.filter == "" then
		notes[#notes + 1] = "tree"
	end
	if ui.paused then
		notes[#notes + 1] = "paused"
	end
	local note = table.concat(notes, " · ")
	if text_width(text) + text_width(note) + 5 <= ui.width then
		local x = ui.width - text_width(note)
		frame:print(x, y, (ui.paused and look("warning") or dim)(note))
	end
end

-- The process table, from row y to the row above the last. The view follows
-- the selected program when ui.reveal is set.
local function processes(ui, y)
	local frame = ui.frame
	local shown, name_width = columns(ui.width)
	local rows = ui.rows

	span(frame, 1, y, frame.width):fill(look(nil, nil, true))
	local x = 2
	for _, column in ipairs(shown) do
		local width = column.width or name_width
		local sorted = column.key == ui.sort
		local title = column.title
		local text = column.right and right(title, width) or left(title, width)
		frame:print(x, y, look(nil, sorted and "bold" or "dim", true)(text))
		ui.targets[#ui.targets + 1] = { x = x, y = y, width = width, action = { type = "sort", key = column.key } }
		x = x + width + 1
	end

	local page = math.max(1, frame.height - y - 1)
	ui.page = page
	-- A selected process that ended takes the selection with it, so that the
	-- next key can't land on whatever moved into its row.
	local at = ui.pid and model.find(rows, ui.pid) or nil
	ui.at, ui.pid = at, at and rows[at].proc.pid or nil
	local top = ui.top or 1
	if at and ui.reveal then
		top = math.max(at - page + 1, math.min(top, at))
	end
	top = math.max(1, math.min(top, #rows - page + 1))
	ui.top, ui.reveal = top, false

	for line = 1, page do
		local row = rows[top + line - 1]
		if not row then
			break
		end
		local proc, here = row.proc, top + line - 1 == at
		local row_y = y + line
		if here then
			span(frame, 1, row_y, frame.width):fill(look(nil, nil, true))
		end
		x = 2
		for _, column in ipairs(shown) do
			local key = column.key
			if key == "name" then
				local lead = truncate(row.prefix, name_width - 1)
				local name = truncate(proc.name, name_width - text_width(lead))
				frame:print(x, row_y, look(nil, "dim", here)(lead), look(nil, here and "bold" or nil, here)(name))
			else
				local text = cell(proc, key)
				text = column.right and right(text, column.width) or left(text, column.width)
				local color
				if key == "cpu" then
					color = (proc.cpu or 0) >= 1 and tint(proc.cpu) or nil
				end
				local quiet = key == "user" or key == "time" or key == "state" or key == "cpu" and (proc.cpu or 0) < 0.05
				frame:print(x, row_y, look(color, quiet and "dim" or nil, here)(text))
				x = x + column.width + 1
			end
		end
		ui.targets[#ui.targets + 1] = {
			x = 1,
			y = row_y,
			width = frame.width,
			action = { type = "select", pid = proc.pid },
		}
	end
	if #rows == 0 then
		frame:print(2, y + 1, dim(ui.filter ~= "" and "Nothing matches." or "No processes."))
	end
end

local KEYS = "↑↓ select  ←→ machine  s sort  / filter  t tree  x kill  enter details  space pause  ? help"

-- The last row: the filter while it is typed, the newest message, or the keys.
local function footer(ui, y)
	local frame = ui.frame
	if ui.field then
		local x = frame:print(2, y, bold("/"))
		local hint = "enter keep · esc clear"
		local room = ui.width - x - text_width(hint) - 2
		if room < 10 then
			room, hint = ui.width - x, nil
		end
		span(frame, x, y, room):field(ui.field)
		if hint then
			frame:print(ui.width - text_width(hint) + 1, y, dim(hint))
		end
	elseif ui.status then
		frame:print(2, y, look(ui.status.bad and "alert" or "normal")(truncate(ui.status.text, ui.width - 1)))
	else
		frame:print(2, y, dim(truncate(KEYS, ui.width - 1)))
	end
end

-- The top row: every machine, with the one on screen shaded.
local function machines(ui, all, current)
	local frame = ui.frame
	local x = frame:print(2, 1, bold("rex-top")) + 2
	for _, one in ipairs(all) do
		local name = one.name .. (one.problem and " !" or "")
		if x + text_width(name) + 2 > ui.width then
			break
		end
		local here = one == current
		frame:print(x - 1, 1, look(one.problem and "warning" or nil, here and "bold" or "dim", here)(" " .. name .. " "))
		ui.targets[#ui.targets + 1] = {
			x = x - 1,
			y = 1,
			width = text_width(name) + 2,
			action = { type = "machine", id = one.id },
		}
		x = x + text_width(name) + 3
	end
	local now = current.now
	if now then
		local note = ("up %s  load %.2f %.2f %.2f"):format(model.uptime(now.uptime), now.load[1], now.load[2], now.load[3])
		if x + text_width(note) + 1 <= ui.width then
			frame:print(ui.width - text_width(note) + 1, 1, dim(note))
		end
	end
end

-- Splits text into lines of at most `width` cells.
local function wrap(text, width)
	local lines = {}
	while text ~= "" and #lines < 6 do
		local line = truncate(text, width)
		if line == "" then
			break
		end
		lines[#lines + 1] = line
		text = text:sub(#line + 1)
	end
	return lines
end

-- A shaded box in the middle of the frame. Each line is a list of spans, or a
-- table with `spans` and an `action` to make it clickable.
local function box(ui, title, lines, keys)
	local frame = ui.frame
	local inner = text_width(title)
	for _, line in ipairs(lines) do
		inner = math.max(inner, line.width or 0)
	end
	inner = math.min(math.max(inner, text_width(keys)), frame.width - 6)
	local width, height = inner + 4, #lines + 4
	local x = math.max(1, math.floor((frame.width - width) / 2) + 1)
	local y = math.max(1, math.floor((frame.height - height) / 2) + 1)
	local shade = look(nil, nil, true)
	for row = 0, height - 1 do
		if y + row <= frame.height then
			span(frame, x, y + row, width):fill(shade)
		end
	end
	frame:print(x + 2, y, look(nil, "bold", true)(truncate(title, inner)))
	for i, line in ipairs(lines) do
		local row = y + 1 + i
		if row < frame.height then
			if line.spans then
				frame:print(x + 2, row, unpack(line.spans))
			end
			if line.action then
				ui.targets[#ui.targets + 1] = { x = x, y = row, width = width, action = line.action, modal = true }
			end
		end
	end
	frame:print(x + 2, y + height - 1, look(nil, "dim", true)(truncate(keys, inner)))
end

local function line(text, weight, color)
	return { spans = { look(color, weight, true)(text) }, width = text_width(text) }
end

local function kill_box(ui, modal)
	local proc = modal.proc
	local lines = {
		line(("%s  ·  pid %d  ·  %s"):format(proc.name, proc.pid, proc.user)),
		line("on " .. modal.host, "dim"),
		{},
	}
	for i, signal in ipairs(model.SIGNALS) do
		local here = i == modal.at
		local text = (here and "› " or "  ") .. left(signal.name, 6) .. signal.note
		local entry = line(text, here and "bold" or nil, here and signal.name == "KILL" and "alert" or nil)
		entry.action = { type = "signal", at = i }
		lines[#lines + 1] = entry
	end
	box(ui, "Send a signal", lines, "↑↓ choose · enter send · esc cancel")
end

local function details_box(ui, modal, now)
	local proc = modal.proc
	local inner = math.max(30, math.min(76, ui.frame.width - 6))
	local lines = {
		line(proc.name, "bold"),
		line(("pid %d  ·  parent %d  ·  %s"):format(proc.pid, proc.ppid or 0, proc.user)),
		line(
			("%s  ·  CPU %.1f%%  ·  memory %s (%.1f%%)  ·  CPU time %s"):format(
				STATES[proc.state] or proc.state or "?",
				proc.cpu or 0,
				model.bytes(proc.rss),
				now and now.mem.total > 0 and 100 * (proc.rss or 0) / now.mem.total or 0,
				model.cputime(proc.time)
			)
		),
	}
	local info = modal.info
	if not info then
		lines[#lines + 1] = line("Reading more…", "dim")
	elseif info.problem then
		lines[#lines + 1] = line(info.problem, nil, "warning")
	else
		if info.started and info.started ~= "" then
			lines[#lines + 1] = line("started " .. info.started, "dim")
		end
		if info.cwd and info.cwd ~= "" then
			lines[#lines + 1] = line(truncate("in " .. info.cwd, inner), "dim")
		end
		lines[#lines + 1] = {}
		for _, text in ipairs(wrap(info.command ~= "" and info.command or proc.name, inner)) do
			lines[#lines + 1] = line(text)
		end
	end
	if modal.gone then
		lines[#lines + 1] = line("This process has ended.", nil, "warning")
	end
	box(ui, "Process", lines, "x kill · esc close")
end

local HELP = {
	{ "↑ ↓  j k", "select a process" },
	{ "PgUp PgDn  g G", "move a page, or to the first or last" },
	{ "← →  h l  Tab", "the machine before or after" },
	{ "s  S", "sort by the next or the last column" },
	{ "r", "reverse the order" },
	{ "/", "filter by name, user or PID" },
	{ "t", "show parents above their children" },
	{ "x  Delete", "send a signal to the selected process" },
	{ "Enter", "show the process's details" },
	{ "Space", "pause" },
	{ "R", "try again to reach machines that failed" },
	{ "Esc", "clear the selection or the filter" },
	{ "q", "close" },
}

local function help_box(ui)
	local lines = {}
	for i, entry in ipairs(HELP) do
		local text = left(entry[1], 16) .. entry[2]
		lines[i] = {
			spans = { look(nil, "bold", true)(left(entry[1], 16)), look(nil, nil, true)(entry[2]) },
			width = text_width(text),
		}
	end
	box(ui, "Keys", lines, "esc close")
end

-- Two lines in the top left corner, for when there is nothing to show yet.
function M.message(frame, title, text, problem)
	frame:print(2, 1, bold(truncate(title, frame.width - 2)))
	if text then
		frame:print(2, 2, (problem and look("warning") or dim)(truncate(text, frame.width - 2)))
	end
end

-- Draws the monitor. ui.frame is the frame; `all` is every machine and
-- `current` the one on screen.
function M.draw(ui, all, current)
	local frame = ui.frame
	ui.width = frame.width - 1 -- one empty column on the right
	ui.targets = {}
	machines(ui, all, current)

	local now = current.now
	if not now then
		local why = current.problem
		frame:print(2, 3, (why and look("warning") or dim)(truncate(why or "Taking the first reading…", ui.width - 1)))
		if why then
			frame:print(2, 4, dim("Press R to try again."))
		end
		ui.rows = {}
	else
		local y = 3
		if frame.height >= 14 then
			y = meters(ui, current, y) + 1
		end
		ui.rows = model.rows(now.procs, ui)
		summary(ui, y, #now.procs)
		processes(ui, y + 1)
	end
	footer(ui, frame.height)

	local modal = ui.modal
	if modal and modal.kind == "kill" then
		kill_box(ui, modal)
	elseif modal and modal.kind == "details" then
		details_box(ui, modal, now)
	elseif modal and modal.kind == "help" then
		help_box(ui)
	end
end

return M
