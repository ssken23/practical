-- GitHub raw intermittently answers with an HTML 503 page for these files.
-- jsDelivr mirrors the same repo and serves the actual Lua every time.
local repo = "https://cdn.jsdelivr.net/gh/WhyMayko/Obsidian-Matcha@main/"

-- A 503 response is an HTML document whose first non-space character is '<'.
-- Feeding that to loadstring is what produced "Expected identifier ... got '<'".
local function looksLikeHtml(raw)
    if type(raw) ~= "string" or raw == "" then return true end
    return raw:match("^%s*(.)") == "<"
end

local function fetchModule(path)
    local urls = {
        repo .. path,
        "https://raw.githubusercontent.com/WhyMayko/Obsidian-Matcha/main/" .. path,
        "https://raw.githubusercontent.com/WhyMayko/Obsidian-Matcha/refs/heads/main/" .. path,
    }
    for i = 1, #urls do
        local ok, raw = pcall(function() return game:HttpGet(urls[i]) end)
        if ok and not looksLikeHtml(raw) then return raw end
    end
    assert(false, "Practical: module download failed!")
end

local function loadGalax(path)
    local raw = fetchModule(path)
    -- Library.lua hardcodes GitHub raw URLs for its own core addons and
    -- assets. Those are the files that were returning HTML, so repoint them
    -- at the CDN before compiling.
    raw = string.gsub(raw, "https://raw%.githubusercontent%.com/WhyMayko/Obsidian%-Matcha/refs/heads/main/", repo)
    local chunk = loadstring(raw)
    if type(chunk) ~= "function" then
        assert(false, "Practical: module compile failed!")
    end
    local executed, module = pcall(chunk)
    if not executed then
        assert(false, "Practical: module execution failed!")
    end
    local galax = _G.Galax
    local result = type(module) == "table" and module or (type(galax) == "table" and galax[path])
    if type(result) ~= "table" then
        assert(false, "Practical: module load failed!")
    end
    return result
end

local Library = loadGalax("Library.lua")
local ThemeManager = loadGalax("addons/ThemeManager.lua")
local SaveManager = loadGalax("addons/SaveManager.lua")
local EssentialsManager = loadGalax("addons/EssentialsManager.lua")
local Options = Library.Options
local Toggles = Library.Toggles
local running = true

local Window = Library:CreateWindow({
    Title = "Practical",
    Footer = "Galax Hub",
    NotifySide = "Right",
    ShowSearch = true,
})

local Tabs = { Main = Window:AddTab("Main", "user"), UISettings = Window:AddTab("UI Settings", "settings") }
local Auto = Tabs.Main:AddLeftGroupbox("Auto", "boxes")
local Exploits = Tabs.Main:AddRightGroupbox("Exploits", "boxes")
local Visuals = Tabs.Main:AddRightGroupbox("Visuals", "boxes")

Auto:AddToggle("Green", {
    Text = "Auto Green",
    Default = false,
    Tooltip = "Timing the release inside the green window",
}):AddKeyPicker("GreenKey", {
    Mode = "Toggle",
    Text = "Auto Green",
    Popup = { "Toggle" },
})

Auto:AddSlider("Percent", {
    Text = "Release %",
    Default = 86,
    Min = 0,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
    Tooltip = "Higher = release later, closer to the bottom of the meter",
})

Auto:AddToggle("AutoPing", {
    Text = "Auto Ping",
    Default = true,
    Tooltip = "Compensates release for network latency (only helps on high ping)",
})

Auto:AddSlider("PingCompensator", {
    Text = "Ping Compensator",
    Default = 0,
    Min = -10,
    Max = 10,
    Rounding = 1,
    Suffix = "%",
    Tooltip = "Positive releases earlier, negative releases later",
})

Auto:AddSlider("ReleaseLead", {
    Text = "Release Lead",
    Default = 0,
    Min = 0,
    Max = 200,
    Rounding = 0,
    Suffix = " ms",
    Tooltip = "Releases this much earlier. Raise it on low-FPS laptops or unstable WiFi",
})

Auto:AddToggle("StopAfterGreen", {
    Text = "Stop E After Green",
    Default = true,
    Tooltip = "After the green release, ignore further E input until you let go so the echoed keypress cannot become a clutch finish",
})

Auto:AddToggle("DebugGreen", {
    Text = "Debug Log",
    Default = false,
    Tooltip = "Prints shot timing to the console",
})

Auto:AddDivider()

Auto:AddToggle("AutoGuard", {
    Text = "Auto Guard",
    Default = false,
    Tooltip = "Hold G to follow the ball holder's front",
}):AddKeyPicker("AutoGuardKey", {
    Mode = "Toggle",
    Text = "Auto Guard",
    Popup = { "Toggle" },
})

Auto:AddSlider("GuardDistance", {
    Text = "Guard Distance",
    Default = 4.5,
    Min = 1,
    Max = 12,
    Rounding = 1,
    Suffix = " studs",
    Tooltip = "Distance held in front of the ball holder",
})

Auto:AddDivider()

Auto:AddToggle("AutoBumpSteal", {
    Text = "Auto Bump Steal",
    Default = false,
    Tooltip = "Presses R when you bump an enemy ball handler on defense",
}):AddKeyPicker("AutoBumpStealKey", {
    Mode = "Toggle",
    Text = "Auto Bump Steal",
    Popup = { "Toggle" },
})

Auto:AddToggle("BumpRequireGuard", {
    Text = "Require Guard (G)",
    Default = false,
    Tooltip = "Only auto-steal on bump while guarding (holding G)",
})

Auto:AddToggle("BumpBodyContact", {
    Text = "Body Contact Bump",
    Default = true,
    Tooltip = "Also detect physical body bumps before server animations replicate",
})

Auto:AddSlider("BumpRange", {
    Text = "Bump Range",
    Default = 3.2,
    Min = 2.0,
    Max = 5.5,
    Rounding = 1,
    Suffix = " studs",
    Tooltip = "Horizontal body distance that counts as a bump (collision shell is ~2.3 studs)",
})

Auto:AddSlider("BumpStealDelay", {
    Text = "Steal Delay",
    Default = 0,
    Min = 0,
    Max = 300,
    Rounding = 0,
    Suffix = " ms",
    Tooltip = "Optional delay after a bump before pressing R",
})

Auto:AddSlider("BumpStealCooldown", {
    Text = "Steal Cooldown",
    Default = 0.75,
    Min = 0.2,
    Max = 3.0,
    Rounding = 2,
    Suffix = " s",
    Tooltip = "Minimum time between automatic R presses",
})

Exploits:AddToggle("Boost", {
    Text = "Walkspeed Boost",
    Default = false,
    Tooltip = "Locks horizontal speed while moving",
}):AddKeyPicker("BoostKey", {
    Mode = "Toggle",
    Text = "Walkspeed Boost",
    Popup = { "Toggle" },
})

Exploits:AddSlider("BoostAmount", {
    Text = "WalkSpeed",
    Default = 0,
    Min = 0,
    Max = 100,
    Rounding = 0,
    Suffix = "",
    Tooltip = "Locks movement speed from 0 to 100",
})

Visuals:AddToggle("ReboundESP", {
    Text = "Rebound Highlight",
    Default = false,
    Tooltip = "Shows where a teammate or opponent shot will land so you can rebound",
}):AddKeyPicker("ReboundESPKey", {
    Mode = "Toggle",
    Text = "Rebound Highlight",
    Popup = { "Toggle" },
})

Visuals:AddToggle("ReboundArc", {
    Text = "Show Ball Arc",
    Default = true,
    Tooltip = "Draws the live 3D trajectory arc from the ball to the landing spot",
})

Visuals:AddSlider("ReboundRingRadius", {
    Text = "Landing Ring Size",
    Default = 2.2,
    Min = 1.0,
    Max = 5.0,
    Rounding = 1,
    Suffix = " studs",
    Tooltip = "Size of the 3D landing circle on the court floor",
})

Visuals:AddSlider("ReboundMaxDist", {
    Text = "Max Court Range",
    Default = 110,
    Min = 40,
    Max = 200,
    Rounding = 0,
    Suffix = " studs",
    Tooltip = "Ignore flying balls farther away than this (other courts)",
})

local METER_START = -0.29
local METER_BOTTOM = -1.467

local PING_BASELINE = 60
local PING_MAX = 250
local PING_MAX_OFFSET = 8

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Characters = game.Workspace:WaitForChild("Characters")

local function liveChar()
    return Characters:FindFirstChild(LocalPlayer.Name)
end

local function wasdDirection()
    local forward = (iskeypressed(87) and 1 or 0) - (iskeypressed(83) and 1 or 0)
    local right = (iskeypressed(68) and 1 or 0) - (iskeypressed(65) and 1 or 0)
    if forward == 0 and right == 0 then return end
    local camera = game.Workspace.CurrentCamera
    if not camera then return end
    local look = camera.CFrame.LookVector
    local side = camera.CFrame.RightVector
    local direction = Vector3.new(look.X * forward + side.X * right, 0, look.Z * forward + side.Z * right)
    if direction.Magnitude <= 0 then return end
    return direction.Unit
end

local boostProxy
local guardActive = false

local function clearBoost()
    local proxy = boostProxy
    boostProxy = nil
    local current = game.Workspace:FindFirstChild("ProxyCharacter")
    if not (proxy and current and proxy.Address == current.Address) then return end
    local velocity = current.AssemblyLinearVelocity
    current.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
end

