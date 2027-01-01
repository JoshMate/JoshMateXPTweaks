-- First Aid XP for taking medication.
-- Pills use the take pill action, but antibiotics are a food item in vanilla so they use the eat action.

local MEDICATION = {
    ["Base.Antibiotics"] = true,
    ["Base.Pills"] = true, -- Painkillers
    ["Base.PillsAntiDep"] = true, -- Antidepressants
    ["Base.PillsBeta"] = true, -- Beta Blockers
    ["Base.PillsSleepingTablets"] = true, -- Sleeping Pills
    ["Base.PillsVitamins"] = true, -- Caffeine Pills
}

-- Wraps an action's complete function, which only runs when the action was not cancelled.
local function awardOnComplete(actionClass)
    local original = actionClass.complete
    actionClass.complete = function(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        if isClient() then return original(self, ...) end

        -- Checked before taking it, as the last dose removes the item.
        local isMedication = self.item and MEDICATION[self.item:getFullType()]
        local completed = original(self, ...)
        local vars = SandboxVars.JMMWTL
        if completed and isMedication and vars and vars.FirstAidMedicationXP > 0 then
            addXp(self.character, Perks.Doctor, vars.FirstAidMedicationXP)
        end
        return completed
    end
end

local installed = false

local function install()
    if installed or not ISTakePillAction or not ISEatFoodAction then return end
    installed = true

    awardOnComplete(ISTakePillAction)
    awardOnComplete(ISEatFoodAction)
end

Events.OnInitGlobalModData.Add(install)
