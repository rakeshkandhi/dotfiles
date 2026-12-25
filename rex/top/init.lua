-- ==============================================================================
-- top/init.lua — rex-top, a system monitor block for Rex (needs Rex 1.1+)
-- ==============================================================================
-- Declares the block (block.lua, which Rex runs in a process of its own) and
-- one shortcut that opens it in a floating layer and closes it again.
--
-- Every Rex host that has this config too shows up as a machine in the same
-- block. Readings come from the tools each system ships with (sampler.lua).
-- ==============================================================================

local M = {}

local FLAVOR = "dotfiles.top.monitor"

local defaults = {
	key = "cmd+shift+m",
	view = "float", -- "float" (new_layer) or "split" (new_split)
	bounds = { 0.06, 0.06, 0.88, 0.88 }, -- x, y, w, h as fractions of the window
	interval = 2, -- seconds between readings, from 1 to 60
	hosts = true, -- true for all of Rex's hosts, false for none, or a list of labels
	warn_at = 75, -- percent from which a bar gets the warning color
	alert_at = 90, -- and from which it gets the alert color
	-- Anything rex.tui.style takes. Names are the theme's own colors.
	colors = {
		normal = "green",
		warning = "yellow",
		alert = "red",
		track = { light = "#e4e6ea", dark = 236 }, -- behind bars, headings and the selection
	},
}

local open_panes = {} -- [window_key] = { layer_id = ..., block_id = ... }

-- Closes the monitor this window has open. False if there was none: it may
-- have closed itself with q.
local function close(key)
	local existing = open_panes[key]
	open_panes[key] = nil
	if not existing then
		return false
	end
	if existing.layer_id then
		local ok, closed = pcall(rex.session.close_layer, { layer_id = existing.layer_id })
		return ok and closed ~= nil
	end
	local ok, closed = pcall(rex.call, "block.close", { block_id = existing.block_id })
	return ok and closed ~= nil
end

local function toggle(ctx, cfg)
	local key = (ctx and ctx.window_id) or "default"
	if close(key) then
		return
	end
	local layout = rex.layout.block({ flavor = FLAVOR, label = "rex-top" })
	local res, err
	if cfg.view == "split" then
		res, err = rex.session.new_split({
			anchor_id = ctx and ctx.block_id,
			direction = "horizontal",
			side = "after",
			focus = true,
			layout = layout,
		})
	else
		res, err = rex.session.new_layer({ bounds = cfg.bounds, focus = true, layout = layout })
	end
	if not res then
		error(err, 0)
	end
	open_panes[key] = { layer_id = res.layer_id, block_id = res.block_ids and res.block_ids[1] }
end

function M.setup(opts)
	local cfg = {}
	for name, default in pairs(defaults) do
		cfg[name] = default
	end
	for name, value in pairs(opts or {}) do
		cfg[name] = value
	end
	local colors = {}
	for name, default in pairs(defaults.colors) do
		colors[name] = (opts and opts.colors or {})[name] or default
	end

	if not rex.plugin then
		rex.log("warn", "rex-top needs Rex 1.1 or later, so " .. tostring(cfg.key) .. " does nothing yet")
		return
	end

	rex.plugin({
		name = "dotfiles.top",
		module = "top.block",
		settings = {
			interval = math.max(1, math.min(60, math.floor(tonumber(cfg.interval) or 2))),
			hosts = cfg.hosts,
			warn_at = cfg.warn_at,
			alert_at = cfg.alert_at,
			colors = colors,
		},
	})

	rex.action({
		name = "top",
		title = "System Monitor (rex-top)",
		description = "Show how busy your machines are, and with what.",
		run = function(ctx)
			toggle(ctx, cfg)
		end,
	})

	if cfg.key and cfg.key ~= "" then
		rex.bind(cfg.key, "top")
	end
end

return M
