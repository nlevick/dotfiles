local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()
local tabline = wezterm.plugin.require("https://github.com/michaelbrusegard/tabline.wez")

-- Shared appearance
config.font_size = 11
config.font = wezterm.font_with_fallback({
	{ family = "IosevkaTerm Nerd Font", scale = 1.0, weight = "Medium" },
})
config.color_schemes = {
	["My Scheme"] = {
		foreground = "#CBE0F0",
		background = "#011423",
		cursor_bg = "#ff0000",
		cursor_border = "#ff0000",
		cursor_fg = "#011423",
		selection_bg = "#033259",
		selection_fg = "#CBE0F0",
		ansi = {
			"#214969",
			"#E52E2E",
			"#44FFB1",
			"#FFE073",
			"#0FC5ED",
			"#a277ff",
			"#24EAF7",
			"#24EAF7",
		},
		brights = {
			"#214969",
			"#E52E2E",
			"#44FFB1",
			"#FFE073",
			"#A277FF",
			"#a277ff",
			"#24EAF7",
			"#24EAF7",
		},
	},
}

config.color_scheme = "My Scheme"
config.inactive_pane_hsb = {
	saturation = 0.8,
	brightness = 0.2,
}

-- Shared shortcuts
config.leader = { key = "Space", mods = "CTRL", timeout_milliseconds = 1000 }
config.keys = {
	{ key = "c", mods = "LEADER", action = act.ActivateCopyMode },
	{ key = "phys:Space", mods = "LEADER", action = act.ActivateCommandPalette },
	{ key = "C", mods = "CTRL", action = act.CopyTo("Clipboard") },
	{ key = "v", mods = "CTRL", action = act.PasteFrom("Clipboard") },

	-- Panes
	{ key = "s", mods = "LEADER", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
	{ key = "x", mods = "LEADER", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
	{ key = "h", mods = "LEADER", action = act.ActivatePaneDirection("Left") },
	{ key = "j", mods = "LEADER", action = act.ActivatePaneDirection("Down") },
	{ key = "k", mods = "LEADER", action = act.ActivatePaneDirection("Up") },
	{ key = "l", mods = "LEADER", action = act.ActivatePaneDirection("Right") },
	{ key = "z", mods = "LEADER", action = act.CloseCurrentPane({ confirm = false }) },
	{ key = "f", mods = "LEADER", action = act.TogglePaneZoomState },
	{ key = "o", mods = "LEADER", action = act.RotatePanes("Clockwise") },
	{ key = "O", mods = "LEADER", action = act.PaneSelect({ mode = "SwapWithActive" }) },
	{
		key = "r",
		mods = "LEADER",
		action = act.ActivateKeyTable({ name = "resize_pane", one_shot = false }),
	},

	-- Tabs
	{ key = "t", mods = "LEADER", action = act.SpawnTab("CurrentPaneDomain") },
	{ key = "p", mods = "LEADER", action = act.ActivateTabRelative(1) },
	{ key = "n", mods = "LEADER", action = act.ActivateTabRelative(-1) },
	{ key = "T", mods = "LEADER", action = act.ShowTabNavigator },
	{
		key = "e",
		mods = "LEADER",
		action = act.PromptInputLine({
			description = wezterm.format({
				{ Attribute = { Intensity = "Bold" } },
				{ Foreground = { AnsiColor = "Fuchsia" } },
				{ Text = "Renaming Tab Title...:" },
			}),
			action = wezterm.action_callback(function(window, pane, line)
				if line then
					window:active_tab():set_title(line)
				end
			end),
		}),
	},
	{ key = "m", mods = "LEADER", action = act.ActivateKeyTable({ name = "move_tab", one_shot = false }) },
	{ key = "{", mods = "LEADER|SHIFT", action = act.MoveTabRelative(-1) },
	{ key = "}", mods = "LEADER|SHIFT", action = act.MoveTabRelative(1) },

	-- Workspaces and launcher
	{ key = "w", mods = "LEADER", action = act.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }) },
	{ key = "]", mods = "LEADER", action = act.SwitchWorkspaceRelative(1) },
	{ key = "[", mods = "LEADER", action = act.SwitchWorkspaceRelative(-1) },
	{ key = "p", mods = "CTRL|SHIFT", action = act.ShowLauncher },
}

for i = 1, 9 do
	table.insert(config.keys, {
		key = tostring(i),
		mods = "LEADER",
		action = act.ActivateTab(i - 1),
	})
end

config.key_tables = {
	resize_pane = {
		{ key = "h", action = act.AdjustPaneSize({ "Left", 1 }) },
		{ key = "j", action = act.AdjustPaneSize({ "Down", 1 }) },
		{ key = "k", action = act.AdjustPaneSize({ "Up", 1 }) },
		{ key = "l", action = act.AdjustPaneSize({ "Right", 1 }) },
		{ key = "Escape", action = "PopKeyTable" },
		{ key = "Enter", action = "PopKeyTable" },
	},
	move_tab = {
		{ key = "h", action = act.MoveTabRelative(-1) },
		{ key = "j", action = act.MoveTabRelative(-1) },
		{ key = "k", action = act.MoveTabRelative(1) },
		{ key = "l", action = act.MoveTabRelative(1) },
		{ key = "Escape", action = "PopKeyTable" },
		{ key = "Enter", action = "PopKeyTable" },
	},
}

