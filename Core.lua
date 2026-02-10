local ADDON_NAME, HBRM = ...

HBRM.frame = CreateFrame("Frame")

local defaults = {
    master = "auto", -- on | off | auto
    rule   = "party", -- party | raid
}

-------------------------------------------------
-- Utilities
-------------------------------------------------

local function IsParty()
    return IsInGroup() and not IsInRaid()
end

local function IsRaid()
    return IsInRaid()
end

-------------------------------------------------
-- Core Logic
-------------------------------------------------
-------------------------------------------------
-- Status / Query
-------------------------------------------------

function HBRM:GetCurrentGroup()
    if IsInRaid() then
        return "raid"
    elseif IsInGroup() then
        return "party"
    else
        return "solo"
    end
end

function HBRM:GetEffectiveState()
    if self:ShouldHide() then
        return "hidden"
    else
        return "shown"
    end
end

function HBRM:GetStatus()
    local db = HideBlizzardRaidManagerDB

    return {
        master = db.master,          -- on | off | auto
        rule   = db.rule,            -- party | raid
        group  = self:GetCurrentGroup(), -- solo | party | raid
        effect = self:GetEffectiveState() -- hidden | shown
    }
end


function HBRM:ShouldHide()
    -- HARD RULE:
    -- Solo mode should NEVER show the manager
    if not IsInGroup() and not IsInRaid() then
        return true
    end

    local db = HideBlizzardRaidManagerDB

    -- Master override
    if db.master == "on" then
        return true
    elseif db.master == "off" then
        return false
    end

    -- Auto mode
    if db.rule == "party" then
        return IsInGroup() and not IsInRaid()
    elseif db.rule == "raid" then
        return IsInRaid()
    end

    return false
end


function HBRM:Apply()
    if not CompactRaidFrameManager then return end

    if self:ShouldHide() then
        CompactRaidFrameManager:Hide()
        CompactRaidFrameManager:UnregisterAllEvents()
    else
        CompactRaidFrameManager:RegisterEvent("DISPLAY_SIZE_CHANGED")
        CompactRaidFrameManager:RegisterEvent("GROUP_ROSTER_UPDATE")
        CompactRaidFrameManager:RegisterEvent("VARIABLES_LOADED")
        CompactRaidFrameManager:RegisterEvent("PLAYER_ENTERING_WORLD")
        CompactRaidFrameManager:Show()
    end
end

-------------------------------------------------
-- Safe Hook
-------------------------------------------------

function HBRM:HookManager()
    if self._hooked then return end
    if not CompactRaidFrameManager then return end

    self._hooked = true

    hooksecurefunc(CompactRaidFrameManager, "Show", function()
        C_Timer.After(0, function()
            HBRM:Apply()
        end)
    end)
end

-------------------------------------------------
-- Events
-------------------------------------------------

HBRM.frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        HideBlizzardRaidManagerDB = HideBlizzardRaidManagerDB or {}

        for k, v in pairs(defaults) do
            if HideBlizzardRaidManagerDB[k] == nil then
                HideBlizzardRaidManagerDB[k] = v
            end
        end
    end

    HBRM:HookManager()
    HBRM:Apply()
end)

HBRM.frame:RegisterEvent("ADDON_LOADED")
HBRM.frame:RegisterEvent("GROUP_ROSTER_UPDATE")
HBRM.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