local function updateBoost()
    if not isrbxactive() or guardActive then
        clearBoost()
        return
    end
    if not Toggles.Boost.Value then
        clearBoost()
        return
    end
    local direction = wasdDirection()
    local speed = Options.BoostAmount.Value
    if not direction or speed <= 0 then
        clearBoost()
        return
    end
    local proxy = game.Workspace:FindFirstChild("ProxyCharacter")
    if not proxy then
        clearBoost()
        return
    end
    local velocity = proxy.AssemblyLinearVelocity
    local targetX = direction.X * speed
    local targetZ = direction.Z * speed
    boostProxy = proxy
    if math.abs(velocity.X - targetX) <= 0.05 and math.abs(velocity.Z - targetZ) <= 0.05 then return end
    proxy.AssemblyLinearVelocity = Vector3.new(targetX, velocity.Y, targetZ)
end

-- meterOffset is parked at the bottom of the gauge (-1.467) whenever
-- you are not charging a shot, so the axis key is probed once and cached.
local meterKey = "y"

local function readMeterY(offset)
    if offset == nil then return end
    local ok, value = pcall(function() return offset[meterKey] end)
    if ok and type(value) == "number" then return value end
    local alternate = (meterKey == "y") and "Y" or "y"
    ok, value = pcall(function() return offset[alternate] end)
    if ok and type(value) == "number" then
        meterKey = alternate
        return value
    end
end

-- The meter Billboards are always present on the character, so the
-- charge value itself is the only thing worth reading per tick.
local function ball()
    local char = liveChar()
    if not char then return end
    local atts = char:FindFirstChild("Attributes")
    if not (atts and atts:FindFirstChild("Basketball")) then return end
    local y = readMeterY(char:GetAttribute("meterOffset"))
    if type(y) ~= "number" then return end
    return y
end

------------------------------------------------------------------
-- Auto Guard key ownership
--
-- The old version blindly pressed and released WASD. Every release
-- also released the key you were physically holding, so a busy
-- keyboard left the game's input state out of sync. Now the script
-- only releases keys that it actually pressed itself.
------------------------------------------------------------------

local guardOwned = {}

local function guardHold(keyCode, want)
    if want then
        if guardOwned[keyCode] then return end
        if iskeypressed(keyCode) then return end
        keypress(keyCode)
        guardOwned[keyCode] = true
    else
        if not guardOwned[keyCode] then return end
        guardOwned[keyCode] = nil
        keyrelease(keyCode)
    end
end

