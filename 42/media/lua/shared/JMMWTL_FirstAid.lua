-- First Aid XP for sterilising bandages (both the alcohol and the hot water recipes).
-- Compares bandage counts before and after a craft, so it does not depend on recipe names.

local function scan(container, seen, counts)
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        local id = item:getID()
        if not seen[id] then
            seen[id] = true
            -- Anything usable as a bandage counts, including rags and modded strips.
            if item:isCanBandage() then
                if item:isAlcoholic() then
                    counts.sterile = counts.sterile + 1
                else
                    counts.plain = counts.plain + 1
                end
            end
            if instanceof(item, "InventoryContainer") then
                scan(item:getInventory(), seen, counts)
            end
        end
    end
end

local function countBandages(action)
    local seen, counts = {}, { sterile = 0, plain = 0 }
    scan(action.character:getInventory(), seen, counts)
    if action.containers then
        for i = 0, action.containers:size() - 1 do
            scan(action.containers:get(i), seen, counts)
        end
    end
    return counts
end

local installed = false

local function install()
    if installed or not ISHandcraftAction then return end
    installed = true

    local original = ISHandcraftAction.performRecipe
    ISHandcraftAction.performRecipe = function(self, ...)
        -- Multiplayer clients never award XP; the server runs this itself.
        if isClient() then return original(self, ...) end

        local before = countBandages(self)
        local result = original(self, ...)
        local after = countBandages(self)

        -- A sterile dressing appeared AND a non-sterile one was used up (so unpacking a box does not count).
        local made = math.min(after.sterile - before.sterile, before.plain - after.plain)
        local vars = SandboxVars.JMMWTL
        if made > 0 and vars and vars.FirstAidSterilizeXP > 0 then
            addXp(self.character, Perks.Doctor, made * vars.FirstAidSterilizeXP)
        end
        return result
    end
end

Events.OnInitGlobalModData.Add(install)
