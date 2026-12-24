-- Pictures and settings. Everything lives in <koreader>/glance/.
local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")
local lfs = require("libs/libkoreader-lfs")

local dir = DataStorage:getDataDir() .. "/glance"
lfs.mkdir(dir)

local Store = { current = dir .. "/current.jpg" }
local settings = LuaSettings:open(DataStorage:getSettingsDir() .. "/glance.lua")
local defaults = { clock = false, fill = false, pic_h = false, clock_h = false, keep = false }

function Store.get(key)
    local value = settings:readSetting(key)
    if value == nil then return defaults[key] end
    return value
end

function Store.set(key, value)
    if defaults[key] == nil then return false end
    settings:saveSetting(key, value)
    settings:flush()
    return true
end

local function read(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local data = f:read("*a")
    f:close()
    return data
end

local function write(path, data)
    local f = io.open(path .. ".tmp", "wb")
    if not f then return false end
    local ok = f:write(data)
    ok = f:close() and ok
    if ok and os.rename(path .. ".tmp", path) then return true end
    os.remove(path .. ".tmp")
    return false
end

function Store.saved()
    return settings:readSetting("saved") or {}
end

local function savedPath(id) return dir .. "/saved_" .. id .. ".jpg" end

-- Only ids from our own list are turned into file names.
local function find(id)
    for index, item in ipairs(Store.saved()) do
        if item.id == id then return index end
    end
end

function Store.image(id)
    if id == "current" then return read(Store.current) end
    return find(id) and read(savedPath(id))
end

function Store.setCurrent(data)
    return write(Store.current, data)
end

function Store.save(name)
    local data = read(Store.current)
    if not data then return false end
    local list = Store.saved()
    local counter = (settings:readSetting("counter") or 0) + 1
    local id = tostring(counter)
    if not write(savedPath(id), data) then return false end
    table.insert(list, { id = id, name = name })
    settings:saveSetting("saved", list)
    settings:saveSetting("counter", counter)
    settings:flush()
    return true
end

function Store.show(id)
    local data = find(id) and read(savedPath(id))
    return data and Store.setCurrent(data) or false
end

function Store.delete(id)
    local index = find(id)
    if not index then return false end
    local list = Store.saved()
    table.remove(list, index)
    os.remove(savedPath(id))
    settings:saveSetting("saved", list)
    settings:flush()
    return true
end

return Store
