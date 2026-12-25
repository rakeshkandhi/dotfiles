-- Tests for model.lua and sampler.lua's parser. Run from the repo root with:
--   luajit rex/top/test/model_test.lua      (or lua5.1)
package.path = "rex/?.lua;" .. package.path
local model = require("top.model")
local sampler = require("top.sampler")

local failed = 0
local function check(name, got, want)
	if got ~= want then
		failed = failed + 1
		print(("FAIL %s: got %s, want %s"):format(name, tostring(got), tostring(want)))
	end
end

local function names(rows)
	local out = {}
	for i, row in ipairs(rows) do
		out[i] = row.prefix .. row.proc.name
	end
	return table.concat(out, "|")
end

local procs = {
	{ pid = 1, ppid = 0, user = "root", cpu = 0.5, rss = 100, time = 9, name = "init" },
	{ pid = 10, ppid = 1, user = "me", cpu = 30, rss = 900, time = 5, name = "zsh" },
	{ pid = 11, ppid = 10, user = "me", cpu = 80, rss = 300, time = 2, name = "node" },
	{ pid = 12, ppid = 10, user = "me", cpu = 2, rss = 500, time = 1, name = "Vim" },
	{ pid = 20, ppid = 1, user = "root", cpu = 2, rss = 50, time = 7, name = "logd" },
}

-- Sorting
check("cpu first", names(model.rows(procs, { sort = "cpu" })), "node|zsh|Vim|logd|init")
check("cpu reversed", names(model.rows(procs, { sort = "cpu", reverse = true })), "init|Vim|logd|zsh|node")
check("mem", names(model.rows(procs, { sort = "mem" })), "zsh|Vim|node|init|logd")
check("pid", names(model.rows(procs, { sort = "pid" })), "init|zsh|node|Vim|logd")
check("name ignores case", names(model.rows(procs, { sort = "name" })), "init|logd|node|Vim|zsh")
check("unknown sort is cpu", names(model.rows(procs, { sort = "nope" })), "node|zsh|Vim|logd|init")

