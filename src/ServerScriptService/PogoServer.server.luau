-- Solo prototype. Energy and upgrades last for the current session, across respawns.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local trees=require(RS:WaitForChild("TreeSurfaces"))
local Run=game:GetService("RunService")
local physics=game:GetService("PhysicsService")
local hiddenGroup="PogoHiddenAvatar"
if not physics:IsCollisionGroupRegistered(hiddenGroup) then physics:RegisterCollisionGroup(hiddenGroup) end
physics:CollisionGroupSetCollidable(hiddenGroup,"Default",false)
physics:CollisionGroupSetCollidable(hiddenGroup,hiddenGroup,false)
local display=workspace:FindFirstChild("AviPogoPreview")
if display then display:Destroy() end
local upgrade=Instance.new("RemoteEvent")
upgrade.Name="PogoUpgrade"
upgrade.Parent=RS
local function hide(d)
 if d:IsA("BasePart") or d:IsA("Decal") then d.Transparency=1 end
 if d:IsA("BasePart") then
  d.CastShadow=false
  if not d:GetAttribute("PogoCollider") then
   d.CanCollide=false
   d.CollisionGroup=hiddenGroup
  end
 end
end
-- Weld the visible rider's approximate solid dimensions to the replicated
-- character. The hidden Roblox torso must not catch distant ledges.
local function addRiderColliders(char,root,hum)
 local clearance=root.Size.Y/2+hum.HipHeight
 if hum.RigType==Enum.HumanoidRigType.R6 then clearance+=char["Left Leg"].Size.Y end
 local function collider(name,shape,size,center,rotation)
  local part=Instance.new("Part")
  part.Name=name
  part:SetAttribute("PogoCollider",true)
  part.Shape=shape
  part.Size=size
  part.Massless=true
  part.Transparency=1
  part.CastShadow=false
  part.CanCollide=true
  part.CanTouch=false
  part.CustomPhysicalProperties=PhysicalProperties.new(.1,0,0,100,100)
  part.CFrame=root.CFrame*CFrame.new(0,center-clearance,0)*(rotation or CFrame.identity)
  local weld=Instance.new("WeldConstraint")
  weld.Part0=root
  weld.Part1=part
  weld.Parent=part
  part.Parent=char
 end
 collider("PogoRubberCollider",Enum.PartType.Ball,Vector3.new(.378,.378,.378),.189)
 collider("PogoSpringCollider",Enum.PartType.Cylinder,Vector3.new(1.28,.52,.52),.90,CFrame.Angles(0,0,math.pi/2))
 collider("PogoBodyCollider",Enum.PartType.Block,Vector3.new(1.46,2.02,1.38),3.08)
 collider("PogoHeadCollider",Enum.PartType.Block,Vector3.new(1.50,1.42,1.42),4.87)
end
local padRadius=.189
local padOffsets={Vector3.zero,Vector3.new(.13,0,0),Vector3.new(-.13,0,0),
 Vector3.new(0,0,.13),Vector3.new(0,0,-.13)}
local function touchesSurface(position,foot,ground)
 for _,offset in ipairs(padOffsets) do
  local rise=padRadius-math.sqrt(padRadius*padRadius-offset.Magnitude^2)
  local at=position+offset
  local y=foot+rise
  local hit=workspace:Raycast(at,Vector3.new(0,y-at.Y-.18,0),ground)
  if (hit and hit.Normal.Y>.25 and math.abs(hit.Position.Y-y)<.18)
   or trees.top(at,y-.18,y+.18) then return true end
 end
 return false
end
local function setup(player)
 player:SetAttribute("SpringLevel",1)
 player:SetAttribute("Energy",0)
 player:SetAttribute("NextCost",3)
 player:SetAttribute("JumpHeightStuds",1.85)
 local function spawnAvi(char)
  char.DescendantAdded:Connect(hide)
  for _,d in ipairs(char:GetDescendants()) do hide(d) end
  local h=char:WaitForChild("Humanoid")
  h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
  local root=char:WaitForChild("HumanoidRootPart")
  addRiderColliders(char,root,h)
  -- FloorMaterial can stay set through a low arc. Check pad clearance
  -- on the server so the first upgrade is reachable on every avatar.
  local ground=RaycastParams.new()
  ground.FilterType=Enum.RaycastFilterType.Exclude
  ground.FilterDescendantsInstances={char}
  ground.RespectCanCollide=true
  local origin,peak
  local con
  con=Run.Heartbeat:Connect(function()
   if char~=player.Character or not root.Parent or h.Health<=0 then con:Disconnect() return end
   local y=root.Position.Y
   local clearance=root.Size.Y/2+h.HipHeight
   if h.RigType==Enum.HumanoidRigType.R6 then clearance+=char["Left Leg"].Size.Y end
   local foot=y-clearance
   if touchesSurface(root.Position,foot,ground) then
    if origin and peak-origin>.78 then
     player:SetAttribute("Energy",player:GetAttribute("Energy")+1)
    end
    origin,peak=y,y
   elseif origin then
    peak=math.max(peak,y)
   end
  end)
 end
 player.CharacterAdded:Connect(spawnAvi)
 if player.Character then task.spawn(spawnAvi,player.Character) end
end
Players.PlayerAdded:Connect(setup)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(setup,p) end
upgrade.OnServerEvent:Connect(function(player)
 local level=player:GetAttribute("SpringLevel")
 local energy=player:GetAttribute("Energy")
 local cost=player:GetAttribute("NextCost")
 if not level or level>=6 or energy<cost then return end
 player:SetAttribute("Energy",energy-cost)
 player:SetAttribute("SpringLevel",level+1)
 player:SetAttribute("JumpHeightStuds",({3.5,5.75,8.75,12.75,17.5})[level])
 player:SetAttribute("NextCost",3+level*2)
end)