local function releaseGuardKeys()
    local owned = {}
    for keyCode in pairs(guardOwned) do owned[#owned + 1] = keyCode end
    for _, keyCode in ipairs(owned) do guardHold(keyCode, false) end
end

local function stopGuard()
    guardActive = false
    releaseGuardKeys()
end

local function guardTarget()
    local char = liveChar()
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local closest
    local bestDistance
    for _, model in ipairs(Characters:GetChildren()) do
        if model.Name ~= LocalPlayer.Name then
            local atts = model:FindFirstChild("Attributes")
            local ball = atts and atts:FindFirstChild("Basketball")
            local target = model:FindFirstChild("HumanoidRootPart")
            if ball and target then
                local current = (target.Position - root.Position).Magnitude
                if not bestDistance or current < bestDistance then
                    closest = target
                    bestDistance = current
                end
            end
        end
    end
    return root, closest
end

local function updateGuard()
    if not Toggles.AutoGuard.Value or not isrbxactive() or not iskeypressed(71) then
        stopGuard()
        return
    end
    local root, target = guardTarget()
    if not (root and target) then
        stopGuard()
        return
    end
    guardActive = true
    local camera = game.Workspace.CurrentCamera
    if not camera then
        stopGuard()
        return
    end
    local facing = target.CFrame.LookVector
    local front = Vector3.new(facing.X, 0, facing.Z)
    if front.Magnitude <= 0 then
        stopGuard()
        return
    end
    local destination = target.Position + front.Unit * Options.GuardDistance.Value
    local direction = destination - root.Position
    local flat = Vector3.new(direction.X, 0, direction.Z)
    if flat.Magnitude <= 1.2 then
        releaseGuardKeys()
        return
    end
    local unit = flat.Unit
    local forward = camera.CFrame.LookVector
    local right = camera.CFrame.RightVector
    local flatForward = Vector3.new(forward.X, 0, forward.Z)
    local flatRight = Vector3.new(right.X, 0, right.Z)
    if flatForward.Magnitude <= 0 or flatRight.Magnitude <= 0 then
        stopGuard()
        return
    end
    local ahead = unit:Dot(flatForward.Unit)
    local side = unit:Dot(flatRight.Unit)
    guardHold(87, ahead > 0.35)
    guardHold(83, ahead < -0.35)
    guardHold(68, side > 0.35)
    guardHold(65, side < -0.35)
end

local function readAttr(model, name)
    local ok, value = pcall(function() return model:GetAttribute(name) end)
    if ok then return value end
end

local BUMP_ACTION_PATTERNS = { "bumping", "pushing", "blowbypush", "pickingup" }
local BUMP_ANIM_PATTERNS = {
    "defensivepush",
    "offensivepush",
    "forcepickup",
    "postpush",
    "postbumped",
    "stumble",
    "heavysprintingcontact",
    "blowbydribble",
}

local lastBumpStealAt = 0
local bumpStealPressed = false
local bumpArmedUntil = 0
local bumpDetectedAt = 0
local bumpTargetModel = nil
local bumpReason = nil
local lastSeenAnim = {}
local lastSeenContact = {}

local function matchesAny(str, patterns)
    if type(str) ~= "string" or str == "" then return false end
    local low = string.lower(str)
    for i = 1, #patterns do
        if string.find(low, patterns[i], 1, true) then return true end
    end
    return false
end

local function hasBall(char)
    local atts = char and char:FindFirstChild("Attributes")
    return atts and atts:FindFirstChild("Basketball") ~= nil
end

-- Returns the animation name only when BaseAnimation freshly changes to a bump animation.
-- First observation for a model is recorded without triggering to avoid stale values.
local function freshBumpAnim(model)
    local anim = readAttr(model, "BaseAnimation")
    local prev = lastSeenAnim[model]
    if prev == nil then
        lastSeenAnim[model] = anim or ""
        return nil
    end
    local cur = anim or ""
    if cur ~= prev then
        lastSeenAnim[model] = cur
        if matchesAny(cur, BUMP_ANIM_PATTERNS) then
            return cur
        end
    end
    return nil
end

local function findClosestEnemyBallHandler(char, root, maxDist)
    local myTeam = readAttr(char, "Team")
    local bestDist, bestModel, bestRoot
    for _, model in ipairs(Characters:GetChildren()) do
        if model.Name ~= LocalPlayer.Name and hasBall(model) then
            local theirTeam = readAttr(model, "Team")
            local enemy = (myTeam == nil or myTeam == 0) or theirTeam ~= myTeam
            if enemy then
                local holderRoot = model:FindFirstChild("HumanoidRootPart")
                if holderRoot then
                    local okPos, hPos = pcall(function() return holderRoot.Position end)
                    if okPos and hPos then
                        local dy = math.abs(hPos.Y - root.Position.Y)
                        if dy <= 4.5 then
                            local dx = hPos.X - root.Position.X
                            local dz = hPos.Z - root.Position.Z
                            local dist = math.sqrt(dx * dx + dz * dz)
                            if dist <= maxDist and (not bestDist or dist < bestDist) then
                                bestDist, bestModel, bestRoot = dist, model, holderRoot
                            end
                        end
                    end
                end
            end
        end
    end
    return bestDist, bestModel, bestRoot
end

local function clearBumpState()
    bumpArmedUntil = 0
    bumpDetectedAt = 0
    bumpTargetModel = nil
    bumpReason = nil
end

local function detectBump(char, root, enemyDist, enemyModel, enemyRoot)
    -- 1. Server bump signals on me (only when an enemy ball handler is nearby)
    local myAction = readAttr(char, "Action")
    if matchesAny(myAction, BUMP_ACTION_PATTERNS) then
        return "myAction:" .. tostring(myAction)
    end
    local myAnim = freshBumpAnim(char)
    if myAnim then
        return "myAnim:" .. myAnim
    end
    local myRec = readAttr(char, "BumpRecovery")
    if type(myRec) == "number" and myRec < 0.99 then
        return string.format("myBumpRecovery:%.2f", myRec)
    end

    -- 2. Server bump signals on the nearby enemy ball handler
    local theirAction = readAttr(enemyModel, "Action")
    if matchesAny(theirAction, BUMP_ACTION_PATTERNS) then
        return "theirAction:" .. tostring(theirAction)
    end
    local theirAnim = freshBumpAnim(enemyModel)
    if theirAnim then
        return "theirAnim:" .. theirAnim
    end
    local theirRec = readAttr(enemyModel, "BumpRecovery")
    if type(theirRec) == "number" and theirRec < 0.99 then
        return string.format("theirBumpRecovery:%.2f", theirRec)
    end
    if readAttr(enemyModel, "Stunned") == true then
        return "theirStunned"
    end

    -- 3. Fast physical body-contact bump (before server attributes replicate)
    if Toggles.BumpBodyContact.Value then
        local inRange = enemyDist <= Options.BumpRange.Value
        local wasInRange = lastSeenContact[enemyModel] == true
        lastSeenContact[enemyModel] = inRange
        if inRange then
            local holdingG = (readAttr(char, "HoldingG") == true) or iskeypressed(71)
            local toEnemy = Vector3.new(enemyRoot.Position.X - root.Position.X, 0, enemyRoot.Position.Z - root.Position.Z)
            local pushingIn = false
            local drivenIntoMe = false
            if toEnemy.Magnitude > 0.05 then
                local toEnemyUnit = toEnemy.Unit
                local input = wasdDirection()
                if input and input:Dot(toEnemyUnit) > 0.1 then
                    pushingIn = true
                end
                local okV, hVel = pcall(function() return enemyRoot.AssemblyLinearVelocity end)
                if okV and hVel then
                    local flatVel = Vector3.new(hVel.X, 0, hVel.Z)
                    if flatVel:Dot(-toEnemyUnit) > 2.0 then
                        drivenIntoMe = true
                    end
                end
            end
            if holdingG or pushingIn or drivenIntoMe then
                return (not wasInRange) and "bodyContactEnter" or "bodyContactRide"
            end
        end
    else
        lastSeenContact[enemyModel] = false
    end

    return nil
end

local function updateBumpSteal()
    if not Toggles.AutoBumpSteal.Value then
        clearBumpState()
        return
    end
    local char = liveChar()
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root or hasBall(char) then
        clearBumpState()
        return
    end

    -- Keep anim tracker synced even when unfocused or on cooldown
    local maxDetect = math.max(6.5, Options.BumpRange.Value + 1.5)
    local enemyDist, enemyModel, enemyRoot = findClosestEnemyBallHandler(char, root, maxDetect)
    if not enemyModel then
        freshBumpAnim(char)
        clearBumpState()
        return
    end

    local holdingG = (readAttr(char, "HoldingG") == true) or iskeypressed(71)
    if Toggles.BumpRequireGuard.Value and not holdingG then
        freshBumpAnim(char)
        freshBumpAnim(enemyModel)
        clearBumpState()
        return
    end

    local now = tick()
    local reason = detectBump(char, root, enemyDist, enemyModel, enemyRoot)
    if reason then
        if now > bumpArmedUntil or bumpTargetModel ~= enemyModel then
            bumpDetectedAt = now
            if Toggles.DebugGreen.Value then
                print(string.format("[BumpSteal] bump (%s) dist=%.2f myAction=%s theirAction=%s debounce=%s",
                    reason, enemyDist, tostring(readAttr(char, "Action")), tostring(readAttr(enemyModel, "Action")), tostring(readAttr(char, "Debounce"))))
            end
        end
        bumpTargetModel = enemyModel
        bumpReason = reason
        bumpArmedUntil = now + 0.5
    end

    if now > bumpArmedUntil or not bumpTargetModel then return end
    if not hasBall(bumpTargetModel) then
        clearBumpState()
        return
    end
    if not isrbxactive() then return end
    if iskeypressed(82) then return end -- user is already pressing R
    if now - lastBumpStealAt < Options.BumpStealCooldown.Value then return end
    if (now - bumpDetectedAt) * 1000 < Options.BumpStealDelay.Value then return end

    local myAction = readAttr(char, "Action")
    local myDebounce = readAttr(char, "Debounce") == true
    if myAction == "Stealing" then
        clearBumpState()
        return
    end

    -- If locked in our own bump animation or debounce, keep the window alive until the first ready frame
    local canStealNow = (not myDebounce) and (myAction == nil or myAction == "" or myAction == "BlowbyPush")
    if not canStealNow then
        if matchesAny(myAction, BUMP_ACTION_PATTERNS) or myDebounce then
            bumpArmedUntil = math.max(bumpArmedUntil, now + 0.25)
        end
        return
    end

    lastBumpStealAt = now
    local firedReason = bumpReason or "bump"
    local waitedMs = math.floor((now - bumpDetectedAt) * 1000 + 0.5)
    clearBumpState()

    bumpStealPressed = true
    keypress(82)
    task.wait(0.03)
    keyrelease(82)
    bumpStealPressed = false

    if Toggles.DebugGreen.Value then
        print(string.format("[BumpSteal] press R (%s, wait=%dms, dist=%.2f)", firedReason, waitedMs, enemyDist))
    end
end

local function pingMs()
    local ok, v = pcall(GetPingValue or function() return 0 end)
    if not (ok and type(v) == "number") then return 0 end
    return v
end

local function pingOffsetPercent(p)
    if p <= PING_BASELINE then return 0 end
    if p >= PING_MAX then return PING_MAX_OFFSET end
    return (p - PING_BASELINE) / (PING_MAX - PING_BASELINE) * PING_MAX_OFFSET
end

local function releaseThreshold(p)
    local pct = Options.Percent.Value / 100
    if Toggles.AutoPing.Value then
        pct = pct - (pingOffsetPercent(p) + Options.PingCompensator.Value) / 100
    end
    return METER_START + (METER_BOTTOM - METER_START) * pct
end

------------------------------------------------------------------
-- Shot engine (Auto Green + Anti Contest)
--
-- The game's own input module shows shooting is tap-buffered: on the
-- key-down it waits ShootDelay and then fires `Shoot` with
-- `Shoot = IsKeyDown(key)`, and on key-up it fires the release. So a
-- synthetic key release is the correct hook.
--
-- This watcher is deliberately free of anything that scales with the
-- machine:
--   * presses are edge-triggered (InputBegan + poll fallback)
--   * a new press preempts a stale, never-started session
--   * an actively charging session is never restarted mid-shot
--   * every timeout is wall-clock, never a frame count
--   * losing window focus never aborts a charge in progress
--   * release extrapolates the sample by its measured velocity, so a
--     low-FPS laptop is not systematically late
--   * the parked bottom value cannot fire the shot instantly
------------------------------------------------------------------

local function charAttribute(char, name)
    local ok, value = pcall(function() return char:GetAttribute(name) end)
    if ok then return value end
end

-- The hopstep uses the same E key and can briefly blip the meter, but
-- the game leaves Action as Dribbling/Gathering for it. Only these
-- Action values mean a genuine shot is charging.
local SHOT_ACTIONS = { "shooting", "dunking", "layup", "clutch", "finish", "reverse" }

local function isShotAction()
    local char = liveChar()
    if not char then return false end
    local action = charAttribute(char, "Action")
    if type(action) ~= "string" then return false end
    local low = string.lower(action)
    for i = 1, #SHOT_ACTIONS do
        if string.find(low, SHOT_ACTIONS[i], 1, true) then return true end
    end
    return false
end

local GREEN_KEYS = { 69, 32 } -- E, Space
local keyWasDown = { [69] = false, [32] = false }
local session = nil

-- The synthetic key-up at green can be echoed back by the game as a fresh
-- press while E is still physically held. That second press starts a new
-- session, and its release is what becomes a clutch finish. After a green
-- we therefore ignore that key until it has been physically up long enough
-- to prove the hold actually ended.
local LOCK_UP_CONFIRM = 0.2
local keyLocked = { [69] = false, [32] = false }
local keyUpSince = { [69] = nil, [32] = nil }
local keyBeganAt = { [69] = 0, [32] = 0 }

local function isKeyLocked(key)
    return keyLocked[key] == true
end

local function lockKeyAfterGreen(key)
    if not Toggles.StopAfterGreen.Value then return end
    if keyLocked[key] then return end
    keyLocked[key] = true
    keyUpSince[key] = nil
    if Toggles.DebugGreen.Value then
        print(string.format("[Green] lock key=%d after green (held=%s)", key, tostring(iskeypressed(key))))
    end
end

-- Fed the raw physical state every poll tick. A lock clears only after the
-- key has stayed up AND no echoed InputBegan for it has arrived recently.
local function updateKeyLock(key, physicalDown)
    if not keyLocked[key] then
        if not physicalDown then keyUpSince[key] = nil end
        return
    end
    if physicalDown then
        keyUpSince[key] = nil
        return
    end
    local since = keyUpSince[key]
    if not since then
        since = tick()
        keyUpSince[key] = since
    end
    local now = tick()
    if now - since >= LOCK_UP_CONFIRM and now - keyBeganAt[key] >= LOCK_UP_CONFIRM then
        keyLocked[key] = false
        keyUpSince[key] = nil
        if Toggles.DebugGreen.Value then
            print(string.format("[Green] unlock key=%d", key))
        end
    end
end

local function endSession()
    session = nil
end

local function beginSession(key)
    -- An echoed press after a green is not a new shot. It must not start
    -- a session, otherwise its release becomes a clutch finish.
    if isKeyLocked(key) then return end

    -- Drop a stale session. A hopstep fires E and can start a meter blip
    -- while Action is still Dribbling/Gathering; that stale session used
    -- to swallow the next real shot press and leave it untimed.
    if session and (session.released or not isShotAction()) then
        if Toggles.DebugGreen.Value then
            print("[Green] stale session dropped")
        end
        session = nil
    end
    if session then return end -- genuine shot already charging, or same press seen twice
    local now = tick()
    if Toggles.DebugGreen.Value then
        print(string.format("[Green] session start key=%d", key))
    end
    session = {
        key = key,
        startedAt = now,
        released = false,
        moving = false,
        sawAbove = false,
        lastY = nil,
        lastChangeAt = nil,
        previousChangeY = nil,
        previousChangeAt = nil,
        sampleAt = nil,
        velocity = 0,
        threshold = releaseThreshold(pingMs()),
    }
end

local function stepSession()
    local s = session
    if not s then return end

    if not running then
        endSession()
        return
    end

    local now = tick()
    local elapsed = now - s.startedAt
    local sampleInterval = s.sampleAt and (now - s.sampleAt) or 0
    s.sampleAt = now
    local y = ball()

    if y == nil then
        -- Wall clock, not frame count: a slow machine gets the same
        -- grace period as a fast one before the session is dropped.
        if s.moving or elapsed > 1.5 then
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] no meter after %.2fs (moving=%s)", elapsed, tostring(s.moving)))
            end
            endSession()
        end
        return
    end

    local previous = s.lastY
    s.lastY = y

    if y > s.threshold then s.sawAbove = true end

    if not s.moving then
        if previous and math.abs(y - previous) > 0.0005 then
            s.moving = true
            s.lastChangeAt = now
            s.previousChangeY = y
            s.previousChangeAt = now
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] meter moving at y=%.4f threshold=%.4f", y, s.threshold))
            end
        end
        return
    end

    if previous and math.abs(y - previous) > 0.0005 then
        if y > previous + 0.04 then
            -- Meter jumped back up to start a new shot; reset velocity cleanly
            s.velocity = 0
            s.previousChangeY = y
            s.previousChangeAt = now
            s.lastChangeAt = now
        else
            local interval = s.previousChangeAt and (now - s.previousChangeAt) or 0
            if interval >= 0.012 then
                s.velocity = (y - s.previousChangeY) / interval
                s.previousChangeY = y
                s.previousChangeAt = now
            end
            s.lastChangeAt = now
        end
    end

    local quietFor = now - (s.lastChangeAt or now)
    local span = math.abs(METER_BOTTOM - METER_START)

    if Toggles.Green.Value and not s.released and elapsed >= 0.18 then
        -- The attribute arrives in network steps, so the sample we are
        -- looking at is already up to one step old. Extrapolate by the
        -- last measured velocity before deciding, which removes the
        -- systematic lateness a low-FPS machine would otherwise have.
        local descending = s.velocity < 0
        local horizon = math.min(quietFor, 0.06) + math.min(sampleInterval, 0.05) * 0.5 + Options.ReleaseLead.Value / 1000
        local projected = y + s.velocity * horizon
        if descending and projected < y - span * 0.10 then
            projected = y - span * 0.10
        end

        local crossed = y <= s.threshold
        local willCross = descending and projected <= s.threshold

        if (crossed or willCross) and (s.sawAbove or descending) then
            s.released = true
            lockKeyAfterGreen(s.key)
            keyrelease(s.key)
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] release y=%.4f projected=%.4f threshold=%.4f v=%.3f late=%.0fms",
                    y, projected, s.threshold, s.velocity, quietFor * 1000))
            end
            endSession()
            return
        end

        -- The fill went past the window but the sample that crossed it
        -- was dropped. Release anyway rather than leave it charging.
        if quietFor >= 0.15 and y <= s.threshold + span * 0.05 then
            s.released = true
            lockKeyAfterGreen(s.key)
            keyrelease(s.key)
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] late release y=%.4f threshold=%.4f", y, s.threshold))
            end
            endSession()
            return
        end
    end

    if quietFor >= 0.4 or elapsed > 3 then
        if Toggles.DebugGreen.Value then
            print(string.format("[Green] session end quiet=%.2fs elapsed=%.2fs", quietFor, elapsed))
        end
        endSession()
    end
