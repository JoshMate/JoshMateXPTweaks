-- Strength XP for forcing a locked door, garage door or gate open with a crowbar.
-- The game already checks for a working crowbar before it reports a success.

local installed = false

local function install()
    if installed or not ISForceOpen then return end
    installed = true

    local original = ISForceOpen.attempt
    ISForceOpen.attempt = function(self, ...)
        local outcome = original(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        if isClient() or outcome ~= "success" then return outcome end

        -- An unlocked door also reports "success", and windows use the same action. Neither counts.
        -- The door is only unlocked after this function returns, so a forced one is still locked here.
        if instanceof(self.object, "IsoWindow") or not self.object:isLocked() then return outcome end

        local vars = SandboxVars.JMMWTL
        if vars and vars.StrengthForceDoorXP > 0 then
            addXp(self.character, Perks.Strength, vars.StrengthForceDoorXP)
        end
        return outcome
    end
end

Events.OnInitGlobalModData.Add(install)
