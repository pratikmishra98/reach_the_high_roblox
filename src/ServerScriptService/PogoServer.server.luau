-- Solo prototype. Energy and upgrades last for the current session, across respawns.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local trees=require(RS:WaitForChild("TreeSurfaces"))
local Run=game:GetService("RunService")
local display=workspace:FindFirstChild("AviPogoPreview")
if display then display:Destroy() end
local upgrade=Instance.new("RemoteEvent")
upgrade.Name="PogoUpgrade"
upgrade.Parent=RS
local function hide(d)
 if d:IsA("BasePart") or d:IsA("Decal") then d.Transparency=1 end
 if d:IsA("BasePart") then d.CastShadow=false end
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
   local hit=workspace:Raycast(root.Position,Vector3.new(0,-clearance-.18,0),ground)
   local foot=y-clearance
   if (hit and hit.Normal.Y>.32 and math.abs(hit.Position.Y-foot)<.2)
    or trees.top(root.Position,foot-.18,foot+.18) then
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
