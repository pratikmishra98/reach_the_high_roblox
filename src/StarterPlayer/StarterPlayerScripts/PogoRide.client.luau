local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local rig=require(RS:WaitForChild("AviRig"))
local request=RS:WaitForChild("PogoUpgrade")
local V=Vector3.new
local ui=Instance.new("ScreenGui")
ui.Name="RideInputs"
ui.ResetOnSpawn=false
ui.Parent=player:WaitForChild("PlayerGui")
local active=true
local function switch() active=not active end
local function buy()
 if (player:GetAttribute("Energy") or 0)>=(player:GetAttribute("NextCost") or 3) and (player:GetAttribute("SpringLevel") or 1)<6 then request:FireServer() end
end
game:GetService("UserInputService").TouchTap:Connect(function(points,processed)
 if processed then return end
 if #points==1 then switch() elseif #points==2 then buy() end
end)
local inputs=Instance.new("InputContext")
inputs.Name="PogoActions"
inputs.Priority=2200
inputs.Enabled=true
inputs.Parent=ui
local function bind(name,fn,...)
 local action=Instance.new("InputAction")
 action.Name=name
 action.Type=Enum.InputActionType.Bool
 action.Parent=inputs
 for _,key in ipairs({...}) do
  local b=Instance.new("InputBinding")
  b.KeyCode=key
  b.Parent=action
 end
 action.Pressed:Connect(function()
  if not game:GetService("UserInputService"):GetFocusedTextBox() then fn() end
 end)
