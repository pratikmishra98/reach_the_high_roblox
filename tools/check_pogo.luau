-- Run in Studio's client command bar during a fresh solo Play session.
-- Uses the live island and default spring. No test objects are saved.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning(), "Use Play on the client")
local player = game.Players.LocalPlayer
assert(player:GetAttribute("SpringLevel") == 1, "Use a fresh session")
local char = player.Character
local root = char.HumanoidRootPart
local hum = char.Humanoid
local offset = root.Size.Y/2 + hum.HipHeight
if hum.RigType == Enum.HumanoidRigType.R6 then offset += char["Left Leg"].Size.Y end
local scene = workspace["Polyfork Cove"]
local start = root.CFrame
local failures = {}
local function check(name, condition, details)
    print(name, details)
    if not condition then table.insert(failures, name) end
end

-- Inject movement immediately before the ride reads it. A vertical drop
-- alone misses the regression where the tip slides off during compression.
local move = Vector3.zero
local binding = "PogoRegressionInput"
run:BindToRenderStep(binding, Enum.RenderPriority.Input.Value+4, function()
    hum:Move(move, false)
end)
local function drop(pos, steering)
    move = Vector3.zero
    root.CFrame = CFrame.new(pos)
    root.AssemblyLinearVelocity = Vector3.zero
    local elapsed, still, longest, last = 0, 0, 0, 0
    local launches = {}
    local low = math.huge
    while elapsed < 2.25 do
        local dt = run.PostSimulation:Wait()
        elapsed += dt
        move = if steering and elapsed >= .12 and elapsed < .52 then steering else Vector3.zero
        local v = root.AssemblyLinearVelocity.Y
        local y = root.Position.Y-offset
        low = math.min(low,y)
        still = if math.abs(v)<.5 then still+dt else 0
        longest = math.max(longest,still)
        -- Require actual sustained ascent, not a one-frame impact velocity.
        if v>6 and last>6 and (#launches==0 or elapsed-launches[#launches].time>.25) then
            table.insert(launches,{time=elapsed,y=y})
        end
        last = v
    end
    return #launches, longest, low, launches[1] and launches[1].y
end
-- Count reversals in the visible rider during successive uncharged landings.
local function checkStroke()
    local rig = workspace.AviPogo
    local pad, crown = rig.PrimaryPart, rig.Crown
    local prevY, rising, falling = nil, false, false
    local last, count, dips, worst, longest = nil, 0, 0, 0, 0
    local elapsed = 0
    while elapsed < 5 do
        local dt = run.RenderStepped:Wait()
        elapsed += dt
        local y = crown.Position.Y
        local foot = pad.Position.Y-pad.Size.Y/2
        if prevY and last then
            if foot < last-.04 then
                if not falling then
                    rising, falling, dips = false, true, 0
                end
                longest = 0
            elseif falling and foot > last+.04 then
                count += 1
                falling = false
            end
            if falling then
                if y > prevY+.025 then rising=true end
                if rising and y < prevY-.025 then dips += 1 end
                if math.abs(foot-last)<.01 then longest += dt end
                worst = math.max(worst,longest)
                assert(dips==0, "Spring compressed twice during one landing")
            end
        end
        prevY, last = y, foot
    end
    check("Continuous meadow bounce", count>=5 and worst<.125, {cycles=count, maxContact=worst})
end
local function cases()
    local maple = scene.Maple01
    local pos = maple.Position+Vector3.new(0,maple.Size.Y/2+offset+1.95,3.5)
    local n, stall, low, first = drop(pos,-Vector3.zAxis)
    check("Moving maple landing", first and first>maple.Position.Y and stall<.35,
        {first=first,stall=stall,launches=n})
    for _,case in ipairs({
        {"Cottage",-7.5,1}, {"Parasol01",4.6,0}, {"Picnic",0,2.6},
        {"Cottage",3,1}, {"Meadow",0,0}
    }) do
        local p = scene[case[1]]
        local at = p.Position+Vector3.new(case[2],p.Size.Y/2+offset+2,case[3])
        n,stall,low,first = drop(at)
        check(p.Name.." "..case[2], n>=2 and stall<.35, {launches=n,stall=stall,low=low})
    end
    checkStroke()
    -- A large drop previously buried the visible pad and produced a
    -- second dip as the humanoid recovered before spring compression.
    local field = scene.Meadow
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {field}
    local ground = workspace:Raycast(field.Position+Vector3.yAxis*4,-Vector3.yAxis*8,params).Position
    root.CFrame = CFrame.new(ground+Vector3.yAxis*(offset+18))
    root.AssemblyLinearVelocity = Vector3.zero
    local pad = workspace.AviPogo.PrimaryPart
    local elapsed, impact, rebound, minimum = 0, nil, nil, math.huge
    while elapsed<1.5 do
        elapsed += run.RenderStepped:Wait()
        local gap = pad.Position.Y-pad.Size.Y/2-ground.Y
        if elapsed<.15 then continue end
        minimum = math.min(minimum,gap)
        if gap<.06 and not impact then impact=elapsed end
        if impact and gap>.1 and root.AssemblyLinearVelocity.Y>6 then
            rebound = elapsed-impact
            break
        end
    end
    check("High drop",minimum>-.08 and rebound and rebound<.14,{lowest=minimum,rebound=rebound})
    local palm = scene.Palm01
    local trees = require(game.ReplicatedStorage.TreeSurfaces)
    local open
    for i=1,20 do
        local at = palm.CFrame:PointToWorldSpace(Vector3.new(palm.Size.X*.33,0,palm.Size.Z*(i/20-.5)))
        if not trees.top(at,1,40) then open=at break end
    end
    assert(open,"No palm gap in current layout")
    n,stall,low,first = drop(open+Vector3.yAxis*(palm.Size.Y/2+offset+1))
    check("Palm gap", first and first<2 and low<1.5, {first=first,low=low})
end
local ok, err = pcall(cases)
run:UnbindFromRenderStep(binding)
hum:Move(Vector3.zero,false)
root.CFrame = start
root.AssemblyLinearVelocity = Vector3.zero
assert(ok,err)
assert(#failures==0,"Pogo regressions: "..table.concat(failures,", "))
return "9 pogo checks passed"
