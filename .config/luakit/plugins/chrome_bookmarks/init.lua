--- Chrome / Chromium bookmark export plugin for Luakit.
--
-- Automatically syncs / exports Luakit's SQLite bookmarks into the
-- Chromium/Chrome 'Bookmarks' JSON format at ~/.local/share/luakit/Bookmarks.
--
-- @module chrome_bookmarks

local bookmarks = require("bookmarks")
local luakit = luakit
local msg = msg

local _M = {}

local function escape_json(s)
    if not s then return "" end
    return s:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t")
end

-- Convert unix epoch to Chrome's timestamp (microseconds since Jan 1, 1601)
local function chrome_time(t)
    t = t or os.time()
    return string.format("%.0f", (t + 11644473600) * 1000000)
end

--- Export current Luakit bookmarks to Chromium/Chrome format.
function _M.export()
    local ok, err = pcall(function ()
        if not bookmarks.db then bookmarks.init() end
        if not bookmarks.db then return end
        local rows = bookmarks.db:exec("SELECT * FROM bookmarks ORDER BY id ASC")
        if not rows then return end

        local folders = {}
        local root_items = {}
        local next_id = 100

        for _, b in ipairs(rows) do
            next_id = next_id + 1
            local item_json = string.format([[
            {
               "date_added": %q,
               "date_last_used": "0",
               "id": %q,
               "name": %q,
               "type": "url",
               "url": %q
            }]],
                chrome_time(b.created),
                tostring(next_id),
                escape_json(#b.title > 0 and b.title or b.uri),
                escape_json(b.uri)
            )

            local tags = {}
            if b.tags and #b.tags > 0 then
                for tag in b.tags:gmatch("%S+") do table.insert(tags, tag) end
            end

            if #tags == 0 then
                table.insert(root_items, item_json)
            else
                for _, tag in ipairs(tags) do
                    folders[tag] = folders[tag] or {}
                    table.insert(folders[tag], item_json)
                end
            end
        end

        local children = {}
        for _, item in ipairs(root_items) do table.insert(children, item) end

        for folder_name, items in pairs(folders) do
            next_id = next_id + 1
            table.insert(children, string.format([[
            {
               "children": [%s
               ],
               "date_added": %q,
               "date_modified": %q,
               "id": %q,
               "name": %q,
               "type": "folder"
            }]],
                table.concat(items, ","),
                chrome_time(),
                chrome_time(),
                tostring(next_id),
                escape_json(folder_name)
            ))
        end

        local full_json = string.format([[
{
   "checksum": "",
   "roots": {
      "bookmark_bar": {
         "children": [%s
         ],
         "date_added": "13324567890000000",
         "date_modified": %q,
         "id": "1",
         "name": "Bookmarks bar",
         "type": "folder"
      },
      "other": {
         "children": [],
         "date_added": "13324567890000000",
         "date_modified": "0",
         "id": "2",
         "name": "Other bookmarks",
         "type": "folder"
      },
      "synced": {
         "children": [],
         "date_added": "13324567890000000",
         "date_modified": "0",
         "id": "3",
         "name": "Mobile bookmarks",
         "type": "folder"
      }
   },
   "version": 1
}
]], table.concat(children, ","), chrome_time())

        -- Primary target: ~/.local/share/luakit/Bookmarks
        local targets = { luakit.data_dir .. "/Bookmarks" }

        for _, path in ipairs(targets) do
            local f = io.open(path, "w")
            if f then
                f:write(full_json)
                f:close()
            end
        end
    end)
    if not ok and msg and msg.warn then
        msg.warn("export_to_chrome error: %s", err)
    end
end

bookmarks.add_signal("add",    function () _M.export() end)
bookmarks.add_signal("remove", function () _M.export() end)
bookmarks.add_signal("update", function () _M.export() end)

_M.export()
luakit.idle_add(_M.export)

package.loaded["chrome_bookmarks"] = _M
package.loaded["plugins.chrome_bookmarks"] = _M

return _M

-- vim: et:sw=4:ts=8:sts=4:tw=80
