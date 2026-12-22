-- The same mesh triangles are used for landing and contact shadows.
local data = require(script.Parent:WaitForChild("TreeData"))
local collection = game:GetService("CollectionService")
local tag = "PogoCanopy"
local surfaces = {}
local V = Vector3.new
local half = V(.5,.5,.5)
local trunkHeight = {Palm=.78, Maple=.38, Olive=.32, Shrub=.28, Parasol=.76}
local decoded = {}

-- A compact buffer avoids creating thousands of separate collision parts.
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local digits = {}
for i=1,#alphabet do digits[alphabet:byte(i)] = i-1 end
local function decode(encoded)
    local length = #encoded
    local padding = if encoded:sub(-2)=="==" then 2 elseif encoded:sub(-1)=="=" then 1 else 0
    local output = buffer.create(length/4*3-padding)
    local pos = 0
    for i=1,length,4 do
        local a,b,c,d = encoded:byte(i,i+3)
        local value = digits[a]*262144 + digits[b]*4096 + (digits[c] or 0)*64 + (digits[d] or 0)
        buffer.writeu8(output,pos,math.floor(value/65536))
        if pos+1<buffer.len(output) then buffer.writeu8(output,pos+1,math.floor(value/256)%256) end
        if pos+2<buffer.len(output) then buffer.writeu8(output,pos+2,value%256) end
        pos+=3
    end
    return output
end

local function geometry(spec)
    local cached = decoded[spec]
    if cached then return cached end
    local points = decode(spec.points)
    local vertices = table.create(buffer.len(points)/6)
    for i=0,buffer.len(points)-6,6 do
        vertices[i/6+1] = V(buffer.readu16(points,i),buffer.readu16(points,i+2),buffer.readu16(points,i+4))/65535
    end
    cached = {
        vertices=vertices,
        triangles=decode(spec.triangles),
        offsets=decode(spec.offsets),
        cells=decode(spec.cells)
    }
    decoded[spec] = cached
    return cached
end

function surfaces.prepare(part)
    local template = part:GetAttribute("IslandTemplate")
    local spec = data[template]
    if not spec or not part.CanCollide then return end
    part.CanCollide = false
    part.CanQuery = false
    part:AddTag(tag)
    local species = template:gsub("%d+$","")
    local fraction = trunkHeight[species]
    if not fraction then return end
    -- Wood and the umbrella pole remain solid obstacles beneath the canopy.
    local size = part.Size
    local height = size.Y*fraction
    local diameter = math.max(.06,math.min(size.X,size.Z)*spec.width*(if species=="Palm" then .82 else .55))
    local trunk = Instance.new("Part")
    trunk.Name = "Trunk"
    trunk.Shape = Enum.PartType.Cylinder
    trunk.Size = V(height,diameter,diameter)
    trunk.CFrame = part.CFrame*CFrame.new(size.X*spec.x,(height-size.Y)/2,size.Z*spec.z)
        * CFrame.Angles(0,0,math.pi/2)
    trunk.Anchored = true
    trunk.CanTouch = false
    trunk.Transparency = 1
    trunk.CastShadow = false
    trunk.Parent = part
end

local function localPoint(part,world)
    return part.CFrame:PointToObjectSpace(world)/part.Size+half
end

-- Intersect a segment with the actual triangles in intersected grid cells.
-- Two-sided testing accommodates thin leaves and open cloth geometry.
local function castPart(part,spec,from,to)
    local a,b = localPoint(part,from),localPoint(part,to)
    local lo,hi = a:Min(b),a:Max(b)
    if hi.X<0 or lo.X>1 or hi.Y<0 or lo.Y>1 or hi.Z<0 or lo.Z>1 then return end
    local mesh = geometry(spec)
    local d = b-a
    local n = spec.n
    local function cell(v) return math.clamp(math.floor(v*n),0,n-1) end
    local best = math.huge
    local normal
    local seen = {}
    for z=cell(lo.Z),cell(hi.Z) do
        for x=cell(lo.X),cell(hi.X) do
            local index = z*n+x
            local first = buffer.readu16(mesh.offsets,index*2)
            local last = buffer.readu16(mesh.offsets,(index+1)*2)
            for i=first,last-1 do
                local tri = buffer.readu16(mesh.cells,i*2)
                if seen[tri] then continue end
                seen[tri] = true
                local k = tri*6
                local p = mesh.vertices[buffer.readu16(mesh.triangles,k)+1]
                local e1 = mesh.vertices[buffer.readu16(mesh.triangles,k+2)+1]-p
                local e2 = mesh.vertices[buffer.readu16(mesh.triangles,k+4)+1]-p
                local cross = d:Cross(e2)
                local det = e1:Dot(cross)
                if math.abs(det)<1e-10 then continue end
                local rel = a-p
                local u = rel:Dot(cross)/det
                if u<-.000001 or u>1.000001 then continue end
                local q = rel:Cross(e1)
                local v = d:Dot(q)/det
                if v<-.000001 or u+v>1.000001 then continue end
                local t = e2:Dot(q)/det
                if t>=0 and t<=1 and t<best then
                    best = t
                    local nrm = (e1*part.Size):Cross(e2*part.Size)
                    normal = part.CFrame:VectorToWorldSpace(nrm.Unit)
                    if normal.Y<0 then normal=-normal end
                end
            end
        end
    end
    if best<=1 then return best,normal end
end

-- Returns the first contact anywhere along a descending segment. Layers
-- underneath other leaves are still reachable when the rider starts lower.
function surfaces.cast(from,to)
    if to.Y>=from.Y then return nil end
    local nearest,hitPart,hitNormal
    for _,part in ipairs(collection:GetTagged(tag)) do
        if not part:IsDescendantOf(workspace) then continue end
        local spec = data[part:GetAttribute("IslandTemplate")]
        if not spec then continue end
        local t,normal = castPart(part,spec,from,to)
        if t and (not nearest or t<nearest) then
            nearest,hitPart,hitNormal = t,part,normal
        end
    end
    if nearest then return from:Lerp(to,nearest),hitPart,hitNormal end
end

function surfaces.top(position,low,high)
    local origin = V(position.X,high,position.Z)
    local hit,part,normal = surfaces.cast(origin,V(position.X,low,position.Z))
    if hit then return hit.Y,part,normal end
end

return surfaces
