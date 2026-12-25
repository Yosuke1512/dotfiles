local wezterm = require "wezterm"
local keybinds = require "keybinds"

wezterm.on("gui-startup", function(cmd)
    local mux = wezterm.mux
    -- 起動時の最初のウィンドウでは tmux の main セッションに入る (あれば接続し直す)
    -- `wezterm start -- <cmd>` でコマンドを渡したときはそちらを優先する
    cmd = cmd or {}
    if not cmd.args then
        cmd.args = { "tmux", "new-session", "-A", "-s", "main" }
    end
    local tab, pane, window = mux.spawn_window(cmd)
    local gui_window = window:gui_window()
    gui_window:set_inner_size(1400, 900)
    gui_window:set_position(100, 100)
end)

local config = {}
if wezterm.config_builder then
    config = wezterm.config_builder()
end

config.automatically_reload_config = true

-- 新しいタブやウィンドウでも tmux を開く。セッション名を付けないので tmux が番号を振る
-- destroy-unattached でタブを閉じたら (どのクライアントも見ていなくなったら) セッションも消す
-- (起動時の最初のウィンドウは gui-startup で main に入り、main は閉じても残る)
local wsl_domains = wezterm.default_wsl_domains()
for _, dom in ipairs(wsl_domains) do
    dom.default_prog = { "tmux", "new-session", ";", "set-option", "destroy-unattached", "on" }
end
config.wsl_domains = wsl_domains

-- PC によってディストリビューション名が違うので、あるものから選ぶ
-- Ubuntu-24.04 を優先し、なければ名前が Ubuntu で始まる最初のものを使う
local default_domain
for _, dom in ipairs(wsl_domains) do
    if dom.name == "WSL:Ubuntu-24.04" then
        default_domain = dom.name
        break
    elseif not default_domain and dom.name:find("^WSL:Ubuntu") then
        default_domain = dom.name
    end
end
if default_domain then
    config.default_domain = default_domain
end

config.launch_menu = {}

for _, dom in ipairs(wsl_domains) do
    table.insert(config.launch_menu, {
        label = dom.name,
        domain = { DomainName = dom.name },
        cwd = "~",
    })
end

-- config.launch_menu = {
--     {
--         label = "WSL (home)",
--         domain = { DomainName = "WSL:Ubuntu-24.04" },
--         cwd = "~",
--     },
-- }

config.default_cwd = "~"
config.use_ime = true
config.color_scheme = "Catppuccin Mocha"
config.cursor_thickness = "1pt"
config.font = wezterm.font("Hack Nerd Font")
config.font_size = 10.0
config.window_background_opacity = 0.85
config.adjust_window_size_when_changing_font_size = false
config.window_close_confirmation = "AlwaysPrompt"
config.initial_rows = 36
config.initial_cols = 120
config.window_padding = {
    left = 10,
    right = 10,
    top = 10,
    bottom = 10,
}


-------------------------------------------------
-- Tab
-------------------------------------------------

-- タイトルバーを非表示
config.window_decorations = "RESIZE"
-- タブバーの表示
config.show_tabs_in_tab_bar = true
-- タブが一つの時は非表示
-- config.hide_tab_bar_if_only_one_tab = true
-- false にするとタブバーの透過が効かなくなる
-- config.use_fancy_tab_bar = false

-- タブバーの透過
config.window_frame = {
    inactive_titlebar_bg = "none",
    active_titlebar_bg = "none",
}

-- タブバーを背景色に合わせる
config.window_background_gradient = {
    orientation = "Horizontal",
    -- orientation = "Vertical",
    colors = {
        "#0b1020",
        "#1b2a4e",
        "#3a1c71",
    },
    --[[ colors = {
        "#000000",
        "#222222",
        "#444444",
        "#ffffff",
    }, ]]
}

-- タブの追加ボタンを非表示
config.show_new_tab_button_in_tab_bar = false

-- タブ同士の境界線を非表示
config.colors = {
    tab_bar = {
        inactive_tab_edge = "none",
    },
}

-- タブのアイコン
local TAB_ICON_UBUNTU = wezterm.nerdfonts.linux_ubuntu
local TAB_ICON_NEOVIM = wezterm.nerdfonts.linux_neovim
local TAB_ICON_FALLBACK = wezterm.nerdfonts.md_console_network

-- タブのアイコン色
local TAB_ICON_COLOR_UBUNTU = "#dd4814"
local TAB_ICON_COLOR_NEOVIM = "#32cd32"
local TAB_ICON_COLOR_FALLBACK = "#3a1c71"

local TAB_BACKGROUND_DEFAULT = "#5c6d74"
local TAB_FOREGROUND_DEFAULT = "#ffffff"
local TAB_BACKGROUND_ACTIVE = "#3a1c71"
local TAB_FOREGROUND_ACTIVE = "#ffffff"

-- タブの形 (左)
local SOLID_LEFT_CIRCLE = wezterm.nerdfonts.ple_left_half_circle_thick

-- タブの形 (右)
local SOLID_RIGHT_CIRCLE = wezterm.nerdfonts.ple_right_half_circle_thick

-- 描画
wezterm.on("format-tab-title", function(tab, tabs, panes, config, hover, max_width)
    local background = TAB_BACKGROUND_DEFAULT
    local foreground = TAB_FOREGROUND_DEFAULT

    if tab.is_active then
        background = TAB_BACKGROUND_ACTIVE
        foreground = TAB_FOREGROUND_ACTIVE
    end

    local edge_background = "none"
    local edge_foreground = background

    -- CWD 取得
    local cwd = tab.active_pane.current_working_dir
    local cwd_name = "NO CWD"
    if cwd then
        local path = cwd.file_path or cwd
        cwd_name = path:match("([^/\\]+)$") or path
    end

    -- proc 取得
    local proc_name = tab.active_pane.user_vars.WEZTERM_PROG or "bash"

    -- タイトル組立て
    local title = "  " .. proc_name .. " [ " .. cwd_name .. " ]" .. "   "


    -- icon 表示設定
    local icon = TAB_ICON_FALLBACK
    local icon_foreground = TAB_ICON_COLOR_FALLBACK
    if proc_name == "bash" then
        icon = TAB_ICON_UBUNTU
        icon_foreground = TAB_ICON_COLOR_UBUNTU
    elseif proc_name == "nvim" then
        icon = TAB_ICON_NEOVIM
        icon_foreground = TAB_ICON_COLOR_NEOVIM
    end


    return {
        { Background = { Color = edge_background } },
        { Foreground = { Color = icon_foreground } },
        { Text = icon },
        { Text = "   " },
        { Foreground = { Color = edge_foreground } },
        { Text = SOLID_LEFT_CIRCLE },
        { Background = { Color = background } },
        { Foreground = { Color = foreground } },
        { Text = title },
        { Background = { Color = edge_background } },
        { Foreground = { Color = edge_foreground } },
        { Text = SOLID_RIGHT_CIRCLE },
    }
end)


-------------------------------------------------
-- keybinds
-------------------------------------------------
config.leader = keybinds.leader
config.keys = keybinds.keys



return config
