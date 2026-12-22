-- Run in the Studio client command bar in a fresh solo playtest.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning())
local scene=workspace["Polyfork Cove"]
local trees=require(game.ReplicatedStorage.TreeSurfaces)
local c=game.Players.LocalPlayer.Character
local root=c.HumanoidRootPart
local offset=root.Size.Y/2+c.Humanoid.HipHeight
if c.Humanoid.RigType==Enum.HumanoidRigType.R6 then offset+=c["Left Leg"].Size.Y end
local start=root.CFrame
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.RespectCanCollide=true
local function top(p)
 params.FilterDescendantsInstances={scene}
 local best
 for x=-3,3 do
  for z=-3,3 do
   local at=p.Position+Vector3.new(x*p.Size.Z*.14,0,z*p.Size.X*.14)
   local hit=workspace:Raycast(at+Vector3.yAxis*(90),-Vector3.yAxis*(110),params)
   local y=if hit and hit.Instance==p and hit.Normal.Y>.32 then hit.Position.Y else nil
   if p:HasTag("PogoCanopy") then
    local height,tree=trees.top(at,p.Position.Y,p.Position.Y+p.Size.Y)
    if tree==p then y=height else y=nil end
   end
   if y and (not best or y>best.Y) then best=Vector3.new(at.X,y,at.Z) end
  end
 end
 return best
end
local passed, failed=0,{}
local list=scene:GetChildren()
table.sort(list,function(a,b) return a.Name<b.Name end)
local function check(p)
 local target=top(p)
 if not target then return "no top" end
 root.CFrame=CFrame.new(target+Vector3.yAxis*22)
 root.AssemblyLinearVelocity=Vector3.zero
 run.PostSimulation:Wait()
 root.CFrame=CFrame.new(target+Vector3.yAxis*(offset+1.2))
 root.AssemblyLinearVelocity=Vector3.zero
 local elapsed,landed=0,false
 while elapsed<.84 do
  elapsed+=run.PostSimulation:Wait()
  local gap=root.Position.Y-offset-target.Y
  if math.abs(gap)<.22 then landed=true end
  if landed and gap>.32 and root.AssemblyLinearVelocity.Y>4 then return end
 end
 return if landed then "no rebound" else "miss"
end
for i,p in ipairs(list) do
 if p:IsA("BasePart") and p.Name~="Lagoon" then
  local reason=check(p)
  if reason then table.insert(failed,p.Name.." "..reason) else passed+=1 end
 end
end
root.CFrame=start
root.AssemblyLinearVelocity=Vector3.zero
print("Prop rebounds",passed,failed)
assert(#failed==0,table.concat(failed,", "))
return passed
