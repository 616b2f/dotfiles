--- Visual selection mode plugin for Luakit.
--
-- Enables vim-like keyboard text navigation, visual selection, and yanking
-- to system clipboards.
--
-- @module visual

local modes = require("modes")
local luakit = luakit

local _M = {}

local init_caret_js = [[
    (function() {
        var sel = window.getSelection();
        if (!sel) return;
        if (sel.rangeCount === 0) {
            function findFirstText(node) {
                if (!node) return null;
                if (node.nodeType === 3 && node.nodeValue.trim().length > 0) return node;
                for (var i = 0; i < node.childNodes.length; i++) {
                    var found = findFirstText(node.childNodes[i]);
                    if (found) return found;
                }
                return null;
            }
            var r = null;
            if (document.caretRangeFromPoint) {
                r = document.caretRangeFromPoint(window.innerWidth / 2, window.innerHeight / 3);
            }
            if (r && r.startContainer && r.startContainer.nodeType === 3) {
                sel.removeAllRanges();
                sel.addRange(r);
            } else {
                var tn = findFirstText(document.body);
                if (tn) {
                    var range = document.createRange();
                    range.setStart(tn, 0);
                    range.collapse(true);
                    sel.removeAllRanges();
                    sel.addRange(range);
                }
            }
        }
    })()
]]

local function sel_mod(w, action, direction, granularity)
    local js = string.format([[
        (function() {
            var sel = window.getSelection();
            if (!sel) return;
            if (sel.rangeCount === 0) {
                function findFirstText(node) {
                    if (!node) return null;
                    if (node.nodeType === 3 && node.nodeValue.trim().length > 0) return node;
                    for (var i = 0; i < node.childNodes.length; i++) {
                        var found = findFirstText(node.childNodes[i]);
                        if (found) return found;
                    }
                    return null;
                }
                var r = null;
                if (document.caretRangeFromPoint) {
                    r = document.caretRangeFromPoint(window.innerWidth / 2, window.innerHeight / 3);
                }
                if (r && r.startContainer && r.startContainer.nodeType === 3) {
                    sel.removeAllRanges();
                    sel.addRange(r);
                } else {
                    var tn = findFirstText(document.body);
                    if (tn) {
                        var range = document.createRange();
                        range.setStart(tn, 0);
                        range.collapse(true);
                        sel.removeAllRanges();
                        sel.addRange(range);
                    }
                }
            }
            try {
                sel.modify(%q, %q, %q);
            } catch(e) {}
        })()
    ]], action, direction, granularity)
    w.view:eval_js(js, {
        no_return = true,
        callback = function () end,
    })
end

_M.sel_mod = sel_mod

modes.new_mode("visual", {
    enter = function (w)
        w.view.enable_caret_browsing = true
        w:set_prompt("-- VISUAL --")
        w.view:eval_js(init_caret_js, {
            no_return = true,
            callback = function () end,
        })
    end,
    leave = function (w)
        w.view.enable_caret_browsing = false
    end,
})

modes.add_binds("normal", {
    { "v", "Enter visual mode to move cursor and select text.", function (w) w:set_mode("visual") end },
})

modes.add_binds("visual", {
    { "<Escape>", "Exit visual mode.", function (w)
        w.view:eval_js("window.getSelection() && window.getSelection().collapseToEnd()", {
            no_return = true,
            callback = function () end,
        })
        w:set_mode()
        w:set_prompt()
    end },

    -- Yank & Exit
    { "y", "Yank selected text and exit.", function (w)
        w.view:eval_js("(window.getSelection() ? window.getSelection().toString() : '')", {
            callback = function (text)
                w:set_mode()
                if text and #text > 0 then
                    luakit.selection.clipboard = text
                    luakit.selection.primary = text
                    w:notify("Yanked: " .. text:sub(1, 50) .. (#text > 50 and "..." or ""))
                else
                    w:set_prompt()
                end
            end
        })
    end },
    { "<Return>", "Yank selected text and exit.", function (w)
        w:hit({}, "y")
    end },

    -- Navigation (Move cursor without selecting)
    { "h", "Move cursor left.",          function (w) sel_mod(w, "move", "backward", "character") end },
    { "l", "Move cursor right.",         function (w) sel_mod(w, "move", "forward",  "character") end },
    { "k", "Move cursor up.",            function (w) sel_mod(w, "move", "backward", "line")      end },
    { "j", "Move cursor down.",          function (w) sel_mod(w, "move", "forward",  "line")      end },
    { "<Left>",  "Move cursor left.",    function (w) sel_mod(w, "move", "backward", "character") end },
    { "<Right>", "Move cursor right.",   function (w) sel_mod(w, "move", "forward",  "character") end },
    { "<Up>",    "Move cursor up.",      function (w) sel_mod(w, "move", "backward", "line")      end },
    { "<Down>",  "Move cursor down.",    function (w) sel_mod(w, "move", "forward",  "line")      end },
    { "w", "Jump word forward.",         function (w) sel_mod(w, "move", "forward",  "word")      end },
    { "b", "Jump word backward.",        function (w) sel_mod(w, "move", "backward", "word")      end },
    { "0", "Jump to start of line.",     function (w) sel_mod(w, "move", "backward", "lineboundary") end },
    { "^", "Jump to start of line.",     function (w) sel_mod(w, "move", "backward", "lineboundary") end },

    -- Selection (Extend highlight)
    { "H", "Select left character.",     function (w) sel_mod(w, "extend", "backward", "character") end },
    { "L", "Select right character.",    function (w) sel_mod(w, "extend", "forward",  "character") end },
    { "K", "Select line up.",            function (w) sel_mod(w, "extend", "backward", "line")      end },
    { "J", "Select line down.",          function (w) sel_mod(w, "extend", "forward",  "line")      end },
    { "<Shift-Left>",  "Select left.",   function (w) sel_mod(w, "extend", "backward", "character") end },
    { "<Shift-Right>", "Select right.",  function (w) sel_mod(w, "extend", "forward",  "character") end },
    { "<Shift-Up>",    "Select line up.",function (w) sel_mod(w, "extend", "backward", "line")      end },
    { "<Shift-Down>",  "Select line dn.",function (w) sel_mod(w, "extend", "forward",  "line")      end },
    { "W", "Select word forward.",       function (w) sel_mod(w, "extend", "forward",  "word")      end },
    { "B", "Select word backward.",      function (w) sel_mod(w, "extend", "backward", "word")      end },
    { "$", "Select to end of line.",     function (w) sel_mod(w, "extend", "forward",  "lineboundary") end },
    { ")", "Select sentence forward.",   function (w) sel_mod(w, "extend", "forward",  "sentence") end },
    { "(", "Select sentence backward.",  function (w) sel_mod(w, "extend", "backward", "sentence") end },
})

package.loaded["visual"] = _M
package.loaded["plugins.visual"] = _M

return _M

-- vim: et:sw=4:ts=8:sts=4:tw=80
