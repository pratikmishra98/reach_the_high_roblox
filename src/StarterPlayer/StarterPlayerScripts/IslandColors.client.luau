-- Keep the island readable while the shared palette streams in.
-- Only touch the known palette. Avi and unrelated models keep their materials.
local content = game:GetService("ContentProvider")
local palette = "rbxassetid://75917776676851"
local terrain = {Meadow = "84C65B", Beach = "F4D593", Lagoon = "21BDE1"}
local fallback = {
    Cottage = "C86950", Beacon = "E57754", Picnic = "B87542", Boat = "AF703C",
    Palm = "70AC44", Maple = "48944A", Olive = "628F42", Shrub = "27834A",
    Flower = "F26587", Pool = "65AFC4", Cloud = "F7FBFF", Balloon = "E45443",
    Chair = "EDC288", Parasol = "FFAB44", Ball = "F8754C",
}
local ready = false
local waiting = {}
local function restore(part, tint)
    part.Color = tint
    part.TextureID = palette
end

local function prepare(part)
    if not part:IsA("MeshPart") or part.TextureID ~= palette then return end
    local key = part.Name:gsub("%d+$", "")
    local color = terrain[key] or fallback[key]
    if not color then return end
    local appearance = part:FindFirstChildOfClass("SurfaceAppearance")
    local tint = part.Color
    if appearance then
        tint = appearance.Color
        appearance:Destroy()
    end
    -- Broad surfaces use native colors even at the lowest texture quality.
    if not terrain[key] and ready then
        restore(part, tint)
    else
        part.TextureID = ""
        part.Color = Color3.fromHex(color)
        if not terrain[key] then waiting[part] = tint end
    end
end

local island = workspace:WaitForChild("Polyfork Cove")
island.DescendantAdded:Connect(prepare)
island.DescendantRemoving:Connect(function(part) waiting[part] = nil end)
for _, part in island:GetDescendants() do prepare(part) end

local function loaded()
    if ready or content:GetAssetFetchStatus(palette) ~= Enum.AssetFetchStatus.Success then return end
    ready = true
    for part, tint in waiting do
        if part:IsDescendantOf(island) then restore(part, tint) end
    end
    table.clear(waiting)
end
content:GetAssetFetchStatusChangedSignal(palette):Connect(loaded)
loaded()
for _, delaySeconds in {0, 3, 12} do
    if ready then break end
    task.wait(delaySeconds)
    if ready then break end
    pcall(function() content:PreloadAsync({palette}) end)
    loaded()
end
