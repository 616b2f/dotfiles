------------------------------------------------------------------------------
-- luakit configuration file, more information at https://luakit.github.io/ --
------------------------------------------------------------------------------

require "lfs"
require "luakit"

-- Check for lua configuration files that will never be loaded because they are
-- shadowed by builtin modules.
table.insert(package.loaders, 2, function (modname)
    if not package.searchpath then return end
    local f = package.searchpath(modname, package.path)
    if not f or f:find(luakit.install_paths.install_dir .. "/", 0, true) ~= 1 then
        return
    end
    local lf = luakit.config_dir .. "/" .. modname:gsub("%.","/") .. ".lua"
    if f == lf then
        msg.warn("Loading local version of '" .. modname .. "' module: " .. lf)
    elseif lfs.attributes(lf) then
        msg.warn("Found local version " .. lf
            .. " for core module '" .. modname
            .. "', but it won't be used, unless you update 'package.path' accordingly.")
    end
end)

require "unique_instance"

-- Set the cookie storage location
soup.cookies_storage = luakit.data_dir .. "/cookies.db"

-- Load library of useful functions for luakit
local lousy = require "lousy"

-- Load users theme
-- ("$XDG_CONFIG_HOME/luakit/theme.lua" or "/etc/xdg/luakit/theme.lua")
lousy.theme.init(lousy.util.find_config("theme.lua"))
assert(lousy.theme.get(), "failed to load theme")

-- Load users window class
-- ("$XDG_CONFIG_HOME/luakit/window.lua" or "/etc/xdg/luakit/window.lua")
local window = require "window"

-- Load users webview class
-- ("$XDG_CONFIG_HOME/luakit/webview.lua" or "/etc/xdg/luakit/webview.lua")
local webview = require "webview"

-- Add luakit://log/ chrome page
local log_chrome = require "log_chrome"

window.add_signal("build", function (w)
    local widgets, l, r = require "lousy.widget", w.sbar.l, w.sbar.r

    -- Left-aligned status bar widgets
    l.layout:pack(widgets.uri())
    l.layout:pack(widgets.hist())
    l.layout:pack(widgets.progress())

    -- Right-aligned status bar widgets
    r.layout:pack(widgets.buf())
    r.layout:pack(log_chrome.widget())
    r.layout:pack(widgets.ssl())
    r.layout:pack(widgets.tabi())
    r.layout:pack(widgets.scroll())
end)

-- Load luakit binds and modes
local modes = require "modes"

-- modes.add_binds("command",
-- {
--     { ":q[uit]", "Close current tab.", function (w) w:close_tab() end },
--     { ":qa", "Close all tabs and close window.", function (w, o) w:close_win(o.bang) end },
-- })

local settings = require "settings"

require "settings_chrome"

local engines = {}
--     g = "https://google.com?q=%s",
--     ai = "https://www.google.com/search?aep=11&udm=50&q=%s"
--     gh = "https://github.com/search?q=%s&type=repositories"
-- }

engines.g = "https://google.com/search?q=%s"
engines.ai = "https://www.google.com/search?aep=11&udm=50&q=%s"
engines.gh = "https://github.com/search?q=%s&type=repositories"
settings.window.search_engines = engines
settings.window.default_search_engine = "ai"

settings.window.new_window_size = "maximized"
-- settings.set_setting("window.new_window_size", "maximized")

-- 1. Hardware Acceleration: "on-demand" reduces VRAM pressure on older Intel GPUs
settings.webview.hardware_acceleration_policy = "on-demand"
---- needed sometimes when run inside toolbox
-- settings.webview.hardware_acceleration_policy = "never"

-- 2. Smooth Scrolling: enables fluid animated scrolling instead of discrete jumps
settings.webview.enable_smooth_scrolling = true

-- 3. DNS Prefetching: resolves domain names in the background to speed up link clicks
settings.webview.enable_dns_prefetching = true

-- 4. WebGL: enables 3D graphics support (Google Maps 3D, Figma, etc.)
settings.webview.enable_webgl = true

----------------------------------
-- Optional user script loading --
----------------------------------
require("plugins")

modes.add_binds("normal", {
    { "o", "Open one or more URLs (search bar).", function (w) require("plugins.search_bar").show(w) end },
    { "t", "Open one or more URLs in a new tab (search bar).",
        function (w) require("plugins.search_bar").show(w, { new_tab = true }) end },
    { "w", "Open one or more URLs in a new window.", function (w) w:enter_cmd(":winopen ") end },
    { "O", "Open one or more URLs based on current location (search bar).",
        function (w) require("plugins.search_bar").show(w, { text = w.view.uri or "" }) end },
    { "T", "Open one or more URLs based on current location in a new tab (search bar).",
        function (w) require("plugins.search_bar").show(w, { new_tab = true, text = w.view.uri or "" }) end },
    { "W", "Open one or more URLs based on current location in a new window.",
        function (w) w:enter_cmd(":winopen " .. (w.view.uri or "")) end },
})

