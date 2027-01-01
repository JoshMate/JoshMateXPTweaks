-- XP for specific craft recipes: picking thread (Tailoring) and refilling blow torches (Welding).
-- Counts the items the craft actually created, so a failed craft awards nothing.

-- Recipe name -> skill to award and the sandbox setting holding the XP per item created.
local RECIPE_XP = {
    PickThread = { perk = "Tailoring", setting = "TailoringThreadXP" },
    PickAramidThread = { perk = "Tailoring", setting = "TailoringThreadXP" },
    RefillBlowTorch = { perk = "MetalWelding", setting = "WeldingRefillXP" },
}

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
        if isClient() or not self.craftRecipe then return result end

        local reward = RECIPE_XP[self.craftRecipe:getName()]
        local vars = SandboxVars.JMXP
        if not reward or not vars then return result end

        local amount = countCreated(self) * vars[reward.setting]
        if amount > 0 then addXp(self.character, Perks[reward.perk], amount) end
        return result
    end
end

Events.OnInitGlobalModData.Add(install)