end

task.spawn(function()
    while running do
        -- Deliberately not gated on isrbxactive: a flaky window-focus
        -- check would silently swallow the press. A session can only
        -- ever release once the meter is genuinely moving, so starting
        -- one while unfocused is harmless.
        local enabled = Toggles.Green.Value
        for i = 1, #GREEN_KEYS do
            local key = GREEN_KEYS[i]
            local physical = iskeypressed(key)
            updateKeyLock(key, physical)
            local down = enabled and physical or false
            if isKeyLocked(key) then down = false end
            if down and not keyWasDown[key] then
                beginSession(key)
            end
            keyWasDown[key] = down
        end
        if running and session then
            stepSession()
        end
        task.wait(session and 0.002 or 0.01)
    end
end)

-- Second press source. InputBegan is delivered on the input event
-- itself, so a quick tap still registers when a frame hitch makes the
-- 10 ms poll miss the rising edge.
pcall(function()
    local userInputService = game:GetService("UserInputService")

    local function keyCodeOf(input)
        local keyCode = input and input.KeyCode
        if type(keyCode) == "number" then return keyCode end
        if type(keyCode) == "table" then return tonumber(keyCode.Value) end
        return tonumber(keyCode)
    end

    userInputService.InputBegan:Connect(function(input)
        local keyCode = keyCodeOf(input)
        if not keyCode then return end
        if keyCode ~= 69 and keyCode ~= 32 then return end
        keyBeganAt[keyCode] = tick()
        -- The echoed InputBegan is a side effect of our green release,
        -- not a real new press. Let the physical-up check clear the lock.
        if isKeyLocked(keyCode) then return end
        if not Toggles.Green.Value then return end
        keyWasDown[keyCode] = true
        beginSession(keyCode)
    end)
end)

task.spawn(function()
    while running do
        updateBoost()
        task.wait(0.1)
    end
end)

task.spawn(function()
    while running do
        updateGuard()
        task.wait(0.1)
    end
end)

task.spawn(function()
    while running do
        updateBumpSteal()
        task.wait(0.02)
    end
end)

------------------------------------------------------------------
-- Rebound Landing Highlight (OLS Parabola Lock + Multi-Bounce)
--
-- Predicts the floor landing spot of any airborne shot or rebound
-- by fitting a gravity-removed OLS parabola directly to b.Position
-- (g = 45) and hard-locking each ballistic flight segment at discrete
-- milestones until a real physical bounce occurs.
------------------------------------------------------------------

local REBOUND_RING_SEGS = 16
local REBOUND_INNER_SEGS = 10
local REBOUND_ARC_SEGS = 12
local BALL_RADIUS = 0.7
local GROUND_OFFSET_FROM_HRP = 3.80
local DEFAULT_GRAVITY = 45
local BOARD_RESTITUTION = 0.825
local BOARD_TANGENTIAL = 0.92
local CUSHION_RESTITUTION = 0.58
local CUSHION_TANGENTIAL = 0.86
local RIM_RESTITUTION = 0.575
local RIM_TANGENTIAL = 0.86
local DEFAULT_RIM_Y_OFFSET = 1.3036804
local DEFAULT_RIM_RADIUS = 1.4195
local DEFAULT_RIM_TUBE = 0.10
local MAX_DEFLECTION_BOUNCES = 2

local SAMPLE_INTERVAL = 0.018
local MAX_SEG_SAMPLES = 60
local MIN_FIT_SAMPLES = 4
local STAGE1_SPAN = 0.075
local STAGE2_SPAN = 0.22
local STAGE3_SPAN = 0.45
local STAGE2_MOVE_THRESH = 1.2
local STAGE2_MODE_THRESH = 0.8
local STAGE3_MOVE_THRESH = 2.5
local RESIDUAL_BOUNCE_THRESH = 0.50
local CORNER_TRIM_THRESH = 0.22
local BALL_STALE_SEC = 0.35
local COAST_GRACE_SEC = 0.25

local COLOR_SHOT = Color3.fromRGB(0, 210, 255)      -- cyan while flying toward rim
local COLOR_BANK = Color3.fromRGB(255, 195, 40)     -- gold when backboard deflection is predicted
local COLOR_RIM = Color3.fromRGB(255, 120, 40)      -- orange when rim deflection is predicted
local COLOR_REBOUND = Color3.fromRGB(50, 255, 110)  -- lime green once off-rim / reboundable

local function buildRingUnit(count)
    local unit = {}
    local step = (math.pi * 2) / count
    for i = 1, count do
        local a = (i - 1) * step
        unit[i] = { c = math.cos(a), s = math.sin(a) }
    end
    return unit
end

local RING_OUTER_UNIT = buildRingUnit(REBOUND_RING_SEGS)
local RING_INNER_UNIT = buildRingUnit(REBOUND_INNER_SEGS)

local reboundOuterLines = {}
local reboundInnerLines = {}
local reboundArcLines = {}
local reboundCenterDot = nil
local reboundBounceDot = nil
local reboundLabel = nil
local reboundDrawingsReady = false
local reboundFloorY = nil
local trackedShotBalls = {} -- [ballKey] = expireTick
local ballTrack = {}        -- [ballKey] = { samples, lastSampleAt, lastPos, lastPosAt, segId, bounceCount, lastBounceY, fit, outlierCount, estSpeed, estVy }
local cachedHoops = {}
local lastHoopScanAt = 0
local lastReboundDebugAt = 0

local reboundSmooth = {
    key = nil,
    segId = 0,
    stage = 0,
    targetLandPos = nil,
    displayLandPos = nil,
    easeRate = 10,
    bounces = {},
    landAtTick = nil,
    mode = "SHOT",
    visualBallPos = nil,
    lastAt = 0,
    lastValidAt = 0,
}

local function resetReboundSmooth()
    reboundSmooth.key = nil
    reboundSmooth.segId = 0
    reboundSmooth.stage = 0
    reboundSmooth.targetLandPos = nil
    reboundSmooth.displayLandPos = nil
    reboundSmooth.easeRate = 10
    reboundSmooth.bounces = {}
    reboundSmooth.landAtTick = nil
    reboundSmooth.mode = "SHOT"
    reboundSmooth.visualBallPos = nil
    reboundSmooth.lastAt = 0
    reboundSmooth.lastValidAt = 0
end

local function makeLine(thickness, zIndex)
    local ok, obj = pcall(Drawing.new, "Line")
    if not (ok and obj) then return nil end
    obj.Visible = false
    obj.Thickness = thickness
    obj.ZIndex = zIndex
    return obj
end

local function ensureReboundDrawings()
    if reboundDrawingsReady then return true end
    if not Drawing or not WorldToScreen then
        if Toggles.DebugGreen.Value and tick() - lastReboundDebugAt > 3 then
            lastReboundDebugAt = tick()
            print(string.format("[Rebound] missing API Drawing=%s WorldToScreen=%s", tostring(Drawing ~= nil), tostring(WorldToScreen ~= nil)))
        end
        return false
    end

    for i = 1, REBOUND_RING_SEGS do
        local line = makeLine(2, 2)
        if not line then return false end
        reboundOuterLines[i] = line
    end
    for i = 1, REBOUND_INNER_SEGS do
        local line = makeLine(1, 2)
        if not line then return false end
        reboundInnerLines[i] = line
    end
    for i = 1, REBOUND_ARC_SEGS do
        local line = makeLine(2, 1)
        if not line then return false end
        reboundArcLines[i] = line
    end

    local okC, dot = pcall(Drawing.new, "Circle")
    if okC and dot then
        dot.Visible = false
        dot.Radius = 4
        dot.NumSides = 16
        dot.Thickness = 2
        dot.ZIndex = 3
        reboundCenterDot = dot
    end

    local okB, bDot = pcall(Drawing.new, "Circle")
    if okB and bDot then
        bDot.Visible = false
        bDot.Radius = 5
        bDot.NumSides = 16
        bDot.Thickness = 2
        bDot.ZIndex = 3
        reboundBounceDot = bDot
    end

    local okT, label = pcall(Drawing.new, "Text")
    if okT and label then
        label.Visible = false
        label.Center = true
        label.Outline = true
        label.ZIndex = 4
        pcall(function() label.FontSize = 15 end)
        pcall(function()
            if Drawing.Fonts and Drawing.Fonts.SystemBold then
                label.Font = Drawing.Fonts.SystemBold
            end
        end)
        reboundLabel = label
    end

    reboundDrawingsReady = true
    return true
