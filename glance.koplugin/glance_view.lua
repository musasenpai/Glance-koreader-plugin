-- The full-screen picture, clock and address line. A single tap closes it.
local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local GestureRange = require("ui/gesturerange")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local RenderImage = require("ui/renderimage")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local CenterContainer = require("ui/widget/container/centercontainer")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")
local Store = require("glance_store")

local Screen = Device.screen

local View = InputContainer:extend{ covers_fullscreen = true, address = nil, on_tap = nil }

function View:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    self.ges_events = { Tap = { GestureRange:new{ ges = "tap", range = self.dimen } } }
    self:load()
end

local function turned(horizontal)
    return horizontal ~= (Screen:getWidth() > Screen:getHeight())
end

-- Decode, rotate, crop (Fill) and scale once, so clock ticks stay cheap.
local function prepare()
    if not lfs.attributes(Store.current, "mode") then return nil end
    local bb = RenderImage:renderImageFile(Store.current, false)
    if not bb then return nil end
    if turned(Store.get("pic_h")) then
        local rotated = bb:rotatedCopy(90)
        bb:free()
        bb = rotated
    end
    local sw, sh = Screen:getWidth(), Screen:getHeight()
    local w, h = bb:getWidth(), bb:getHeight()
    if Store.get("fill") then
        local scale = math.max(sw / w, sh / h)
        local cw = math.min(w, math.floor(sw / scale + 0.5))
        local ch = math.min(h, math.floor(sh / scale + 0.5))
        local crop = Blitbuffer.new(cw, ch, bb:getType())
        crop:blitFrom(bb, 0, 0, math.floor((w - cw) / 2), math.floor((h - ch) / 2), cw, ch)
        bb:free()
        return RenderImage:scaleBlitBuffer(crop, sw, sh, true)
    end
    local scale = math.min(sw / w, sh / h)
    return RenderImage:scaleBlitBuffer(bb, math.max(1, math.floor(w * scale)),
        math.max(1, math.floor(h * scale)), true)
end

function View:free()
    if self.picture then self.picture:free() end
    self.picture = nil
end

function View:load()
    self:free()
    local ok, result = pcall(prepare)
    if ok then self.picture = result else logger.warn("Glance picture:", result) end
end

local function text(value, size)
    return TextWidget:new{ text = value, face = Font:getFace("cfont", size) }
end

-- Draw a boxed widget off screen, rotate if wanted, then copy it onto the screen.
local function stamp(bb, content, horizontal, bottom)
    local box = FrameContainer:new{
        background = Blitbuffer.COLOR_WHITE, bordersize = 0,
        padding = Screen:scaleBySize(10), content,
    }
    local size = box:getSize()
    local off = Blitbuffer.new(size.w, size.h, bb:getType())
    off:fill(Blitbuffer.COLOR_WHITE)
    box:paintTo(off, 0, 0)
    if horizontal ~= nil and turned(horizontal) then
        local rotated = off:rotatedCopy(90)
        off:free()
        off = rotated
    end
    local w, h = off:getWidth(), off:getHeight()
    local x = math.floor((Screen:getWidth() - w) / 2)
    local y = bottom and (Screen:getHeight() - h) or math.floor((Screen:getHeight() - h) / 2)
    bb:blitFrom(off, x, y, 0, 0, w, h)
    off:free()
    box:free()
end

function View:paintTo(bb)
    local sw, sh = Screen:getWidth(), Screen:getHeight()
    bb:paintRect(0, 0, sw, sh, Blitbuffer.COLOR_WHITE)
    if self.picture then
        local w, h = self.picture:getWidth(), self.picture:getHeight()
        bb:blitFrom(self.picture, math.floor((sw - w) / 2), math.floor((sh - h) / 2), 0, 0, w, h)
    else
        local hint = CenterContainer:new{
            dimen = Geom:new{ w = sw, h = math.floor(sh / 3) },
            text("Send a picture from your browser", 20),
        }
        hint:paintTo(bb, 0, 0)
        hint:free()
    end
    if Store.get("clock") then
        local time, date = text(os.date("%H:%M"), 64), text(os.date("%d.%m.%Y"), 20)
        local width = math.max(time:getSize().w, date:getSize().w)
        local function row(widget)
            return CenterContainer:new{ dimen = Geom:new{ w = width, h = widget:getSize().h }, widget }
        end
        stamp(bb, VerticalGroup:new{ row(time), row(date) }, Store.get("clock_h"))
    end
    if self.address then
        stamp(bb, text("Connect to: " .. self.address, 14), nil, true)
    end
    -- Keep photos looking normal when KOReader is in night mode.
    if G_reader_settings:isTrue("night_mode") then bb:invertRect(0, 0, sw, sh) end
end

function View:refresh(mode)
    UIManager:setDirty(self, mode or "full")
end

function View:onShow()
    self:refresh()
    return true
end

function View:onTap()
    if self.on_tap then self.on_tap() end
    return true
end

function View:onCloseWidget()
    self:free()
    UIManager:setDirty(nil, "full")
end

return View
