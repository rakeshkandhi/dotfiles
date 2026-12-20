-- ==============================================================================
-- git.lua — Single-shortcut toggle launcher for rex-git (zero external packages)
-- ==============================================================================
-- Launches scripts/rex-git (Python 3 stdlib curses + git, symlinked to
-- ~/.local/bin/rex-git by setup_rex.sh) in a single floating layer (or split
-- pane when view = "split"). Pressing cmd+g again closes it.
-- ==============================================================================

local M = {}

local HOME = os.getenv("HOME")
local TERMINAL = "com.superlogical.terminal"

local defaults = {
	key = "cmd+g",
	script = HOME .. "/.local/bin/rex-git",
	view = "float", -- "float" (new_layer) or "split" (new_split)
	bounds = { 0.06, 0.06, 0.88, 0.88 },
	split_direction = "vertical",
	split_side = "after",
	split_ratio = 0.5,
}

local open_panes = {} -- [window_key] = { layer_id = ..., block_id = ... }

local function percent_decode(s)
	return (s:gsub("%%(%x%x)", function(hex)
		return string.char(tonumber(hex, 16))
	end))
end

local function decode_pwd(raw)
	if not raw or raw == "" then
		return nil
	end
	local path = raw:match("^file://[^/]*(/.*)$")
	if path then
		path = percent_decode(path)
	else
		path = raw
	end
	if #path > 1 then
		path = path:gsub("/+$", "")
	end
	return path
end

local function get_cwd(ctx)
	if ctx and ctx.block_id then
		local ok, res = pcall(rex.block.call, TERMINAL, "pwd", { block_id = ctx.block_id })
		if ok and res and res.pwd and res.pwd ~= "" then
			local p = decode_pwd(res.pwd)
			if p then
				return p
			end
		end
		local ok2, proc = pcall(rex.block.call, TERMINAL, "process", { block_id = ctx.block_id })
		if ok2 and proc and proc.foreground and proc.foreground.cwd then
			return decode_pwd(proc.foreground.cwd)
		end
	end
	return HOME
end

local function toggle_git_view(ctx, cfg)
	local key = (ctx and ctx.window_id) or "default"
	local existing = open_panes[key]
	if existing then
		open_panes[key] = nil
		if existing.layer_id then
			if pcall(rex.session.close_layer, { layer_id = existing.layer_id }) then
				return
			end
		elseif existing.block_id then
			if pcall(rex.call, "block.close", { block_id = existing.block_id }) then
				return
			end
		end
	end

	local cwd = get_cwd(ctx) or HOME
	local display = cwd
	if HOME and display:sub(1, #HOME) == HOME then
		display = "~" .. display:sub(#HOME + 1)
	end
	local label = "Git Changes " .. display
	if #label > 128 then
		label = label:sub(1, 127) .. "…"
	end
	local cmd = { cfg.script, cwd }
	if ctx and ctx.session_id and ctx.session_id ~= "" then
		cmd[#cmd + 1] = ctx.session_id
	end
	local layout = rex.layout.block({
		flavor = TERMINAL .. ".shell",
		label = label,
		options = {
			cwd = cwd,
			command = cmd,
		},
	})

	local res
	if cfg.view == "split" then
		res = rex.session.new_split({
			direction = cfg.split_direction,
			side = cfg.split_side,
			ratio = cfg.split_ratio,
			focus = true,
			layout = layout,
		})
	else
		res = rex.session.new_layer({
			bounds = cfg.bounds,
			focus = true,
			layout = layout,
		})
	end

	if res then
		open_panes[key] = {
			layer_id = res.layer_id,
			block_id = res.block_ids and res.block_ids[1],
		}
	end
end

function M.setup(opts)
	local cfg = {}
	for k, v in pairs(defaults) do
		cfg[k] = v
	end
	if opts then
		for k, v in pairs(opts) do
			cfg[k] = v
		end
	end

	rex.action({
		name = "git_view",
		title = "Git Changes",
		run = function(ctx)
			toggle_git_view(ctx, cfg)
		end,
	})

	if cfg.key and cfg.key ~= "" then
		rex.bind(cfg.key, "git_view")
	end
end

return M
