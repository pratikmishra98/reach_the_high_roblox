-- Studio Edit mode. Insert Model asset 72847261663860 into Workspace
-- as "Vertical Farm Tower Import" before running this installer.
local run = game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning(), "Run in Studio Edit mode")
local history = game:GetService("ChangeHistoryService")
local storage = game:GetService("ServerStorage")
local scene = workspace:WaitForChild("Polyfork Cove")
local templates = storage:WaitForChild("IslandModels")
local imported = workspace:WaitForChild("Vertical Farm Tower Import")
local sourceTower = imported:FindFirstChild("FarmTower", true)
local sourceGlass = imported:FindFirstChild("FarmGlass", true)
assert(sourceTower and sourceTower:IsA("MeshPart"), "Missing tower mesh")
assert(sourceGlass and sourceGlass:IsA("MeshPart"), "Missing glass mesh")
assert(not templates:FindFirstChild("FarmTower"), "Tower template already installed")
assert(scene:FindFirstChild("Beacon"), "Missing lighthouse preview")

local id = history:TryBeginRecording("Replace lighthouse with vertical farm tower")
local archive = storage:FindFirstChild("IslandImports")
if not archive then
    archive = Instance.new("Folder")
    archive.Name = "IslandImports"
    archive.Parent = storage
end

local tower = sourceTower:Clone()
local glass = sourceGlass:Clone()
local glassRelative = sourceTower.CFrame:ToObjectSpace(sourceGlass.CFrame)
tower.Name = "FarmTower"
tower.CFrame = CFrame.identity
tower.Color = Color3.new(1,1,1)
tower.TextureID = "rbxassetid://112707685871571"
tower:SetAttribute("IslandTint", Color3.new(1,1,1))
tower:SetAttribute("IslandTemplate", "FarmTower")
tower:SetAttribute("SourceAssetId", 72847261663860)
tower.Material = Enum.Material.SmoothPlastic
tower.Anchored = true
tower.CanCollide = true
tower.CanQuery = true
tower.CanTouch = false
tower.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition

glass.Name = "FarmGlass"
glass.CFrame = glassRelative
glass.Color = Color3.fromRGB(168,240,226)
glass.Transparency = .45
glass.Material = Enum.Material.SmoothPlastic
glass.Anchored = true
glass.CanCollide = true
glass.CanQuery = true
glass.CanTouch = false
glass.CastShadow = false
glass.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
glass.Parent = tower

-- Studio's mesh decomposition can miss the center of the flat deck.
-- The cross-shaped plates lie inside the measured octagonal roof floor.
for index, size in ipairs({Vector3.new(5.9,.16,4.83016),Vector3.new(4.83016,.16,5.9)}) do
    local deck = Instance.new("Part")
    deck.Name = "FarmRoofDeck"..index
    deck.Size = size
    deck.CFrame = tower.CFrame*CFrame.new(0,6.02,0)
    deck.Anchored = true
    deck.CanCollide = true
    deck.CanQuery = true
    deck.CanTouch = false
    deck.CastShadow = false
    deck.Transparency = 1
    deck.Parent = tower
end
tower.Parent = templates

local beacon = scene.Beacon
local scale = 28/tower.Size.Y
local preview = tower:Clone()
local previewGlass = preview.FarmGlass
preview.Size = tower.Size*scale
preview.CFrame = beacon.CFrame
previewGlass.Size = glass.Size*scale
previewGlass.CFrame = preview.CFrame*CFrame.new(glassRelative.Position*scale)*glassRelative.Rotation
for _, child in preview:GetChildren() do
    if child:IsA("BasePart") and child.Name:match("^FarmRoofDeck") then
        local original = tower:FindFirstChild(child.Name)
        child.Size = original.Size*scale
        child.CFrame = preview.CFrame*CFrame.new(tower.CFrame:PointToObjectSpace(original.Position)*scale)
    end
end
preview:SetAttribute("LayoutCFrame", preview.CFrame)
preview:SetAttribute("LayoutSize", preview.Size)
preview.Parent = scene
beacon.Name = "BeaconPreview"
beacon.Parent = archive
imported.Parent = archive
if id then history:FinishRecording(id,Enum.FinishRecordingOperation.Commit) end
return {size=tostring(preview.Size),position=tostring(preview.Position),glass=tostring(previewGlass.Position)}
