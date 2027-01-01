-- XP for specific craft recipes: picking thread, ripping clothing and cutting up leather (Tailoring),
-- refilling blow torches (Welding) and cleaning dirty bandages (First Aid).
-- Checks what the craft actually created or used up, so a failed craft awards nothing.

-- Recipes that break one item down into materials award once per craft, however many materials they give.
local RIP_REWARD = { perk = "Tailoring", setting = "TailoringRipXP", perCraft = true }

-- Recipe name -> skill to award and the sandbox setting holding the XP (per item created unless perCraft is set).
local RECIPE_XP = {
    RipClothing = RIP_REWARD,
    RipDenimClothing = RIP_REWARD, -- also covers leather clothing
    RipSheets = RIP_REWARD,
    CutUpBelt = RIP_REWARD,
    CutUpLeather_Large = RIP_REWARD,
    CutUpLeather_Medium = RIP_REWARD,
    CutUpLeather_Small = RIP_REWARD,
    PickThread = { perk = "Tailoring", setting = "TailoringThreadXP" },
    PickAramidThread = { perk = "Tailoring", setting = "TailoringThreadXP" },
    RefillBlowTorch = { perk = "MetalWelding", setting = "WeldingRefillXP" },
    CleanBandage = { perk = "Doctor", setting = "FirstAidWashNoSoapXP" }, -- the recipe only uses water
}

local function countCreated(action)
    if not action.logic then return 0 end
    local items = ArrayList.new()
    action.logic:getCreatedOutputItems(items)
    return items:size()
end

-- Ripped clothing gets its materials from a separate game callback, so check what was used up instead.
local function usedUpItem(action)
    local recipeData = action.logic and action.logic:getRecipeData()
    return recipeData ~= nil and recipeData:getAllConsumedItems():size() > 0
end

local function countRewards(action, reward)
    if reward.perCraft then return usedUpItem(action) and 1 or 0 end
    return countCreated(action)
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
        local vars = SandboxVars.JMMWTL
        if not reward or not vars then return result end

        local amount = countRewards(self, reward) * vars[reward.setting]
        if amount > 0 then addXp(self.character, Perks[reward.perk], amount) end
        return result
    end
end

Events.OnInitGlobalModData.Add(install)
