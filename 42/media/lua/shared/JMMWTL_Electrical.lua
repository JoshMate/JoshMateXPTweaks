-- Electrical XP for adding a light bulb to a light that has none. Removing a bulb awards nothing.

local installed = false

local function install()
    if installed or not ISLightActions then return end
    installed = true

    local original = ISLightActions.completeAddLightBulb
    ISLightActions.completeAddLightBulb = function(self, ...)
        local wasEmpty = not self.lightswitch:hasLightBulb()
        local result = original(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        if isClient() or not wasEmpty or not self.lightswitch:hasLightBulb() then return result end

        local vars = SandboxVars.JMMWTL
        if vars and vars.ElectricalBulbXP > 0 then
            addXp(self.character, Perks.Electricity, vars.ElectricalBulbXP)
        end
        return result
    end
end

Events.OnInitGlobalModData.Add(install)