-- Filtering
check("filter name", names(model.rows(procs, { sort = "pid", filter = "VI" })), "Vim")
check("filter user", names(model.rows(procs, { sort = "pid", filter = "root" })), "init|logd")
check("filter pid", names(model.rows(procs, { sort = "pid", filter = "12" })), "Vim")
check("filter none", #model.rows(procs, { sort = "pid", filter = "zzz" }), 0)
check("filter is plain text", #model.rows(procs, { sort = "pid", filter = "." }), 0)

-- Tree
check(
	"tree",
	names(model.rows(procs, { sort = "pid", tree = true })),
	"init|├─ zsh|│  ├─ node|│  └─ Vim|└─ logd"
)
check(
	"tree sorts siblings",
	names(model.rows(procs, { sort = "cpu", tree = true })),
	"init|├─ zsh|│  ├─ node|│  └─ Vim|└─ logd"
)
check("tree with filter is flat", names(model.rows(procs, { sort = "pid", tree = true, filter = "me" })), "zsh|node|Vim")
local orphan = { { pid = 5, ppid = 99, user = "a", cpu = 1, rss = 1, time = 1, name = "lost" } }
check("orphan is a root", names(model.rows(orphan, { sort = "pid", tree = true })), "lost")
local self_parent = { { pid = 0, ppid = 0, user = "a", cpu = 1, rss = 1, time = 1, name = "kernel" } }
check("own parent is a root", names(model.rows(self_parent, { sort = "pid", tree = true })), "kernel")

check("find", model.find(model.rows(procs, { sort = "pid" }), 12), 4)
check("find missing", model.find(model.rows(procs, { sort = "pid" }), 99), nil)
check("next sort", model.next_sort("cpu", 1), "mem")
check("next sort wraps", model.next_sort("name", 1), "cpu")
check("previous sort wraps", model.next_sort("cpu", -1), "name")

-- Formatting
check("bytes", model.bytes(512), "512B")
check("kilobytes", model.bytes(1536), "1.5K")
check("megabytes", model.bytes(34 * 1024 * 1024), "34M")
check("gigabytes", model.bytes(13907656704), "13G")
check("no bytes", model.bytes(nil), "0B")
check("uptime days", model.uptime(3 * 86400 + 4 * 3600 + 59), "3d 4h")
check("uptime hours", model.uptime(5 * 3600 + 12 * 60), "5h 12m")
check("uptime minutes", model.uptime(59), "0m")
check("cputime short", model.cputime(67.34), "1:07.3")
check("cputime minutes", model.cputime(754), "12:34")
check("cputime hours", model.cputime(5 * 3600 + 3 * 60), "5h03m")
check("cputime days", model.cputime(2 * 86400 + 4 * 3600), "2d04h")

-- Graphs
check("graph one row", model.graph({ 0, 50, 100 }, 3, 1, 100)[1], " ▄█")
check("graph pads the left", model.graph({ 100 }, 3, 1, 100)[1], "  █")
check("graph keeps the newest", model.graph({ 100, 0, 0, 100 }, 2, 1, 100)[1], " █")
check("graph shows a little", model.graph({ 0.1 }, 1, 1, 100)[1], "▁")
local tall = model.graph({ 100, 50, 25 }, 3, 2, 100)
check("graph top row", tall[1], "█  ")
check("graph bottom row", tall[2], "██▄")
check("peak", model.peak({ 9, 1, 5, 2 }, 3), 5)

-- Rates on Linux: ticks and counters become shares and speeds.
local before = {
	host = "box", cores = 2, boot = 100, now = 200, hz = 100,
	mem = { used = 1, total = 4 }, net = { rx = 1000, tx = 500 },
	stat = { cpu = { busy = 100, total = 1000 }, cpu0 = { busy = 50, total = 500 }, cpu1 = { busy = 50, total = 500 } },
	procs = { { pid = 7, ppid = 1, user = "me", ticks = 1000, rss = 1, name = "a" } },
}
local after = {
	host = "box", cores = 2, boot = 100, now = 202, hz = 100,
	mem = { used = 2, total = 4 }, net = { rx = 3000, tx = 500 },
	stat = { cpu = { busy = 200, total = 1400 }, cpu0 = { busy = 150, total = 700 }, cpu1 = { busy = 50, total = 700 } },
	procs = {
		{ pid = 7, ppid = 1, user = "me", ticks = 1100, rss = 1, name = "a" },
		{ pid = 8, ppid = 1, user = "me", ticks = 40, rss = 1, name = "new" },
	},
}
local first = model.settle(nil, before, nil)
check("first has no cpu", first.cpu, nil)
check("first has no net", first.net, nil)
check("first proc cpu", first.procs[1].cpu, 0)
check("first proc time", first.procs[1].time, 10)
local now = model.settle(before, after, 2)
check("cpu", now.cpu, 25)
check("core 0", now.percore[1], 50)
check("core 1", now.percore[2], 0)
check("down", now.net.down, 1000)
check("up", now.net.up, 0)
check("proc cpu", now.procs[1].cpu, 50)
check("new proc cpu", now.procs[2].cpu, 0)
check("uptime", now.uptime, 102)

-- A counter that went back, as after an interface restart, is no traffic.
after.net.rx = 10
check("counter reset", model.settle(before, after, 2).net.down, 0)

local history = model.history()
for i = 1, model.HISTORY + 5 do
	model.remember(history, { cpu = i, mem = { used = 1, total = 4 } })
end
check("history is capped", #history.cpu, model.HISTORY)
check("history keeps the newest", history.cpu[#history.cpu], model.HISTORY + 5)
check("history memory", history.mem[1], 25)
check("history without net", history.down[1], 0)

-- The parser, fed in awkward pieces.
local readings = {}
local feed = sampler.reader(function(raw)
	readings[#readings + 1] = raw
end)
local text = table.concat({
	"user\t0\troot",
	"user\t1000\tme",
	"sys\tbox\t2\t100\t200\t0.10\t0.20\t0.30",
	"hz\t100",
	"stat\tcpu\t100\t1000",
	"mem\t1\t4",
	"swap\t0\t0",
	"disk\t/\t5\t10",
	"net\t1000\t500",
	"q\t7\t1\t1000\t4096\tS\tmy (odd) name",
	"q\t9\t1\t5\t4096\tR\tghost",
	"o\t/proc/7\t1000",
	"o\t/proc/9\t4242",
	"end",
	"p\t3\t1\tme\t12.5\t2048\tR\t1:02.50\tGoogle Chrome",
	"end",
	"sys\tmac\t10\t100\t200\t1.5\t1.6\t1.7",
	"cpu\t12",
	"mem\t3\t4",
	"p\t3\t1\tme\t12.5\t2048\tR\t1:02.50\tGoogle Chrome",
	"p\t4\t1\troot\t0.0\t1024\tS\t2-03:04:05\told",
	"end",
	"",
}, "\n")
for i = 1, #text, 7 do
	feed(text:sub(i, i + 6))
end
check("readings", #readings, 2) -- the one with no sys line is dropped
check("linux host", readings[1].host, "box")
check("linux load", readings[1].load[2], 0.2)
check("linux user by uid", readings[1].procs[1].user, "me")
check("linux unknown uid", readings[1].procs[2].user, "4242")
check("linux name with brackets", readings[1].procs[1].name, "my (odd) name")
check("linux ticks", readings[1].procs[1].ticks, 1000)
check("mac cpu", readings[2].cpu, 12)
check("mac name with a space", readings[2].procs[1].name, "Google Chrome")
check("mac time", readings[2].procs[1].time, 62.5)
check("mac time with days", readings[2].procs[2].time, 2 * 86400 + 3 * 3600 + 4 * 60 + 5)
check("mac has no swap line", model.settle(nil, readings[2], nil).swap.total, 0)

if failed > 0 then
	print(failed .. " failed")
	os.exit(1)
end
print("ok")
