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
    Tooltip = "Higher = release later, closer to the end of the meter",
})

Auto:AddSlider("FreeThrowPercent", {
    Text = "Free Throw %",
    Default = 94,
    Min = 50,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
    Tooltip = "Release % used automatically on slow Free Throws (works even with Auto Ping OFF)",
})

Auto:AddToggle("AutoPing", {
    Text = "Auto Ping",
    Default = true,
    Tooltip = "Only adapts when ping is over 100ms (<=100ms stays locked to exact Release % / Free Throw %)",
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

Auto:AddDivider()

Auto:AddToggle("AutoPassSteal", {
    Text = "Auto Pass Steal",
    Default = false,
    Tooltip = "Automatically presses R to intercept opponent passes entering your lane (ignores teammate passes)",
}):AddKeyPicker("AutoPassStealKey", {
    Mode = "Toggle",
    Text = "Auto Pass Steal",
    Popup = { "Toggle" },
})

Auto:AddToggle("PassStealRequireGuard", {
    Text = "Pass Require Guard (G)",
    Default = false,
    Tooltip = "Only auto-intercept opponent passes while guarding (holding G)",
})

Auto:AddSlider("PassStealRange", {
    Text = "Pass Lane Range",
    Default = 5.0,
    Min = 2.0,
    Max = 10.0,
    Rounding = 1,
    Suffix = " studs",
    Tooltip = "Maximum horizontal distance from the pass path to trigger R (tune to your Steal rating / Lurker badge)",
})

Auto:AddSlider("PassStealMaxHeight", {
    Text = "Pass Max Over Head",
    Default = 0.5,
    Min = -1.0,
    Max = 3.0,
    Rounding = 1,
    Suffix = " studs",
    Tooltip = "Max height above the top of your head to attempt a pass steal (0.0 = top of head, lower = chest-level only)",
})

Auto:AddSlider("PassStealLead", {
    Text = "Pass Timing Lead",
    Default = 160,
    Min = 0,
    Max = 260,
    Rounding = 0,
    Suffix = " ms",
    Tooltip = "How early before the pass reaches your body to press R (live ping is added automatically; ~160ms hits clean catch)",
})

Auto:AddSlider("PassStealCooldown", {
    Text = "Pass Steal Cooldown",
    Default = 0.75,
    Min = 0.2,
    Max = 3.0,
    Rounding = 2,
    Suffix = " s",
    Tooltip = "Minimum time between automatic pass-steal R presses",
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

local Meter = {
    defaultProfile = { start = 0.00, peak = 1.00, axis = "-y" }, -- "None" and standard -Y meters
    horizProfile = { start = 0.00, peak = 0.93, axis = "+x" },   -- fallback for rot=0 horizontal meters
    profiles = {
        VerticalMeter = { start = 0.25, peak = 1.49, axis = "-y" }, -- rot=-50 visual tilt, fills along -Y
        FunnelMeter   = { start = 0.00, peak = 1.00, axis = "-y" },
        Funnel2Meter  = { start = 0.00, peak = 1.00, axis = "-y" },
        PillMeter     = { start = 0.00, peak = 1.00, axis = "-y" },
        ArrowMeter    = { start = 0.00, peak = 1.00, axis = "-y" },
        BatMeter      = { start = 0.00, peak = 1.00, axis = "-y" },
        RocketMeter   = { start = 0.00, peak = 0.93, axis = "-y" },
        HoopMeter     = { start = 0.00, peak = 1.00, axis = "+y" },
        TubeMeter     = { start = 0.00, peak = 0.93, axis = "+x" },
        DiamondMeter  = { start = 0.00, peak = 0.93, axis = "+x" },
        RobloxMeter   = { start = 0.00, peak = 0.93, axis = "+x" },
    },
    hrpNames = { "VerticalMeter", "FunnelMeter", "Funnel2Meter", "PillMeter", "ArrowMeter", "BatMeter", "RocketMeter" },
    headNames = { "TubeMeter", "DiamondMeter", "HoopMeter", "RobloxMeter" },
    keyX = "x",
    keyY = "y",
    cachedChar = nil,
    cachedGuis = {},
}

local AUTO_PING_REF_RATE = 2.35  -- normal jumpshot normalized fill rate (spans/sec)
local AUTO_PING_ACTIVE_MS = 100  -- only adapt Auto Ping when smoothed ping > 100ms (<= 100ms stays locked to Release % / Free Throw %)
local AUTO_PING_BASE_MS = 45     -- exact baseline RTT (45ms) so Release% - v*(ping - 45ms) lands server meter at ~98.9% for any ping > 100ms
local AUTO_PING_SCALE = 1.00     -- RTT compensation factor above the normal-ping deadzone
local FREE_THROW_MAX_RATE = 1.45 -- normalized fill rate (spans/sec) below which a shot is treated as a Free Throw

local Players = game:GetService("Players")
local Workspace = game.Workspace
local LocalPlayer = Players.LocalPlayer
local LocalPlayerName = LocalPlayer.Name
local Characters = Workspace:WaitForChild("Characters")

-- Shared zero-closure accessors for hot-loop pcall calls (avoids per-frame GC churn)
local function _getAttr(obj, name) return obj:GetAttribute(name) end
local function _getPos(obj) return obj.Position end
local function _getSize(obj) return obj.Size end
local function _getVel(obj) return obj.AssemblyLinearVelocity end
local function _getAddr(obj) return obj.Address end
local function _getVal(obj) return obj.Value end
local function _getIdx(obj, k) return obj[k] end
local function _getGravity() return Workspace.Gravity end
local function _removeDrawing(obj) obj:Remove() end

local function readAttr(model, name)
    if not model then return nil end
    local ok, value = pcall(_getAttr, model, name)
    if ok then return value end
end

local cachedLocalChar = nil
local cachedLocalRoot = nil
local cachedLocalAtts = nil
local lastLocalCharAt = 0

local function liveCharAndRoot(now)
    now = now or tick()
    if cachedLocalChar and cachedLocalRoot and (now - lastLocalCharAt < 0.25) then
        return cachedLocalChar, cachedLocalRoot, cachedLocalAtts
    end
    lastLocalCharAt = now
    local ch = Characters:FindFirstChild(LocalPlayerName)
    if not ch then
        cachedLocalChar = nil
        cachedLocalRoot = nil
        cachedLocalAtts = nil
        return nil, nil, nil
    end
    if ch ~= cachedLocalChar or not cachedLocalRoot or not cachedLocalAtts then
        cachedLocalChar = ch
        cachedLocalRoot = ch:FindFirstChild("HumanoidRootPart")
        cachedLocalAtts = ch:FindFirstChild("Attributes")
    else
        local okP = pcall(_getPos, cachedLocalRoot)
        if not okP then
            cachedLocalRoot = ch:FindFirstChild("HumanoidRootPart")
            cachedLocalAtts = ch:FindFirstChild("Attributes")
        end
    end
    return cachedLocalChar, cachedLocalRoot, cachedLocalAtts
end

local function liveChar(now)
    local ch = liveCharAndRoot(now)
    return ch
end

local cachedChars = {}
local lastCharsScanAt = 0
local charCache = {} -- [model] = { name, root, atts, checkedAt }

local function getCachedCharacters(now)
    if #cachedChars == 0 or now - lastCharsScanAt >= 0.50 then
        lastCharsScanAt = now
        cachedChars = Characters:GetChildren()
    end
    return cachedChars
end

local function getCharParts(model, now)
    local entry = charCache[model]
    if not entry then
        entry = {
            name = model.Name,
            root = model:FindFirstChild("HumanoidRootPart"),
            atts = model:FindFirstChild("Attributes"),
            checkedAt = now,
        }
        charCache[model] = entry
    elseif (not entry.root or not entry.atts) and (now - entry.checkedAt >= 0.50) then
        entry.checkedAt = now
        if not entry.root then entry.root = model:FindFirstChild("HumanoidRootPart") end
        if not entry.atts then entry.atts = model:FindFirstChild("Attributes") end
    end
    return entry
end

local function wasdDirection()
    local forward = (iskeypressed(87) and 1 or 0) - (iskeypressed(83) and 1 or 0)
    local right = (iskeypressed(68) and 1 or 0) - (iskeypressed(65) and 1 or 0)
    if forward == 0 and right == 0 then return end
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local cf = camera.CFrame
    local look = cf.LookVector
    local side = cf.RightVector
    local direction = Vector3.new(look.X * forward + side.X * right, 0, look.Z * forward + side.Z * right)
    if direction.Magnitude <= 0 then return end
    return direction.Unit
end

-- meterOffset uses lowercase .x/.y in Matcha (with uppercase fallback),
-- and meterRotation determines the fill axis and direction for each meter.
local function readMeterOffset(offset)
    if offset == nil then return end
    local okX, mx = pcall(_getIdx, offset, Meter.keyX)
    if not (okX and type(mx) == "number") then
        local altX = (Meter.keyX == "x") and "X" or "x"
        okX, mx = pcall(_getIdx, offset, altX)
        if not (okX and type(mx) == "number") then return end
        Meter.keyX = altX
    end
    local okY, my = pcall(_getIdx, offset, Meter.keyY)
    if not (okY and type(my) == "number") then
        local altY = (Meter.keyY == "y") and "Y" or "y"
        okY, my = pcall(_getIdx, offset, altY)
        if not (okY and type(my) == "number") then return end
        Meter.keyY = altY
    end
    return mx, my
end

local function meterAxis(rot, explicitAxis)
    if explicitAxis then return explicitAxis end
    local r = ((rot or 270) % 360 + 360) % 360
    if r >= 315 or r < 45 then return "+x" end
    if r >= 45 and r < 135 then return "+y" end
    if r >= 135 and r < 225 then return "-x" end
    return "-y"
end

local function projectMeter(mx, my, axis)
    if axis == "-y" then return -my end
    if axis == "+y" then return my end
    if axis == "+x" then return mx end
    if axis == "-x" then return -mx end
    return -my
end

local function findActiveMeter(char)
    if not char then return nil end
    if Meter.cachedChar ~= char or #Meter.cachedGuis == 0 then
        local guis = {}
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            for i = 1, #Meter.hrpNames do
                local name = Meter.hrpNames[i]
                local gui = hrp:FindFirstChild(name)
                if gui then guis[#guis + 1] = { name = name, gui = gui } end
            end
        end
        local head = char:FindFirstChild("Head")
        if head then
            for i = 1, #Meter.headNames do
                local name = Meter.headNames[i]
                local gui = head:FindFirstChild(name)
                if gui then guis[#guis + 1] = { name = name, gui = gui } end
            end
        end
        Meter.cachedChar = char
        Meter.cachedGuis = guis
    end
    local guis = Meter.cachedGuis
    for i = 1, #guis do
        local entry = guis[i]
        if readAttr(entry.gui, "Active") == true then
            return entry.name
        end
    end
    return nil
end

-- The meter Billboards are always present on the character, so the
-- charge value itself is the only thing worth reading per tick.
local function ball(char, atts)
    if not char then
        char, _, atts = liveCharAndRoot()
    end
    if not char then return end
    local a = atts or char:FindFirstChild("Attributes")
    if not (a and a:FindFirstChild("Basketball")) then return end
    local mx, my = readMeterOffset(readAttr(char, "meterOffset"))
    if not mx then return end
    local rot = readAttr(char, "meterRotation")
    if type(rot) ~= "number" then rot = 270 end
    return mx, my, rot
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
local bumpTargetAtts = nil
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

local function hasBall(char, atts)
    local a = atts or (char and char:FindFirstChild("Attributes"))
    return a and a:FindFirstChild("Basketball") ~= nil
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

local function findClosestEnemyBallHandler(char, root, maxDist, now)
    local myTeam = readAttr(char, "Team")
    local bestDist, bestModel, bestRoot, bestAtts
    local chars = getCachedCharacters(now)
    for i = 1, #chars do
        local model = chars[i]
        local entry = getCharParts(model, now)
        if entry.name ~= LocalPlayerName and hasBall(model, entry.atts) then
            local theirTeam = readAttr(model, "Team")
            local enemy = (myTeam == nil or myTeam == 0) or theirTeam ~= myTeam
            if enemy and entry.root then
                local okPos, hPos = pcall(_getPos, entry.root)
                if okPos and hPos then
                    local dy = math.abs(hPos.Y - root.Position.Y)
                    if dy <= 4.5 then
                        local dx = hPos.X - root.Position.X
                        local dz = hPos.Z - root.Position.Z
                        local dist = math.sqrt(dx * dx + dz * dz)
                        if dist <= maxDist and (not bestDist or dist < bestDist) then
                            bestDist, bestModel, bestRoot, bestAtts = dist, model, entry.root, entry.atts
                        end
                    end
                else
                    entry.root = nil
                end
            end
        end
    end
    return bestDist, bestModel, bestRoot, bestAtts
end

local function clearBumpState()
    bumpArmedUntil = 0
    bumpDetectedAt = 0
    bumpTargetModel = nil
    bumpTargetAtts = nil
    bumpReason = nil
end

local function detectBump(char, root, enemyDist, enemyModel, enemyRoot, holdingG)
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
            local toEnemy = Vector3.new(enemyRoot.Position.X - root.Position.X, 0, enemyRoot.Position.Z - root.Position.Z)
            local pushingIn = false
            local drivenIntoMe = false
            if toEnemy.Magnitude > 0.05 then
                local toEnemyUnit = toEnemy.Unit
                local input = wasdDirection()
                if input and input:Dot(toEnemyUnit) > 0.1 then
                    pushingIn = true
                end
                local okV, hVel = pcall(_getVel, enemyRoot)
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
    local now = tick()
    local char, root, atts = liveCharAndRoot(now)
    if not root or hasBall(char, atts) then
        clearBumpState()
        return
    end

    local holdingG = iskeypressed(71) or (readAttr(char, "HoldingG") == true)
    if Toggles.BumpRequireGuard.Value and not holdingG then
        freshBumpAnim(char)
        clearBumpState()
        return
    end

    -- Keep anim tracker synced even when unfocused or on cooldown
    local maxDetect = math.max(6.5, Options.BumpRange.Value + 1.5)
    local enemyDist, enemyModel, enemyRoot, enemyAtts = findClosestEnemyBallHandler(char, root, maxDetect, now)
    if not enemyModel then
        freshBumpAnim(char)
        clearBumpState()
        return
    end

    local reason = detectBump(char, root, enemyDist, enemyModel, enemyRoot, holdingG)
    if reason then
        if now > bumpArmedUntil or bumpTargetModel ~= enemyModel then
            bumpDetectedAt = now
            if Toggles.DebugGreen.Value then
                print(string.format("[BumpSteal] bump (%s) dist=%.2f myAction=%s theirAction=%s debounce=%s",
                    reason, enemyDist, tostring(readAttr(char, "Action")), tostring(readAttr(enemyModel, "Action")), tostring(readAttr(char, "Debounce"))))
            end
        end
        bumpTargetModel = enemyModel
        bumpTargetAtts = enemyAtts
        bumpReason = reason
        bumpArmedUntil = now + 0.5
    end

    if now > bumpArmedUntil or not bumpTargetModel then return end
    if not hasBall(bumpTargetModel, bumpTargetAtts) then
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
    if not GetPingValue then return 0 end
    local ok, v = pcall(GetPingValue)
    if not (ok and type(v) == "number") then return 0 end
    return v
end

local PingTracker = {
    samples = {},
    sorted = {},
    idx = 0,
    count = 0,
    lastAt = 0,
    value = 0,
}

local function smoothPingMs(now)
    now = now or tick()
    if PingTracker.count > 0 and (now - PingTracker.lastAt) < 0.25 then
        return PingTracker.value
    end
    PingTracker.lastAt = now
    local raw = pingMs()
    if raw <= 0 then
        return PingTracker.count > 0 and PingTracker.value or 0
    end
    PingTracker.idx = (PingTracker.idx % 9) + 1
    PingTracker.samples[PingTracker.idx] = raw
    if PingTracker.count < 9 then PingTracker.count = PingTracker.count + 1 end
    local n = PingTracker.count
    local sorted = PingTracker.sorted
    for i = 1, n do sorted[i] = PingTracker.samples[i] end
    for i = 2, n do
        local key = sorted[i]
        local j = i - 1
        while j >= 1 and sorted[j] > key do
            sorted[j + 1] = sorted[j]
            j = j - 1
        end
        sorted[j + 1] = key
    end
    PingTracker.value = sorted[math.floor((n + 1) / 2)]
    return PingTracker.value
end

local function isFreeThrowChar(char)
    if not char then return false end
    local action = readAttr(char, "Action")
    if type(action) == "string" and string.find(string.lower(action), "freethrow", 1, true) then
        return true
    end
    local anim = readAttr(char, "BaseAnimation")
    if type(anim) == "string" and string.find(string.lower(anim), "freethrow", 1, true) then
        return true
    end
    return false
end

local function extraPingLeadSec(ping)
    if type(ping) ~= "number" or ping <= AUTO_PING_ACTIVE_MS then return 0 end
    return AUTO_PING_SCALE * (ping - AUTO_PING_BASE_MS) / 1000
end

local function releaseThreshold(ping, profile, isFreeThrow)
    local prof = profile or Meter.defaultProfile
    local span = math.abs(prof.peak - prof.start)
    local basePct = (isFreeThrow and Options.FreeThrowPercent.Value or Options.Percent.Value) / 100
    if not Toggles.AutoPing.Value then
        return prof.start + span * basePct
    end
    local targetPct = basePct - (Options.PingCompensator.Value / 100)
    local extraSec = extraPingLeadSec(ping)
    local rate = isFreeThrow and 1.05 or AUTO_PING_REF_RATE
    local thresh = prof.start + span * (targetPct - rate * extraSec)
    local minT = prof.start + span * 0.08
    local maxT = prof.peak - span * 0.01
    if thresh < minT then return minT end
    if thresh > maxT then return maxT end
    return thresh
end

local function computeAutoThreshold(s)
    local prof = s.profile
    local span = s.span
    local basePct = (s.isFreeThrow and Options.FreeThrowPercent.Value or Options.Percent.Value) / 100
    if not Toggles.AutoPing.Value then
        return prof.start + span * basePct
    end
    local targetPct = basePct - (Options.PingCompensator.Value / 100)
    local extraSec = s.extraPingSec or 0
    if extraSec <= 0 then
        local thresh = prof.start + span * targetPct
        local minT = prof.start + span * 0.08
        local maxT = prof.peak - span * 0.01
        if thresh < minT then return minT end
        if thresh > maxT then return maxT end
        return thresh
    end
    local normRate
    if s.olsReady and span > 1e-5 then
        local rawNorm = s.olsVel / span
        if s.isFreeThrow then
            normRate = math.max(0.75, math.min(1.40, rawNorm))
        elseif s.rampN >= 5 and s.rampStartAt and s.lastChangeAt and (s.lastChangeAt - s.rampStartAt) >= 0.11 then
            normRate = math.max(2.05, math.min(2.65, 0.25 * rawNorm + 0.75 * AUTO_PING_REF_RATE))
        else
            normRate = AUTO_PING_REF_RATE
        end
    else
        normRate = s.isFreeThrow and 1.05 or AUTO_PING_REF_RATE
    end
    local thresh = prof.start + span * (targetPct - normRate * extraSec)
    local minT = prof.start + span * 0.08
    local maxT = prof.peak - span * 0.01
    if thresh < minT then return minT end
    if thresh > maxT then return maxT end
    return thresh
end

------------------------------------------------------------------
-- Shot engine (Auto Green)
------------------------------------------------------------------

-- The hopstep uses the same E key and can briefly blip the meter, but
-- the game leaves Action as Dribbling/Gathering for it. Only these
-- Action values mean a genuine shot is charging.
local SHOT_ACTIONS = { "shooting", "dunking", "layup", "clutch", "finish", "reverse", "freethrow", "throw" }

local function isShotAction()
    local char = liveChar()
    if not char then return false end
    local action = readAttr(char, "Action")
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

local function resetRamp(s, p, now)
    s.rampStartAt = now
    s.rampN = 1
    s.rampST = 0
    s.rampSP = p
    s.rampSTT = 0
    s.rampSTP = 0
    s.olsVel = 0
    s.olsReady = false
    s.velocity = 0
    s.previousChangeP = p
    s.previousChangeAt = now
    s.lastChangeAt = now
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
    local ch, _, atts = liveCharAndRoot(now)
    local ping = smoothPingMs(now)
    local activeName = findActiveMeter(ch)
    local profile = (activeName and Meter.profiles[activeName]) or Meter.defaultProfile
    local isFT = isFreeThrowChar(ch)
    local extraSec = Toggles.AutoPing.Value and extraPingLeadSec(ping) or 0
    if Toggles.DebugGreen.Value then
        print(string.format("[Green] session start key=%d meter=%s ping=%.0fms ft=%s", key, activeName or "None", ping, tostring(isFT)))
    end
    session = {
        key = key,
        char = ch,
        atts = atts,
        ping = ping,
        extraPingSec = extraSec,
        isFreeThrow = isFT,
        lastFtCheckAt = now,
        meterName = activeName,
        profile = profile,
        lastMeterCheckAt = now,
        startedAt = now,
        released = false,
        moving = false,
        sawBelow = false,
        lastP = nil,
        lastAxis = nil,
        lastChangeAt = nil,
        previousChangeP = nil,
        previousChangeAt = nil,
        sampleAt = nil,
        rampStartAt = nil,
        rampN = 0,
        rampST = 0,
        rampSP = 0,
        rampSTT = 0,
        rampSTP = 0,
        olsVel = 0,
        olsReady = false,
        velocity = 0,
        threshold = releaseThreshold(ping, profile, isFT),
        span = math.abs(profile.peak - profile.start),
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

    if not s.meterName and now - s.lastMeterCheckAt >= 0.015 then
        s.lastMeterCheckAt = now
        local activeName = findActiveMeter(s.char)
        if activeName then
            s.meterName = activeName
            local prof = Meter.profiles[activeName] or Meter.defaultProfile
            if prof ~= s.profile then
                s.profile = prof
                s.threshold = releaseThreshold(s.ping, prof, s.isFreeThrow)
                s.span = math.abs(prof.peak - prof.start)
            end
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] active meter=%s threshold=%.4f", activeName, s.threshold))
            end
        end
    end

    if not s.isFreeThrow and now - s.lastFtCheckAt >= 0.015 then
        s.lastFtCheckAt = now
        if isFreeThrowChar(s.char) then
            s.isFreeThrow = true
            s.threshold = computeAutoThreshold(s)
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] FreeThrow detected (attr) threshold=%.4f", s.threshold))
            end
        end
    end

    local mx, my, rot = ball(s.char, s.atts)

    if mx == nil then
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

    if not s.meterName then
        local inferred = nil
        if rot == -50 then
            inferred = Meter.profiles.VerticalMeter
        elseif rot == 90 or rot == -270 then
            inferred = Meter.profiles.HoopMeter
        elseif rot == 0 or rot == 360 then
            inferred = Meter.horizProfile
        elseif rot == 270 or rot == -90 then
            inferred = Meter.defaultProfile
        end
        if inferred and inferred ~= s.profile then
            s.profile = inferred
            s.threshold = releaseThreshold(s.ping, inferred, s.isFreeThrow)
            s.span = math.abs(inferred.peak - inferred.start)
        end
    end

    local axis = meterAxis(rot, (s.meterName and Meter.profiles[s.meterName]) and s.profile.axis or nil)
    local p = projectMeter(mx, my, axis)

    local axisChanged = s.lastAxis ~= nil and axis ~= s.lastAxis
    s.lastAxis = axis

    local previous = s.lastP
    s.lastP = p

    if not s.moving then
        if Toggles.AutoPing.Value then
            if p < s.profile.start + s.span * 0.25 then s.sawBelow = true end
        elseif p < s.threshold then
            s.sawBelow = true
        end
    end

    if axisChanged then
        resetRamp(s, p, now)
        previous = nil
    end

    if not s.moving then
        if previous and math.abs(p - previous) > 0.0005 then
            s.moving = true
            resetRamp(s, p, now)
            if p < s.profile.start + s.span * 0.50 and p < s.threshold then
                s.sawBelow = true
            end
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] meter moving (%s rot=%d ping=%.0fms) at p=%.4f threshold=%.4f",
                    s.meterName or "None", rot, s.ping, p, s.threshold))
            end
        end
        return
    end

    if previous and math.abs(p - previous) > 0.0005 then
        if p < previous - 0.04 then
            -- Meter jumped back to start for a new shot; reset ramp cleanly
            resetRamp(s, p, now)
        else
            s.lastChangeAt = now
            if p > previous and s.rampStartAt then
                local t = now - s.rampStartAt
                s.rampN = s.rampN + 1
                s.rampST = s.rampST + t
                s.rampSP = s.rampSP + p
                s.rampSTT = s.rampSTT + t * t
                s.rampSTP = s.rampSTP + t * p
                local denom = s.rampN * s.rampSTT - s.rampST * s.rampST
                if s.rampN >= 4 and t >= 0.065 and denom > 1e-7 then
                    local slope = (s.rampN * s.rampSTP - s.rampST * s.rampSP) / denom
                    if slope > 0 then
                        s.olsVel = math.max(s.span * 0.25, math.min(s.span * 5.0, slope))
                        s.olsReady = true
                        s.velocity = s.olsVel
                    end
                end
            end
            if not s.olsReady then
                local interval = s.previousChangeAt and (now - s.previousChangeAt) or 0
                if interval >= 0.012 then
                    s.velocity = (p - s.previousChangeP) / interval
                    s.previousChangeP = p
                    s.previousChangeAt = now
                end
            end
        end
    end

    if not s.isFreeThrow and s.olsReady and s.rampStartAt and s.rampN >= 5 and (now - s.rampStartAt) >= 0.16 then
        if (s.olsVel / s.span) <= FREE_THROW_MAX_RATE then
            s.isFreeThrow = true
            s.threshold = computeAutoThreshold(s)
            if Toggles.DebugGreen.Value then
                print(string.format("[Green] FreeThrow detected (slow rate=%.2f/s) threshold=%.4f", s.olsVel / s.span, s.threshold))
            end
        end
    end

    if Toggles.AutoPing.Value and s.olsReady and s.extraPingSec > 0 then
        s.threshold = computeAutoThreshold(s)
    end
    if p < s.threshold then s.sawBelow = true end

    local quietFor = now - (s.lastChangeAt or now)
    local span = s.span

    if Toggles.Green.Value and not s.released and elapsed >= 0.18 then
        -- The attribute arrives in network steps, so the sample we are
        -- looking at is already up to one step old. Extrapolate by the
        -- measured velocity before deciding, which removes the
        -- systematic lateness a low-FPS machine would otherwise have.
        local vel = s.olsReady and s.olsVel or math.max(0, math.min(span * 3.5, s.velocity))
        local ascending = vel > 0
        local horizon = math.min(quietFor, 0.06) + math.min(sampleInterval, 0.05) * 0.5 + Options.ReleaseLead.Value / 1000
        local projected = p + vel * horizon
        if ascending and projected > p + span * 0.12 then
            projected = p + span * 0.12
        end

        local needOls = Toggles.AutoPing.Value and (s.extraPingSec > 0)
        local canAutoRelease = (not needOls) or s.sawBelow or s.olsReady or (p >= s.profile.peak - span * 0.04)
        local crossed = canAutoRelease and (p >= s.threshold)
        local willCross = canAutoRelease and ascending and (projected >= s.threshold)

        if (crossed or willCross) and (s.sawBelow or ascending) then
            s.released = true
            lockKeyAfterGreen(s.key)
            keyrelease(s.key)
            if Toggles.DebugGreen.Value then
                local pct = (s.threshold - s.profile.start) / span * 100
                print(string.format("[Green] release meter=%s rot=%d ping=%.0fms ft=%s p=%.4f projected=%.4f threshold=%.4f (%.0f%%) v=%.2f late=%.0fms",
                    s.meterName or "None", rot, s.ping, tostring(s.isFreeThrow), p, projected, s.threshold, pct, vel, quietFor * 1000))
            end
            endSession()
            return
        end

        -- The fill went past the window but the sample that crossed it
        -- was dropped. Release anyway rather than leave it charging.
        if quietFor >= 0.15 and p >= s.threshold - span * 0.05 then
            s.released = true
            lockKeyAfterGreen(s.key)
            keyrelease(s.key)
            if Toggles.DebugGreen.Value then
                local pct = (s.threshold - s.profile.start) / span * 100
                print(string.format("[Green] late release meter=%s rot=%d ping=%.0fms p=%.4f threshold=%.4f (%.0f%%)",
                    s.meterName or "None", rot, s.ping, p, s.threshold, pct))
            end
            endSession()
            return
        end
    end

    if quietFor >= 0.4 or elapsed > 4 then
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
        if enabled then smoothPingMs(tick()) end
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
        task.wait(session and 0.002 or ((enabled or keyLocked[69] or keyLocked[32]) and 0.01 or 0.15))
    end
end)

-- Second press source. InputBegan is delivered on the input event
-- itself, so a quick tap still registers when a frame hitch makes the
-- 10 ms poll miss the rising edge.
local greenInputConn
pcall(function()
    local userInputService = game:GetService("UserInputService")

    local function keyCodeOf(input)
        local keyCode = input and input.KeyCode
        if type(keyCode) == "number" then return keyCode end
        if type(keyCode) == "table" then return tonumber(keyCode.Value) end
        return tonumber(keyCode)
    end

    greenInputConn = userInputService.InputBegan:Connect(function(input)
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
        updateBumpSteal()
        task.wait(Toggles.AutoBumpSteal.Value and 0.03 or 0.20)
    end
end)

------------------------------------------------------------------
-- Auto Pass Steal (Opponent-Only Passing Lane Interception)
--
-- Continuously tracks basketball holders and ball flight velocity,
-- strictly verifies that the passer is on an opposing valid team
-- on the same court (never teammates, Team 0, shots, rebounds, or
-- fake passes), then fires R via ping-compensated CPA timing.
------------------------------------------------------------------

local PassSteal = (function()
    local PASS_ANIM_PATTERNS = {
        "overheadpass",
        "chestpass",
        "bouncepass",
        "flashypass",
        "jumppass",
        "lobpass",
        "onehandedpass",
        "passlooseball",
    }
    local GRAVITY = 45
    local FLOOR_OFFSET = 4.18
    local BALL_RADIUS = 0.7
    local BOUNCE_REST = 0.78

    local cachedBallsFolder = nil
    local lastFolderAt = 0
    local cachedBalls = {}
    local lastBallListAt = 0
    local cachedHeadChar = nil
    local cachedHead = nil
    local cachedHeadHalfY = 0.6
    local currentHolders = {}
    local lastHolder = {} -- [ballKey] = { model, name, team, court, pos, at, anim, action }
    local ballState = {}  -- [ballKey] = flight tracking state
    local validSet = {}
    local lastPruneAt = 0
    local lastPassStealAt = 0
    local passStealPressed = false
    local passIdSeq = 0

    local function isValidTeam(t)
        if type(t) == "number" then
            return t ~= 0
        elseif type(t) == "string" then
            return t ~= "" and t ~= "0" and t ~= "None"
        end
        return false
    end

    local function isOpponent(myTeam, myCourt, otherModel)
        if not isValidTeam(myTeam) then return false end
        local theirTeam = readAttr(otherModel, "Team")
        if not isValidTeam(theirTeam) then return false end
        if theirTeam == myTeam then return false end
        if type(myCourt) == "number" and myCourt ~= 0 then
            local theirCourt = readAttr(otherModel, "CourtNumber")
            if type(theirCourt) == "number" and theirCourt ~= 0 and theirCourt ~= myCourt then
                return false
            end
        end
        return true
    end

    local function isSameTeamModel(myTeam, myCourt, otherModel)
        if not isValidTeam(myTeam) then return false end
        local theirTeam = readAttr(otherModel, "Team")
        if theirTeam ~= myTeam then return false end
        if type(myCourt) == "number" and myCourt ~= 0 then
            local theirCourt = readAttr(otherModel, "CourtNumber")
            if type(theirCourt) == "number" and theirCourt ~= 0 and theirCourt ~= myCourt then
                return false
            end
        end
        return true
    end

    local function isFakePassAnim(anim)
        if type(anim) ~= "string" or anim == "" then return false end
        return string.find(string.lower(anim), "fake", 1, true) ~= nil
    end

    local function isPassAnim(anim)
        if type(anim) ~= "string" or anim == "" then return false end
        if isFakePassAnim(anim) then return false end
        return matchesAny(anim, PASS_ANIM_PATTERNS)
    end

    local function isShotActionStr(action)
        if type(action) ~= "string" or action == "" then return false end
        return matchesAny(action, SHOT_ACTIONS)
    end

    local function getBalls(now)
        if not cachedBallsFolder or (now - lastFolderAt >= 5.0) then
            lastFolderAt = now
            cachedBallsFolder = Workspace:FindFirstChild("Basketballs")
        end
        if not cachedBallsFolder then
            if #cachedBalls > 0 then cachedBalls = {} end
            return cachedBalls
        end
        if #cachedBalls > 0 and (now - lastBallListAt < 1.0) then
            return cachedBalls
        end
        lastBallListAt = now
        local list = {}
        local children = cachedBallsFolder:GetChildren()
        for i = 1, #children do
            local b = children[i]
            local okA, addr = pcall(_getAddr, b)
            list[i] = { part = b, key = (okA and addr) or b }
        end
        cachedBalls = list
        return cachedBalls
    end

    local function clearFlight(st)
        st.inFlight = false
        st.isOpponentPass = false
        st.releaseAt = 0
        st.releasePos = nil
        st.passerName = nil
        st.passReason = nil
        st.samples = {}
        st.vx = 0
        st.vy = 0
        st.vz = 0
        st.fx = 0
        st.fy = 0
        st.fz = 0
        st.fitRefT = 0
        st.fitReady = false
        st.sampleCount = 0
    end

    local function fitPassOLS(samples)
        local n = #samples
        if n < 2 then return false end
        local tEnd = samples[n].t
        while #samples > 2 and (tEnd - samples[1].t) > 0.18 do
            table.remove(samples, 1)
        end
        n = #samples
        local tRef = samples[1].t
        local span = samples[n].t - tRef
        if n >= 3 and span >= 0.025 then
            local sT, sX, sU, sZ = 0, 0, 0, 0
            for i = 1, n do
                local s = samples[i]
                local dt = s.t - tRef
                local u = s.y + 0.5 * GRAVITY * dt * dt
                sT = sT + dt
                sX = sX + s.x
                sU = sU + u
                sZ = sZ + s.z
            end
            local mT, mX, mU, mZ = sT / n, sX / n, sU / n, sZ / n
            local sTT, sTX, sTU, sTZ = 0, 0, 0, 0
            for i = 1, n do
                local s = samples[i]
                local dt = s.t - tRef
                local u = s.y + 0.5 * GRAVITY * dt * dt
                local d = dt - mT
                sTT = sTT + d * d
                sTX = sTX + d * (s.x - mX)
                sTU = sTU + d * (u - mU)
                sTZ = sTZ + d * (s.z - mZ)
            end
            if sTT <= 1e-6 then return false end
            local vx, vy, vz = sTX / sTT, sTU / sTT, sTZ / sTT
            local fx = mX - vx * mT
            local fy = mU - vy * mT
            local fz = mZ - vz * mT
            return true, vx, vy, vz, fx, fy, fz, tRef, n
        elseif n == 2 and span >= 0.008 then
            local s1, s2 = samples[1], samples[2]
            local vx = (s2.x - s1.x) / span
            local vy = (s2.y - s1.y + 0.5 * GRAVITY * span * span) / span
            local vz = (s2.z - s1.z) / span
            return true, vx, vy, vz, s1.x, s1.y, s1.z, tRef, 2
        end
        return false
    end

    local function pruneCaches(now)
        if now - lastPruneAt < 10.0 then return end
        lastPruneAt = now
        for k in pairs(validSet) do validSet[k] = nil end
        for i = 1, #cachedBalls do
            validSet[cachedBalls[i].key] = true
        end
        for k in pairs(ballState) do
            if not validSet[k] then ballState[k] = nil end
        end
        for k in pairs(lastHolder) do
            if not validSet[k] then lastHolder[k] = nil end
        end
        for k in pairs(validSet) do validSet[k] = nil end
    end

    local function stepPassSteal()
        if not Toggles.AutoPassSteal.Value then return end
        local now = tick()
        local char, root, atts = liveCharAndRoot(now)
        if not root then return end

        local myTeam = readAttr(char, "Team")
        local myCourt = readAttr(char, "CourtNumber")
        local myPos = nil
        local okMyPos, pVal = pcall(_getPos, root)
        if okMyPos and pVal then
            myPos = pVal
        else
            return
        end

        local myVelX, myVelZ = 0, 0
        local okMyVel, mv = pcall(_getVel, root)
        if okMyVel and mv then
            myVelX = mv.X
            myVelZ = mv.Z
        end

        -- 1. Scan current ball holders from Characters
        for k in pairs(currentHolders) do currentHolders[k] = nil end
        local teammateHasBall = hasBall(char, atts)
        local chars = getCachedCharacters(now)
        for i = 1, #chars do
            local model = chars[i]
            if model.Name ~= "InvisCharacter" then
                local entry = getCharParts(model, now)
                local holderObj = entry.atts and entry.atts:FindFirstChild("Basketball")
                if holderObj then
                    local okVal, ballPart = pcall(_getVal, holderObj)
                    if okVal and ballPart then
                        local okA, addr = pcall(_getAddr, ballPart)
                        local key = (okA and addr) or ballPart
                        currentHolders[key] = model
                        local hPos = nil
                        if entry.root then
                            local okHP, hp = pcall(_getPos, entry.root)
                            if okHP and hp then hPos = hp end
                        end
                        local rec = lastHolder[key]
                        if not rec then
                            rec = {}
                            lastHolder[key] = rec
                        end
                        rec.model = model
                        rec.name = entry.name
                        rec.team = readAttr(model, "Team")
                        rec.court = readAttr(model, "CourtNumber")
                        rec.pos = hPos
                        rec.at = now
                        rec.anim = readAttr(model, "BaseAnimation")
                        rec.action = readAttr(model, "Action")
                    end
                    if entry.name ~= LocalPlayerName and isSameTeamModel(myTeam, myCourt, model) then
                        teammateHasBall = true
                    end
                end
            end
        end

        -- 2. Track every basketball and evaluate CPA on verified opponent passes
        local balls = getBalls(now)
        pruneCaches(now)

        local laneRange = Options.PassStealRange.Value
        local triggerT = (pingMs() / 1000) * 0.95 + (Options.PassStealLead.Value / 1000)
        local floorY = myPos.Y - FLOOR_OFFSET
        if char ~= cachedHeadChar or not cachedHead then
            cachedHeadChar = char
            cachedHead = char:FindFirstChild("Head")
            if cachedHead then
                local okHS, hs = pcall(_getSize, cachedHead)
                cachedHeadHalfY = (okHS and hs) and (hs.Y * 0.5) or 0.6
            else
                cachedHeadHalfY = 0.6
            end
        end
        local okHead, headPos = false, nil
        if cachedHead then
            okHead, headPos = pcall(_getPos, cachedHead)
        end
        local headTopY = (okHead and headPos) and (headPos.Y + cachedHeadHalfY) or (myPos.Y + 2.5)
        local maxStealY = headTopY + Options.PassStealMaxHeight.Value
        local bestBall = nil

        for i = 1, #balls do
            local rec = balls[i]
            local b = rec.part
            local key = rec.key
            local st = ballState[key]
            if not st then
                st = {
                    wasHeld = false,
                    inFlight = false,
                    isOpponentPass = false,
                    passId = 0,
                    firedPassId = -1,
                    releaseAt = 0,
                    releasePos = nil,
                    passerName = nil,
                    passReason = nil,
                    lastMovePos = nil,
                    lastMoveAt = 0,
                    samples = {},
                    vx = 0,
                    vy = 0,
                    vz = 0,
                    fx = 0,
                    fy = 0,
                    fz = 0,
                    fitRefT = 0,
                    fitReady = false,
                    sampleCount = 0,
                }
                ballState[key] = st
            end

            local holderModel = currentHolders[key]
            if holderModel then
                st.wasHeld = true
                clearFlight(st)
                local okHP, hbp = pcall(_getPos, b)
                if okHP and hbp then
                    st.lastMovePos = hbp
                    st.lastMoveAt = now
                end
            else
                local okBP, bPos = pcall(_getPos, b)
                if okBP and bPos then
                    local midShot = readAttr(b, "MidShot") == true
                    local hitBoard = readAttr(b, "HitBackboard") == true
                    local putback = readAttr(b, "Putback") == true

                    -- Transition: held -> unheld (start of new release/pass)
                    local fromHeld = st.wasHeld
                    if fromHeld then
                        st.wasHeld = false
                        st.inFlight = true
                        passIdSeq = passIdSeq + 1
                        st.passId = passIdSeq
                        st.releaseAt = now
                        st.releasePos = bPos
                        st.isOpponentPass = false
                        st.passerName = nil
                        st.passReason = nil
                        st.samples = { { t = now, x = bPos.X, y = bPos.Y, z = bPos.Z } }
                        st.lastMovePos = bPos
                        st.lastMoveAt = now
                        st.fitReady = false
                        st.sampleCount = 1
                        st.vx, st.vy, st.vz = 0, 0, 0

                        if not midShot and not hitBoard and not putback then
                            local holder = lastHolder[key]
                            if holder and holder.model and (now - holder.at <= 0.50) then
                                if isOpponent(myTeam, myCourt, holder.model) then
                                    local hAction = holder.action
                                    local hAnim = holder.anim
                                    if hAction ~= "Dropping" and not isShotActionStr(hAction) and not isFakePassAnim(hAnim) then
                                        st.isOpponentPass = true
                                        st.passerName = holder.name
                                        st.passReason = "holder:" .. tostring(hAnim or hAction or "?")
                                    end
                                end
                            end
                        end
                    else
                        local moved = false
                        if st.lastMovePos then
                            local dx = bPos.X - st.lastMovePos.X
                            local dy = bPos.Y - st.lastMovePos.Y
                            local dz = bPos.Z - st.lastMovePos.Z
                            if (dx * dx + dy * dy + dz * dz) > 0.0025 then
                                moved = true
                            end
                        else
                            moved = true
                        end
                        if moved then
                            st.lastMovePos = bPos
                            st.lastMoveAt = now
                            local smp = st.samples
                            smp[#smp + 1] = { t = now, x = bPos.X, y = bPos.Y, z = bPos.Z }
                            while #smp > 8 or (#smp > 2 and (now - smp[1].t) > 0.20) do
                                table.remove(smp, 1)
                            end
                            local okFit, vx, vy, vz, fx, fy, fz, tRef, nFit = fitPassOLS(smp)
                            if okFit then
                                st.vx, st.vy, st.vz = vx, vy, vz
                                st.fx, st.fy, st.fz = fx, fy, fz
                                st.fitRefT = tRef
                                st.fitReady = true
                                st.sampleCount = nFit
                            end
                        end

                        local hSpeedSq = st.vx * st.vx + st.vz * st.vz
                        if (not st.inFlight) and st.fitReady and hSpeedSq >= 324 and not midShot and not hitBoard and not putback then
                            st.inFlight = true
                            passIdSeq = passIdSeq + 1
                            st.passId = passIdSeq
                            st.releaseAt = now
                            st.releasePos = bPos
                            st.isOpponentPass = false
                            st.passerName = nil
                            st.passReason = nil

                            local holder = lastHolder[key]
                            if (not holder) and isValidTeam(myTeam) then
                                -- Fallback only if toggled ON mid-flight: require an opponent pass anim near release & no teammate near release
                                local oppPasser = nil
                                local mateNear = false
                                for ci = 1, #chars do
                                    local m = chars[ci]
                                    if m.Name ~= "InvisCharacter" then
                                        local e = getCharParts(m, now)
                                        if e.root then
                                            local okEP, ep = pcall(_getPos, e.root)
                                            if okEP and ep then
                                                local rdx = ep.X - bPos.X
                                                local rdz = ep.Z - bPos.Z
                                                local rDist = math.sqrt(rdx * rdx + rdz * rdz)
                                                if isSameTeamModel(myTeam, myCourt, m) and rDist <= 12.0 then
                                                    mateNear = true
                                                    break
                                                elseif isOpponent(myTeam, myCourt, m) and rDist <= 7.5 then
                                                    local mAnim = readAttr(m, "BaseAnimation")
                                                    local mAct = readAttr(m, "Action")
                                                    if isPassAnim(mAnim) and not isShotActionStr(mAct) then
                                                        oppPasser = e.name
                                                    end
                                                end
                                            end
                                        end
                                    end
                                end
                                if oppPasser and not mateNear then
                                    st.isOpponentPass = true
                                    st.passerName = oppPasser
                                    st.passReason = "midflight"
                                end
                            end
                        end
                    end

                    -- Disarm immediately if ball becomes a shot, rebound, or stale
                    if st.isOpponentPass and (midShot or hitBoard or putback or (now - st.releaseAt > 2.2)) then
                        st.isOpponentPass = false
                    end

                    -- Evaluate CPA only on confirmed opponent passes while defense does not hold the ball
                    local hSpeedSq = st.vx * st.vx + st.vz * st.vz
                    if st.isOpponentPass and (not teammateHasBall) and st.firedPassId ~= st.passId and st.fitReady and hSpeedSq >= 225 and (now - st.lastMoveAt <= 0.15) then
                        local evalT = math.min(now, st.lastMoveAt + 0.06)
                        local tau = evalT - st.fitRefT
                        local estBx = st.fx + st.vx * tau
                        local estBy = st.fy + st.vy * tau - 0.5 * GRAVITY * tau * tau
                        local estBz = st.fz + st.vz * tau
                        local vyNow = st.vy - GRAVITY * tau
                        local rx = estBx - myPos.X
                        local rz = estBz - myPos.Z
                        local curDist = math.sqrt(rx * rx + rz * rz)
                        if curDist <= 32 and (st.sampleCount >= 3 or curDist <= laneRange + 2.5) then
                            local rvx = st.vx - myVelX
                            local rvz = st.vz - myVelZ
                            local rvSq = rvx * rvx + rvz * rvz
                            local rawT = (rvSq > 1e-4) and (-(rx * rvx + rz * rvz) / rvSq) or 0
                            if rawT >= -0.02 then
                                local tCPA = rawT > 0 and rawT or 0
                                local cx = rx + rvx * tCPA
                                local cz = rz + rvz * tCPA
                                local minHorizDist = math.sqrt(cx * cx + cz * cz)
                                if minHorizDist <= laneRange and tCPA <= triggerT then
                                    -- Vertical height check at tCPA (with single floor bounce reflection for bounce passes)
                                    local predY = estBy + vyNow * tCPA - 0.5 * GRAVITY * tCPA * tCPA
                                    if vyNow < -4 then
                                        local dyFloor = estBy - (floorY + BALL_RADIUS)
                                        local disc = vyNow * vyNow + 2 * GRAVITY * dyFloor
                                        if disc >= 0 then
                                            local tFloor = (vyNow + math.sqrt(disc)) / GRAVITY
                                            if tFloor > 0.01 and tFloor < tCPA then
                                                local vyHit = vyNow - GRAVITY * tFloor
                                                local vyAfter = -vyHit * BOUNCE_REST
                                                local remT = tCPA - tFloor
                                                predY = (floorY + BALL_RADIUS) + vyAfter * remT - 0.5 * GRAVITY * remT * remT
                                            end
                                        end
                                    end
                                    local tooHighNow = (bPos.Y > maxStealY + 1.2 and vyNow > -6)
                                    if (not tooHighNow) and predY >= floorY - 0.5 and predY <= maxStealY then
                                        if not bestBall or tCPA < bestBall.tCPA then
                                            bestBall = {
                                                st = st,
                                                tCPA = tCPA,
                                                minDist = minHorizDist,
                                                curDist = curDist,
                                                predY = predY,
                                                overHead = predY - headTopY,
                                                speed = math.sqrt(hSpeedSq),
                                                nFit = st.sampleCount,
                                            }
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        if not bestBall then return end
        if teammateHasBall then return end
        if not isrbxactive() then return end
        if iskeypressed(82) then return end -- user is already pressing R
        if bumpStealPressed or passStealPressed then return end
        if now - lastBumpStealAt < 0.25 then return end
        if now - lastPassStealAt < Options.PassStealCooldown.Value then return end

        local holdingG = iskeypressed(71) or (readAttr(char, "HoldingG") == true)
        if Toggles.PassStealRequireGuard.Value and not holdingG then return end

        if readAttr(char, "Debounce") == true then return end
        if readAttr(char, "Stunned") == true then return end
        local myAction = readAttr(char, "Action")
        if myAction ~= nil and myAction ~= "" and myAction ~= "Guarding" and myAction ~= "BlowbyPush" then return end

        local st = bestBall.st
        st.firedPassId = st.passId
        lastPassStealAt = now

        passStealPressed = true
        keypress(82)
        task.wait(0.03)
        keyrelease(82)
        passStealPressed = false

        if Toggles.DebugGreen.Value then
            print(string.format("[PassSteal] press R passer=%s (%s) dMin=%.2f cur=%.2f tCPA=%.0fms trig=%.0fms spd=%.1f y=%.2f overH=%.2f n=%d",
                tostring(st.passerName), tostring(st.passReason), bestBall.minDist, bestBall.curDist,
                bestBall.tCPA * 1000, triggerT * 1000, bestBall.speed, bestBall.predY, bestBall.overHead, bestBall.nFit))
        end
    end

    task.spawn(function()
        while running do
            pcall(stepPassSteal)
            task.wait(Toggles.AutoPassSteal.Value and 0.004 or 0.20)
        end
    end)

    return {
        unload = function()
            if passStealPressed then
                keyrelease(82)
                passStealPressed = false
            end
            cachedBallsFolder = nil
            cachedBalls = {}
            cachedHeadChar = nil
            cachedHead = nil
            cachedHeadHalfY = 0.6
            currentHolders = {}
            lastHolder = {}
            ballState = {}
            validSet = {}
        end,
    }
end)()

------------------------------------------------------------------
-- Rebound Landing Highlight (Calibrated Multi-Bounce + Direction)
--
-- Predicts the floor landing spot and travel direction of any
-- airborne shot or rebound using live-calibrated backboard/cushion/
-- rim physics, exact CFrame geometry with 6-step torus bisection,
-- scripted BackRimOut prediction, instant attribute + residual
-- bounce triggers, and corner-trimmed OLS parabola fitting.
------------------------------------------------------------------

local Rebound = (function()
local CFG = {
    RING_SEGS = 12,
    INNER_SEGS = 8,
    ARC_SEGS = 16,
    DIR_SEGS = 3,
    BALL_RADIUS = 0.7,
    GROUND_OFFSET_FROM_HRP = 4.18,
    GOAL_HEIGHT_ABOVE_FLOOR = 9.34,
    DEFAULT_GRAVITY = 45,
    BOARD_REST = 0.80,
    BOARD_MU = 0.30,
    CUSHION_REST = 0.78,
    CUSHION_MU = 0.35,
    RIM_REST = 0.32,
    RIM_MU = 0.55,
    SHOT_BACKSPIN = 19.6,
    DEFAULT_RIM_Y_OFFSET = 1.3036804,
    DEFAULT_RIM_RADIUS = 1.4085,
    DEFAULT_RIM_TUBE = 0.095,
    MAX_BOUNCES = 3,
    SAMPLE_INTERVAL = 0.010,
    MAX_SEG_SAMPLES = 180,
    MIN_FIT_SAMPLES = 4,
    LAUNCH_QUARANTINE_SEC = 0.060,
    APPROACH_MIN_DIST = 3.5,
    APPROACH_MAX_DIST = 18.0,
    SHOT_STAGE1_SPAN = 0.075,
    SHOT_STAGE2_SPAN = 0.20,
    SHOT_STAGE3_SPAN = 0.48,
    SHOT_STAGE4_SPAN = 0.90,
    SHOT_STAGE2_MOVE = 0.55,
    SHOT_STAGE2_MODE = 0.35,
    SHOT_STAGE3_MOVE = 0.45,
    SHOT_STAGE4_MOVE = 0.45,
    SHOT_STAGE5_MOVE = 0.35,
    REB_STAGE1_SPAN = 0.045,
    REB_STAGE2_SPAN = 0.11,
    REB_STAGE3_SPAN = 0.22,
    REB_STAGE2_MOVE = 0.35,
    REB_STAGE3_MOVE = 0.25,
    HARD_BOUNCE_RESIDUAL = 0.65,
    SOFT_BOUNCE_RESIDUAL = 0.28,
    CORNER_TRIM_THRESH = 0.20,
    BALL_STALE_SEC = 0.35,
    COAST_GRACE_SEC = 0.25,
}

local function _getCFrame(obj) return obj.CFrame end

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

local RING_OUTER_UNIT = buildRingUnit(CFG.RING_SEGS)
local RING_INNER_UNIT = buildRingUnit(CFG.INNER_SEGS)

-- Reusable scratch buffers and Drawing diff state (avoids per-frame GC allocations & Drawing bridge writes)
local ringPts = {}
local ringVis = {}
local activeBouncesBuf = {}
local heldKeysCache = {}
local validSetBuf = {}
local arcLineVisible = {}
local arcLineThick = {}

local reboundOuterLines = {}
local reboundInnerLines = {}
local reboundArcLines = {}
local reboundDirLines = {}
local dirLinesVisible = false
local reboundCenterDot = nil
local reboundBounceDot = nil
local reboundLabel = nil
local reboundDrawingsReady = false
local reboundDrawingsVisible = false

local lastOuterColor = nil
local lastInnerColor = nil
local lastDirColor = nil
local lastCenterColor = nil
local lastBounceColor = nil
local lastLabelColor = nil
local lastLabelText = nil

local reboundFloorY = nil
local cachedFoot = nil
local cachedFootChar = nil
local lastFloorCheckAt = 0
local trackedShotBalls = {} -- [ballKey] = expireTick
local ballTrack = {}        -- [ballKey] = segment & shot metadata
local cachedHoops = {}
local hoopByGoalKey = {}    -- [goalKey] = hoop record
local lastHoopScanAt = 0
local cachedGravity = CFG.DEFAULT_GRAVITY
local lastGravityAt = 0
local cachedBallsFolder = nil
local cachedBalls = {}      -- { { part = b, key = key, lastScanPos = nil }, ... }
local lastBallListAt = 0
local lastBallsFolderAt = 0
local cachedHeldAt = 0
local lastIdleScanAt = 0
local lastActivePollAt = 0
local lastFullBallScanAt = 0
local lastRenderAt = 0
local lastHygieneAt = 0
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
    landDirX = 0,
    landDirZ = 0,
    hasLandDir = false,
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
    reboundSmooth.landDirX = 0
    reboundSmooth.landDirZ = 0
    reboundSmooth.hasLandDir = false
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

    for i = 1, CFG.RING_SEGS do
        local line = makeLine(2, 2)
        if not line then return false end
        reboundOuterLines[i] = line
    end
    for i = 1, CFG.INNER_SEGS do
        local line = makeLine(1, 2)
        if not line then return false end
        reboundInnerLines[i] = line
    end
    for i = 1, CFG.ARC_SEGS do
        local line = makeLine(2, 1)
        if not line then return false end
        reboundArcLines[i] = line
        arcLineVisible[i] = false
        arcLineThick[i] = 2
    end
    for i = 1, CFG.DIR_SEGS do
        local line = makeLine(2, 3)
        if not line then return false end
        reboundDirLines[i] = line
    end
    dirLinesVisible = false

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
        bDot.Radius = 6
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
    if not reboundDrawingsReady or not reboundDrawingsVisible then return end
    for i = 1, #reboundOuterLines do reboundOuterLines[i].Visible = false end
    for i = 1, #reboundInnerLines do reboundInnerLines[i].Visible = false end
    for i = 1, CFG.ARC_SEGS do
        if arcLineVisible[i] then
            reboundArcLines[i].Visible = false
            arcLineVisible[i] = false
        end
    end
    if dirLinesVisible then
        for i = 1, CFG.DIR_SEGS do reboundDirLines[i].Visible = false end
        dirLinesVisible = false
    end
    if reboundCenterDot then reboundCenterDot.Visible = false end
    if reboundBounceDot then reboundBounceDot.Visible = false end
    if reboundLabel then reboundLabel.Visible = false end
    reboundDrawingsVisible = false
end

local function destroyReboundDrawings()
    local function removeList(list)
        for i = 1, #list do
            pcall(_removeDrawing, list[i])
            list[i] = nil
        end
    end
    removeList(reboundOuterLines)
    removeList(reboundInnerLines)
    removeList(reboundArcLines)
    removeList(reboundDirLines)
    dirLinesVisible = false
    if reboundCenterDot then
        pcall(_removeDrawing, reboundCenterDot)
        reboundCenterDot = nil
    end
    if reboundBounceDot then
        pcall(_removeDrawing, reboundBounceDot)
        reboundBounceDot = nil
    end
    if reboundLabel then
        pcall(_removeDrawing, reboundLabel)
        reboundLabel = nil
    end
    resetReboundSmooth()
    reboundDrawingsReady = false
    reboundDrawingsVisible = false
    lastOuterColor = nil
    lastInnerColor = nil
    lastDirColor = nil
    lastCenterColor = nil
    lastBounceColor = nil
    lastLabelColor = nil
    lastLabelText = nil
    for i = 1, CFG.ARC_SEGS do
        arcLineVisible[i] = false
        arcLineThick[i] = 2
    end
end

local function getGravity(now)
    if now - lastGravityAt < 5.0 then return cachedGravity end
    lastGravityAt = now
    local ok, g = pcall(_getGravity)
    if ok and type(g) == "number" and g > 1 then
        cachedGravity = g
    end
    return cachedGravity
end

local function makePlaneData(partCF, partSize, normal, uAxis, rest, mu, kind)
    local rv = partCF.RightVector
    local uv = partCF.UpVector
    local lv = partCF.LookVector
    local halfThick = 0.5 * (math.abs(rv:Dot(normal)) * partSize.X + math.abs(uv:Dot(normal)) * partSize.Y + math.abs(lv:Dot(normal)) * partSize.Z)
    local halfWidth = 0.5 * (math.abs(rv:Dot(uAxis)) * partSize.X + math.abs(uv:Dot(uAxis)) * partSize.Y + math.abs(lv:Dot(uAxis)) * partSize.Z)
    local halfHeight = 0.5 * (math.abs(rv.Y) * partSize.X + math.abs(uv.Y) * partSize.Y + math.abs(lv.Y) * partSize.Z)
    return {
        center = partCF.Position,
        normal = normal,
        uAxis = uAxis,
        halfWidth = halfWidth,
        halfHeight = halfHeight,
        halfThick = halfThick,
        rest = rest,
        mu = mu,
        kind = kind or "board",
    }
end

local function refreshHoops(now)
    local ttl = (#cachedHoops > 0) and 5.0 or 1.0
    if now - lastHoopScanAt < ttl then return cachedHoops end
    lastHoopScanAt = now
    local list = {}
    local byGoal = {}
    local hoops = Workspace:FindFirstChild("Hoops")
    if hoops then
        for i, hoop in ipairs(hoops:GetChildren()) do
            local bb = hoop:FindFirstChild("Backboard")
            local base = bb and (bb:FindFirstChild("Base") or bb:FindFirstChild("OuterSquare"))
            local cushion = bb and bb:FindFirstChild("Cushion")
            local goal = hoop:FindFirstChild("Goal")
            if base and goal then
                local okCF, bCF = pcall(_getCFrame, base)
                local okS, bSize = pcall(_getSize, base)
                local okG, gPos = pcall(_getPos, goal)
                if okCF and bCF and okS and bSize and okG and gPos then
                    local bPos = bCF.Position
                    local toGoal = Vector3.new(gPos.X - bPos.X, 0, gPos.Z - bPos.Z)
                    if toGoal.Magnitude > 0.1 then
                        local normal = toGoal.Unit
                        local uAxis = Vector3.new(-normal.Z, 0, normal.X)

                        local cushionData = nil
                        if cushion then
                            local okCCF, cCF = pcall(_getCFrame, cushion)
                            local okCS, cSize = pcall(_getSize, cushion)
                            if okCCF and cCF and okCS and cSize then
                                cushionData = makePlaneData(cCF, cSize, normal, uAxis, CFG.CUSHION_REST, CFG.CUSHION_MU, "board")
                            end
                        end

                        local rimColPart = nil
                        local rimVisPart = nil
                        local funcs = bb:FindFirstChild("Functionals")
                        local objs = funcs and funcs:FindFirstChild("Objects")
                        if objs then
                            local clientRim = objs:FindFirstChild("ClientRim")
                            rimColPart = clientRim and clientRim:FindFirstChild("RimCollision")
                            rimVisPart = (clientRim and clientRim:FindFirstChild("Rim")) or objs:FindFirstChild("Rim")
                        end

                        local rimCenter = gPos + Vector3.new(0, CFG.DEFAULT_RIM_Y_OFFSET, 0)
                        local rimRadius = CFG.DEFAULT_RIM_RADIUS
                        local rimTube = CFG.DEFAULT_RIM_TUBE
                        local rimPart = rimColPart or rimVisPart
                        if rimPart then
                            local okRP, rPos = pcall(_getPos, rimPart)
                            local okRS, rSize = pcall(_getSize, rimPart)
                            if okRP and rPos then
                                rimCenter = rPos
                            end
                            if okRS and rSize then
                                if rimPart == rimColPart then
                                    rimTube = math.max(0.08, math.min(0.10, math.min(rSize.X, rSize.Y, rSize.Z) * 0.5))
                                    rimRadius = math.max(rSize.X, rSize.Y, rSize.Z) * 0.5 - rimTube
                                else
                                    rimTube = math.max(0.08, math.min(0.10, rSize.Y * 0.5))
                                    rimRadius = math.max(rSize.X, rSize.Z) * 0.5 - rimTube
                                end
                            end
                        end

                        local okGA, goalAddr = pcall(_getAddr, goal)
                        local goalKey = (okGA and goalAddr) or goal
                        local hp = {
                            id = i,
                            goalKey = goalKey,
                            goalPos = gPos,
                            floorY = gPos.Y - CFG.GOAL_HEIGHT_ABOVE_FLOOR,
                            board = makePlaneData(bCF, bSize, normal, uAxis, CFG.BOARD_REST, CFG.BOARD_MU, "board"),
                            cushion = cushionData,
                            rim = {
                                center = rimCenter,
                                radius = rimRadius,
                                tube = rimTube,
                            },
                        }
                        list[#list + 1] = hp
                        byGoal[goalKey] = hp
                    end
                end
            end
        end
    end
    cachedHoops = list
    hoopByGoalKey = byGoal
    return cachedHoops
end

local function refreshBallList(now)
    if not cachedBallsFolder or (now - lastBallsFolderAt >= 5.0) then
        lastBallsFolderAt = now
        cachedBallsFolder = Workspace:FindFirstChild("Basketballs")
    end
    if not cachedBallsFolder then
        if #cachedBalls > 0 then cachedBalls = {} end
        return cachedBalls
    end
    if #cachedBalls > 0 and (now - lastBallListAt < 1.5) then
        return cachedBalls
    end
    lastBallListAt = now

    local oldPosByKey = validSetBuf
    for k in pairs(oldPosByKey) do oldPosByKey[k] = nil end
    for i = 1, #cachedBalls do
        local rec = cachedBalls[i]
        if rec.lastScanPos then
            oldPosByKey[rec.key] = rec.lastScanPos
        end
    end

    local list = {}
    local children = cachedBallsFolder:GetChildren()
    for i = 1, #children do
        local b = children[i]
        local okA, addr = pcall(_getAddr, b)
        local key = (okA and addr) or b
        list[i] = {
            part = b,
            key = key,
            lastScanPos = oldPosByKey[key],
        }
    end
    for k in pairs(oldPosByKey) do oldPosByKey[k] = nil end
    cachedBalls = list
    return cachedBalls
end

local function refreshHeldKeys(now)
    if now - cachedHeldAt < 0.06 then return heldKeysCache end
    cachedHeldAt = now
    for k in pairs(heldKeysCache) do heldKeysCache[k] = nil end
    local chars = getCachedCharacters(now)
    for i = 1, #chars do
        local entry = getCharParts(chars[i], now)
        local holder = entry.atts and entry.atts:FindFirstChild("Basketball")
        if holder then
            local ok, ballPart = pcall(_getVal, holder)
            if ok and ballPart then
                local okA, addr = pcall(_getAddr, ballPart)
                local key = (okA and addr) or ballPart
                heldKeysCache[key] = true
            end
        end
    end
    return heldKeysCache
end

local function pruneCaches(now)
    if now - lastHygieneAt < 10.0 then return end
    lastHygieneAt = now

    for k, exp in pairs(trackedShotBalls) do
        if now > exp then
            trackedShotBalls[k] = nil
        end
    end

    for k in pairs(validSetBuf) do validSetBuf[k] = nil end
    for i = 1, #cachedBalls do
        validSetBuf[cachedBalls[i].key] = true
    end
    for k in pairs(ballTrack) do
        if not validSetBuf[k] then
            ballTrack[k] = nil
        end
    end

    for k in pairs(validSetBuf) do validSetBuf[k] = nil end
    for i = 1, #cachedChars do
        validSetBuf[cachedChars[i]] = true
    end
    for m in pairs(charCache) do
        if not validSetBuf[m] then charCache[m] = nil end
    end
    for m in pairs(lastSeenAnim) do
        if not validSetBuf[m] then lastSeenAnim[m] = nil end
    end
    for m in pairs(lastSeenContact) do
        if not validSetBuf[m] then lastSeenContact[m] = nil end
    end
    for k in pairs(validSetBuf) do validSetBuf[k] = nil end
end

local function solveFloorTime(y0, vy, floorY, g)
    local landCenterY = floorY + CFG.BALL_RADIUS
    local dy = y0 - landCenterY
    local disc = vy * vy + 2 * g * dy
    if disc < 0 then return nil end
    local t = (vy + math.sqrt(disc)) / g
    if t <= 0.02 or t > 5.0 then return nil end
    return t
end

-- Supports front-face and back-face hits with anisotropic tangential damping
local function intersectBoardPlane(p, v, g, tMax, plane)
    local vn = v.X * plane.normal.X + v.Z * plane.normal.Z
    local relX = p.X - plane.center.X
    local relZ = p.Z - plane.center.Z
    local distToPlane = relX * plane.normal.X + relZ * plane.normal.Z
    local stopDist = plane.halfThick + CFG.BALL_RADIUS
    local hitNormal
    local tHit
    if vn < -0.5 and distToPlane >= stopDist - 0.35 and distToPlane <= 55 then
        hitNormal = plane.normal
        tHit = (stopDist - distToPlane) / vn
    elseif vn > 0.5 and distToPlane <= -stopDist + 0.35 and distToPlane >= -55 then
        hitNormal = -plane.normal
        tHit = (-stopDist - distToPlane) / vn
    else
        return nil
    end
    if tHit <= 0.01 or tHit >= tMax then return nil end
    local hx = p.X + v.X * tHit
    local hy = p.Y + v.Y * tHit - 0.5 * g * tHit * tHit
    local hz = p.Z + v.Z * tHit
    local offX = hx - plane.center.X
    local offY = hy - plane.center.Y
    local offZ = hz - plane.center.Z
    local lat = math.abs(offX * plane.uAxis.X + offZ * plane.uAxis.Z)
    if lat <= plane.halfWidth + 0.30 and math.abs(offY) <= plane.halfHeight + 0.30 then
        return tHit, Vector3.new(hx, hy, hz), hitNormal, plane.rest, plane.mu, plane.kind
    end
    return nil
end

-- 0.005s torus sweep with 6-step binary search for exact contact normal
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
    local hitR = CFG.BALL_RADIUS + rim.tube
    if math.sqrt(cx * cx + cz * cz) > rim.radius + hitR + 0.6 then
        return nil
    end

    local tStart = math.max(0.01, tClosest - 0.35)
    local tEnd = math.min(tMax, tClosest + 0.35)
    local t = tStart
    while t <= tEnd do
        local px = p.X + v.X * t
        local py = p.Y + v.Y * t - 0.5 * g * t * t
        local pz = p.Z + v.Z * t
        local rx = px - rim.center.X
        local rz = pz - rim.center.Z
        local rho = math.sqrt(rx * rx + rz * rz)
        if rho > 0.001 then
            local sc = rim.radius / rho
            local nx = px - (rim.center.X + rx * sc)
            local ny = py - rim.center.Y
            local nz = pz - (rim.center.Z + rz * sc)
            local d = math.sqrt(nx * nx + ny * ny + nz * nz)
            if d <= hitR and d > 0.0001 then
                local lo = math.max(0.01, t - 0.005)
                local hi = t
                local bx, by, bz = px, py, pz
                local bnx, bny, bnz, bd = nx, ny, nz, d
                for _ = 1, 6 do
                    local mid = (lo + hi) * 0.5
                    local mx = p.X + v.X * mid
                    local my = p.Y + v.Y * mid - 0.5 * g * mid * mid
                    local mz = p.Z + v.Z * mid
                    local mrx = mx - rim.center.X
                    local mrz = mz - rim.center.Z
                    local mrho = math.sqrt(mrx * mrx + mrz * mrz)
                    if mrho > 0.001 then
                        local ms = rim.radius / mrho
                        local mnx = mx - (rim.center.X + mrx * ms)
                        local mny = my - rim.center.Y
                        local mnz = mz - (rim.center.Z + mrz * ms)
                        local md = math.sqrt(mnx * mnx + mny * mny + mnz * mnz)
                        if md <= hitR and md > 0.0001 then
                            hi = mid
                            bx, by, bz = mx, my, mz
                            bnx, bny, bnz, bd = mnx, mny, mnz, md
                        else
                            lo = mid
                        end
                    else
                        lo = mid
                    end
                end
                local N = Vector3.new(bnx / bd, bny / bd, bnz / bd)
                local vy = v.Y - g * hi
                if (v.X * N.X + vy * N.Y + v.Z * N.Z) < -0.5 then
                    return hi, Vector3.new(bx, by, bz), N, CFG.RIM_REST, CFG.RIM_MU, "rim"
                end
            end
        end
        t = t + 0.005
    end
    return nil
end

-- Detects scripted Shared.Config.Game.Basketball.BackRimOut trajectories above the physical rim
local function checkScriptedBackRimOut(p, v, g, tLimit, hp, launchPos, shotMag)
    if not (hp and launchPos and shotMag and shotMag > 2) then return nil end
    local toS = Vector3.new(launchPos.X - hp.goalPos.X, 0, launchPos.Z - hp.goalPos.Z)
    if toS.Magnitude <= 0.5 then return nil end
    local dir = toS.Unit
    local pTarget = hp.rim.center - dir * 0.677 + Vector3.new(0, 0.75, 0)
    local hSpdSq = v.X * v.X + v.Z * v.Z
    if hSpdSq < 1 then return nil end
    local tC = -((p.X - pTarget.X) * v.X + (p.Z - pTarget.Z) * v.Z) / hSpdSq
    if tC < 0.01 or tC > tLimit + 0.08 then return nil end

    local bestT, bestD, bestP = nil, 0.42, nil
    local t = math.max(0.01, tC - 0.08)
    local tEnd = math.min(tLimit, tC + 0.08)
    while t <= tEnd do
        local px = p.X + v.X * t
        local py = p.Y + v.Y * t - 0.5 * g * t * t
        local pz = p.Z + v.Z * t
        local dx, dy, dz = px - pTarget.X, py - pTarget.Y, pz - pTarget.Z
        local d = math.sqrt(dx * dx + dy * dy + dz * dz)
        if d <= bestD then
            bestD = d
            bestT = t
            bestP = Vector3.new(px, py, pz)
        end
        t = t + 0.004
    end
    if not bestT then return nil end

    local v85 = math.max(0.1, math.min(1.8, shotMag / 23.5 + 0.1))
    local v87 = math.max(0.4, math.min(0.5, shotMag / 35))
    local waypoint = hp.goalPos + dir * 2.839 + Vector3.new(0, 2.6073608 + v85, 0)
    local tWp = (bestP - waypoint).Magnitude / 85 + v87
    if tWp <= 0.05 then return nil end
    local vAfter = Vector3.new(
        (waypoint.X - bestP.X) / tWp,
        (waypoint.Y - bestP.Y + 0.5 * g * tWp * tWp) / tWp,
        (waypoint.Z - bestP.Z) / tWp
    )
    return bestT, bestP, dir, vAfter
end

-- Extracts world-space angular velocity (wx, wy, wz) from consecutive CFrames (dR = R2 * R1^T)
local function extractOmega(r1, u1, l1, r2, u2, l2, dt)
    if dt < 0.006 or dt > 0.05 then return nil end
    local m11 = r2.X * r1.X + u2.X * u1.X + l2.X * l1.X
    local m22 = r2.Y * r1.Y + u2.Y * u1.Y + l2.Y * l1.Y
    local m33 = r2.Z * r1.Z + u2.Z * u1.Z + l2.Z * l1.Z
    local m32 = r2.Z * r1.Y + u2.Z * u1.Y + l2.Z * l1.Y
    local m23 = r2.Y * r1.Z + u2.Y * u1.Z + l2.Y * l1.Z
    local m13 = r2.X * r1.Z + u2.X * u1.Z + l2.X * l1.Z
    local m31 = r2.Z * r1.X + u2.Z * u1.X + l2.Z * l1.X
    local m21 = r2.Y * r1.X + u2.Y * u1.X + l2.Y * l1.X
    local m12 = r2.X * r1.Y + u2.X * u1.Y + l2.X * l1.Y
    local tr = m11 + m22 + m33
    local cosT = math.max(-1, math.min(1, (tr - 1) * 0.5))
    local ax = (m32 - m23) * 0.5
    local ay = (m13 - m31) * 0.5
    local az = (m21 - m12) * 0.5
    local sinT = math.sqrt(ax * ax + ay * ay + az * az)
    if sinT < 1e-4 then return 0, 0, 0 end
    local theta = math.atan2(sinT, cosT)
    if theta > 1.9 then return nil end
    local s = theta / (sinT * dt)
    local wx, wy, wz = ax * s, ay * s, az * s
    if wx * wx + wy * wy + wz * wz > 25600 then return nil end
    return wx, wy, wz
end

-- Exact solid-sphere rigid-body impact with Coulomb friction & backspin (I = 2/5 m R^2)
local function bounceSphere(vx, vy, vz, wx, wy, wz, nx, ny, nz, e, mu)
    local vn = vx * nx + vy * ny + vz * nz
    if vn >= 0 then return vx, vy, vz, wx, wy, wz end
    local jn = -(1 + e) * vn
    local R = CFG.BALL_RADIUS
    local rx, ry, rz = -R * nx, -R * ny, -R * nz
    local vcx = vx + (wy * rz - wz * ry)
    local vcy = vy + (wz * rx - wx * rz)
    local vcz = vz + (wx * ry - wy * rx)
    local vcn = vcx * nx + vcy * ny + vcz * nz
    local vtx = vcx - vcn * nx
    local vty = vcy - vcn * ny
    local vtz = vcz - vcn * nz
    local vtMag = math.sqrt(vtx * vtx + vty * vty + vtz * vtz)
    local jtx, jty, jtz = 0, 0, 0
    if vtMag > 1e-5 then
        local jt = math.min((2 / 7) * vtMag, mu * jn)
        local inv = -jt / vtMag
        jtx = vtx * inv
        jty = vty * inv
        jtz = vtz * inv
    end
    local nvx = vx + jn * nx + jtx
    local nvy = vy + jn * ny + jty
    local nvz = vz + jn * nz + jtz
    local k = 2.5 / R
    local nwx = wx + k * ((-ny) * jtz - (-nz) * jty)
    local nwy = wy + k * ((-nz) * jtx - (-nx) * jtz)
    local nwz = wz + k * ((-nx) * jty - (-ny) * jtx)
    return nvx, nvy, nvz, nwx, nwy, nwz
end

-- Simulates up to CFG.MAX_BOUNCES off Backboard Base, Cushion, Rim Torus, and scripted BackRimOut
local function predictTrajectory(pos, vel, floorY, g, now, shotMeta)
    local hoops = refreshHoops(now)
    local targetHoop = shotMeta and shotMeta.targetHoop or nil
    local curPos = pos
    local curVel = vel
    local wx, wy, wz = 0, 0, 0
    if shotMeta and shotMeta.hasLiveSpin then
        wx, wy, wz = shotMeta.wx, shotMeta.wy, shotMeta.wz
    elseif shotMeta and shotMeta.isInitialShot then
        local hMag = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
        if hMag > 1.0 then
            wx = -(vel.Z / hMag) * CFG.SHOT_BACKSPIN
            wz = (vel.X / hMag) * CFG.SHOT_BACKSPIN
        end
    end
    local totalT = 0
    local bounces = {}
    local lastSurfaceKey = nil

    for bounceIdx = 1, CFG.MAX_BOUNCES do
        local tFloor = solveFloorTime(curPos.Y, curVel.Y, floorY, g)
        if not tFloor then
            if bounceIdx == 1 then return nil end
            break
        end

        local bestT, bestPos, bestNormal, bestRest, bestMu, bestKind, bestKey
        local bestVAfter = nil
        local function considerHit(key, tHit, hPos, normal, rest, mu, kind)
            if not tHit then return end
            if key == lastSurfaceKey and tHit < 0.04 then return end
            if not bestT or tHit < bestT then
                bestT, bestPos, bestNormal, bestRest, bestMu, bestKind, bestKey = tHit, hPos, normal, rest, mu, kind, key
                bestVAfter = nil
            end
        end

        for i = 1, #hoops do
            local hp = hoops[i]
            local near = true
            if targetHoop then
                near = (hp == targetHoop) or ((hp.goalPos - curPos).Magnitude <= 20)
            else
                near = ((hp.goalPos - curPos).Magnitude <= 60)
            end
            if near then
                local t1, p1, n1, r1, m1, k1 = intersectBoardPlane(curPos, curVel, g, tFloor, hp.board)
                considerHit(hp.id .. ":board", t1, p1, n1, r1, m1, k1)
                if hp.cushion then
                    local t2, p2, n2, r2, m2, k2 = intersectBoardPlane(curPos, curVel, g, tFloor, hp.cushion)
                    considerHit(hp.id .. ":cushion", t2, p2, n2, r2, m2, k2)
                end
                local t3, p3, n3, r3, m3, k3 = intersectRimTorus(curPos, curVel, g, tFloor, hp.rim)
                considerHit(hp.id .. ":rim", t3, p3, n3, r3, m3, k3)
            end
        end

        if bounceIdx == 1 and shotMeta and shotMeta.isInitialShot and targetHoop then
            local tS, pS, dirS, vS = checkScriptedBackRimOut(curPos, curVel, g, bestT or tFloor, targetHoop, shotMeta.launchPos, shotMeta.lastShotMag)
            if tS and (not bestT or tS < bestT) then
                bestT, bestPos, bestNormal, bestKind, bestKey, bestVAfter = tS, pS, dirS, "rim", targetHoop.id .. ":scriptrim", vS
            end
        end

        if not bestT then
            local landPos = Vector3.new(curPos.X + curVel.X * tFloor, floorY + 0.08, curPos.Z + curVel.Z * tFloor)
            return landPos, totalT + tFloor, bounces, curVel.X, curVel.Z
        end

        local vAfter = bestVAfter
        if not vAfter then
            local nvx, nvy, nvz
            nvx, nvy, nvz, wx, wy, wz = bounceSphere(
                curVel.X, curVel.Y - g * bestT, curVel.Z,
                wx, wy, wz,
                bestNormal.X, bestNormal.Y, bestNormal.Z,
                bestRest, bestMu
            )
            vAfter = Vector3.new(nvx, nvy, nvz)
        else
            wx, wy, wz = 0, 0, 0
        end

        totalT = totalT + bestT
        bounces[#bounces + 1] = { pos = bestPos, t = totalT, kind = bestKind }
        curPos = bestPos + bestNormal * 0.04
        curVel = vAfter
        lastSurfaceKey = bestKey
    end

    local tAfter = solveFloorTime(curPos.Y, curVel.Y, floorY, g)
    if not tAfter then return nil end
    local landPos = Vector3.new(curPos.X + curVel.X * tAfter, floorY + 0.08, curPos.Z + curVel.Z * tAfter)
    return landPos, totalT + tAfter, bounces, curVel.X, curVel.Z
end

local function drawRing3D(lines, unitPts, centerPos, radius, color, writeColor)
    local segs = #lines
    for i = 1, segs do
        local u = unitPts[i]
        local world = Vector3.new(centerPos.X + u.c * radius, centerPos.Y, centerPos.Z + u.s * radius)
        local screen, onScreen = WorldToScreen(world)
        ringPts[i] = screen
        ringVis[i] = onScreen and screen ~= nil
    end
    for i = 1, segs do
        local j = (i % segs) + 1
        local line = lines[i]
        if writeColor then line.Color = color end
        if ringVis[i] and ringVis[j] then
            line.From = ringPts[i]
            line.To = ringPts[j]
            line.Visible = true
        else
            line.Visible = false
        end
    end
end

local function drawArcSegment(lines, startIdx, count, p0, p1, duration, g, color, thickness)
    if count <= 0 then return end
    if duration <= 0.01 then
        for k = 1, count do
            local idx = startIdx + k - 1
            if arcLineVisible[idx] then
                lines[idx].Visible = false
                arcLineVisible[idx] = false
            end
        end
        return
    end
    thickness = thickness or 2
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
        local idx = startIdx + k - 1
        local line = lines[idx]
        if line then
            if prevVis and prevScreen and curVis and curScreen then
                line.From = prevScreen
                line.To = curScreen
                line.Color = color
                if arcLineThick[idx] ~= thickness then
                    line.Thickness = thickness
                    arcLineThick[idx] = thickness
                end
                if not arcLineVisible[idx] then
                    line.Visible = true
                    arcLineVisible[idx] = true
                end
            elseif arcLineVisible[idx] then
                line.Visible = false
                arcLineVisible[idx] = false
            end
        end
        prevScreen, prevVis = curScreen, curVis
    end
end

-- Evaluates position and velocity along a fitted parabola at wall-clock time t
local function evalParabola(fit, t, g)
    local tau = t - fit.tRef
    local px = fit.x0 + fit.vx * tau
    local py = fit.y0 + fit.vy0 * tau - 0.5 * g * tau * tau
    local pz = fit.z0 + fit.vz * tau
    return Vector3.new(px, py, pz), Vector3.new(fit.vx, fit.vy0 - g * tau, fit.vz)
end

-- Fits an exact gravity-removed OLS parabola without table-copy churn;
-- automatically strips leading Lerp(-65*dt) corner smear on post-bounce arcs.
local function fitParabolaOLS(samples, g, isPostBounce)
    local function runFit(arr, startIdx)
        local total = #arr
        local n = total - startIdx + 1
        if n < CFG.MIN_FIT_SAMPLES then return nil end
        local tRef = arr[startIdx].t
        local span = arr[total].t - tRef
        local minSpan = isPostBounce and CFG.REB_STAGE1_SPAN or CFG.SHOT_STAGE1_SPAN
        if span < minSpan then return nil end

        local sT, sX, sU, sZ = 0, 0, 0, 0
        for i = startIdx, total do
            local dt = arr[i].t - tRef
            local p = arr[i].pos
            sT = sT + dt
            sX = sX + p.X
            sU = sU + (p.Y + 0.5 * g * dt * dt)
            sZ = sZ + p.Z
        end
        local mT, mX, mU, mZ = sT / n, sX / n, sU / n, sZ / n

        local sTT, sTX, sTU, sTZ = 0, 0, 0, 0
        for i = startIdx, total do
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
        for i = startIdx, total do
            local dt = arr[i].t - tRef
            local p = arr[i].pos
            local ex = p.X - (x0 + vx * dt)
            local ey = p.Y - (y0 + vy0 * dt - 0.5 * g * dt * dt)
            local ez = p.Z - (z0 + vz * dt)
            local e2 = ex * ex + ey * ey + ez * ez
            if i == startIdx then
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

    local total = #samples
    local baseFit = runFit(samples, 1)
    if not baseFit then return nil end

    if isPostBounce and total >= 6 then
        local maxStart = math.min(5, total - CFG.MIN_FIT_SAMPLES)
        local bestStart = 1
        local bestFit = baseFit
        local bestScore = baseFit.rms
        for sIdx = 2, maxStart do
            local cand = runFit(samples, sIdx)
            if cand then
                local score = cand.rms + 0.008 * (sIdx - 1)
                if score < bestScore then
                    bestScore = score
                    bestStart = sIdx
                    bestFit = cand
                end
            end
        end
        if bestStart > 1 and bestFit.rms < baseFit.rms - 0.03 then
            local drop = bestStart - 1
            for i = 1, total - drop do
                samples[i] = samples[i + drop]
            end
            for i = total - drop + 1, total do
                samples[i] = nil
            end
            return bestFit
        end
        return baseFit
    end

    if not isPostBounce and total >= 8 then
        local maxStart = math.min(8, total - 5)
        local bestStart = 1
        local bestFit = baseFit
        local bestScore = baseFit.rms
        for sIdx = 2, maxStart do
            local cand = runFit(samples, sIdx)
            if cand then
                local score = cand.rms + 0.006 * (sIdx - 1)
                if score < bestScore then
                    bestScore = score
                    bestStart = sIdx
                    bestFit = cand
                end
            end
        end
        if bestStart > 1 and bestFit.rms < baseFit.rms - 0.025 then
            local drop = bestStart - 1
            for i = 1, total - drop do
                samples[i] = samples[i + drop]
            end
            for i = total - drop + 1, total do
                samples[i] = nil
            end
            return bestFit
        end
    end

    local bestStart = 1
    local bestFit = baseFit
    for _ = 1, 2 do
        if not bestFit or (total - bestStart + 1) < CFG.MIN_FIT_SAMPLES + 2 or bestFit.firstErr <= CFG.CORNER_TRIM_THRESH then
            break
        end
        local cand = runFit(samples, bestStart + 1)
        if not cand then break end
        bestStart = bestStart + 1
        bestFit = cand
    end
    if bestStart > 1 then
        local drop = bestStart - 1
        for i = 1, total - drop do
            samples[i] = samples[i + drop]
        end
        for i = total - drop + 1, total do
            samples[i] = nil
        end
    end
    return bestFit
end

local function triggerBounce(st, pos, now)
    st.samples = { { t = now, pos = pos } }
    st.fit = nil
    st.outlierCount = 0
    st.segId = st.segId + 1
    st.bounceCount = st.bounceCount + 1
    st.lastBounceAt = now
    st.lastBounceY = pos.Y
    st.launchQuarantineUntil = 0
    st.spinSumX = 0
    st.spinSumY = 0
    st.spinSumZ = 0
    st.spinCount = 0
    st.spinX = 0
    st.spinY = 0
    st.spinZ = 0
    st.prevCFAt = nil
end

-- Pure-position + live CFrame 3D spin + attribute-flip tracker:
-- skips hand-release smear, measures real backspin/sidespin/roll,
-- and keeps sharpening initial shots until Stage 5 approach lock.
local function updateBallSegment(key, pos, cf, now, g, floorY, attrBounce)
    local st = ballTrack[key]
    if not st then
        st = {
            samples = { { t = now, pos = pos } },
            lastSampleAt = now,
            lastPos = pos,
            lastPosAt = now,
            segId = 1,
            bounceCount = 0,
            lastBounceAt = 0,
            lastBounceY = 0,
            fit = nil,
            outlierCount = 0,
            estSpeed = 0,
            estVy = 0,
            lastAttrAt = nil,
            midShot = false,
            putback = false,
            hitBoard = false,
            activeAttr = false,
            prevHitBoard = false,
            prevActive = false,
            launchPos = nil,
            lastShotMag = nil,
            targetGoalAddr = nil,
            launchQuarantineUntil = 0,
            spinSumX = 0,
            spinSumY = 0,
            spinSumZ = 0,
            spinCount = 0,
            spinX = 0,
            spinY = 0,
            spinZ = 0,
            prevR = cf and cf.RightVector or nil,
            prevU = cf and cf.UpVector or nil,
            prevL = cf and cf.LookVector or nil,
            prevCFAt = cf and now or nil,
        }
        ballTrack[key] = st
        return st
    end

    local prevPos = st.lastPos
    local moved = (pos - prevPos).Magnitude
    if moved > 0.015 then
        st.lastPos = pos
        st.lastPosAt = now

        if cf then
            if st.prevCFAt and now >= (st.launchQuarantineUntil or 0) and st.spinCount < 45 then
                local wx, wy, wz = extractOmega(st.prevR, st.prevU, st.prevL, cf.RightVector, cf.UpVector, cf.LookVector, now - st.prevCFAt)
                if wx then
                    local sc = st.spinCount + 1
                    st.spinSumX = st.spinSumX + wx
                    st.spinSumY = st.spinSumY + wy
                    st.spinSumZ = st.spinSumZ + wz
                    st.spinCount = sc
                    st.spinX = st.spinSumX / sc
                    st.spinY = st.spinSumY / sc
                    st.spinZ = st.spinSumZ / sc
                end
            end
            st.prevR = cf.RightVector
            st.prevU = cf.UpVector
            st.prevL = cf.LookVector
            st.prevCFAt = now
        end

        -- Quarantine early hand-release Lerp transient so initial left/right aim isn't skewed
        if st.bounceCount == 0 and st.launchQuarantineUntil and now < st.launchQuarantineUntil then
            return st
        end

        -- Instant attribute-driven bounce (HitBackboard / Active flip) with 0.06s debounce
        if attrBounce and (now - st.lastBounceAt >= 0.06) then
            triggerBounce(st, pos, now)
            st.lastSampleAt = now
            return st
        end

        -- Floor bounce trigger so post-floor rebounds lock cleanly
        if st.fit and (now - st.lastBounceAt >= 0.06)
            and pos.Y <= floorY + CFG.BALL_RADIUS + 0.50
            and prevPos.Y <= floorY + CFG.BALL_RADIUS + 0.45
            and pos.Y > prevPos.Y + 0.04
            and st.estVy < -2.5 then
            triggerBounce(st, pos, now)
            st.lastSampleAt = now
            return st
        end

        if now - st.lastSampleAt >= CFG.SAMPLE_INTERVAL then
            st.lastSampleAt = now

            if st.fit then
                local predPos = evalParabola(st.fit, now, g)
                local err = (pos - predPos).Magnitude
                if err > CFG.HARD_BOUNCE_RESIDUAL and (now - st.lastBounceAt >= 0.06) then
                    triggerBounce(st, pos, now)
                    return st
                elseif err > CFG.SOFT_BOUNCE_RESIDUAL then
                    st.outlierCount = st.outlierCount + 1
                    if st.outlierCount >= 2 and (now - st.lastBounceAt >= 0.06) then
                        triggerBounce(st, pos, now)
                    end
                    return st
                end
                st.outlierCount = 0
            end

            local isPostBounce = st.bounceCount >= 1
            local lockedFinal
            if isPostBounce then
                lockedFinal = (st.fit ~= nil and st.fit.span >= CFG.REB_STAGE3_SPAN and st.fit.rms <= 0.10)
            else
                lockedFinal = (st.fit ~= nil and ((reboundSmooth.key == key and reboundSmooth.stage >= 5) or st.fit.span >= 1.60))
            end
            if not lockedFinal then
                local samples = st.samples
                samples[#samples + 1] = { t = now, pos = pos }
                if #samples > CFG.MAX_SEG_SAMPLES then
                    table.remove(samples, 1)
                end

                if #samples >= CFG.MIN_FIT_SAMPLES then
                    local fit = fitParabolaOLS(samples, g, isPostBounce)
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
                    if span >= 0.030 then
                        local dp = newest.pos - first.pos
                        local vx = dp.X / span
                        local vz = dp.Z / span
                        local vy = (dp.Y / span) + 0.5 * g * span
                        st.estSpeed = math.sqrt(vx * vx + vy * vy + vz * vz)
                        st.estVy = vy
                    end
                end
            else
                local _, fVel = evalParabola(st.fit, now, g)
                st.estSpeed = fVel.Magnitude
                st.estVy = fVel.Y
            end
        end
    elseif now - st.lastPosAt > CFG.BALL_STALE_SEC then
        st.samples = { { t = now, pos = pos } }
        st.lastSampleAt = now
        st.fit = nil
        st.outlierCount = 0
        st.estSpeed = 0
        st.estVy = 0
        st.bounceCount = 0
        st.lastBounceAt = 0
        st.launchPos = nil
        st.lastShotMag = nil
        st.targetGoalAddr = nil
        st.launchQuarantineUntil = 0
        st.spinSumX = 0
        st.spinSumY = 0
        st.spinSumZ = 0
        st.spinCount = 0
        st.spinX = 0
        st.spinY = 0
        st.spinZ = 0
        st.prevCFAt = nil
    end

    return st
end

local function readTargetGoalAddr(ball)
    local af = ball:FindFirstChild("Attributes")
    local gValObj = af and af:FindFirstChild("lastShotGoal")
    if not gValObj then return nil end
    local okV, gPart = pcall(_getVal, gValObj)
    if not (okV and gPart) then return nil end
    local okA, addr = pcall(_getAddr, gPart)
    return (okA and addr) or gPart
end

local function findActiveReboundBall(root, floorY, maxDist, g, now)
    local balls = refreshBallList(now)
    if #balls == 0 then return nil end

    local held = refreshHeldKeys(now)
    local activeKey = reboundSmooth.key
    local scanOthers = (not activeKey) or (now - lastFullBallScanAt >= 0.10)
    if scanOthers then
        lastFullBallScanAt = now
    end

    local rootPos = root.Position
    local bestBall, bestPos, bestTrack, bestDist, bestIsShot, bestKey

    for i = 1, #balls do
        local rec = balls[i]
        local b = rec.part
        local key = rec.key
        local isCurActive = (activeKey == key)

        if held[key] then
            trackedShotBalls[key] = nil
            ballTrack[key] = nil
            rec.lastScanPos = nil
        elseif isCurActive or scanOthers then
            local okP, pos = pcall(_getPos, b)
            if okP and pos then
                local dx = pos.X - rootPos.X
                local dz = pos.Z - rootPos.Z
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist <= maxDist then
                    local stPrev = ballTrack[key]
                    local prevPos = (stPrev and stPrev.lastPos) or rec.lastScanPos
                    rec.lastScanPos = pos
                    local heightAboveFloor = pos.Y - floorY
                    local movedSmall = prevPos and ((pos - prevPos).Magnitude <= 0.03) or false

                    -- Resting floor balls skip GetAttribute and OLS entirely
                    if not isCurActive and movedSmall and heightAboveFloor <= 1.15 then
                        trackedShotBalls[key] = nil
                    else
                        local attrBounce = false
                        local midShot, putback, hitBoard, activeAttr = false, false, false, false
                        if stPrev then
                            local pollAttrs = isCurActive or (not stPrev.lastAttrAt) or (now - stPrev.lastAttrAt >= 0.05)
                            if pollAttrs then
                                stPrev.lastAttrAt = now
                                midShot = readAttr(b, "MidShot") == true
                                putback = readAttr(b, "Putback") == true
                                hitBoard = readAttr(b, "HitBackboard") == true
                                activeAttr = readAttr(b, "Active") == true
                                if midShot and not stPrev.midShot then
                                    stPrev.launchPos = pos
                                    stPrev.lastShotMag = readAttr(b, "LastShotMagnitude")
                                    stPrev.targetGoalAddr = readTargetGoalAddr(b)
                                    stPrev.bounceCount = 0
                                    stPrev.lastBounceAt = 0
                                    stPrev.launchQuarantineUntil = now + CFG.LAUNCH_QUARANTINE_SEC
                                    stPrev.samples = {}
                                    stPrev.fit = nil
                                    stPrev.outlierCount = 0
                                    stPrev.segId = stPrev.segId + 1
                                    stPrev.spinSumX = 0
                                    stPrev.spinSumY = 0
                                    stPrev.spinSumZ = 0
                                    stPrev.spinCount = 0
                                    stPrev.spinX = 0
                                    stPrev.spinY = 0
                                    stPrev.spinZ = 0
                                    stPrev.prevCFAt = nil
                                elseif midShot and not stPrev.launchPos then
                                    stPrev.launchPos = pos
                                    stPrev.lastShotMag = readAttr(b, "LastShotMagnitude")
                                    stPrev.targetGoalAddr = readTargetGoalAddr(b)
                                end
                                local hbFlipped = (hitBoard and not stPrev.prevHitBoard)
                                local actFlipped = (activeAttr and not stPrev.prevActive and (pos.Y > floorY + 6.5) and stPrev.fit ~= nil and stPrev.bounceCount == 0)
                                attrBounce = hbFlipped or actFlipped
                                stPrev.prevHitBoard = hitBoard
                                stPrev.prevActive = activeAttr
                                stPrev.midShot = midShot
                                stPrev.putback = putback
                                stPrev.hitBoard = hitBoard
                                stPrev.activeAttr = activeAttr
                            else
                                midShot = stPrev.midShot
                                putback = stPrev.putback
                                hitBoard = stPrev.hitBoard
                                activeAttr = stPrev.activeAttr
                            end
                        end

                        local okCF, cf = pcall(_getCFrame, b)
                        local st = updateBallSegment(key, pos, okCF and cf or nil, now, g, floorY, attrBounce)
                        if not stPrev then
                            st.lastAttrAt = now
                            st.midShot = readAttr(b, "MidShot") == true
                            st.putback = readAttr(b, "Putback") == true
                            st.hitBoard = readAttr(b, "HitBackboard") == true
                            st.activeAttr = readAttr(b, "Active") == true
                            st.prevHitBoard = st.hitBoard
                            st.prevActive = st.activeAttr
                            if st.midShot then
                                st.launchPos = pos
                                st.lastShotMag = readAttr(b, "LastShotMagnitude")
                                st.targetGoalAddr = readTargetGoalAddr(b)
                                st.launchQuarantineUntil = now + CFG.LAUNCH_QUARANTINE_SEC
                                st.samples = {}
                            end
                            midShot = st.midShot
                            putback = st.putback
                            hitBoard = st.hitBoard
                        end

                        local speed = st.estSpeed
                        local vy = st.estVy
                        if st.fit then
                            local _, fVel = evalParabola(st.fit, now, g)
                            speed = fVel.Magnitude
                            vy = fVel.Y
                        end

                        local movingAir = (speed > 1.5) and (heightAboveFloor > 1.2 or vy > 3.5 or midShot)
                        local postBounceWait = isCurActive and (not st.fit) and (now - st.lastPosAt <= 0.15) and (heightAboveFloor > 1.0)

                        if movingAir or postBounceWait then
                            local highArc = heightAboveFloor >= 6.0
                            if (midShot and (speed > 0.5 or heightAboveFloor > 1.2))
                                or ((putback or hitBoard or highArc) and speed > 1.5) then
                                trackedShotBalls[key] = now + 4.0
                            end

                            local latched = trackedShotBalls[key] and now <= trackedShotBalls[key]
                            if latched then
                                local score = isCurActive and (dist - 40) or dist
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
            else
                rec.lastScanPos = nil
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
    reboundDrawingsVisible = true
    local tLand = math.max(0.02, landAtTick - now)
    local color, tag = modeColorAndTag(mode)
    local ringRadius = Options.ReboundRingRadius.Value

    -- 1. Outer 3D landing ring on court floor (write Color only when changed)
    local writeOuterColor = (lastOuterColor ~= color)
    drawRing3D(reboundOuterLines, RING_OUTER_UNIT, landPos, ringRadius, color, writeOuterColor)
    if writeOuterColor then lastOuterColor = color end

    -- 2. Shrinking inner 3D timing ring
    local frac = math.max(0.12, math.min(1.0, tLand / 1.4))
    local writeInnerColor = (lastInnerColor ~= color)
    drawRing3D(reboundInnerLines, RING_INNER_UNIT, landPos, ringRadius * frac, color, writeInnerColor)
    if writeInnerColor then lastInnerColor = color end

    -- 3. Center dot at landing spot
    if reboundCenterDot then
        local cScreen, cVis = WorldToScreen(landPos)
        if cVis and cScreen then
            reboundCenterDot.Position = cScreen
            if lastCenterColor ~= color then
                reboundCenterDot.Color = color
                lastCenterColor = color
            end
            reboundCenterDot.Visible = true
        else
            reboundCenterDot.Visible = false
        end
    end

    -- Collect active upcoming bounce points from wall-clock timestamps into preallocated buffer
    local activeCount = 0
    if bounces then
        for i = 1, #bounces do
            local b = bounces[i]
            local bt = b.hitAtTick and (b.hitAtTick - now) or 0
            if bt > 0.03 and bt < tLand - 0.03 then
                activeCount = activeCount + 1
                local slot = activeBouncesBuf[activeCount]
                if not slot then
                    slot = {}
                    activeBouncesBuf[activeCount] = slot
                end
                slot.pos = b.pos
                slot.t = bt
                slot.kind = b.kind
            end
        end
    end
    for i = activeCount + 1, #activeBouncesBuf do
        activeBouncesBuf[i] = nil
    end

    -- 4. First bounce impact marker (on backboard or rim)
    if reboundBounceDot then
        if activeCount >= 1 then
            local b1 = activeBouncesBuf[1]
            local bScreen, bVis = WorldToScreen(b1.pos)
            if bVis and bScreen then
                reboundBounceDot.Position = bScreen
                local bColor = (b1.kind == "rim") and COLOR_RIM or COLOR_BANK
                if lastBounceColor ~= bColor then
                    reboundBounceDot.Color = bColor
                    lastBounceColor = bColor
                end
                reboundBounceDot.Visible = true
            else
                reboundBounceDot.Visible = false
            end
        else
            reboundBounceDot.Visible = false
        end
    end

    -- 5. Smooth 3D multi-segment parabolic flight arc (bold post-bounce deflection path)
    local arcEnabled = Toggles.ReboundArc.Value and drawBallPos ~= nil
    if arcEnabled then
        if activeCount >= 2 then
            local b1 = activeBouncesBuf[1]
            local b2 = activeBouncesBuf[2]
            local b1Color = (b1.kind == "rim") and COLOR_RIM or COLOR_BANK
            drawArcSegment(reboundArcLines, 1, 5, drawBallPos, b1.pos, b1.t, g, COLOR_SHOT, 2)
            drawArcSegment(reboundArcLines, 6, 4, b1.pos, b2.pos, b2.t - b1.t, g, b1Color, 3)
            drawArcSegment(reboundArcLines, 10, 7, b2.pos, landPos, tLand - b2.t, g, color, 3)
        elseif activeCount == 1 then
            local b1 = activeBouncesBuf[1]
            drawArcSegment(reboundArcLines, 1, 7, drawBallPos, b1.pos, b1.t, g, COLOR_SHOT, 2)
            drawArcSegment(reboundArcLines, 8, 9, b1.pos, landPos, tLand - b1.t, g, color, 3)
        else
            drawArcSegment(reboundArcLines, 1, CFG.ARC_SEGS, drawBallPos, landPos, tLand, g, color, 2)
        end
    else
        for i = 1, CFG.ARC_SEGS do
            if arcLineVisible[i] then
                reboundArcLines[i].Visible = false
                arcLineVisible[i] = false
            end
        end
    end

    -- 5b. 3D floor direction arrow (projects last predicted bounce -> landing spot pre-bounce)
    local dirLinesOk = (#reboundDirLines == CFG.DIR_SEGS)
    local aStart, aTip, aLeft, aRight
    if dirLinesOk then
        local drewPreBounce = false
        if activeCount >= 1 then
            local lastB = activeBouncesBuf[activeCount]
            local bx = lastB.pos.X
            local bz = lastB.pos.Z
            local vx = landPos.X - bx
            local vz = landPos.Z - bz
            local dist = math.sqrt(vx * vx + vz * vz)
            if dist >= 1.5 then
                local dx, dz = vx / dist, vz / dist
                local px, pz = -dz, dx
                local stopBack = math.min(ringRadius * 0.85, dist * 0.35)
                local wingBack = ringRadius * 0.42
                local wingSide = ringRadius * 0.32
                aStart = Vector3.new(bx, landPos.Y, bz)
                aTip = Vector3.new(landPos.X - dx * stopBack, landPos.Y, landPos.Z - dz * stopBack)
                aLeft = Vector3.new(aTip.X - dx * wingBack + px * wingSide, landPos.Y, aTip.Z - dz * wingBack + pz * wingSide)
                aRight = Vector3.new(aTip.X - dx * wingBack - px * wingSide, landPos.Y, aTip.Z - dz * wingBack - pz * wingSide)
                drewPreBounce = true
            end
        end
        if not drewPreBounce and reboundSmooth.hasLandDir then
            local dx, dz = reboundSmooth.landDirX, reboundSmooth.landDirZ
            local px, pz = -dz, dx
            local shaftLen = ringRadius * 1.45
            local wingBack = ringRadius * 0.42
            local wingSide = ringRadius * 0.32
            aStart = landPos
            aTip = Vector3.new(landPos.X + dx * shaftLen, landPos.Y, landPos.Z + dz * shaftLen)
            aLeft = Vector3.new(aTip.X - dx * wingBack + px * wingSide, landPos.Y, aTip.Z - dz * wingBack + pz * wingSide)
            aRight = Vector3.new(aTip.X - dx * wingBack - px * wingSide, landPos.Y, aTip.Z - dz * wingBack - pz * wingSide)
        end
    end

    if aStart and aTip and aLeft and aRight then
        local sBase, vBase = WorldToScreen(aStart)
        local sTip, vTip = WorldToScreen(aTip)
        local sLeft, vLeft = WorldToScreen(aLeft)
        local sRight, vRight = WorldToScreen(aRight)
        if vBase and sBase and vTip and sTip and vLeft and sLeft and vRight and sRight then
            local writeDirColor = (lastDirColor ~= color)
            local l1, l2, l3 = reboundDirLines[1], reboundDirLines[2], reboundDirLines[3]
            l1.From = sBase; l1.To = sTip
            l2.From = sTip;  l2.To = sLeft
            l3.From = sTip;  l3.To = sRight
            if writeDirColor then
                l1.Color = color; l2.Color = color; l3.Color = color
                lastDirColor = color
            end
            if not dirLinesVisible then
                l1.Visible = true; l2.Visible = true; l3.Visible = true
                dirLinesVisible = true
            end
        elseif dirLinesVisible then
            for i = 1, CFG.DIR_SEGS do reboundDirLines[i].Visible = false end
            dirLinesVisible = false
        end
    elseif dirLinesVisible then
        for i = 1, CFG.DIR_SEGS do reboundDirLines[i].Visible = false end
        dirLinesVisible = false
    end

    -- 6. Landing countdown label (write Text/Color only when changed)
    if reboundLabel then
        local lScreen, lVis = WorldToScreen(Vector3.new(landPos.X, landPos.Y + 0.45, landPos.Z))
        if lVis and lScreen then
            reboundLabel.Position = lScreen
            if lastLabelColor ~= color then
                reboundLabel.Color = color
                lastLabelColor = color
            end
            local txt = string.format("%s  %.1fs", tag, tLand)
            if lastLabelText ~= txt then
                reboundLabel.Text = txt
                lastLabelText = txt
            end
            reboundLabel.Visible = true
        else
            reboundLabel.Visible = false
        end
    end
end

local function predictFromFit(st, floorY, g, now, isShot)
    if not st or not st.fit then return nil end
    local fitPos, fitVel = evalParabola(st.fit, now, g)
    local targetHoop = st.targetGoalAddr and hoopByGoalKey[st.targetGoalAddr] or nil
    local meta = {
        targetHoop = targetHoop,
        isInitialShot = isShot and (st.bounceCount == 0),
        launchPos = st.launchPos,
        lastShotMag = st.lastShotMag,
        hasLiveSpin = (st.spinCount >= 4),
        wx = st.spinX,
        wy = st.spinY,
        wz = st.spinZ,
    }
    return predictTrajectory(fitPos, fitVel, floorY, g, now, meta)
end

local function setLandDir(vx, vz)
    if vx and vz then
        local spd = math.sqrt(vx * vx + vz * vz)
        if spd >= 2.0 then
            reboundSmooth.landDirX = vx / spd
            reboundSmooth.landDirZ = vz / spd
            reboundSmooth.hasLandDir = true
            return
        end
    end
    reboundSmooth.hasLandDir = false
end

local function estimateFloorY(char, root, now)
    if reboundSmooth.key then
        local stAct = ballTrack[reboundSmooth.key]
        local hp = stAct and stAct.targetGoalAddr and hoopByGoalKey[stAct.targetGoalAddr]
        if hp and hp.floorY then
            reboundFloorY = hp.floorY
            return hp.floorY
        end
    end
    if not reboundFloorY or (now - lastFloorCheckAt >= 1.0 and readAttr(char, "InAir") ~= true) then
        lastFloorCheckAt = now
        if cachedFootChar ~= char then
            cachedFootChar = char
            cachedFoot = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
        end
        local est = nil
        if cachedFoot then
            local okP, fPos = pcall(_getPos, cachedFoot)
            local okS, fSize = pcall(_getSize, cachedFoot)
            if okP and fPos and okS and fSize then
                est = fPos.Y - fSize.Y * 0.5 - 0.10
            else
                cachedFoot = nil
            end
        end
        if not est then
            est = root.Position.Y - CFG.GROUND_OFFSET_FROM_HRP
        end
        if not reboundFloorY or math.abs(est - reboundFloorY) > 0.8 then
            reboundFloorY = est
        end
    end
    return reboundFloorY
end

local function updateReboundHighlight()
    if not running or not Toggles.ReboundESP.Value then
        hideReboundDrawings()
        return
    end

    local now = tick()
    if not reboundSmooth.key and (now - lastIdleScanAt < 0.045) then
        return
    end
    if not reboundSmooth.key then
        lastIdleScanAt = now
    end

    local char, root = liveCharAndRoot(now)
    if not root then
        hideReboundDrawings()
        return
    end

    pruneCaches(now)
    refreshHoops(now)

    local floorY = estimateFloorY(char, root, now)
    local g = getGravity(now)

    local dt = reboundSmooth.lastAt > 0 and math.max(0.001, math.min(0.1, now - reboundSmooth.lastAt)) or 0.016
    reboundSmooth.lastAt = now

    -- Between 0.010s ball-sample ticks when already tracking a ball, glide smoothly along its fitted parabola
    if reboundSmooth.key and (now - lastActivePollAt < CFG.SAMPLE_INTERVAL) then
        local stCached = ballTrack[reboundSmooth.key]
        if reboundSmooth.displayLandPos and reboundSmooth.landAtTick then
            local cur = reboundSmooth.displayLandPos
            local tgt = reboundSmooth.targetLandPos
            local dx = tgt.X - cur.X
            local dz = tgt.Z - cur.Z
            if dx * dx + dz * dz <= 0.0016 then
                reboundSmooth.displayLandPos = Vector3.new(tgt.X, floorY + 0.08, tgt.Z)
            else
                local alpha = 1 - math.exp(-reboundSmooth.easeRate * dt)
                reboundSmooth.displayLandPos = Vector3.new(cur.X + dx * alpha, floorY + 0.08, cur.Z + dz * alpha)
            end
            if stCached and stCached.fit then
                local targetBallPos = evalParabola(stCached.fit, now, g)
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
            end
            if (now - lastRenderAt >= 0.008) and ensureReboundDrawings() then
                lastRenderAt = now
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
        end
        return
    end

    lastActivePollAt = now
    local ballPart, pos, st, isShot, ballKey = findActiveReboundBall(root, floorY, Options.ReboundMaxDist.Value, g, now)
    if not ballPart or not st then
        if reboundSmooth.displayLandPos and reboundSmooth.landAtTick and now - reboundSmooth.lastValidAt <= CFG.COAST_GRACE_SEC then
            if (now - lastRenderAt >= 0.008) and ensureReboundDrawings() then
                lastRenderAt = now
                renderReboundOverlay(reboundSmooth.visualBallPos, reboundSmooth.displayLandPos, reboundSmooth.bounces, reboundSmooth.landAtTick, reboundSmooth.mode, now, g)
            end
        else
            hideReboundDrawings()
        end
        return
    end

    if st.targetGoalAddr and hoopByGoalKey[st.targetGoalAddr] then
        floorY = hoopByGoalKey[st.targetGoalAddr].floorY
        reboundFloorY = floorY
    end

    if not ensureReboundDrawings() then return end

    local isPostBounce = st.bounceCount >= 1
    local s1Span = isPostBounce and CFG.REB_STAGE1_SPAN or CFG.SHOT_STAGE1_SPAN
    local s2Span = isPostBounce and CFG.REB_STAGE2_SPAN or CFG.SHOT_STAGE2_SPAN
    local s3Span = isPostBounce and CFG.REB_STAGE3_SPAN or CFG.SHOT_STAGE3_SPAN
    local s2Move = isPostBounce and CFG.REB_STAGE2_MOVE or CFG.SHOT_STAGE2_MOVE
    local s3Move = isPostBounce and CFG.REB_STAGE3_MOVE or CFG.SHOT_STAGE3_MOVE
    local s2Rms = isPostBounce and 0.16 or 0.25
    local s3Rms = isPostBounce and 0.11 or 0.18

    if ballKey ~= reboundSmooth.key then
        if not st.fit or st.fit.span < s1Span or st.fit.rms > 0.35 then
            if reboundSmooth.displayLandPos and reboundSmooth.landAtTick and now - reboundSmooth.lastValidAt <= CFG.COAST_GRACE_SEC then
                if now - lastRenderAt >= 0.008 then
                    lastRenderAt = now
                    renderReboundOverlay(reboundSmooth.visualBallPos, reboundSmooth.displayLandPos, reboundSmooth.bounces, reboundSmooth.landAtTick, reboundSmooth.mode, now, g)
                end
            else
                hideReboundDrawings()
            end
            return
        end

        local rawLandPos, rawTLand, rawBounces, lvx, lvz = predictFromFit(st, floorY, g, now, isShot)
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
        reboundSmooth.easeRate = isPostBounce and 18 or 10
        reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
        reboundSmooth.landAtTick = now + rawTLand
        reboundSmooth.mode = classifyMode(isShot, rawBounces)
        setLandDir(lvx, lvz)
        reboundSmooth.visualBallPos = nil
    else
        reboundSmooth.lastValidAt = now
        if st.segId ~= reboundSmooth.segId then
            reboundSmooth.segId = st.segId
            reboundSmooth.stage = 0
        end

        if reboundSmooth.stage == 0 and st.fit and st.fit.span >= s1Span and st.fit.rms <= 0.35 then
            local rawLandPos, rawTLand, rawBounces, lvx, lvz = predictFromFit(st, floorY, g, now, isShot)
            if rawLandPos and rawTLand then
                local target = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                reboundSmooth.targetLandPos = target
                if not reboundSmooth.displayLandPos then
                    reboundSmooth.displayLandPos = target
                end
                reboundSmooth.easeRate = isPostBounce and 18 or 12
                reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                reboundSmooth.landAtTick = now + rawTLand
                reboundSmooth.mode = classifyMode(isShot, rawBounces)
                setLandDir(lvx, lvz)
                reboundSmooth.stage = 1
            end
        elseif reboundSmooth.stage == 1 and st.fit and st.fit.span >= s2Span and st.fit.rms <= s2Rms then
            reboundSmooth.stage = 2
            local rawLandPos, rawTLand, rawBounces, lvx, lvz = predictFromFit(st, floorY, g, now, isShot)
            if rawLandPos and rawTLand and reboundSmooth.targetLandPos then
                local dx = rawLandPos.X - reboundSmooth.targetLandPos.X
                local dz = rawLandPos.Z - reboundSmooth.targetLandPos.Z
                local flatDist = math.sqrt(dx * dx + dz * dz)
                local newMode = classifyMode(isShot, rawBounces)
                if flatDist > s2Move or (newMode ~= reboundSmooth.mode and flatDist > CFG.SHOT_STAGE2_MODE) then
                    reboundSmooth.targetLandPos = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                    reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                    reboundSmooth.landAtTick = now + rawTLand
                    reboundSmooth.mode = newMode
                    setLandDir(lvx, lvz)
                    reboundSmooth.easeRate = isPostBounce and 14 or 8
                end
            end
        elseif reboundSmooth.stage == 2 and st.fit and st.fit.span >= s3Span and st.fit.rms <= s3Rms then
            reboundSmooth.stage = 3
            local rawLandPos, rawTLand, rawBounces, lvx, lvz = predictFromFit(st, floorY, g, now, isShot)
            if rawLandPos and rawTLand and reboundSmooth.targetLandPos then
                local dx = rawLandPos.X - reboundSmooth.targetLandPos.X
                local dz = rawLandPos.Z - reboundSmooth.targetLandPos.Z
                local flatDist = math.sqrt(dx * dx + dz * dz)
                local newMode = classifyMode(isShot, rawBounces)
                if flatDist > s3Move or (not isPostBounce and newMode ~= reboundSmooth.mode) then
                    reboundSmooth.targetLandPos = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                    reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                    reboundSmooth.landAtTick = now + rawTLand
                    reboundSmooth.mode = newMode
                    setLandDir(lvx, lvz)
                    reboundSmooth.easeRate = isPostBounce and 12 or 9
                end
            end
        elseif not isPostBounce and reboundSmooth.stage == 3 and st.fit and st.fit.span >= CFG.SHOT_STAGE4_SPAN and st.fit.rms <= 0.14 then
            reboundSmooth.stage = 4
            local rawLandPos, rawTLand, rawBounces, lvx, lvz = predictFromFit(st, floorY, g, now, isShot)
            if rawLandPos and rawTLand and reboundSmooth.targetLandPos then
                local dx = rawLandPos.X - reboundSmooth.targetLandPos.X
                local dz = rawLandPos.Z - reboundSmooth.targetLandPos.Z
                local flatDist = math.sqrt(dx * dx + dz * dz)
                local newMode = classifyMode(isShot, rawBounces)
                if flatDist > CFG.SHOT_STAGE4_MOVE or newMode ~= reboundSmooth.mode then
                    reboundSmooth.targetLandPos = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                    reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                    reboundSmooth.landAtTick = now + rawTLand
                    reboundSmooth.mode = newMode
                    setLandDir(lvx, lvz)
                    reboundSmooth.easeRate = 10
                end
            end
        elseif not isPostBounce and (reboundSmooth.stage == 3 or reboundSmooth.stage == 4) and st.fit and st.estVy < -4 and st.fit.rms <= 0.16 then
            local hp = st.targetGoalAddr and hoopByGoalKey[st.targetGoalAddr] or cachedHoops[1]
            if hp and hp.rim then
                local distRim = (pos - hp.rim.center).Magnitude
                if distRim >= CFG.APPROACH_MIN_DIST and distRim <= CFG.APPROACH_MAX_DIST then
                    reboundSmooth.stage = 5
                    local rawLandPos, rawTLand, rawBounces, lvx, lvz = predictFromFit(st, floorY, g, now, isShot)
                    if rawLandPos and rawTLand and reboundSmooth.targetLandPos then
                        local dx = rawLandPos.X - reboundSmooth.targetLandPos.X
                        local dz = rawLandPos.Z - reboundSmooth.targetLandPos.Z
                        local flatDist = math.sqrt(dx * dx + dz * dz)
                        local newMode = classifyMode(isShot, rawBounces)
                        if flatDist > CFG.SHOT_STAGE5_MOVE or newMode ~= reboundSmooth.mode then
                            reboundSmooth.targetLandPos = Vector3.new(rawLandPos.X, floorY + 0.08, rawLandPos.Z)
                            reboundSmooth.bounces = buildAbsBounces(rawBounces, now)
                            reboundSmooth.landAtTick = now + rawTLand
                            reboundSmooth.mode = newMode
                            setLandDir(lvx, lvz)
                            reboundSmooth.easeRate = 14
                        end
                    end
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
    if dx * dx + dz * dz <= 0.0016 then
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
        print(string.format("[Rebound] %s seg=%d stg=%d span=%.2f rms=%.3f h=%.1f t=%.2fs b=%d w=(%.0f,%.0f,%.0f) nW=%d",
            reboundSmooth.mode,
            reboundSmooth.segId,
            reboundSmooth.stage,
            spanVal,
            rmsVal,
            pos.Y - floorY,
            math.max(0.02, reboundSmooth.landAtTick - now),
            #reboundSmooth.bounces,
            st.spinX or 0,
            st.spinY or 0,
            st.spinZ or 0,
            st.spinCount or 0))
    end

    if now - lastRenderAt >= 0.008 then
        lastRenderAt = now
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

return {
    unload = function()
        if reboundRenderConn then
            pcall(function() reboundRenderConn:Disconnect() end)
            reboundRenderConn = nil
        end
        destroyReboundDrawings()
        cachedBallsFolder = nil
        cachedBalls = {}
        cachedHoops = {}
        hoopByGoalKey = {}
        cachedFoot = nil
        cachedFootChar = nil
        ballTrack = {}
        trackedShotBalls = {}
    end,
}
end)()

Library:OnUnload(function()
    running = false
    Toggles.Green:Set(false)
    Toggles.AutoBumpSteal:Set(false)
    Toggles.AutoPassSteal:Set(false)
    Toggles.ReboundESP:Set(false)
    if greenInputConn then
        pcall(function() greenInputConn:Disconnect() end)
        greenInputConn = nil
    end
    Rebound.unload()
    PassSteal.unload()
    clearBumpState()
    if bumpStealPressed then
        keyrelease(82)
        bumpStealPressed = false
    end
    session = nil
    keyLocked[69] = false
    keyLocked[32] = false
    keyUpSince[69] = nil
    keyUpSince[32] = nil
    Meter.cachedChar = nil
    Meter.cachedGuis = {}
    cachedLocalChar = nil
    cachedLocalRoot = nil
    cachedLocalAtts = nil
    cachedChars = {}
    charCache = {}
    PingTracker.samples = {}
    PingTracker.sorted = {}
    PingTracker.idx = 0
    PingTracker.count = 0
    PingTracker.lastAt = 0
    PingTracker.value = 0
end)

EssentialsManager:SetLibrary(Library)
EssentialsManager:BuildSection(Tabs.UISettings)

ThemeManager:SetLibrary(Library)
ThemeManager:ApplyToTab(Tabs.UISettings)

SaveManager:SetLibrary(Library)
SaveManager:SetIgnoreIndexes({ "SaveManager", "EssentialsManager", "ThemeManager" })
SaveManager:BuildConfigSection(Tabs.UISettings)
