-- SlowedDownInviteTool - Alert Queue
-- Notices for the player, kept per character until confirmed. Every module can raise one with
-- addon.Alerts:Push; the alerting module shows them (src/modules/alerts). They also wait here
-- while that module is switched off.

local addonName, addon = ...

local Alerts = {
    -- The symbols, in the order in which they are offered
    ICONS = { "warning", "stop", "question", "info" },
    TEXTURES = {
        warning = addon.ASSET_PATH .. "alert_warning.tga",
        stop = addon.ASSET_PATH .. "alert_stop.tga",
        question = addon.ASSET_PATH .. "alert_question.tga",
        info = addon.ASSET_PATH .. "alert_info.tga",
    },
}

local function Queue()
    return addon.Storage:AlertStore().queue
end

function Alerts:IsIcon(icon)
    return self.TEXTURES[icon] ~= nil
end

-- icon: "warning", "stop", "question" or "info".
-- text: a short text, shown as it is (color codes work).
-- key: optional name of the cause; while an alert with this key waits, no second one is added.
-- Returns the id of the waiting alert, or nil for an unknown icon or an empty text.
function Alerts:Push(icon, text, key)
    if not self:IsIcon(icon) or type(text) ~= "string" or not text:match("%S") then
        return nil
    end
    local store = addon.Storage:AlertStore()
    if key ~= nil then
        for _, alert in ipairs(store.queue) do
            if alert.key == key then
                return alert.id
            end
        end
    end
    local id = store.nextId
    store.nextId = id + 1
    store.queue[#store.queue + 1] = { id = id, icon = icon, text = text, key = key }
    addon.events:FireEvent("ALERTS_CHANGED")
    return id
end

function Alerts:Remove(id)
    local queue = Queue()
    for index, alert in ipairs(queue) do
        if alert.id == id then
            table.remove(queue, index)
            addon.events:FireEvent("ALERTS_CHANGED")
            return true
        end
    end
    return false
end

-- The waiting alerts, oldest first, as { id, icon, text, key }
function Alerts:GetAll()
    local list = {}
    for index, alert in ipairs(Queue()) do
        list[index] = alert
    end
    return list
end

-- The oldest waiting alert, or nil
function Alerts:GetCurrent()
    return Queue()[1]
end

function Alerts:GetNewestId()
    local queue = Queue()
    return queue[#queue] and queue[#queue].id or 0
end

function Alerts:Count()
    return #Queue()
end

addon.Alerts = Alerts
addon.core.Alerts = Alerts
