-- Stage the complete level before swapping out the saved Studio preview.
local storage = game:GetService("ServerStorage")
local models = storage:WaitForChild("IslandModels")
local layout = require(storage:WaitForChild("IslandLayout"))
local scene = Instance.new("Model")
scene.Name = "Polyfork Cove"
for _, item in ipairs(layout) do
    local source = models:FindFirstChild(item.template)
    assert(source and source:IsA("MeshPart"), "Missing island mesh " .. item.template)
    assert(not scene:FindFirstChild(item.name), "Duplicate island object " .. item.name)
    local part = source:Clone()
    part.Name = item.name
    part.Anchored = true
    part.Size = item.size
    part.CFrame = CFrame.new(item.position) * CFrame.Angles(0, math.rad(item.yaw), 0)
    part.CanCollide = item.solid
    part.CanQuery = item.solid
    part.CanTouch = false
    part.CastShadow = item.shadow
    part.Parent = scene
end
assert(#scene:GetChildren() > 0, "Empty island layout")
scene:SetAttribute("ScriptedLayout", true)
local preview = workspace:FindFirstChild(scene.Name)
if preview then preview:Destroy() end
scene.Parent = workspace
