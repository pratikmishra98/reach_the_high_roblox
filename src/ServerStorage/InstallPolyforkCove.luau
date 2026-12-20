local specs={
Balloons={1.0867,29.5,-5.1158,143.6643,29.0,137.7225},
Beach={0.0,-0.9,0.0,137.0,0.92,126.0},
BeachClub={27.9042,4.0,13.1019,11.2599,8.0,9.2721},
Beacon={14.0,13.86,-32.0,18.4866,28.0,18.4866},
Boat={-71.1976,-0.35,8.3375,11.0306,3.4,11.6366},
Clouds0={54.5204,43.0,10.6977,139.687,28.0,229.2508},
Clouds1={-53.3193,42.5,-10.3731,141.316,27.0,232.007},
CoastalGarden={-0.2728,2.15,0.2068,71.3689,5.0,70.6363},
Cottage={-16.0031,7.88,-27.0064,17.5555,16.0,17.1806},
Flowers={1.901,0.695,0.3689,63.3443,1.75,62.8714},
Grove={0.6423,6.75,-1.7879,84.1935,14.0,82.43},
Lagoon={0.0,-1.5,0.0,680.0,0.5,680.0},
Meadow={0.0,-0.27,0.0,104.0,0.54,98.0},
Palms={-1.0776,10.0,10.8075,89.7665,21.0,65.3032},
Picnic={-20.0,1.275,-14.0,7.68,2.55,7.4528},
TidePools={-0.5187,0.095,-0.1456,111.39,2.15,92.8827},
}
local function identify(m)
 local found={}
 for _,p in m:GetDescendants() do
  if p:IsA('MeshPart') then
   local name=p.Name
   local node=p.Parent
   while node~=m do name..=" "..node.Name node=node.Parent end
   local key=""
   for k in specs do
    if string.find(name:lower(),k:lower(),1,true) and #k>#key then key=k end
   end
   if key~="" then
    if found[key] then return end
    found[key]=p
   end
  end
 end
 for k in specs do if not found[k] then return end end
 return found
end
local function install()
 local archive=game:GetService("ServerStorage")
 local new,parts
 for _,m in workspace:GetChildren() do
  if m:IsA("Model") and m.Name~="Breezy Cove" then
   local t=identify(m)
   if t then new=m parts=t break end
  end
 end
 if not new then return false,"Waiting for Polyfork-Cove.glb" end
 if new:GetAttribute("CoveAligned") then return true,"Already installed" end
 local prior=workspace:FindFirstChild("Breezy Cove")
 if not prior then return false,"Existing island not found" end
 local base=workspace:FindFirstChild("Baseplate")
 if not base then return false,"Missing floor" end
 local texture,sa
 for _,p in parts do
  if p.TextureID~="" then texture=p.TextureID end
  sa=sa or p:FindFirstChildOfClass("SurfaceAppearance")
 end
 if not texture and not sa then return false,"Missing palette texture" end
 for k,p in parts do
  local a=specs[k]
  p.Anchored=true
  p.Size=Vector3.new(a[4],a[5],a[6])
  p.CFrame=CFrame.new(a[1],a[2],a[3])*CFrame.Angles(0,math.pi,0)
  p.Color=Color3.new(1,1,1)
  p.CanCollide=k=="Meadow" or k=="Beach" or k=="Beacon" or k=="Cottage" or k=="Picnic"
  p.CanQuery=p.CanCollide
  p.CanTouch=false
  p.CastShadow=not k:find("Clouds") and k~="Lagoon" and k~="Balloons"
  if p.TextureID=="" and not p:FindFirstChildOfClass("SurfaceAppearance") then
   if texture then p.TextureID=texture elseif sa then sa:Clone().Parent=p end
  end
 end
 for i,v in {{-39,-6},{-36,11},{-28,24},{36,-15},{38,6},{9,36},{-34,-19},{-10,-37},{27,-22},{36,-5},{-14,33},{19,29}} do
  local p=Instance.new("Part")
  p.Name="TrunkCollider"..i
  p.Size=Vector3.new(1.35,6,1.35)
  p.Position=Vector3.new(v[1],3,v[2])
  p.Transparency=1 p.Anchored=true p.CastShadow=false p.Parent=new
 end
 base.Position=Vector3.new(0,-1.25-base.Size.Y*.5,0)
 base.Color=Color3.fromRGB(53,166,203)
 base.Transparency=1
 prior.Parent=archive
 new.Name="Polyfork Cove"
 new:SetAttribute("CoveAligned",true)
 return true,new.Name
end
return install
