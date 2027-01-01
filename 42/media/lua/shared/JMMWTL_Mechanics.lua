-- Mechanics XP for inflating tires that were below their max pressure.
-- The game lets full tires be overinflated by a further 5 PSI; that does not count.

local PSI_TOLERANCE = 0.005 -- the game rounds pressure to 2 decimals when checking for a full tire

local installed = false

local function install()
    if installed or not ISInflateTire then return end
    installed = true

    -- Queued actions are created before earlier ones finish, so read the pressure again on start.
    local originalStart = ISInflateTire.start
    ISInflateTire.start = function(self, ...)
        self.jmmwtlStartPsi = self.part:getContainerContentAmount()
        return originalStart(self, ...)
    end

    local originalComplete = ISInflateTire.complete
    ISInflateTire.complete = function(self, ...)
        local completed = originalComplete(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        -- The tire can also burst while inflating, which leaves no tire on the vehicle.
        if isClient() or not completed or not self.part:getInventoryItem() then return completed end

        -- A dedicated server never runs start(), but creates the action when it begins.
        local startPsi = self.jmmwtlStartPsi or self.psiStart
        local wasLow = startPsi < self.part:getContainerCapacity() - PSI_TOLERANCE
        local vars = SandboxVars.JMMWTL
        if wasLow and vars and vars.MechanicsInflateXP > 0 then
            addXp(self.character, Perks.Mechanics, vars.MechanicsInflateXP)
        end
        return completed
    end
end

Events.OnInitGlobalModData.Add(install)
