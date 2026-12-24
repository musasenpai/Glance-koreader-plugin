-- One running session: web server, screen, clock and sleep prevention.
local Device = require("device")
local InfoMessage = require("ui/widget/infomessage")
local PluginShare = require("pluginshare")
local UIManager = require("ui/uimanager")
local json = require("json")
local logger = require("logger")
local socket = require("socket")
local Store = require("glance_store")
local Server = require("glance_server")
local View = require("glance_view")

local PORT = 8089
local CLOSE_DELAY = 8      -- seconds after the tab closes (a refresh cancels it)
local SILENCE_LIMIT = 180  -- seconds without any request from the browser
local MAX_UPLOAD = 15 * 1024 * 1024

local Session = {}
local server, view, previous_pause, previous_keepalive
local last_seen, bye_at, connected, end_requested, last_minute, minutes, version = nil, nil, false, false, nil, 0, os.time()

function Session.address()
    local udp = socket.udp()
    udp:setpeername("10.255.255.254", 1)
    local ip = udp:getsockname()
    udp:close()
    if not ip or ip == "0.0.0.0" then return nil end
    return ip .. ":" .. PORT
end

local function kindle(enable)
    if not Device:isKindle() then return end
    local action = enable and "A" or "D"
    os.execute(string.format("iptables -%s INPUT -p tcp --dport %d -j ACCEPT", action, PORT))
    os.execute(string.format("iptables -%s OUTPUT -p tcp --sport %d -j ACCEPT", action, PORT))
    -- Leave the screensaver off if KeepAlive had already disabled it.
    if enable or not previous_keepalive then
        os.execute("lipc-set-prop com.lab126.powerd preventScreenSaver " .. (enable and 1 or 0))
    end
end

local function redraw(reload, mode)
    version = version + 1
    if reload then view:load() end
    view:refresh(mode)
end

local function state()
    local saved = {}
    for _, item in ipairs(Store.saved()) do table.insert(saved, item) end
    return json.encode{
        clock = Store.get("clock"), fill = Store.get("fill"), pic_h = Store.get("pic_h"),
        clock_h = Store.get("clock_h"), keep = Store.get("keep"),
        saved = saved, version = version, picture = view.picture ~= nil,
        screen = math.max(Device.screen:getWidth(), Device.screen:getHeight()),
    }
end

local function asset(name, ctype)
    local f = io.open(Session.path .. "/web/" .. name, "rb")
    if not f then return "404 Not Found", "text/plain", "Missing file" end
    local data = f:read("*a")
    f:close()
    return "200 OK", ctype, data
end

local function ok(done, message)
    if done then return "200 OK", "text/plain", "OK" end
    return "400 Bad Request", "text/plain", message or "That did not work"
end

local function route(req)
    local path, query = req.path, req.query
    if req.method == "GET" then
        if path == "/" then return asset("index.html", "text/html; charset=utf-8") end
        if path == "/logo.png" or path == "/icon.png" then return asset(path:sub(2), "image/png") end
        if path == "/state" then return "200 OK", "application/json", state() end
        if path == "/img" then
            local data = Store.image(query.id)
            if data then return "200 OK", "image/jpeg", data end
        end
        return "404 Not Found", "text/plain", "Not found"
    end
    -- Other websites cannot add this header, so they cannot control the Kindle.
    if req.headers["x-glance"] ~= "1" then return "403 Forbidden", "text/plain", "Forbidden" end
    if path == "/bye" then
        bye_at = os.time()
        return ok(true)
    end
    last_seen, bye_at = os.time(), nil
    if not connected then
        connected = true
        view.address = nil
        view:refresh()
    end
    if path == "/ping" then return ok(true) end
    if path == "/upload" then
        if req.body:sub(1, 2) ~= "\255\216" then return ok(false, "Not a usable picture") end
        local old = Store.image("current")
        if not Store.setCurrent(req.body) then return ok(false, "Could not store the picture") end
        redraw(true)
        if not view.picture then
            -- It did not decode, so bring the previous picture back.
            if old then Store.setCurrent(old) else os.remove(Store.current) end
            redraw(true)
            return ok(false, "That picture is damaged or too large")
        end
    elseif path == "/set" then
        if not Store.set(query.key, query.value == "1") then return ok(false) end
        if query.key == "fill" or query.key == "pic_h" then
            redraw(true)
        elseif query.key ~= "keep" then
            redraw(false, "ui")
        end
    elseif path == "/save" then
        local name = (query.name or ""):sub(1, 160)
        return ok(Store.save(name ~= "" and name or "Picture"), "Could not save the picture")
    elseif path == "/show" then
        if not Store.show(query.id) then return ok(false) end
        redraw(true)
    elseif path == "/delete" then
        return ok(Store.delete(query.id))
    elseif path == "/end" then
        end_requested = true
    else
        return "404 Not Found", "text/plain", "Not found"
    end
    return ok(true)
end

local function poll()
    if not server then return end
    local good, err = pcall(server.poll, server, route)
    if not good then logger.warn("Glance server:", err) end
    local now = os.time()
    local silent = now - last_seen > SILENCE_LIMIT
    local closed = bye_at and now - bye_at >= CLOSE_DELAY
    if end_requested or (not Store.get("keep") and (silent or closed)) then
        return Session.stop()
    end
    local minute = os.date("%H:%M")
    if minute ~= last_minute then
        last_minute = minute
        minutes = minutes + 1
        -- A full flash every 30 minutes clears e-ink ghosting.
        if Store.get("clock") then view:refresh(minutes % 30 == 0 and "full" or "ui") end
    end
    UIManager:scheduleIn(0.2, poll)
end

function Session.stop()
    if not server then return end
    UIManager:unschedule(poll)
    server:close()
    server = nil
    kindle(false)
    PluginShare.pause_auto_suspend = previous_pause
    PluginShare.keepalive = previous_keepalive
    UIManager:allowStandby()
    UIManager:close(view)
    view = nil
end

function Session.start()
    if server then return end
    local address = Session.address()
    if not address then
        UIManager:show(InfoMessage:new{ text = "Turn on Wi-Fi first." })
        return
    end
    local err
    server, err = Server.new(PORT, MAX_UPLOAD)
    if not server then
        UIManager:show(InfoMessage:new{ text = "Glance could not start: " .. tostring(err) })
        return
    end
    connected, end_requested, bye_at, last_seen = false, false, nil, os.time()
    last_minute, minutes = os.date("%H:%M"), 0
    view = View:new{ address = address, on_tap = Session.stop }
    -- Pressing the power button ends the session.
    view.onSuspend = function() Session.stop() end
    -- Also clean up when KOReader itself is closing.
    view.onClose = view.onSuspend
    UIManager:show(view)
    previous_pause = PluginShare.pause_auto_suspend
    PluginShare.pause_auto_suspend = true
    UIManager:preventStandby()
    -- Stops KOReader resetting the Kindle sleep timer while the screensaver is off.
    previous_keepalive = PluginShare.keepalive
    PluginShare.keepalive = true
    kindle(true)
    poll()
end

return Session
