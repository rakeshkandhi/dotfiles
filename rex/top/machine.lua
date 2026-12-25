-- ==============================================================================
-- machine.lua — this machine's readings, and what can be done to its processes
-- ==============================================================================
-- The command behind the readings runs once for every open block, and only
-- while a block needs it.
-- ==============================================================================

local model = require("top.model")
local sampler = require("top.sampler")

local M = {
	latest = nil, -- the newest reading, or nil
	problem = nil, -- why there is none, or nil
}

local users = {} -- called after each reading, by block ID
local watching = false
local retry_now = false

local function tell()
	for _, changed in pairs(users) do
		changed()
	end
end

local function first_line(text)
	return text and text:match("[^\r\n]+") or nil
end

-- "darwin" or "linux", or nil and why this machine can't be read.
local function system()
	local result, err = rex.exec({ "uname", "-s" }, { timeout = 5 })
	if not result then
		return nil, tostring(err)
	end
	local name = (result.stdout or ""):lower():match("%a+")
	if name and sampler.scripts[name] then
		return name
	end
	return nil, "rex-top can't read this system: " .. tostring(name)
end

-- Rex stops a command when the callback that started it returns, so this one
-- stays for as long as a block is open, and starts the command again if it
-- ends.
local function watch()
	if watching then
		return
	end
	watching = true
	rex.after(0, function()
		local name, err = system()
		local before, before_at, handle, complaint
		local failures, retry_at = 0, 0
		local feed = sampler.reader(function(raw)
			local at = rex.time.monotonic()
			M.latest = model.settle(before, raw, before_at and at - before_at)
			M.problem = nil
			before, before_at, failures = raw, at, 0
			tell()
		end)
		if not name then
			M.problem = err
			tell()
		end
		while name and next(users) do
			local at = rex.time.monotonic()
			if handle and not handle:running() then
				handle, before, before_at = nil, nil, nil
				failures = failures + 1
				retry_at = at + math.min(30, 2 * failures)
				M.latest = nil
				M.problem = first_line(complaint) or "the command that reads this machine ended"
				tell()
			end
			if retry_now then
				retry_now, retry_at = false, 0
			end
			if not handle and at >= retry_at then
				complaint = ""
				handle, err = rex.exec.start(sampler.argv(name, rex.settings.interval), {
					timeout = math.huge,
					stdout = feed,
					stderr = function(piece)
						complaint = (complaint .. piece):sub(-500)
					end,
				})
				if not handle then
					M.problem = tostring(err)
					retry_at = at + 10
					tell()
				end
			end
			rex.sleep(0.25)
		end
		if handle then
			handle:kill()
		end
		M.latest, watching = nil, false
		-- A block can have opened while the command was ending.
		if name and next(users) then
			watch()
		end
	end)
end

-- Calls changed() after each reading, until M.leave(id).
function M.join(id, changed)
	users[id] = changed
	watch()
end

function M.leave(id)
	users[id] = nil
end

-- Reads again right away after a failure.
function M.retry()
	if M.problem then
		retry_now = true
		watch()
	end
end

-- The newest reading, or { ready = false, problem } while there is none.
function M.read()
	return M.latest or { ready = false, problem = M.problem }
end

-- Sends a signal to a process. Returns { ok = true } or { ok = false, problem }.
function M.kill(pid, signal)
	pid = tonumber(pid)
	if not pid or pid ~= math.floor(pid) or pid < 2 then
		return { ok = false, problem = "that isn't a process to signal" }
	end
	if not model.signal(signal) then
		return { ok = false, problem = "no signal named " .. tostring(signal) }
	end
	-- The shell's own kill, as a small system may have no kill program.
	local result, err = rex.exec(
		{ "/bin/sh", "-c", 'kill -"$1" "$2"', "rex-top", signal, tostring(pid) },
		{ timeout = 5 }
	)
	if not result then
		return { ok = false, problem = tostring(err) }
	end
	if result.ok then
		return { ok = true }
	end
	local why = first_line(result.stderr) or "kill failed"
	-- "sh: line 0: kill: (534) - Operation not permitted" keeps only the reason.
	return { ok = false, problem = (why:gsub("^.-kill: ", ""):gsub("^%(%d+%) %- ", "")) }
end

local INSPECT = [==[
pid=$1
if [ -r "/proc/$pid/cmdline" ]; then
  printf 'command\t%s\n' "$(tr '\0' ' ' < "/proc/$pid/cmdline")"
  printf 'cwd\t%s\n' "$(readlink "/proc/$pid/cwd" 2>/dev/null)"
  printf 'started\t%s\n' "$(stat -c %y "/proc/$pid" 2>/dev/null | cut -d. -f1)"
else
  printf 'command\t%s\n' "$(ps -ww -o command= -p "$pid")"
  printf 'cwd\t%s\n' "$(lsof -a -d cwd -p "$pid" -Fn 2>/dev/null | sed -n 's/^n//p')"
  printf 'started\t%s\n' "$(ps -o lstart= -p "$pid")"
fi
]==]

-- More about one process: { command, cwd, started }, or { problem }.
function M.inspect(pid)
	pid = tonumber(pid)
	if not pid or pid ~= math.floor(pid) or pid < 0 then
		return { problem = "that isn't a process" }
	end
	local result, err = rex.exec({ "/bin/sh", "-c", INSPECT, "rex-top", tostring(pid) }, { timeout = 5 })
	if not result then
		return { problem = tostring(err) }
	end
	local info = { command = "", cwd = "", started = "" }
	for name, value in (result.stdout or ""):gmatch("(%a+)\t([^\n]*)\n") do
		info[name] = (value:gsub("%s+$", ""))
	end
	return info
end

return M
