-- ==============================================================================
-- sampler.lua — the shell commands that read a machine, and their parser
-- ==============================================================================
-- One command per system runs for as long as a block is open. Every interval it
-- prints one reading as tab-separated lines, closed by "end":
--
--   sys   HOST CORES BOOT NOW LOAD1 LOAD5 LOAD15
--   cpu   PERCENT                      macOS: busy share of the whole machine
--   stat  NAME BUSY TOTAL              Linux: ticks since boot, per /proc/stat row
--   hz    TICKS_PER_SECOND             Linux
--   mem   USED TOTAL                   swap  USED TOTAL
--   disk  NAME USED TOTAL              net   RECEIVED SENT (bytes since boot)
--   user  UID NAME                     Linux, once
--   p     PID PPID USER PCPU RSS STATE TIME NAME      macOS
--   q     PID PPID TICKS RSS STATE NAME               Linux
--   o     /proc/PID UID                               Linux: who owns it
--
-- Sizes are bytes. The commands only read; nothing here changes the machine.
--
-- The macOS command follows the one in rex-top's samplers/darwin.lua
-- (https://github.com/anubop/rex-top, MIT License, Copyright (c) 2026 anubop).
-- ==============================================================================

local M = {}

M.scripts = {}

-- iostat is the clock: it prints one line per interval, and its first line
-- covers the time since boot, so that one gives no CPU reading.
M.scripts.darwin = [==[
host=$(hostname -s); cores=$(sysctl -n hw.ncpu)
total=$(sysctl -n hw.memsize); page=$(sysctl -n hw.pagesize)
boot=$(sysctl -n kern.boottime | sed 's/^{ sec = \([0-9]*\).*/\1/')
first=1
iostat -n 0 -w "$1" | while read -r us sy idle l1 l5 l15; do
  case "$idle" in ''|*[!0-9]*) continue ;; esac
  printf 'sys\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$host" "$cores" "$boot" "$(date +%s)" "$l1" "$l5" "$l15"
  [ "$first" = 1 ] || printf 'cpu\t%s\n' "$((100 - idle))"
  first=0
  # What Activity Monitor calls memory used: apps, wired and compressed.
  vm_stat | awk -v page="$page" -v total="$total" -F: '
    { gsub(/[ .]/, "", $2); v[$1] = $2 }
    END { used = v["Anonymous pages"] - v["Pages purgeable"]
      used += v["Pages wired down"] + v["Pages occupied by compressor"]
      printf "mem\t%.0f\t%.0f\n", used * page, total }'
  sysctl -n vm.swapusage | awk '
    function bytes(s) { n = s + 0
      if (s ~ /G$/) return n * 1073741824
      if (s ~ /K$/) return n * 1024
      return n * 1048576 }
    { printf "swap\t%.0f\t%.0f\n", bytes($6), bytes($3) }'
  df -kP /System/Volumes/Data 2>/dev/null | awk 'NR == 2 {
    printf "disk\t/\t%.0f\t%.0f\n", $3 * 1024, ($3 + $4) * 1024 }'
  link=$(route -n get default 2>/dev/null | awk '/interface:/ { print $2 }')
  if [ -n "$link" ]; then
    netstat -ibn -I "$link" | awk '/<Link/ {
      printf "net\t%.0f\t%.0f\n", $(NF - 4), $(NF - 1); exit }'
  fi
  ps -Aceo pid=,ppid=,user=,pcpu=,rss=,state=,time=,comm= | awk '{
    name = $0
    sub(/^ *[0-9]+ +[0-9]+ +[^ ]+ +[0-9.]+ +[0-9]+ +[^ ]+ +[^ ]+ +/, "", name)
    printf "p\t%s\t%s\t%s\t%s\t%.0f\t%s\t%s\t%s\n",
      $1, $2, $3, $4, $5 * 1024, substr($6, 1, 1), $7, name }'
  echo end || exit
done
]==]

-- Everything comes from /proc, so it needs no ps. A program's name may hold
-- spaces and brackets, so its fields are counted from the last ")".
M.scripts.linux = [==[
host=$(hostname 2>/dev/null || cat /proc/sys/kernel/hostname); host=${host%%.*}
hz=$(getconf CLK_TCK 2>/dev/null || echo 100)
page=$(getconf PAGESIZE 2>/dev/null || echo 4096)
cores=$(grep -c '^cpu[0-9]' /proc/stat)
awk -F: '{ printf "user\t%s\t%s\n", $3, $1 }' /etc/passwd 2>/dev/null
while :; do
  now=$(date +%s); up=$(cut -d. -f1 /proc/uptime)
  read -r l1 l5 l15 rest < /proc/loadavg
  printf 'sys\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$host" "$cores" "$((now - up))" "$now" "$l1" "$l5" "$l15"
  printf 'hz\t%s\n' "$hz"
  awk '/^cpu/ { busy = $2 + $3 + $4 + $7 + $8 + $9
    printf "stat\t%s\t%.0f\t%.0f\n", $1, busy, busy + $5 + $6 }' /proc/stat
  awk '/^MemTotal:/ { t = $2 } /^MemAvailable:/ { a = $2 }
    /^SwapTotal:/ { st = $2 } /^SwapFree:/ { sf = $2 }
    END { printf "mem\t%.0f\t%.0f\n", (t - a) * 1024, t * 1024
      printf "swap\t%.0f\t%.0f\n", (st - sf) * 1024, st * 1024 }' /proc/meminfo
  df -kP / 2>/dev/null | awk 'NR == 2 {
    printf "disk\t/\t%.0f\t%.0f\n", $3 * 1024, ($3 + $4) * 1024 }'
  link=$(ip route show default 2>/dev/null | awk '{
    for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit } }')
  awk -v link="$link" 'NR > 2 { sub(/^ +/, ""); split($0, f, /[: ]+/)
      if (link != "" ? f[1] == link : f[1] != "lo") { rx += f[2]; tx += f[10] } }
    END { printf "net\t%.0f\t%.0f\n", rx, tx }' /proc/net/dev
  awk -v page="$page" '{
    first = index($0, "("); last = 0; rest = $0
    while ((at = index(rest, ")")) > 0) { last += at; rest = substr(rest, at + 1) }
    split(substr($0, last + 2), f, " ")
    printf "q\t%s\t%s\t%.0f\t%.0f\t%s\t%s\n", $1, f[2], f[12] + f[13],
      f[22] * page, f[1], substr($0, first + 1, last - first - 1)
  }' /proc/[0-9]*/stat 2>/dev/null
  stat -c 'o	%n	%u' /proc/[0-9]* 2>/dev/null
  echo end || exit
  sleep "$1" || exit
