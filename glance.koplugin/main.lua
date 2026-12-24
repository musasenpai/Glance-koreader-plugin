-- Glance: menu entry and gesture action. Built by Michal Krejčí.
local Dispatcher = require("dispatcher")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")
local session = require("glance_session")

local Glance = WidgetContainer:extend{ name = "glance", is_doc_only = false }

function Glance:init()
    Dispatcher:registerAction("glance_start", {
        category = "none", event = "GlanceStart", title = _("Start Glance"), general = true,
    })
    self.ui.menu:registerToMainMenu(self)
end

-- The module keeps the session while KOReader switches screens.
function Glance:session()
    session.path = self.path
    return session
end

function Glance:onGlanceStart()
    -- Let the menu or gesture finish before covering the screen.
    UIManager:nextTick(function() self:session().start() end)
    return true
end

function Glance:addToMainMenu(menu_items)
    menu_items.glance = {
        text = _("Glance"),
        sorting_hint = "more_tools",
        sub_item_table = {
            { text = _("Start"), callback = function() self:onGlanceStart() end },
            {
                text = _("Address"),
                keep_menu_open = true,
                callback = function()
                    local address = self:session().address()
                    UIManager:show(InfoMessage:new{
                        text = address and ("Connect to: " .. address) or _("Turn on Wi-Fi first."),
                    })
                end,
            },
        },
    }
end

return Glance
