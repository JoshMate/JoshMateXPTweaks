-- Electrical XP for adding a light bulb or a battery to something that has none. Removing them awards nothing.
-- Batteries cover radios and other devices, battery powered lamps and lamps on pillars.
-- Flashlights and similar items use a recipe instead, see JMMWTL_Crafting.lua.

local BATTERY_TYPE = "Base.Battery"

local BULB_REWARD = { setting = "ElectricalBulbXP", cooldown = "ElectricalBulbCooldown" }
local BATTERY_REWARD = { setting = "ElectricalBatteryXP", cooldown = "ElectricalBatteryCooldown" }

-- Wraps an action's function and awards XP when it changes isFilled(action) from false to true.
local function awardWhenFilled(actionClass, functionName, reward, isFilled)
    local original = actionClass[functionName]
    actionClass[functionName] = function(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        if isClient() then return original(self, ...) end

        local wasFilled = isFilled(self)
        local result = original(self, ...)
        local vars = SandboxVars.JMMWTL
        if not wasFilled and isFilled(self) and vars then
            JMMWTL.award(self.character, Perks.Electricity, vars[reward.setting], reward.cooldown)
        end
        return result
    end
end

local function lightHasBulb(action)
    return action.lightswitch:hasLightBulb()
end

local function lightHasBattery(action)
    return action.lightswitch:getHasBattery()
end

local function deviceHasBattery(action)
    return action.deviceData ~= nil and action.deviceData:getHasBattery()
end

-- Light sources can also run on other fuels, so anything that does not use a battery counts as already filled.
local function lightSourceHasBattery(action)
    local lightSource = action.lightSource
    if not lightSource or lightSource:getLightSourceFuel() ~= BATTERY_TYPE then return true end
    return lightSource:haveFuel()
end

local installed = false

local function install()
    if installed or not ISLightActions or not ISDeviceBatteryAction or not ISInsertLightSourceFuelAction then return end
    installed = true

    awardWhenFilled(ISLightActions, "completeAddLightBulb", BULB_REWARD, lightHasBulb)
    awardWhenFilled(ISLightActions, "completeAddBattery", BATTERY_REWARD, lightHasBattery)
    awardWhenFilled(ISDeviceBatteryAction, "complete", BATTERY_REWARD, deviceHasBattery)
    awardWhenFilled(ISInsertLightSourceFuelAction, "complete", BATTERY_REWARD, lightSourceHasBattery)
end

Events.OnInitGlobalModData.Add(install)
