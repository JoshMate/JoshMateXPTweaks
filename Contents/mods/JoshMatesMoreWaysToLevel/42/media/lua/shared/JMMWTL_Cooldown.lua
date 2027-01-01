-- Awards XP with an optional cooldown, for rewards that could otherwise be farmed by repeating the same action.
-- Times are kept in the world save rather than on the player, as multiplayer clients can overwrite player data.

JMMWTL = JMMWTL or {}

local SAVE_KEY = "JMMWTL_Cooldowns"

local function getLastAwards(player)
    local allPlayers = ModData.getOrCreate(SAVE_KEY)
    -- Usernames are only unique in multiplayer.
    local playerKey = isServer() and player:getUsername() or ("player" .. player:getPlayerNum())
    allPlayers[playerKey] = allPlayers[playerKey] or {}
    return allPlayers[playerKey]
end

--- Awards XP unless the player is still on cooldown for this reward. Must not be called on a multiplayer client.
-- @param player the player to award
-- @param perk the skill to award
-- @param amount the XP to award, 0 awards nothing and does not start the cooldown
-- @param cooldownSetting name of the sandbox setting holding the cooldown in in-game hours, or nil for no cooldown.
--        Rewards using the same setting share one cooldown.
function JMMWTL.award(player, perk, amount, cooldownSetting)
    if amount <= 0 then return end

    local cooldown = cooldownSetting and SandboxVars.JMMWTL[cooldownSetting] or 0
    if cooldown > 0 then
        local lastAwards = getLastAwards(player)
        local now = getGameTime():getWorldAgeHours()
        local last = lastAwards[cooldownSetting]
        if last and now - last < cooldown then return end
        lastAwards[cooldownSetting] = now
    end

    addXp(player, perk, amount)
end
