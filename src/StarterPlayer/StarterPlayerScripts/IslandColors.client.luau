-- One independently loaded color map per reusable mesh type.
local content = game:GetService("ContentProvider")
local textures = {
    FarmTower = "rbxassetid://112707685871571",
    Cottage = "rbxassetid://83932223750469",
    Picnic = "rbxassetid://121692677829734",
    Parasol = "rbxassetid://100897773178299",
    Chair = "rbxassetid://95256001348192",
    Ball = "rbxassetid://76754861765212",
    Boat = "rbxassetid://125849485119585",
    Palm = "rbxassetid://91997351103087",
    Maple = "rbxassetid://92498418356793",
    Olive = "rbxassetid://133206179933056",
    Shrub = "rbxassetid://117695604677012",
    Flower = "rbxassetid://70999653931467",
    Pool = "rbxassetid://130322433622657",
    Balloon = "rbxassetid://70772379092186",
}
local colors = {
    Meadow = "84C65B", Beach = "F4D593", Lagoon = "21BDE1", Cloud = "F7FBFF",
    Cottage = "C86950", FarmTower = "DDE3E9", Picnic = "B87542", Boat = "AF703C",
    Palm = "70AC44", Maple = "48944A", Olive = "628F42", Shrub = "27834A",
    Flower = "F26587", Pool = "65AFC4", Balloon = "E45443",
    Chair = "EDC288", Parasol = "FFAB44", Ball = "F8754C",
}
local island = workspace:WaitForChild("Polyfork Cove")
local requests = {}
local function resolve(url, state)
    if content:GetAssetFetchStatus(url) ~= Enum.AssetFetchStatus.Success then return end
    state.ready = true
    for part, tint in state.waiting do
        if part:IsDescendantOf(island) then
            part.Color = tint
            part.TextureID = url
        end
    end
    table.clear(state.waiting)
end

local function prepare(part)
    if not part:IsA("MeshPart") then return end
    local key = (part:GetAttribute("IslandTemplate") or part.Name):gsub("%d+$", "")
    if not colors[key] then return end
    local appearance = part:FindFirstChildOfClass("SurfaceAppearance")
    local tint = part:GetAttribute("IslandTint") or (appearance and appearance.Color) or part.Color
    if appearance then appearance:Destroy() end
    local url = textures[key]
    local state = url and requests[url]
    if state and state.ready then
        part.TextureID = url
        part.Color = tint
        return
    end
    part.TextureID = ""
    part.Color = Color3.fromHex(colors[key])
    if not url then return end
    if state then
        state.waiting[part] = tint
        return
    end
    state = {waiting = {[part] = tint}}
    requests[url] = state
    content:GetAssetFetchStatusChangedSignal(url):Connect(function() resolve(url, state) end)
    task.spawn(function()
        for _, seconds in {0, 3, 12} do
            task.wait(seconds)
            if state.ready then return end
            pcall(function() content:PreloadAsync({url}) end)
            resolve(url, state)
        end
    end)
end

island.DescendantAdded:Connect(prepare)
island.DescendantRemoving:Connect(function(part)
    for _, state in requests do state.waiting[part] = nil end
end)
for _, part in island:GetDescendants() do prepare(part) end