done
]==]

-- The argv that reads `system` ("darwin" or "linux") every `interval` seconds.
function M.argv(system, interval)
	return { "/bin/sh", "-c", M.scripts[system], "rex-top", tostring(interval) }
end

-- "18:25.04" and "2-03:04:05" are both how ps writes CPU time.
local function seconds(text)
	local days, rest = text:match("^(%d+)%-(.*)$")
	local total = 0
	for part in (rest or text):gmatch("[^:]+") do
		total = total * 60 + (tonumber(part) or 0)
	end
	return total + (tonumber(days) or 0) * 86400
end

local function pid_of(path)
	return tonumber(path:match("/proc/(%d+)"))
end

local LINES = {
	sys = function(raw, f)
		raw.host, raw.cores, raw.boot, raw.now = f[2], tonumber(f[3]), tonumber(f[4]), tonumber(f[5])
		raw.load = { tonumber(f[6]) or 0, tonumber(f[7]) or 0, tonumber(f[8]) or 0 }
	end,
	cpu = function(raw, f)
		raw.cpu = tonumber(f[2])
	end,
	stat = function(raw, f)
		raw.stat = raw.stat or {}
		raw.stat[f[2]] = { busy = tonumber(f[3]) or 0, total = tonumber(f[4]) or 0 }
	end,
	hz = function(raw, f)
		raw.hz = tonumber(f[2])
	end,
	mem = function(raw, f)
		raw.mem = { used = tonumber(f[2]) or 0, total = tonumber(f[3]) or 0 }
	end,
	swap = function(raw, f)
		raw.swap = { used = tonumber(f[2]) or 0, total = tonumber(f[3]) or 0 }
	end,
	disk = function(raw, f)
		raw.disk = { name = f[2], used = tonumber(f[3]) or 0, total = tonumber(f[4]) or 0 }
	end,
	net = function(raw, f)
		raw.net = { rx = tonumber(f[2]) or 0, tx = tonumber(f[3]) or 0 }
	end,
	p = function(raw, f)
		raw.procs[#raw.procs + 1] = {
			pid = tonumber(f[2]),
			ppid = tonumber(f[3]),
			user = f[4],
			cpu = tonumber(f[5]) or 0,
			rss = tonumber(f[6]) or 0,
			state = f[7],
			time = seconds(f[8] or ""),
			name = f[9] or "?",
		}
	end,
	q = function(raw, f)
		raw.procs[#raw.procs + 1] = {
			pid = tonumber(f[2]),
			ppid = tonumber(f[3]),
			ticks = tonumber(f[4]) or 0,
			rss = tonumber(f[5]) or 0,
			state = f[6],
			name = f[7] or "?",
		}
	end,
	o = function(raw, f)
		raw.owners[pid_of(f[2]) or 0] = f[3]
	end,
}

-- Returns a function to feed the command's output to, in pieces of any size.
-- It calls on_reading(raw) for each whole reading.
function M.reader(on_reading)
	local pending, users = "", {}
	local raw = { procs = {}, owners = {} }
	return function(chunk)
		pending = pending .. chunk
		while true do
			local line, rest = pending:match("^([^\n]*)\n(.*)$")
			if not line then
				break
			end
			pending = rest
			local fields = {}
			for field in (line .. "\t"):gmatch("([^\t]*)\t") do
				fields[#fields + 1] = field
			end
			local kind = fields[1]
			if kind == "end" then
				for _, proc in ipairs(raw.procs) do
					local uid = raw.owners[proc.pid]
					if uid then
						proc.user = users[uid] or uid
					end
					proc.user = proc.user or "?"
				end
				raw.owners = nil
				if raw.host and raw.mem then
					on_reading(raw)
				end
				raw = { procs = {}, owners = {} }
			elseif kind == "user" then
				users[fields[2]] = fields[3]
			elseif LINES[kind] then
				LINES[kind](raw, fields)
			end
		end
	end
end

return M
