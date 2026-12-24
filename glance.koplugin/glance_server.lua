-- A very small non-blocking HTTP server built on LuaSocket.
local logger = require("logger")
local socket = require("socket")

local Server = {}
Server.__index = Server

function Server.new(port, max_body)
    local listener, err = socket.bind("*", port)
    if not listener then return nil, err end
    listener:settimeout(0)
    return setmetatable({ listener = listener, pending = {}, max_body = max_body }, Server)
end

local function decode(value)
    return (value:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

local function send(client, data)
    local from = 1
    while from <= #data do
        local sent, err = client:send(data, from)
        if not sent then return nil, err end
        from = sent + 1
    end
    return true
end

local function readBody(client, length, deadline)
    local parts, left = {}, length
    while left > 0 do
        if socket.gettime() > deadline then return nil, "too slow" end
        local data, err, partial = client:receive(math.min(left, 65536))
        local chunk = data or partial
        if not chunk or #chunk == 0 then return nil, err end
        table.insert(parts, chunk)
        left = left - #chunk
    end
    return table.concat(parts)
end

function Server:handle(client, route)
    -- 5 seconds per read or write, about 15 for the whole request.
    client:settimeout(5, "t")
    local deadline = socket.gettime() + 15
    local line = client:receive("*l")
    if not line then return end
    local method, target = line:match("^(%u+) (%S+)")
    if not target then return end
    local headers = {}
    for _ = 1, 100 do
        local header = client:receive("*l")
        if not header or header == "" then break end
        if socket.gettime() > deadline then return end
        local key, value = header:match("^([^:]+):%s*(.*)$")
        if key then headers[key:lower()] = value end
    end
    local path, raw = target:match("^([^?]*)%??(.*)$")
    local query = {}
    for key, value in raw:gmatch("([^&=]+)=([^&]*)") do query[key] = decode(value) end
    local length = tonumber(headers["content-length"]) or 0
    if length > self.max_body then return end
    local body = readBody(client, length, deadline)
    if not body then return end
    local status, ctype, content = route{
        method = method, path = path, query = query, headers = headers, body = body,
    }
    local head = string.format(
        "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n",
        status, ctype, #content)
    if send(client, head) then send(client, content) end
end

-- Browsers open spare connections, so only read the ones that have data.
function Server:poll(route)
    for _ = 1, 8 do
        local client = self.listener:accept()
        if not client then break end
        table.insert(self.pending, { client = client, since = os.time() })
    end
    for index = #self.pending, 1, -1 do
        local item = self.pending[index]
        local ready = socket.select({ item.client }, nil, 0)
        if #ready > 0 then
            table.remove(self.pending, index)
            local good, err = pcall(self.handle, self, item.client, route)
            item.client:close()
            if not good then logger.warn("Glance request:", err) end
        elseif os.time() - item.since > 10 then
            table.remove(self.pending, index)
            item.client:close()
        end
    end
end

function Server:close()
    for _, item in ipairs(self.pending) do item.client:close() end
    self.pending = {}
    self.listener:close()
end

return Server
