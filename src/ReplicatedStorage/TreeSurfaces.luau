local data = require(script.Parent:WaitForChild("TreeData"))
local tag = "PogoCanopy"
local trees = {}

-- The canopy is a one-way landing surface. Only the trunk blocks sideways movement.
function trees.prepare(part)
    local spec = data[part:GetAttribute("IslandTemplate")]
    if not spec or not part.CanCollide then return end
    part.CanCollide = false
    part.CanQuery = false
    part:AddTag(tag)
    local size = part.Size
    local species = part:GetAttribute("IslandTemplate"):sub(1,-3)
    local height = size.Y * ({Palm=.78, Maple=.38, Olive=.32, Shrub=.28})[species]
    local diameter = math.min(size.X,size.Z) * spec.width * (if species=="Palm" then .82 else .55)
    local trunk = Instance.new("Part")
    trunk.Name = "Trunk"
    trunk.Shape = Enum.PartType.Cylinder
    trunk.Size = Vector3.new(height,diameter,diameter)
    trunk.CFrame = part.CFrame * CFrame.new(size.X*spec.x,(height-size.Y)/2,size.Z*spec.z)
        * CFrame.Angles(0,0,math.pi/2)
    trunk.Anchored = true
    trunk.CanTouch = false
    trunk.Transparency = 1
    trunk.CastShadow = false
    trunk.Parent = part
end

local collection = game:GetService("CollectionService")
function trees.top(position, low, high)
    local best, tree
    for _,part in ipairs(collection:GetTagged(tag)) do
        if not part:IsDescendantOf(workspace) then continue end
        local size = part.Size
        local center = part.Position
        if center.Y+size.Y/2 < low or center.Y-size.Y/2 > high then continue end
        local spec = data[part:GetAttribute("IslandTemplate")]
        if not spec then continue end
        local p = part.CFrame:PointToObjectSpace(position)
        local n = spec.n
        local x = math.floor((p.X/size.X+.5)*n)
        local z = math.floor((p.Z/size.Z+.5)*n)
        if x<0 or x>=n or z<0 or z>=n then continue end
        local index = 1+2*(z*n+x)
        local value = tonumber(spec.grid:sub(index,index+1),16)
        if value==0 then continue end
        local y = center.Y+size.Y*((value-1)/254-.5)
        if y>=low and y<=high and (not best or y>best) then best,tree=y,part end
    end
    return best,tree
end
return trees
