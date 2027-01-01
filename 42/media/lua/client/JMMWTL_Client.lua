-- Detects movement and climbing for local players, then asks the server to award XP.
-- In single player the "server" is the same game, so one code path covers both.

local MODULE = "JMMWTL"
local MAX_STEP = 1.5 -- bigger jumps in one update are teleports, not movement
local tracked = {}

local function getState(player)
    local index = player:getPlayerNum()
    local state = tracked[index]
    if not state or state.player ~= player then
        state = { player = player, run = 0, combatStance = 0, drag = 0 }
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

-- Climb kind -> animation variable holding the outcome, and the outcomes that count as a clean climb.
-- "obstacleEnd" is climbing through a window and over furniture on the other side.
local FENCE_OUTCOME = { variable = "ClimbFenceOutcome", success = { success = true } }
local CLIMB_OUTCOMES = {
    TallFence = FENCE_OUTCOME,
    ShortFence = FENCE_OUTCOME,
    Window = { variable = "ClimbWindowOutcome", success = { success = true, obstacleEnd = true } },
}

local function climbKind(player)
    if player:isCurrentState(ClimbOverWallState.instance()) then return "TallFence" end
    if player:isCurrentState(ClimbOverFenceState.instance()) then return "ShortFence" end
    if player:isCurrentState(ClimbThroughWindowState.instance()) then return "Window" end
    return nil
end

-- Award only when the climb ends with a successful outcome and the player actually moved across.
local function updateClimb(player, state, x, y)
    local kind = climbKind(player)
    local climb = state.climb

    if climb and climb.kind ~= kind then
        local dx, dy = x - climb.x, y - climb.y
        local succeeded = climb.outcome and CLIMB_OUTCOMES[climb.kind].success[climb.outcome]
        if succeeded and (dx * dx + dy * dy) >= 0.25 then
            sendClientCommand(player, MODULE, climb.kind, {})
        end
        state.climb = nil
    end

    if kind then
        if not state.climb then
            state.climb = { kind = kind, x = x, y = y }
        end
        state.climb.outcome = player:getVariableString(CLIMB_OUTCOMES[kind].variable)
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

    local vars = SandboxVars.JMMWTL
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
        addDistance(player, state, "drag", distance, vars.StrengthDragTiles, "Drag")
    elseif player:isRunning() or player:isSprinting() then
        addDistance(player, state, "run", distance, vars.SprintingRunTiles, "Run")
    elseif player:isAiming() then
        addDistance(player, state, "combatStance", distance, vars.NimbleCombatStanceTiles, "CombatStance")
    end
end

Events.OnPlayerUpdate.Add(onPlayerUpdate)