end
bind("Bounce",switch,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
bind("Upgrade",buy,Enum.KeyCode.U,Enum.KeyCode.ButtonY)
local current
local function mount(char)
 if current then current() end
 local hum=char:WaitForChild("Humanoid")
 local root=char:WaitForChild("HumanoidRootPart")
 if char~=player.Character then return end
 hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
 local model,pose=rig.new(workspace)
 local test=RaycastParams.new()
 test.FilterType=Enum.RaycastFilterType.Exclude
 test.FilterDescendantsInstances={char,model}
 test.RespectCanCollide=true
 local camera=workspace.CurrentCamera
 local oldFov=camera.FieldOfView
 local function height() return player:GetAttribute("JumpHeightStuds") or 1.85 end
 local point=Instance.new("Attachment")
 point.Parent=root
 local lift=Instance.new("VectorForce")
 lift.Attachment0=point
 lift.RelativeTo=Enum.ActuatorRelativeTo.World
 lift.ApplyAtCenterOfMass=true
 lift.Parent=root
 local function clearance()
  return root.Size.Y/2+hum.HipHeight+(if hum.RigType==Enum.HumanoidRigType.R6 then char["Left Leg"].Size.Y else 0)
 end
 local function below(distance)
  return workspace:Raycast(root.Position,V(0,-clearance()-distance,0),test)
 end
 -- A soft, local contact shadow tracks the actual surface under the pogo.
 local shadow=Instance.new("Model")
 shadow.Name="PogoContact"
 local discs={}
 for i=1,6 do
  local p=Instance.new("Part")
  p.Anchored=true
  p.CanCollide=false
  p.CanQuery=false
  p.CanTouch=false
  p.CastShadow=false
  p.Shape=Enum.PartType.Cylinder
  p.Color=Color3.fromRGB(27,25,49)
  p.Material=Enum.Material.SmoothPlastic
  p.Transparency=1
  p.Parent=shadow
  discs[i]=p
 end
 shadow.Parent=workspace
 local function shade(hit,gap)
  for i,p in ipairs(discs) do
   if not hit or hit.Normal.Y<.6 then p.Transparency=1 continue end
   local w=(.15+.29*i)*(1+.33*math.min(3,gap))
   p.Size=V(.01,w,w)
   local n=hit.Normal
   p.CFrame=CFrame.fromMatrix(hit.Position+n*(.006+.001*i),n,Vector3.zAxis:Cross(n).Unit)
   p.Transparency=1-(.16-.018*i)/(1+gap*1.8)
  end
 end
 local function heading(v) return math.atan2(-v.X,-v.Z) end
 -- Face the first step and give the player a clear view down the course.
 local alignView=true
 local yaw=0
 local moved=false
 local bend,bank=0,0
 local contact=.083
 local loadTime=nil
 local flight=nil
 local duration=.63
 local weight=0
 local phase=0
 local gravity=workspace.Gravity
 local floorY=root.Position.Y-clearance()
 local view=floorY+3.72
 local h=height()
 local takeoffY=0
 local function physics(dt)
  if hum.Health<=0 or not root.Parent then return end
  if flight then flight+=dt end
  local v=root.AssemblyLinearVelocity.Y
  local hit=below(.27)
  local near=hit and hit.Normal.Y>.55 and hit.Distance<=clearance()+.15
  local landed=near and v<3 and (not flight or flight>duration*.5)
  -- Latch one contact. Roblox can briefly report Air while the controller
  -- is settling on a surface. Do not rewind the compression when it does.
  if near and (landed or loadTime) then
   floorY=hit.Position.Y
   flight=nil
   if active then
    loadTime=(loadTime or 0)+dt
    if loadTime>=contact then
     h=height()
     duration=.633+.021*(h-1.85)
     gravity=8*h/(duration*duration)
     takeoffY=root.Position.Y
     hum:ChangeState(Enum.HumanoidStateType.Freefall)
     root:ApplyImpulse(Vector3.yAxis*root.AssemblyMass*(4*h/duration-v))
     flight=0
     loadTime=nil
    end
   else
    loadTime=nil
    hum:Move(Vector3.zero,false)
   end
  elseif flight and flight<duration and flight>0 then
   -- Stop tracking the original arc if a ceiling interrupts ascent.
   local t=flight/duration
   local desired=4*h/duration*(1-2*t)
   if desired>1 and v<-.5 and workspace:Raycast(root.Position,V(0,3.2,0),test) then
    flight=duration
   else
    -- Correct small differences from the humanoid floor solver only on Y.
    local miss=takeoffY+4*h*t*(1-t)-root.Position.Y
    local adjust=desired-v+math.clamp(10*miss,-3,3)
    if math.abs(adjust)>.08 then
     root:ApplyImpulse(Vector3.yAxis*root.AssemblyMass*adjust)
    end
   end
  else
   loadTime=nil
  end
  lift.Force=if flight then Vector3.yAxis*root.AssemblyMass*(workspace.Gravity-gravity) else Vector3.zero
 end
 local function render(dt)
  if hum.Health<=0 or not root.Parent then return end
  if alignView and camera.CameraSubject==hum then
   alignView=false
   local focus=root.Position+V(0,1.5,0)
   camera.CFrame=CFrame.lookAt(focus+V(0,10,14),focus)
   camera.Focus=CFrame.new(focus)
  end
  local hit=below(25)
  local y=root.Position.Y-clearance()
  local gap=if hit then math.max(0,y-hit.Position.Y) else 30
  if hit and (gap<.065 or loadTime) then y=hit.Position.Y end
  shade(hit,gap)
  -- Retiming the Blender tracks from actual flight and contact prevents
  -- animation drift when the next platform has a different height.
  if flight then
   phase=38*math.clamp(flight/duration,0,1)
  elseif loadTime then
   phase=38+10*math.clamp(loadTime/contact,0,1)
  end
  local targetWeight=if flight or loadTime then 1 else 0
  weight+=(targetWeight-weight)*(1-math.exp(-32*dt))
  local move=hum.MoveDirection
  if move.Magnitude>.05 then moved=true end
  local turn=0
  if moved and move.Magnitude>.05 then
   local diff=heading(move)-yaw
   turn=math.atan2(math.sin(diff),math.cos(diff))
   yaw+=turn*(1-math.exp(-15*dt))
  end
  bend+=(move.Magnitude*.092-bend)*(1-math.exp(-9*dt))
  bank+=(math.clamp(turn,-1,1)*.084-bank)*(1-math.exp(-11*dt))
  local tip=CFrame.new(root.Position.X,y,root.Position.Z)*CFrame.Angles(0,yaw,0)
  pose(tip,phase,bend,bank,os.clock()%3.65<.095,weight)
  -- Frame the whole starting bounce. Only track the portion of taller
  -- jumps that would leave the viewport. Keep normal orbit and zoom.
  local mid=math.min(1.6,h*.49)
  local travel=math.clamp((y-floorY)/h,0,1)
  local target=y+3.15+mid*(1-2*travel)
  view+=(target-view)*(1-math.exp(-15*dt))
  local center=target+.42*math.tanh((view-target)/.8)
  hum.CameraOffset=V(0,center-root.Position.Y-1.5,0)
  local fov=47+math.min(20,(h-1.85)*2.6)
  camera.FieldOfView+=(fov-camera.FieldOfView)*(1-math.exp(-8*dt))
 end
 local connection=Run.PreSimulation:Connect(physics)
 Run:BindToRenderStep("AviFlight",Enum.RenderPriority.Camera.Value-1,render)
 current=function()
  connection:Disconnect()
  if camera and camera.Parent then camera.FieldOfView=oldFov end
  if hum.Parent then hum.CameraOffset=Vector3.zero end
  shadow:Destroy()
  lift:Destroy()
  point:Destroy()
  Run:UnbindFromRenderStep("AviFlight")
  model:Destroy()
  current=nil
 end
end
player.CharacterRemoving:Connect(function() if current then current() end end)
player.CharacterAdded:Connect(mount)
if player.Character then mount(player.Character) end
