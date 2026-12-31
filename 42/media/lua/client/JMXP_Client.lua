-- Detects movement and climbing for local players, then asks the server to award XP.
-- In single player the "server" is the same game, so one code path covers both.

local MODULE = "JMXP"
local MAX_STEP = 1.5 -- bigger jumps in one update are teleports, not movement
local tracked = {}

local function getState(player)
    local index = player:getPlayerNum()
    local state = tracked[index]
    if not state or state.player ~= player then
        state = { player = player, run = 0, sprint = 0, nimble = 0, drag = 0 }
        tracked[index] = state
    end
    return state
end

local function addDistance(player, state, key, distance, needed, command)
    state[key] = state[key] + distance
    while state[key] >= needed do
        state[key] = state[key] - needed
        sendClientCommand(player, MODULE, command, {})
    end
end

local function climbKind(player)
    if player:isCurrentState(ClimbOverWallState.instance()) then return "TallFence" end
    if player:isCurrentState(ClimbOverFenceState.instance()) then return "ShortFence" end
    return nil
end

-- Award only when the climb ends with a "success" outcome and the player actually moved across.
local function updateClimb(player, state, x, y)
    local kind = climbKind(player)
    local climb = state.climb

    if climb and climb.kind ~= kind then
        local dx, dy = x - climb.x, y - climb.y
        if climb.outcome == "success" and (dx * dx + dy * dy) >= 0.25 then
            sendClientCommand(player, MODULE, climb.kind, {})
        end
        state.climb = nil
    end

    if kind then
        if not state.climb then
            state.climb = { kind = kind, x = x, y = y }
        end
        state.climb.outcome = player:getVariableString("ClimbFenceOutcome")
    end

    return kind ~= nil
end

-- player:isDraggingCorpse() also needs a flag set by the walk animation, which mods that replace
-- the drag animations (e.g. Drag Bodies Faster) can leave out. Check the grabbed body instead.
local function isDraggingBody(player)
    if not player:isGrappling() then return false end
    local target = player:getGrapplingTarget()
    return target ~= nil and instanceof(target, "IsoZombie") and target:isReanimatedForGrappleOnly()
end

local function onPlayerUpdate(player)
    if not player or not player:isLocalPlayer() or player:isDead() then return end

    local vars = SandboxVars.JMXP
    if not vars then return end

    local state = getState(player)
    local x, y = player:getX(), player:getY()
    local lastX, lastY = state.x, state.y
    state.x, state.y = x, y

    if player:getVehicle() then
        state.climb = nil
        return
    end

    if updateClimb(player, state, x, y) or not lastX then return end

    local dx, dy = x - lastX, y - lastY
    local distance = math.sqrt(dx * dx + dy * dy)
    if distance <= 0 or distance > MAX_STEP then return end

    if isDraggingBody(player) then
        addDistance(player, state, "drag", distance, 1, "Drag")
    elseif player:isSprinting() then
        addDistance(player, state, "sprint", distance, vars.SprintTiles, "Sprint")
    elseif player:isRunning() then
        addDistance(player, state, "run", distance, vars.SprintTiles, "Run")
    elseif player:isAiming() then
        addDistance(player, state, "nimble", distance, vars.NimbleTiles, "Nimble")
    end
end

Events.OnPlayerUpdate.Add(onPlayerUpdate)