end

local function hideReboundDrawings()
    resetReboundSmooth()
    if not reboundDrawingsReady then return end
    for i = 1, #reboundOuterLines do reboundOuterLines[i].Visible = false end
    for i = 1, #reboundInnerLines do reboundInnerLines[i].Visible = false end
    for i = 1, #reboundArcLines do reboundArcLines[i].Visible = false end
    if reboundCenterDot then reboundCenterDot.Visible = false end
    if reboundBounceDot then reboundBounceDot.Visible = false end
    if reboundLabel then reboundLabel.Visible = false end
end

local function destroyReboundDrawings()
    local function removeList(list)
        for i = 1, #list do
            pcall(function() list[i]:Remove() end)
            list[i] = nil
        end
    end
    removeList(reboundOuterLines)
    removeList(reboundInnerLines)
    removeList(reboundArcLines)
    if reboundCenterDot then
        pcall(function() reboundCenterDot:Remove() end)
        reboundCenterDot = nil
    end
    if reboundBounceDot then
        pcall(function() reboundBounceDot:Remove() end)
        reboundBounceDot = nil
    end
    if reboundLabel then
        pcall(function() reboundLabel:Remove() end)
        reboundLabel = nil
    end
    resetReboundSmooth()
    reboundDrawingsReady = false
end

local function getGravity()
    local ok, g = pcall(function() return game.Workspace.Gravity end)
    if ok and type(g) == "number" and g > 1 then return g end
    return DEFAULT_GRAVITY
end

local function makePlaneData(partPos, partSize, normal, uAxis, rest, tan)
    return {
        center = partPos,
        normal = normal,
        uAxis = uAxis,
        halfWidth = math.max(partSize.X, partSize.Z) * 0.5,
        halfHeight = partSize.Y * 0.5,
        halfThick = math.min(partSize.X, partSize.Z) * 0.5,
        rest = rest,
        tan = tan,
        kind = "board",
    }
end

