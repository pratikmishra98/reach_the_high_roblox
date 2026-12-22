-- Studio client command bar, fresh Play session. Use a name pattern to run a small batch.
local selectedPattern = nil -- e.g. "^Shrub0[1-4]$"
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning())
local scene=workspace["Polyfork Cove"]
local trees=require(game.ReplicatedStorage.TreeSurfaces)
local char=game.Players.LocalPlayer.Character
local root=char.HumanoidRootPart
local offset=root.Size.Y/2+char.Humanoid.HipHeight
if char.Humanoid.RigType==Enum.HumanoidRigType.R6 then offset+=char["Left Leg"].Size.Y end
local start=root.CFrame
run:BindToRenderStep("PogoEdgeTest",Enum.RenderPriority.Input.Value+4,function() char.Humanoid:Move(Vector3.zero,false) end)
local q=RaycastParams.new()
q.FilterType=Enum.RaycastFilterType.Include
q.FilterDescendantsInstances={scene}
q.RespectCanCollide=true
local padRadius=.189
local offsets={Vector3.zero,Vector3.new(.13,0,0),Vector3.new(-.13,0,0),Vector3.new(0,0,.13),Vector3.new(0,0,-.13)}
local function findSupport(pos,lo,hi)
 local best,part
 for _,offset in ipairs(offsets) do
  local rise=padRadius-math.sqrt(padRadius*padRadius-offset.Magnitude^2)
  local at=pos+offset
  local h=workspace:Raycast(Vector3.new(at.X,hi,at.Z),Vector3.new(0,lo-hi,0),q)
  local y,tree=trees.top(at,lo,hi)
  if h and (not y or h.Position.Y>y) then y,tree=h.Position.Y,h.Instance end
  if y and (not best or y-rise>best) then best,part=y-rise,tree end
 end
 return best,part
end
local function edge(part,angle)
 local dir=Vector3.new(math.cos(angle)*part.Size.X,0,math.sin(angle)*part.Size.Z)
 for i=19,1,-1 do
  local pos=part.CFrame:PointToWorldSpace(dir*(i/40))
  local y,owner=findSupport(pos,part.Position.Y-part.Size.Y/2-.1,90)
  if y and owner==part then return Vector3.new(pos.X,y,pos.Z) end
  -- A higher canopy can overlap this bush. Approach below the upper layer.
  if y and owner~=part and part:HasTag("PogoCanopy") then
   local candidate=trees.top(pos,part.Position.Y-part.Size.Y/2,part.Position.Y+part.Size.Y/2-.001)
   if candidate then
    local low,who=findSupport(pos,candidate-.2,candidate+1.15)
    if low and who==part then return Vector3.new(pos.X,low,pos.Z) end
   end
  end
 end
end
local function bounce(target,part)
 for _,dy in ipairs({24,1.1}) do
  root.CFrame=CFrame.new(target+Vector3.yAxis*(offset+dy))
  root.AssemblyLinearVelocity=Vector3.zero
  run.PostSimulation:Wait()
 end
 local t,n,last,lowest,drift=0,0,-1,100,0
 local pad=workspace.AviPogo.PrimaryPart
 local prevTip=nil
 local contacts=0 local firstContact=nil local lastPos=nil
 local prev=0
 while t<1.45 do
  t+=run.PostSimulation:Wait()
  local v=root.AssemblyLinearVelocity.Y
  local d=root.Position-target
  drift=math.max(drift,Vector3.new(d.X,0,d.Z).Magnitude)
  lowest=math.min(lowest,d.Y-offset)
  if v>6 and prev>6 and t-last>.35 then n+=1 last=t end
  local foot=pad.Position-Vector3.yAxis*(pad.Size.Y/2)
  if prevTip and (foot-prevTip).Magnitude<.055 then
   local support,owner=findSupport(foot,foot.Y-.18,foot.Y+.18)
   if support and (owner==part or owner:IsDescendantOf(part)) then
    contacts+=1
    if not firstContact then firstContact=foot end
    lastPos=foot
   end
  end
  prevTip=foot
  prev=v
 end
 if n<2 or contacts<2 or (firstContact and lastPos and (Vector3.new(firstContact.X,0,firstContact.Z)-Vector3.new(lastPos.X,0,lastPos.Z)).Magnitude>.35) then
  return string.format("%d jumps %d matching contact frames drift %.2f low %.2f",n,contacts,drift,lowest)
 end
end
local list=scene:GetChildren()
table.sort(list,function(a,b) return a.Name<b.Name end)
local tried,failures=0,{}
local ok,err=pcall(function()
for _,p in ipairs(list) do
 if p:IsA("BasePart") and p.Name~="Lagoon" and (not selectedPattern or p.Name:match(selectedPattern)) then
  local directions=if p.Name=="Parasol01" then 12 elseif p.Name:match("^Shrub") then 4 else 2
  for j=0,directions-1 do
   local at=edge(p,math.pi*(2*j/directions+.25))
   if at then
    tried+=1
    local issue=bounce(at,p)
    if issue then table.insert(failures,p.Name.." "..j.." "..issue) end
   else table.insert(failures,p.Name.." "..j.." no sample") end
  end
 end
end
end)
run:UnbindFromRenderStep("PogoEdgeTest")
root.CFrame=start
root.AssemblyLinearVelocity=Vector3.zero
assert(ok,err)
return {tried=tried,failures=failures}