-- Tab bar
local supers = {
	["0"] = "⁰",
	["1"] = "¹",
	["2"] = "²",
	["3"] = "³",
	["4"] = "⁴",
	["5"] = "⁵",
	["6"] = "⁶",
	["7"] = "⁷",
	["8"] = "⁸",
	["9"] = "⁹",
}

local function superscript_index(tab)
	local index = (tab.tab_index or tab.index or 0) + 1
	return tostring(index):gsub("%d", supers) .. " "
end

local function tab_title(tab)
	local title = tab.tab_title
	if not title or #title == 0 then
		title = tab.active_pane.title
	end
	if wezterm.column_width(title) > 26 then
		title = wezterm.truncate_right(title, 26) .. "…"
	end
	return title .. " "
end

tabline.setup({
	options = {
		icons_enabled = true,
		theme = "Laserwave (Gogh)",
		tabs_enabled = true,
		theme_overrides = {
			normal_mode = {
				a = { bg = "#A277FF", fg = "#011423" },
				b = { fg = "#44FFB1", bg = "#011423" },
				c = { fg = "#CBE0F0", bg = "#011423" },
			},
			tab = {
				active = { fg = "#0FC5ED", bg = "#214969" },
				inactive = { fg = "#CBE0F0", bg = "#011423" },
				inactive_hover = { fg = "#FFE073", bg = "#313244" },
			},
		},
		section_separators = {
			left = wezterm.nerdfonts.pl_left_hard_divider,
			right = wezterm.nerdfonts.pl_right_hard_divider,
		},
		component_separators = {
			left = wezterm.nerdfonts.pl_left_soft_divider,
			right = wezterm.nerdfonts.pl_right_soft_divider,
		},
		tab_separators = {
			left = wezterm.nerdfonts.pl_left_hard_divider,
			right = wezterm.nerdfonts.pl_right_hard_divider,
		},
	},
	sections = {
		tabline_a = { "workspace" },
		tabline_b = { " " },
		tabline_c = { " " },
		tab_active = {
			superscript_index,
			{ "zoomed", padding = { left = 0, right = 1 } },
			tab_title,
		},
		tab_inactive = {
			superscript_index,
			tab_title,
		},
		tabline_x = { "ram", "cpu" },
		tabline_y = { "datetime", "battery" },
		tabline_z = { "" },
	},
	extensions = {},
})
tabline.apply_to_config(config)

-- Shared links
config.hyperlink_rules = wezterm.default_hyperlink_rules()
table.insert(config.hyperlink_rules, {
	regex = [[\bfile://\S+]],
	format = "$0",
})

-- Platform settings follow tabline so Linux can override its window decorations.
local target = wezterm.target_triple

if target:find("linux") then
	-- XWayland delivers accelerated Q10 wheel steps separately to terminal apps.
	config.enable_wayland = false
	config.font = wezterm.font("JetBrainsMono", { weight = "Light" })
	config.window_background_opacity = 0.85
	config.window_decorations = "NONE"
	config.tab_bar_at_bottom = false

	-- Open local HTML artifacts directly from terminal output.
	table.insert(config.hyperlink_rules, {
		regex = [[/home/[^/\s]+/\.codex/artifacts/[A-Za-z0-9_./-]+\.html\b]],
		format = 'file://$0',
	})

	-- Ctrl-click belongs to WezTerm even when a TUI captures mouse events.
	config.mouse_bindings = config.mouse_bindings or {}
	for _, reporting in ipairs({ false, true }) do
		table.insert(config.mouse_bindings, {
			event = { Down = { streak = 1, button = 'Left' } },
			mods = 'CTRL',
			mouse_reporting = reporting,
			action = act.Nop,
		})
		table.insert(config.mouse_bindings, {
			event = { Up = { streak = 1, button = 'Left' } },
			mods = 'CTRL',
			mouse_reporting = reporting,
			action = act.OpenLinkAtMouseCursor,
		})
	end

	-- Also accept absolute artifact paths emitted as explicit terminal links.
	wezterm.on('open-uri', function(window, pane, uri)
		if uri:match('^/home/[^/]+/%.codex/artifacts/.*%.html$') then
			wezterm.background_child_process({ 'xdg-open', uri })
			return false
		end
	end)

elseif target:find("windows") then
	-- Launch Git Bash directly so a waiting wrapper cannot keep a worktree open.
	local git_bash = { "C:/Program Files/Git/usr/bin/bash.exe", "--login" }

	config.default_prog = git_bash
	config.set_environment_variables = {
		MSYSTEM = "MINGW64", -- makes /etc/profile prepend /mingw64/bin to PATH
		CHERE_INVOKING = "1", -- start in the inherited cwd instead of jumping to $HOME
	}
	config.launch_menu = {
		{ label = "Git Bash", args = git_bash },
		{ label = "PowerShell", args = { "powershell.exe" } },
	}

elseif target:find("darwin") then
	config.macos_window_background_blur = 30
end

return config