-- Add adblock
local adblock = require "adblock"
local adblock_chrome = require "adblock_chrome"

local webinspector = require "webinspector"

-- Add uzbl-like form filling
local formfiller = require "formfiller"
formfiller.extend({
    secret = function(key)
        return io.popen("secret-tool lookup service luakit " .. key):read()
    end
})

-- Add proxy support & manager
local proxy = require "proxy"

-- Add cache control (clear-data, clear-favicon-db)
local clear_data = require "clear_data"

-- Add quickmarks support & manager
local quickmarks = require "quickmarks"

-- Add session saving/loading support
local session = require "session"


-- Add command to list closed tabs & bind to open closed tabs
local undoclose = require "undoclose"

-- Add command to list tab history items
local tabhistory = require "tabhistory"

-- Add command to list open tabs
local tabmenu = require "tabmenu"

-- Allow for tabs to be grouped together.
-- One tab group is displayed in a window at any given time.
--local tabgroups = require "tabgroups"

-- Add gopher protocol support (this module needs luasocket)
-- local gopher = require "gopher"

-- Add greasemonkey-like javascript userscript support
local userscripts = require "userscripts"

-- Add bookmarks support
local bookmarks = require "bookmarks"
local bookmarks_chrome = require "bookmarks_chrome"

-- Add download support
local downloads = require "downloads"
local downloads_chrome = require "downloads_chrome"

-- Add automatic PDF downloading and opening
local viewpdf = require "viewpdf"

-- Example using xdg-open for opening downloads / showing download folders
downloads.add_signal("open-file", function (file)
    luakit.spawn(string.format("xdg-open %q", file))
    return true
end)

-- Add vimperator-like link hinting & following
local follow = require "follow"
follow.selectors.clickable = 'a, area, textarea, select, input:not([type=hidden]), button, label, summary'
    .. ', [role="button"], [role="link"], [role="menuitem"], [role="tab"], [role="option"], [role="switch"]'
    .. ', [onclick], [onmousedown], [onmouseup]'
follow.selectors.focus = 'a, area, textarea, select, input:not([type=hidden]), button, [tabindex]:not([tabindex="-1"]), body, applet, object'
follow.site_specific_selectors["github.com"] = {
    clickable = "button, [data-hotkey], [data-hydro-click], [data-ga-click], [data-action]"
}

-- Add command history
local cmdhist = require "cmdhist"

-- Add search mode & binds
local search = require "search"

-- Add ordering of new tabs
local taborder = require "taborder"

-- Save web history
local history = require "history"
local history_chrome = require "history_chrome"

local help_chrome = require "help_chrome"
local binds_chrome = require "binds_chrome"

-- Add command completion
local completion = require "completion"

-- Press Control-E while in insert mode to edit the contents of the currently
-- focused <textarea> or <input> element, using `xdg-open`
local open_editor = require "open_editor"

-- NoScript plugin, toggle scripts and or plugins on a per-domain basis.
-- `,ts` to toggle scripts, `,tp` to toggle plugins, `,tr` to reset.
-- If you use this module, don't use any site-specific `enable_scripts` or
-- `enable_plugins` settings, as these will conflict.
--require "noscript"

local follow_selected = require "follow_selected"
local go_input = require "go_input"
local go_next_prev = require "go_next_prev"
local go_up = require "go_up"

-- Filter Referer HTTP header if page domain does not match Referer domain
require_web_module("referer_control_wm")

local error_page = require "error_page"

-- Add userstyles loader
local styles = require "styles"

-- Add a stylesheet when showing images
local image_css = require "image_css"

-- Add a new tab page
local newtab_chrome = require "newtab_chrome"

-- Add tab favicons mod
local tab_favicons = require "tab_favicons"

-- Add :view-source command
local view_source = require "view_source"

-----------------------------
-- End user script loading --
-----------------------------

-- Restore last saved session
local w = (not luakit.nounique) and (session and session.restore())
if w then
    for i, uri in ipairs(uris) do
        w:new_tab(uri, { switch = i == 1 })
    end
else
    -- Or open new window
    window.new(uris)
end

-- vim: et:sw=4:ts=8:sts=4:tw=80
