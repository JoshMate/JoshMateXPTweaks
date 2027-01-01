-- Awards XP with authority (dedicated server, host, or single player).
if isClient() then return end

-- Only living, active zombies count. Skips dead zombies, zombies playing dead until they get up,
-- and corpses being dragged (the game turns those into zombie objects while they are held).
local function isLivingZombie(zombie)
    return not zombie:isDead() and not zombie:isFakeDead() and not zombie:isReanimatedForGrappleOnly()
end

local function zombieNearby(player, range)
    if range <= 0 then return false end
    local zombies = player:getCell():getZombieList()
    local x, y, z = player:getX(), player:getY(), math.floor(player:getZ())
    for i = 0, zombies:size() - 1 do
        local zombie = zombies:get(i)
        if isLivingZombie(zombie) and math.floor(zombie:getZ()) == z then
            local dx, dy = zombie:getX() - x, zombie:getY() - y
            if dx * dx + dy * dy <= range * range then return true end
        end
    end
    return false
end

local function boosted(player, v, amount, multiplier)
    if zombieNearby(player, v.GlobalZombieRange) then return amount * multiplier end
    return amount
end

local function award(player, perk, amount)
    if amount > 0 then addXp(player, perk, amount) end
end

local handlers = {
    -- Covers both running and sprinting.
    Run = function(p, v)
        local amount = boosted(p, v, v.SprintRunXP, v.SprintZombieMult)
        award(p, Perks.Sprinting, amount)
        if v.SprintGiveFitness then award(p, Perks.Fitness, amount) end
    end,
    Nimble = function(p, v)
        award(p, Perks.Nimble, boosted(p, v, v.NimbleXP, v.NimbleZombieMult))
    end,
    Window = function(p, v)
        award(p, Perks.Fitness, boosted(p, v, v.FitnessWindowXP, v.FitnessWindowZombieMult))
    end,
    TallFence = function(p, v)
        award(p, Perks.Strength, boosted(p, v, v.StrengthWallXP, v.StrengthZombieMult))
    end,
    ShortFence = function(p, v)
        award(p, Perks.Fitness, boosted(p, v, v.FitnessFenceXP, v.FitnessZombieMult))
    end,
    Drag = function(p, v)
        award(p, Perks.Strength, boosted(p, v, v.StrengthDragXP, v.StrengthDragZombieMult))
    end,
}

local function onClientCommand(module, command, player, args)
    if module ~= "JMXP" or not player or player:isDead() then return end
    local handler = handlers[command]
    if handler and SandboxVars.JMXP then handler(player, SandboxVars.JMXP) end
end

Events.OnClientCommand.Add(onClientCommand)
