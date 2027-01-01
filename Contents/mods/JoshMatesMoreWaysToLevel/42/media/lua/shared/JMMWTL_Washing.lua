-- First Aid XP for washing yourself, your gear or your items at a water source.
-- Only counts when there was blood or dirt to remove, so washing something clean awards nothing.
-- Washing with soap (FirstAidWashXP) and without soap (FirstAidWashNoSoapXP) award separate amounts.
-- Cleaning bandages by crafting is a recipe instead, see JMMWTL_Crafting.lua.

local function hasDirtyPart(item)
    local parts = BloodClothingType.getCoveredParts(item:getBloodClothingType())
    if not parts then return false end
    for i = 0, parts:size() - 1 do
        local part = parts:get(i)
        if item:getBlood(part) > 0 or item:getDirt(part) > 0 then return true end
    end
    return false
end

local function needsWashing(item)
    if item:getBloodLevel() > 0 then return true end
    local isClothing = instanceof(item, "Clothing")
    if isClothing or instanceof(item, "InventoryContainer") then
        -- Washing a bag does not reset its overall dirtiness, so only clothing can be judged by it.
        return hasDirtyPart(item) or (isClothing and item:getDirtiness() > 0)
    end
    -- Dirty bandages and rags turn into a clean item when washed.
    return item:getItemAfterCleaning() ~= nil
end

local function awardWash(player, hadSoap)
    local vars = SandboxVars.JMMWTL
    if not vars then return end
    local amount = hadSoap and vars.FirstAidWashXP or vars.FirstAidWashNoSoapXP
    if amount > 0 then addXp(player, Perks.Doctor, amount) end
end

local installed = false

local function install()
    if installed or not ISWashClothing or not ISWashYourself then return end
    installed = true

    local originalWashItem = ISWashClothing.complete
    ISWashClothing.complete = function(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        if isClient() then return originalWashItem(self, ...) end

        local wasDirty = needsWashing(self.item)
        local completed = originalWashItem(self, ...)
        -- The game sets noSoap to false when there was soap left for this item.
        if completed and wasDirty then awardWash(self.character, self.noSoap == false) end
        return completed
    end

    local originalWashSelf = ISWashYourself.complete
    ISWashYourself.complete = function(self, ...)
        if isClient() then return originalWashSelf(self, ...) end

        -- The water required is the number of body parts with blood or dirt on them.
        local dirtyBefore = ISWashYourself.GetRequiredWater(self.character)
        -- Checked before washing, as the wash can use up the last of the soap.
        local hadSoap = ISWashYourself.GetSoapRemaining(self.soaps) > 0
        local completed = originalWashSelf(self, ...)
        if completed and ISWashYourself.GetRequiredWater(self.character) < dirtyBefore then
            awardWash(self.character, hadSoap)
        end
        return completed
    end
end

Events.OnInitGlobalModData.Add(install)