local function refreshHoops(now)
    local ttl = (#cachedHoops > 0) and 5.0 or 1.0
    if now - lastHoopScanAt < ttl then return cachedHoops end
    lastHoopScanAt = now
    local list = {}
    local hoops = game.Workspace:FindFirstChild("Hoops")
    if hoops then
        for i, hoop in ipairs(hoops:GetChildren()) do
            local bb = hoop:FindFirstChild("Backboard")
            local base = bb and (bb:FindFirstChild("Base") or bb:FindFirstChild("OuterSquare"))
            local cushion = bb and bb:FindFirstChild("Cushion")
            local goal = hoop:FindFirstChild("Goal")
            if base and goal then
                local okP, bPos = pcall(function() return base.Position end)
                local okS, bSize = pcall(function() return base.Size end)
                local okG, gPos = pcall(function() return goal.Position end)
                if okP and bPos and okS and bSize and okG and gPos then
                    local toGoal = Vector3.new(gPos.X - bPos.X, 0, gPos.Z - bPos.Z)
                    if toGoal.Magnitude > 0.1 then
                        local normal = toGoal.Unit
                        local uAxis = Vector3.new(-normal.Z, 0, normal.X)

                        local cushionData = nil
                        if cushion then
                            local okCP, cPos = pcall(function() return cushion.Position end)
                            local okCS, cSize = pcall(function() return cushion.Size end)
                            if okCP and cPos and okCS and cSize then
                                cushionData = makePlaneData(cPos, cSize, normal, uAxis, CUSHION_RESTITUTION, CUSHION_TANGENTIAL)
                            end
                        end

                        local rimPart = nil
                        local funcs = bb:FindFirstChild("Functionals")
                        local objs = funcs and funcs:FindFirstChild("Objects")
                        if objs then
                            local clientRim = objs:FindFirstChild("ClientRim")
                            rimPart = (clientRim and clientRim:FindFirstChild("Rim")) or objs:FindFirstChild("Rim")
                        end

                        local rimCenter = gPos + Vector3.new(0, DEFAULT_RIM_Y_OFFSET, 0)
                        local rimRadius = DEFAULT_RIM_RADIUS
                        local rimTube = DEFAULT_RIM_TUBE
                        if rimPart then
                            local okRP, rPos = pcall(function() return rimPart.Position end)
                            local okRS, rSize = pcall(function() return rimPart.Size end)
                            if okRP and rPos then
                                rimCenter = rPos
                            end
                            if okRS and rSize then
                                rimRadius = math.max(rSize.X, rSize.Z) * 0.5 - 0.08
                                rimTube = math.max(0.08, rSize.Y * 0.5)
                            end
                        end

                        list[#list + 1] = {
                            id = i,
                            board = makePlaneData(bPos, bSize, normal, uAxis, BOARD_RESTITUTION, BOARD_TANGENTIAL),
                            cushion = cushionData,
                            rim = {
                                center = rimCenter,
                                radius = rimRadius,
                                tube = rimTube,
                            },
                        }
                    end
                end
            end
        end
    end
    cachedHoops = list
    return cachedHoops
end

local function solveFloorTime(y0, vy, floorY, g)
    local landCenterY = floorY + BALL_RADIUS
    local dy = y0 - landCenterY
    local disc = vy * vy + 2 * g * dy
    if disc < 0 then return nil end
    local t = (vy + math.sqrt(disc)) / g
    if t <= 0.02 or t > 5.0 then return nil end
    return t
end

local function intersectBoardPlane(p, v, g, tMax, plane)
    local vn = v.X * plane.normal.X + v.Z * plane.normal.Z
    if vn >= -0.5 then return nil end
    local relX = p.X - plane.center.X
    local relZ = p.Z - plane.center.Z
    local distToPlane = relX * plane.normal.X + relZ * plane.normal.Z
    local stopDist = plane.halfThick + BALL_RADIUS
    if distToPlane < stopDist - 0.35 or distToPlane > 55 then return nil end
    local tHit = (stopDist - distToPlane) / vn
    if tHit <= 0.01 or tHit >= tMax then return nil end
    local hx = p.X + v.X * tHit
    local hy = p.Y + v.Y * tHit - 0.5 * g * tHit * tHit
    local hz = p.Z + v.Z * tHit
    local offX = hx - plane.center.X
    local offY = hy - plane.center.Y
    local offZ = hz - plane.center.Z
    local lat = math.abs(offX * plane.uAxis.X + offZ * plane.uAxis.Z)
    if lat <= plane.halfWidth + 0.38 and math.abs(offY) <= plane.halfHeight + 0.38 then
        return tHit, Vector3.new(hx, hy, hz), plane.normal, plane.rest, plane.tan, plane.kind
    end
    return nil
end

local function intersectRimTorus(p, v, g, tMax, rim)
    local rx0 = p.X - rim.center.X
    local rz0 = p.Z - rim.center.Z
    local horizSpeedSq = v.X * v.X + v.Z * v.Z
    local tClosest = 0.01
    if horizSpeedSq > 0.01 then
        tClosest = math.max(0.01, math.min(tMax, -(rx0 * v.X + rz0 * v.Z) / horizSpeedSq))
    end
    local cx = rx0 + v.X * tClosest
    local cz = rz0 + v.Z * tClosest
    local hitR = BALL_RADIUS + rim.tube
    if math.sqrt(cx * cx + cz * cz) > rim.radius + hitR + 0.6 then
        return nil
    end

    local tStart = math.max(0.01, tClosest - 0.30)
    local tEnd = math.min(tMax, tClosest + 0.30)
    local t = tStart
    while t <= tEnd do
        local px = p.X + v.X * t
        local py = p.Y + v.Y * t - 0.5 * g * t * t
        local pz = p.Z + v.Z * t
        local rx = px - rim.center.X
        local rz = pz - rim.center.Z
        local rho = math.sqrt(rx * rx + rz * rz)
        if rho > 0.001 then
            local scale = rim.radius / rho
            local qx = rim.center.X + rx * scale
            local qz = rim.center.Z + rz * scale
            local nx = px - qx
            local ny = py - rim.center.Y
            local nz = pz - qz
            local d = math.sqrt(nx * nx + ny * ny + nz * nz)
            if d <= hitR and d > 0.0001 then
                local bestT = t
                local bx, by, bz = px, py, pz
                local bnx, bny, bnz, bd = nx, ny, nz, d
                local tMid = t - 0.003
                if tMid > 0.01 then
                    local mx = p.X + v.X * tMid
                    local my = p.Y + v.Y * tMid - 0.5 * g * tMid * tMid
                    local mz = p.Z + v.Z * tMid
                    local mrx = mx - rim.center.X
                    local mrz = mz - rim.center.Z
                    local mrho = math.sqrt(mrx * mrx + mrz * mrz)
                    if mrho > 0.001 then
                        local ms = rim.radius / mrho
                        local mqx = rim.center.X + mrx * ms
                        local mqz = rim.center.Z + mrz * ms
                        local mnx = mx - mqx
                        local mny = my - rim.center.Y
                        local mnz = mz - mqz
                        local md = math.sqrt(mnx * mnx + mny * mny + mnz * mnz)
                        if md <= hitR and md > 0.0001 then
                            bestT = tMid
                            bx, by, bz = mx, my, mz
                            bnx, bny, bnz, bd = mnx, mny, mnz, md
                        end
                    end
                end
                local N = Vector3.new(bnx / bd, bny / bd, bnz / bd)
                local vy = v.Y - g * bestT
                if (v.X * N.X + vy * N.Y + v.Z * N.Z) < -0.5 then
                    return bestT, Vector3.new(bx, by, bz), N, RIM_RESTITUTION, RIM_TANGENTIAL, "rim"
                end
            end
        end
        t = t + 0.006
    end
    return nil
end

-- Simulates up to MAX_DEFLECTION_BOUNCES off Backboard Base, Cushion, and Rim Torus
local function predictTrajectory(pos, vel, floorY, g, now)
    local hoops = refreshHoops(now)
    local curPos = pos
    local curVel = vel
    local totalT = 0
    local bounces = {}
    local lastSurfaceKey = nil

    for bounceIdx = 1, MAX_DEFLECTION_BOUNCES do
        local tFloor = solveFloorTime(curPos.Y, curVel.Y, floorY, g)
        if not tFloor then
            if bounceIdx == 1 then return nil end
            break
        end

        local bestT, bestPos, bestNormal, bestRest, bestTan, bestKind, bestKey
        local function considerHit(key, tHit, hPos, normal, rest, tan, kind)
            if not tHit then return end
            if key == lastSurfaceKey and tHit < 0.04 then return end
            if not bestT or tHit < bestT then
                bestT, bestPos, bestNormal, bestRest, bestTan, bestKind, bestKey = tHit, hPos, normal, rest, tan, kind, key
            end
        end

        for i = 1, #hoops do
            local hp = hoops[i]
            local t1, p1, n1, r1, tn1, k1 = intersectBoardPlane(curPos, curVel, g, tFloor, hp.board)
            considerHit(hp.id .. ":board", t1, p1, n1, r1, tn1, k1)
            if hp.cushion then
                local t2, p2, n2, r2, tn2, k2 = intersectBoardPlane(curPos, curVel, g, tFloor, hp.cushion)
                considerHit(hp.id .. ":cushion", t2, p2, n2, r2, tn2, k2)
            end
            local t3, p3, n3, r3, tn3, k3 = intersectRimTorus(curPos, curVel, g, tFloor, hp.rim)
            considerHit(hp.id .. ":rim", t3, p3, n3, r3, tn3, k3)
        end

        if not bestT then
            local landPos = Vector3.new(curPos.X + curVel.X * tFloor, floorY + 0.08, curPos.Z + curVel.Z * tFloor)
            return landPos, totalT + tFloor, bounces
        end

        local vHit = Vector3.new(curVel.X, curVel.Y - g * bestT, curVel.Z)
        local vn = vHit.X * bestNormal.X + vHit.Y * bestNormal.Y + vHit.Z * bestNormal.Z
        local vAfter = Vector3.new(
            (vHit.X - vn * bestNormal.X) * bestTan - vn * bestNormal.X * bestRest,
            (vHit.Y - vn * bestNormal.Y) * bestTan - vn * bestNormal.Y * bestRest,
            (vHit.Z - vn * bestNormal.Z) * bestTan - vn * bestNormal.Z * bestRest
        )

        totalT = totalT + bestT
        bounces[#bounces + 1] = { pos = bestPos, t = totalT, kind = bestKind }
        curPos = bestPos + bestNormal * 0.04
        curVel = vAfter
        lastSurfaceKey = bestKey
    end

    local tAfter = solveFloorTime(curPos.Y, curVel.Y, floorY, g)
    if not tAfter then return nil end
    local landPos = Vector3.new(curPos.X + curVel.X * tAfter, floorY + 0.08, curPos.Z + curVel.Z * tAfter)
    return landPos, totalT + tAfter, bounces
end

local function drawRing3D(lines, unitPts, centerPos, radius, color)
    local segs = #lines
    local pts = {}
    local vis = {}
    for i = 1, segs do
        local u = unitPts[i]
        local world = Vector3.new(centerPos.X + u.c * radius, centerPos.Y, centerPos.Z + u.s * radius)
        local screen, onScreen = WorldToScreen(world)
        pts[i] = screen
        vis[i] = onScreen and screen ~= nil
    end
    for i = 1, segs do
        local j = (i % segs) + 1
        local line = lines[i]
        if vis[i] and vis[j] then
            line.From = pts[i]
            line.To = pts[j]
            line.Color = color
            line.Visible = true
        else
            line.Visible = false
        end
    end
end

local function drawArcSegment(lines, startIdx, count, p0, p1, duration, g, color)
    if count <= 0 or duration <= 0.01 then return end
    local vyFit = (p1.Y - p0.Y + 0.5 * g * duration * duration) / duration
    local prevScreen, prevVis = WorldToScreen(p0)
    for k = 1, count do
        local u = k / count
        local t = duration * u
        local p = Vector3.new(
            p0.X + (p1.X - p0.X) * u,
            p0.Y + vyFit * t - 0.5 * g * t * t,
            p0.Z + (p1.Z - p0.Z) * u
        )
        local curScreen, curVis = WorldToScreen(p)
        local line = lines[startIdx + k - 1]
        if line then
            if prevVis and prevScreen and curVis and curScreen then
                line.From = prevScreen
                line.To = curScreen
                line.Color = color
                line.Visible = true
            else
                line.Visible = false
            end
        end
        prevScreen, prevVis = curScreen, curVis
    end
end

local function collectHeldBallKeys()
    local held = {}
    for _, model in ipairs(Characters:GetChildren()) do
        local atts = model:FindFirstChild("Attributes")
        local holder = atts and atts:FindFirstChild("Basketball")
        if holder then
            local ok, ballPart = pcall(function() return holder.Value end)
            if ok and ballPart then
                local okA, addr = pcall(function() return ballPart.Address end)
                local key = (okA and addr) or ballPart
                held[key] = true
            end
        end
    end
    return held
end

-- Evaluates position and velocity along a fitted parabola at wall-clock time t
local function evalParabola(fit, t, g)
    local tau = t - fit.tRef
    local px = fit.x0 + fit.vx * tau
    local py = fit.y0 + fit.vy0 * tau - 0.5 * g * tau * tau
    local pz = fit.z0 + fit.vz * tau
    return Vector3.new(px, py, pz), Vector3.new(fit.vx, fit.vy0 - g * tau, fit.vz)
end

-- Fits an exact gravity-removed OLS parabola directly to sampled positions
local function fitParabolaOLS(samples, g)
    local function runFit(arr)
        local n = #arr
        if n < MIN_FIT_SAMPLES then return nil end
        local tRef = arr[1].t
        local span = arr[n].t - tRef
        if span < STAGE1_SPAN then return nil end

        local sT, sX, sU, sZ = 0, 0, 0, 0
        for i = 1, n do
            local dt = arr[i].t - tRef
            local p = arr[i].pos
            sT = sT + dt
            sX = sX + p.X
            sU = sU + (p.Y + 0.5 * g * dt * dt)
            sZ = sZ + p.Z
        end
        local mT, mX, mU, mZ = sT / n, sX / n, sU / n, sZ / n

        local sTT, sTX, sTU, sTZ = 0, 0, 0, 0
        for i = 1, n do
            local dt = arr[i].t - tRef
            local p = arr[i].pos
            local d = dt - mT
            local u = p.Y + 0.5 * g * dt * dt
            sTT = sTT + d * d
            sTX = sTX + d * (p.X - mX)
            sTU = sTU + d * (u - mU)
            sTZ = sTZ + d * (p.Z - mZ)
        end
        if sTT <= 1e-6 then return nil end

        local vx = sTX / sTT
        local vy0 = sTU / sTT
        local vz = sTZ / sTT
        local x0 = mX - vx * mT
        local y0 = mU - vy0 * mT
        local z0 = mZ - vz * mT

        local sumSq, firstErr = 0, 0
        for i = 1, n do
            local dt = arr[i].t - tRef
            local p = arr[i].pos
            local ex = p.X - (x0 + vx * dt)
            local ey = p.Y - (y0 + vy0 * dt - 0.5 * g * dt * dt)
            local ez = p.Z - (z0 + vz * dt)
            local e2 = ex * ex + ey * ey + ez * ez
            if i == 1 then
                firstErr = math.sqrt(e2)
            end
            sumSq = sumSq + e2
        end

        return {
            tRef = tRef,
            x0 = x0,
            y0 = y0,
            z0 = z0,
            vx = vx,
            vy0 = vy0,
            vz = vz,
            span = span,
            count = n,
            rms = math.sqrt(sumSq / n),
            firstErr = firstErr,
        }
    end

    local fit = runFit(samples)
    for _ = 1, 2 do
        if not fit or #samples < MIN_FIT_SAMPLES + 2 or fit.firstErr <= CORNER_TRIM_THRESH then
            break
        end
        table.remove(samples, 1)
        fit = runFit(samples)
    end
    return fit
end

-- Pure-position tracker: never reads noisy client AssemblyLinearVelocity,
-- detects real bounces from >= 0.50-stud parabola residuals across 2 samples.
local function updateBallSegment(key, pos, now, g)
    local st = ballTrack[key]
    if not st then
        st = {
            samples = { { t = now, pos = pos } },
            lastSampleAt = now,
            lastPos = pos,
            lastPosAt = now,
            segId = 1,
            bounceCount = 0,
            lastBounceY = 0,
            fit = nil,
            outlierCount = 0,
            estSpeed = 0,
            estVy = 0,
        }
        ballTrack[key] = st
        return st
    end

    local moved = (pos - st.lastPos).Magnitude
    if moved > 0.015 then
        st.lastPos = pos
        st.lastPosAt = now

        if now - st.lastSampleAt >= SAMPLE_INTERVAL then
            st.lastSampleAt = now

            if st.fit then
                local predPos = evalParabola(st.fit, now, g)
                if (pos - predPos).Magnitude > RESIDUAL_BOUNCE_THRESH then
                    st.outlierCount = st.outlierCount + 1
                    if st.outlierCount >= 2 then
                        st.samples = { { t = now, pos = pos } }
                        st.fit = nil
                        st.outlierCount = 0
                        st.segId = st.segId + 1
                        st.bounceCount = st.bounceCount + 1
                        st.lastBounceY = pos.Y
                    end
                    return st
                end
                st.outlierCount = 0
            end

            local samples = st.samples
            samples[#samples + 1] = { t = now, pos = pos }
            if #samples > MAX_SEG_SAMPLES then
                table.remove(samples, 1)
            end

            if #samples >= MIN_FIT_SAMPLES then
                local fit = fitParabolaOLS(samples, g)
                if fit then
                    st.fit = fit
                    local _, fVel = evalParabola(fit, now, g)
                    st.estSpeed = fVel.Magnitude
                    st.estVy = fVel.Y
                end
            end

            if not st.fit and #samples >= 2 then
                local first = samples[1]
                local newest = samples[#samples]
                local span = newest.t - first.t
                if span >= 0.035 then
                    local dp = newest.pos - first.pos
                    local vx = dp.X / span
                    local vz = dp.Z / span
                    local vy = (dp.Y / span) + 0.5 * g * span
                    st.estSpeed = math.sqrt(vx * vx + vy * vy + vz * vz)
                    st.estVy = vy
                end
            end
        end
    elseif now - st.lastPosAt > BALL_STALE_SEC then
        st.samples = { { t = now, pos = pos } }
        st.lastSampleAt = now
        st.fit = nil
        st.outlierCount = 0
        st.estSpeed = 0
        st.estVy = 0
        st.bounceCount = 0
    end

    return st
end

local function findActiveReboundBall(root, floorY, maxDist, g)
    local folder = game.Workspace:FindFirstChild("Basketballs")
    if not folder then return nil end

    local held = collectHeldBallKeys()
    local now = tick()
    local bestBall, bestPos, bestTrack, bestDist, bestIsShot, bestKey

    for _, b in ipairs(folder:GetChildren()) do
        local okAddr, addr = pcall(function() return b.Address end)
        local key = (okAddr and addr) or b
        if held[key] then
            trackedShotBalls[key] = nil
            ballTrack[key] = nil
        else
            local okP, pos = pcall(function() return b.Position end)
            if okP and pos then
                local dx = pos.X - root.Position.X
                local dz = pos.Z - root.Position.Z
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist <= maxDist then
                    local midShot = readAttr(b, "MidShot") == true
                    local putback = readAttr(b, "Putback") == true
                    local hitBoard = readAttr(b, "HitBackboard") == true
                    local st = updateBallSegment(key, pos, now, g)

                    local speed = st.estSpeed
                    local vy = st.estVy
                    if st.fit then
                        local _, fVel = evalParabola(st.fit, now, g)
                        speed = fVel.Magnitude
                        vy = fVel.Y
                    end

                    local heightAboveFloor = pos.Y - floorY
                    local movingAir = (speed > 1.5) and (heightAboveFloor > 1.2 or vy > 3.5 or midShot)
                    local postBounceWait = (reboundSmooth.key == key) and (not st.fit) and (now - st.lastPosAt <= 0.15) and (heightAboveFloor > 1.0)

                    if movingAir or postBounceWait then
                        local highArc = heightAboveFloor >= 6.0
                        if (midShot and (speed > 0.5 or heightAboveFloor > 1.2))
                            or ((putback or hitBoard or highArc) and speed > 1.5) then
                            trackedShotBalls[key] = now + 4.0
                        end

                        local latched = trackedShotBalls[key] and now <= trackedShotBalls[key]
                        if latched then
                            local score = dist
                            if reboundSmooth.key == key then
                                score = score - 40
                            end
                            if not bestDist or score < bestDist then
                                bestBall = b
                                bestPos = pos
                                bestTrack = st
                                bestDist = score
                                local bouncedHigh = (st.bounceCount >= 1 and st.lastBounceY > floorY + 5.0)
                                bestIsShot = midShot and not putback and not hitBoard and not bouncedHigh
                                bestKey = key
                            end
                        end
                    elseif trackedShotBalls[key] and speed <= 1.2 and heightAboveFloor <= 1.15 and now - st.lastPosAt > 0.12 then
                        trackedShotBalls[key] = nil
                    end
                end
            end
        end
    end

    return bestBall, bestPos, bestTrack, bestIsShot, bestKey
end

local function modeColorAndTag(mode)
    if mode == "REBOUND" then
        return COLOR_REBOUND, "REBOUND"
    elseif mode == "BANK" then
        return COLOR_BANK, "BANK"
    elseif mode == "RIM" then
        return COLOR_RIM, "RIM"
    elseif mode == "BANK_RIM" then
        return COLOR_RIM, "BANK/RIM"
    end
    return COLOR_SHOT, "SHOT"
end

local function classifyMode(isShot, rawBounces)
    if #rawBounces >= 2 then
        return "BANK_RIM"
    elseif #rawBounces == 1 then
        return (rawBounces[1].kind == "rim") and "RIM" or "BANK"
    elseif not isShot then
        return "REBOUND"
    end
    return "SHOT"
end

local function buildAbsBounces(rawBounces, now)
    local out = {}
    for i = 1, #rawBounces do
        local b = rawBounces[i]
        out[i] = {
            pos = b.pos,
            hitAtTick = now + b.t,
            kind = b.kind,
        }
    end
    return out
end

local function renderReboundOverlay(drawBallPos, landPos, bounces, landAtTick, mode, now, g)
    local tLand = math.max(0.02, landAtTick - now)
    local color, tag = modeColorAndTag(mode)
    local ringRadius = Options.ReboundRingRadius.Value

    -- 1. Outer 3D landing ring on court floor
    drawRing3D(reboundOuterLines, RING_OUTER_UNIT, landPos, ringRadius, color)

    -- 2. Shrinking inner 3D timing ring
    local frac = math.max(0.12, math.min(1.0, tLand / 1.4))
    drawRing3D(reboundInnerLines, RING_INNER_UNIT, landPos, ringRadius * frac, color)

    -- 3. Center dot at landing spot
    if reboundCenterDot then
        local cScreen, cVis = WorldToScreen(landPos)
        if cVis and cScreen then
            reboundCenterDot.Position = cScreen
            reboundCenterDot.Color = color
            reboundCenterDot.Visible = true
        else
            reboundCenterDot.Visible = false
        end
    end

    -- Collect active upcoming bounce points from wall-clock timestamps
    local activeBounces = {}
    if bounces then
        for i = 1, #bounces do
            local b = bounces[i]
            local bt = b.hitAtTick and (b.hitAtTick - now) or 0
            if bt > 0.03 and bt < tLand - 0.03 then
                activeBounces[#activeBounces + 1] = { pos = b.pos, t = bt, kind = b.kind }
            end
        end
    end

    -- 4. First bounce impact marker (on backboard or rim)
    if reboundBounceDot then
        local b1 = activeBounces[1]
        if b1 then
            local bScreen, bVis = WorldToScreen(b1.pos)
            if bVis and bScreen then
                reboundBounceDot.Position = bScreen
                reboundBounceDot.Color = (b1.kind == "rim") and COLOR_RIM or COLOR_BANK
                reboundBounceDot.Visible = true
            else
                reboundBounceDot.Visible = false
            end
        else
            reboundBounceDot.Visible = false
        end
    end

    -- 5. Smooth 3D multi-segment parabolic flight arc
    for i = 1, #reboundArcLines do
        reboundArcLines[i].Visible = false
    end
    if Toggles.ReboundArc.Value and drawBallPos then
        if #activeBounces >= 2 then
            local b1 = activeBounces[1]
            local b2 = activeBounces[2]
            local b1Color = (b1.kind == "rim") and COLOR_RIM or COLOR_BANK
            drawArcSegment(reboundArcLines, 1, 4, drawBallPos, b1.pos, b1.t, g, COLOR_SHOT)
            drawArcSegment(reboundArcLines, 5, 4, b1.pos, b2.pos, b2.t - b1.t, g, b1Color)
            drawArcSegment(reboundArcLines, 9, 4, b2.pos, landPos, tLand - b2.t, g, color)
        elseif #activeBounces == 1 then
            local b1 = activeBounces[1]
            drawArcSegment(reboundArcLines, 1, 6, drawBallPos, b1.pos, b1.t, g, COLOR_SHOT)
            drawArcSegment(reboundArcLines, 7, 6, b1.pos, landPos, tLand - b1.t, g, color)
        else
            drawArcSegment(reboundArcLines, 1, REBOUND_ARC_SEGS, drawBallPos, landPos, tLand, g, color)
        end
    end

    -- 6. Landing countdown label
    if reboundLabel then
        local lScreen, lVis = WorldToScreen(Vector3.new(landPos.X, landPos.Y + 0.45, landPos.Z))
        if lVis and lScreen then
            reboundLabel.Position = lScreen
            reboundLabel.Color = color
            reboundLabel.Text = string.format("%s  %.1fs", tag, tLand)
            reboundLabel.Visible = true
        else
            reboundLabel.Visible = false
        end
    end
end

local function predictFromFit(st, floorY, g, now)
    if not st or not st.fit then return nil end
    local fitPos, fitVel = evalParabola(st.fit, now, g)
    return predictTrajectory(fitPos, fitVel, floorY, g, now)
end

local function updateReboundHighlight()
    if not running or not Toggles.ReboundESP.Value then
        hideReboundDrawings()
        return
    end
    local char = liveChar()
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then
        hideReboundDrawings()
        return
    end

    -- Lock court floor height strictly when grounded unless player changed floor elevation > 1.0 stud
    if readAttr(char, "InAir") ~= true then
        local est = root.Position.Y - GROUND_OFFSET_FROM_HRP
        if not reboundFloorY or math.abs(est - reboundFloorY) > 1.0 then
            reboundFloorY = est
        end
    elseif not reboundFloorY then
        reboundFloorY = root.Position.Y - GROUND_OFFSET_FROM_HRP
    end
    local floorY = reboundFloorY
    local g = getGravity()
    local now = tick()

    local ballPart, pos, st, isShot, ballKey = findActiveReboundBall(root, floorY, Options.ReboundMaxDist.Value, g)
    if not ballPart or not st then
        if reboundSmooth.displayLandPos and reboundSmooth.landAtTick and now - reboundSmooth.lastValidAt <= COAST_GRACE_SEC then
            reboundSmooth.lastAt = now
            if ensureReboundDrawings() then
                renderReboundOverlay(reboundSmooth.visualBallPos, reboundSmooth.displayLandPos, reboundSmooth.bounces, reboundSmooth.landAtTick, reboundSmooth.mode, now, g)
            end
        else
            hideReboundDrawings()
        end
        return
    end

    if not ensureReboundDrawings() then return end

    local dt = reboundSmooth.lastAt > 0 and math.max(0.001, math.min(0.1, now - reboundSmooth.lastAt)) or 0.016
    reboundSmooth.lastAt = now

    if ballKey ~= reboundSmooth.key then
        if not st.fit or st.fit.span < STAGE1_SPAN or st.fit.rms > 0.35 then
            if reboundSmooth.displayLandPos and reboundSmooth.landAtTick and now - reboundSmooth.lastValidAt <= COAST_GRACE_SEC then
                renderReboundOverlay(reboundSmooth.visualBallPos, reboundSmooth.displayLandPos, reboundSmooth.bounces, reboundSmooth.landAtTick, reboundSmooth.mode, now, g)
            else
                hideReboundDrawings()
            end
            return
        end

        local rawLandPos, rawTLand, rawBounces = predictFromFit(st, floorY, g, now)
        if not rawLandPos or not rawTLand then
            hideReboundDrawings()
            return
        end

        reboundSmooth.lastValidAt = now
        reboundSmooth.key = ballKey
        reboundSmooth.segId = st.segId
        reboundSmooth.stage = 1
        reboundSmooth.targetLandPos = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
        reboundSmooth.displayLandPos = reboundSmooth.targetLandPos
        reboundSmooth.easeRate = 10
        reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
        reboundSmooth.landAtTick = now + rawTLand
        reboundSmooth.mode = classifyMode(isShot, rawBounces)
        reboundSmooth.visualBallPos = nil
    else
        reboundSmooth.lastValidAt = now
        if st.segId ~= reboundSmooth.segId then
            reboundSmooth.segId = st.segId
            reboundSmooth.stage = 0
        end

        if reboundSmooth.stage == 0 and st.fit and st.fit.span >= STAGE1_SPAN and st.fit.rms <= 0.35 then
            local rawLandPos, rawTLand, rawBounces = predictFromFit(st, floorY, g, now)
            if rawLandPos and rawTLand then
                local target = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                reboundSmooth.targetLandPos = target
                if not reboundSmooth.displayLandPos then
                    reboundSmooth.displayLandPos = target
                end
                reboundSmooth.easeRate = 10
                reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                reboundSmooth.landAtTick = now + rawTLand
                reboundSmooth.mode = classifyMode(isShot, rawBounces)
                reboundSmooth.stage = 1
            end
        elseif reboundSmooth.stage == 1 and st.fit and st.fit.span >= STAGE2_SPAN and st.fit.rms <= 0.30 then
            reboundSmooth.stage = 2
            local rawLandPos, rawTLand, rawBounces = predictFromFit(st, floorY, g, now)
            if rawLandPos and rawTLand and reboundSmooth.targetLandPos then
                local dx = rawLandPos.X - reboundSmooth.targetLandPos.X
                local dz = rawLandPos.Z - reboundSmooth.targetLandPos.Z
                local flatDist = math.sqrt(dx * dx + dz * dz)
                local newMode = classifyMode(isShot, rawBounces)
                if flatDist > STAGE2_MOVE_THRESH or (newMode ~= reboundSmooth.mode and flatDist > STAGE2_MODE_THRESH) then
                    reboundSmooth.targetLandPos = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                    reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                    reboundSmooth.landAtTick = now + rawTLand
                    reboundSmooth.mode = newMode
                    reboundSmooth.easeRate = 8
                end
            end
        elseif reboundSmooth.stage == 2 and st.fit and st.fit.span >= STAGE3_SPAN and st.fit.rms <= 0.25 then
            reboundSmooth.stage = 3
            local rawLandPos, rawTLand, rawBounces = predictFromFit(st, floorY, g, now)
            if rawLandPos and rawTLand and reboundSmooth.targetLandPos then
                local dx = rawLandPos.X - reboundSmooth.targetLandPos.X
                local dz = rawLandPos.Z - reboundSmooth.targetLandPos.Z
                local flatDist = math.sqrt(dx * dx + dz * dz)
                if flatDist > STAGE3_MOVE_THRESH then
                    reboundSmooth.targetLandPos = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                    reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                    reboundSmooth.landAtTick = now + rawTLand
                    reboundSmooth.mode = classifyMode(isShot, rawBounces)
                    reboundSmooth.easeRate = 8
                end
            end
        end

        if not isShot and reboundSmooth.mode == "SHOT" then
            reboundSmooth.mode = "REBOUND"
        end
    end

    if not reboundSmooth.displayLandPos or not reboundSmooth.landAtTick then
        return
    end

    -- Framerate-independent ease to hard-locked target (exact equality once settled <= 0.04 studs)
    local cur = reboundSmooth.displayLandPos
    local tgt = reboundSmooth.targetLandPos
    local dx = tgt.X - cur.X
    local dz = tgt.Z - cur.Z
    local dist = math.sqrt(dx * dx + dz * dz)
    if dist <= 0.04 then
        reboundSmooth.displayLandPos = Vector3.new(tgt.X, floorY + 0.08, tgt.Z)
    else
        local alpha = 1 - math.exp(-reboundSmooth.easeRate * dt)
        reboundSmooth.displayLandPos = Vector3.new(cur.X + dx * alpha, floorY + 0.08, cur.Z + dz * alpha)
    end

    -- Smoothly follow exact fitted parabola at current frame for stutter-free arc start
    local targetBallPos = st.fit and (evalParabola(st.fit, now, g)) or pos
    if not reboundSmooth.visualBallPos or (targetBallPos - reboundSmooth.visualBallPos).Magnitude > 6.0 then
        reboundSmooth.visualBallPos = targetBallPos
    else
        local vAlpha = 1 - math.exp(-24 * dt)
        local vb = reboundSmooth.visualBallPos
        reboundSmooth.visualBallPos = Vector3.new(
            vb.X + (targetBallPos.X - vb.X) * vAlpha,
            vb.Y + (targetBallPos.Y - vb.Y) * vAlpha,
            vb.Z + (targetBallPos.Z - vb.Z) * vAlpha
        )
    end

    if Toggles.DebugGreen.Value and now - lastReboundDebugAt > 0.75 then
        lastReboundDebugAt = now
        local spanVal = st.fit and st.fit.span or 0
        local rmsVal = st.fit and st.fit.rms or 0
        print(string.format("[Rebound] %s seg=%d stg=%d span=%.2f rms=%.3f h=%.1f t=%.2fs b=%d hoops=%d",
            reboundSmooth.mode,
            reboundSmooth.segId,
            reboundSmooth.stage,
            spanVal,
            rmsVal,
            pos.Y - floorY,
            math.max(0.02, reboundSmooth.landAtTick - now),
            #reboundSmooth.bounces,
            #cachedHoops))
    end

    renderReboundOverlay(
        reboundSmooth.visualBallPos,
        reboundSmooth.displayLandPos,
        reboundSmooth.bounces,
        reboundSmooth.landAtTick,
        reboundSmooth.mode,
        now,
        g
    )
end

local reboundRenderConn
pcall(function()
    local runService = game:GetService("RunService")
    reboundRenderConn = runService.RenderStepped:Connect(function()
        if running then
            local ok, err = pcall(updateReboundHighlight)
            if not ok and Toggles.DebugGreen.Value and tick() - lastReboundDebugAt > 3 then
                lastReboundDebugAt = tick()
                warn("[Rebound] error: " .. tostring(err))
            end
        end
    end)
end)

if not reboundRenderConn then
    task.spawn(function()
        while running do
            pcall(updateReboundHighlight)
            task.wait(0.016)
        end
    end)
end

Library:OnUnload(function()
    running = false
    Toggles.Green:Set(false)
    Toggles.Boost:Set(false)
    Toggles.AutoGuard:Set(false)
    Toggles.AutoBumpSteal:Set(false)
    Toggles.ReboundESP:Set(false)
    if reboundRenderConn then
        pcall(function() reboundRenderConn:Disconnect() end)
        reboundRenderConn = nil
    end
    destroyReboundDrawings()
    clearBumpState()
    if bumpStealPressed then
        keyrelease(82)
        bumpStealPressed = false
    end
    stopGuard()
    session = nil
    keyLocked[69] = false
    keyLocked[32] = false
    keyUpSince[69] = nil
    keyUpSince[32] = nil
    clearBoost()
end)

EssentialsManager:SetLibrary(Library)
EssentialsManager:BuildSection(Tabs.UISettings)

ThemeManager:SetLibrary(Library)
ThemeManager:ApplyToTab(Tabs.UISettings)

SaveManager:SetLibrary(Library)
SaveManager:SetIgnoreIndexes({ "SaveManager", "EssentialsManager", "ThemeManager" })
SaveManager:BuildConfigSection(Tabs.UISettings)