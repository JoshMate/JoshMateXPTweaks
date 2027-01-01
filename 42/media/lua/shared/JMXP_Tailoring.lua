-- Tailoring XP for picking thread out of fabric.
-- Counts the items the craft actually created, so a failed craft awards nothing.

local THREAD_RECIPES = { PickThread = true, PickAramidThread = true }

local function countCreated(action)
    if not action.logic then return 0 end
    local items = ArrayList.new()
    action.logic:getCreatedOutputItems(items)
    return items:size()
end

local installed = false

local function install()
    if installed or not ISHandcraftAction then return end
    installed = true

    local original = ISHandcraftAction.performRecipe
    ISHandcraftAction.performRecipe = function(self, ...)
        local result = original(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        if isClient() or not self.craftRecipe or not THREAD_RECIPES[self.craftRecipe:getName()] then
            return result
        end

        local picked = countCreated(self)
        local vars = SandboxVars.JMXP
        if picked > 0 and vars and vars.TailoringThreadXP > 0 then
            addXp(self.character, Perks.Tailoring, picked * vars.TailoringThreadXP)
        end
        return result
    end
end

Events.OnInitGlobalModData.Add(install)
