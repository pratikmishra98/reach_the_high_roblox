-- Stage the complete level before swapping out the saved Studio preview.
local storage = game:GetService("ServerStorage")
local trees = require(game:GetService("ReplicatedStorage"):WaitForChild("TreeSurfaces"))
local models = storage:WaitForChild("IslandModels")
local layout = require(storage:WaitForChild("IslandLayout"))
local scene = Instance.new("Folder")
scene.Name = "Polyfork Cove"
local preview = workspace:FindFirstChild(scene.Name)
for _, item in ipairs(layout) do
    local source = models:FindFirstChild(item.template)
    assert(source and source:IsA("MeshPart"), "Missing island mesh " .. item.template)
    assert(not scene:FindFirstChild(item.name), "Duplicate island object " .. item.name)
    local part = source:Clone()
    part.Name = item.name
    part:SetAttribute("IslandTemplate", item.template)
    local attachments = {}
    for _, child in part:GetDescendants() do
        if child:IsA("BasePart") then
            table.insert(attachments, {
                part=child, relative=part.CFrame:ToObjectSpace(child.CFrame), size=child.Size
            })
        end
    end
    part.Anchored = true
    part.Size = item.size
    part.CFrame = CFrame.new(item.position) * CFrame.Angles(0, math.rad(item.yaw), 0)
    -- A dragged preview overrides only that transform, leaving untouched
    -- placements controlled by the layout file.
    local edited = preview and preview:FindFirstChild(item.name)
    if edited and edited:IsA("MeshPart") then
        local base = edited:GetAttribute("LayoutCFrame")
        local size = edited:GetAttribute("LayoutSize")
        if base and not edited.CFrame:FuzzyEq(base, 0.0001) then
            part.CFrame = edited.CFrame
        end
        if size and (edited.Size-size).Magnitude > 0.0001 then
            part.Size = edited.Size
        end
    end
    part.CanCollide = item.solid
    part.CanQuery = item.solid
    part.CanTouch = false
    part.CastShadow = item.shadow
    -- Some props have dedicated glazing or other attached mesh parts.
    -- Keep their original relative transforms when the parent is placed.
    local scale = part.Size/source.Size
    for _, attachment in attachments do
        local child = attachment.part
        child.Size = attachment.size*scale
        child.CFrame = part.CFrame * CFrame.new(attachment.relative.Position*scale) * attachment.relative.Rotation
        child.Anchored = true
        child.CanCollide = item.solid and child.CanCollide
        child.CanTouch = false
    end
    trees.prepare(part)
    part.Parent = scene
end
assert(#scene:GetChildren() > 0, "Empty island layout")
scene:SetAttribute("ScriptedLayout", true)
if preview then preview:Destroy() end
scene.Parent = workspace
