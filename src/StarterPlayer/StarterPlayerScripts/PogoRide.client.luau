local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local trees=require(RS:WaitForChild("TreeSurfaces"))
local rig=require(RS:WaitForChild("AviRig"))
local request=RS:WaitForChild("PogoUpgrade")
local V=Vector3.new
local ui=Instance.new("ScreenGui")
ui.Name="RideInputs"
ui.ResetOnSpawn=false
ui.Parent=player:WaitForChild("PlayerGui")
local UIS=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local HOLD=.72
local owner,origin,stick=nil,nil,Vector3.zero
local charge,pending=0,nil
local active=true
-- Freeze only the touch aiming gesture so it cannot also orbit the camera.
local locked,oldType
local function unlock()
 if locked then
  if locked.CameraType==Enum.CameraType.Scriptable then locked.CameraType=oldType end
  locked=nil
 end
end
local function cancel()
 unlock()
 owner,origin,stick,charge,pending=nil,nil,Vector3.zero,0,nil
end
local function begin(input)
 if owner or pending or UIS:GetFocusedTextBox() or Gui.MenuIsOpen then return end
 if input.UserInputType==Enum.UserInputType.Touch then
  locked=workspace.CurrentCamera
  oldType=locked.CameraType
  locked.CameraType=Enum.CameraType.Scriptable
 end
 owner=input
 origin=Vector2.new(input.Position.X,input.Position.Y)
 active=true
end
local function release(input)
 if owner~=input then return end
 if input.UserInputState==Enum.UserInputState.Cancel then cancel() return end
 unlock()
 pending={power=charge,aim=stick}
 owner=nil
end
local pad=Instance.new("TextButton")
pad.Name="Charge"
pad.Active=true
pad.AnchorPoint=Vector2.new(1,1)
pad.Position=UDim2.new(1,-40,1,-104)
pad.Size=UDim2.fromOffset(78,78)
pad.BackgroundColor3=Color3.fromRGB(18,48,66)
pad.BackgroundTransparency=.1
pad.TextColor3=Color3.fromRGB(255,233,121)
pad.Font=Enum.Font.GothamBold
pad.TextSize=14
pad.Text="HOLD\n& AIM"
pad.Visible=UIS.TouchEnabled
-- Compact spring gauge beside the rider. Keep its base fixed as it fills.
local gauge=Instance.new("Frame")
gauge.Name="SpringCharge"
gauge.AnchorPoint=Vector2.new(0,.5)
gauge.Position=UDim2.new(.5,76,.51,0)
gauge.Size=UDim2.fromOffset(18,112)
gauge.BackgroundColor3=Color3.fromRGB(16,34,50)
gauge.BorderSizePixel=0
gauge.Visible=false
gauge.Parent=ui
Instance.new("UICorner",gauge).CornerRadius=UDim.new(0,9)
local outline=Instance.new("UIStroke",gauge)
outline.Color=Color3.fromRGB(243,250,255)
outline.Thickness=1.5
local fill=Instance.new("Frame")
fill.Name="Fill"
fill.AnchorPoint=Vector2.new(.5,1)
fill.Position=UDim2.new(.5,0,1,-3)
fill.BorderSizePixel=0
fill.Parent=gauge
Instance.new("UICorner",fill).CornerRadius=UDim.new(0,6)
for i=1,3 do
 local tickMark=Instance.new("Frame")
 tickMark.Size=UDim2.fromOffset(12,2)
 tickMark.Position=UDim2.new(0,3,i/4,-1)
 tickMark.BackgroundColor3=gauge.BackgroundColor3
 tickMark.BackgroundTransparency=.35
 tickMark.BorderSizePixel=0
 tickMark.ZIndex=2
 tickMark.Parent=gauge
end
pad.Parent=ui
Instance.new("UICorner",pad).CornerRadius=UDim.new(1,0)
local rim=Instance.new("UIStroke",pad)
rim.Thickness=3
rim.Color=Color3.fromRGB(95,241,215)
pad.InputBegan:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.Touch then begin(input) end
end)
UIS.InputBegan:Connect(function(input,used)
 if used then return end
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.KeyCode==Enum.KeyCode.Space or input.KeyCode==Enum.KeyCode.ButtonA then
  begin(input)
 elseif input.KeyCode==Enum.KeyCode.P then
  cancel()
  active=not active
 end
end)
UIS.InputEnded:Connect(release)
UIS.WindowFocusReleased:Connect(cancel)
Gui.MenuOpened:Connect(cancel)
UIS.TextBoxFocused:Connect(cancel)
local function direction(camera,move)
 if not owner then return move end
 local offset,radius
 if owner.UserInputType==Enum.UserInputType.Touch then
  offset=Vector2.new(owner.Position.X,owner.Position.Y)-origin
  radius=66
 elseif owner.KeyCode==Enum.KeyCode.ButtonA then
  return move
 else
  -- Desktop jumps follow the view, independent of cursor position.
  return Vector3.yAxis:Cross(camera.CFrame.RightVector).Unit
 end
 if offset.Magnitude<radius*.16 then return move end
 local right=camera.CFrame.RightVector
 right=V(right.X,0,right.Z).Unit
 local unit=offset.Unit
 return (right*unit.X+right:Cross(Vector3.yAxis)*unit.Y)*math.clamp(offset.Magnitude/radius,.24,1)
end
local function buy()
 if (player:GetAttribute("Energy") or 0)>=(player:GetAttribute("NextCost") or 3) and (player:GetAttribute("SpringLevel") or 1)<6 then request:FireServer() end
end
game:GetService("UserInputService").TouchTap:Connect(function(points,processed)
 if processed then return end
 if not owner and #points==2 then buy() end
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
 local releasePhase=48
 local duration=.63
 local weight=0
 local phase=0
 local gravity=workspace.Gravity
 local floorY=root.Position.Y-clearance()
 -- Sample the launch surface, never the peak of a previous bounce.
 local ground=workspace:FindFirstChild("Meadow",true) or workspace:FindFirstChildOfClass("SpawnLocation")
 local groundY=if ground and ground:IsA("BasePart") then ground.Position.Y+ground.Size.Y*.5 else floorY
 local function altitudeBonus(power)
  return power*math.clamp((floorY-groundY-.25)/24,0,1)
 end
 local view=floorY+3.72
 local h=height()
 local takeoffY=0
 local previousTip=root.Position-Vector3.yAxis*clearance()
 local planted=nil
 local holdingPhysics=false
 local stuckTime=0
 local up=Vector3.yAxis

 -- The pad is a small sphere. Use its footprint during a descent
 -- rather than letting a single point slip through a narrow leaf or seam.
 local padRadius=.189
 local padOffsets={V(.13,0,0),V(-.13,0,0),V(0,0,.13),V(0,0,-.13)}
 local function sphereOffset(offset)
  -- The bottom of a sphere rises toward its edge.
  return offset+up*(padRadius-math.sqrt(padRadius*padRadius-offset.Magnitude^2))
 end
 local function crossLeaves(from,to)
  if to.Y-from.Y>.01 then return nil end
  local start=from+up*.025
  local finish=to-up*.025
  local best,bestPart=trees.cast(start,finish)
  -- Project each contact back onto the center of the round pad. Moving
  -- the rider onto an off-center contact made repeated hops creep uphill.
  for _,offset in ipairs(padOffsets) do
   local sample=sphereOffset(offset)
   local hit,tree=trees.cast(start+sample,finish+sample)
   if hit then
    local center=hit-sample
    if not best or center.Y>best.Y then best,bestPart=center,tree end
   end
  end
  return best,bestPart
 end

 local function floorHit(tip,above,belowTip,usePad)
  local start=tip+up*above
  local delta=-up*(above+belowTip)
  local hit=workspace:Raycast(start,delta,test)
  local best=if hit and hit.Normal.Y>.25 then hit else nil
  if usePad then
   for _,offset in ipairs(padOffsets) do
    local sample=sphereOffset(offset)
    local side=workspace:Raycast(start+sample,delta,test)
    if side and side.Normal.Y>.25 then
     local center=side.Position-sample
     if not best or center.Y>best.Position.Y then
      best={Position=center,Normal=side.Normal,Instance=side.Instance}
     end
    end
   end
  end
  return best
 end

 -- Roblox can rest a wide, hidden torso on a lip with air below the tip.
 -- Only settle onto close edges after verifying a real contact point.
 -- Farther out, clear the lip instead of awarding a jump in empty space.
 local function resolveEdge(tip)
  local near=floorHit(tip,.5,.55)
  if near then return near end
  local away=Vector3.zero
  for _,radius in ipairs({.18,.38,.72,1.15}) do
   for i=0,11 do
    local angle=i*math.pi/6
    local dir=V(math.cos(angle),0,math.sin(angle))
    local hit=floorHit(tip+dir*radius,.72,.76)
    if hit then
     if radius<=.18 and not workspace:Raycast(root.Position,dir*radius,test) then
      return hit
     end
     away-=dir
    end
   end
   if away.Magnitude>.1 then break end
  end
  if away.Magnitude>.1 then
   local shift=away.Unit*.45
   if not workspace:Blockcast(root.CFrame,V(1.4,2.6,.9),shift,test) then
    root.CFrame+=shift
    hum:ChangeState(Enum.HumanoidStateType.Freefall)
   end
  end
  return nil
 end
 local aim=Vector3.zero
 local launch=nil
 local manualDirection=Vector3.zero
 local function control()
  if hum.Health<=0 then cancel() return end
  local manual=hum.MoveDirection
  manualDirection=manual
  if owner then
   aim=direction(camera,manual)
   stick=aim
  elseif pending then
   aim=pending.aim
  end
  if planted or (loadTime and (owner or pending)) then
   hum:Move(Vector3.zero,false)
  elseif launch and flight then
   if manual.Magnitude>.08 and flight>.10 then
    launch=nil
   else
    hum:Move(launch,false)
   end
  end
 end
 -- A non-colliding arrow on the launch plane shows heading and power.
 local arrow=Instance.new("Model")
 arrow.Name="LaunchGuide"
 local bars={}
 for i=1,3 do
  local p=Instance.new("Part")
  p.Material=Enum.Material.Neon
  p.Anchored=true
  p.CanQuery=false
  p.CanCollide=false
  p.CanTouch=false
  p.CastShadow=false
  p.Transparency=1
  p.Parent=arrow
  bars[i]=p
 end
 arrow.Parent=model
 local function guide(y)
  local showing=owner or pending
  local color=Color3.fromRGB(68,237,211):Lerp(Color3.fromRGB(255,189,30),charge)
  rim.Color=color
  gauge.Visible=owner~=nil
  if owner then
   fill.Size=UDim2.fromOffset(12,math.round(106*charge))
   fill.BackgroundColor3=color
   outline.Color=if charge>=1 then color else Color3.fromRGB(243,250,255)
  end
  pad.Text=if owner then tostring(math.floor(charge*100)).."%" else "HOLD\n& AIM"
  if not showing or aim.Magnitude<.08 then
   for _,p in bars do p.Transparency=1 end
   return
  end
  local pos=V(root.Position.X,y+.15,root.Position.Z)
  local cf=CFrame.lookAt(pos,pos+aim)
  local len=1+aim.Magnitude*(2+charge*2+altitudeBonus(charge)*2.5)
  for i,p in bars do
   p.Transparency=.08
   p.Color=color
   p.Size=V(.22,.1,if i==1 then len else 1.1)
   p.CFrame=if i==1 then cf*CFrame.new(0,0,-.8-len/2)
    else cf*CFrame.new(0,0,-.8-len)*CFrame.Angles(0,if i==2 then .72 else -.72,0)*CFrame.new(0,0,.5)
  end
 end
 local function physics(dt)
  if owner then charge=math.min(1,charge+dt/HOLD) end
  if hum.Health<=0 or not root.Parent then return end
  if flight then flight+=dt end
  local v=root.AssemblyLinearVelocity.Y
  local tip=root.Position-up*clearance()
  -- A teleport invalidates the previous trajectory and contact sweep.
  if (tip-previousTip).Magnitude>10 then
   flight,launch,planted,loadTime=nil,nil,nil,nil
   previousTip=tip
   stuckTime=0
  end
  local surface=nil
  -- Compression is a single contact, not a new landing every frame.
  if planted and ((tip-planted.point).Magnitude>1.5
   or not planted.part:IsDescendantOf(workspace)) then
   planted=nil
   loadTime=nil
  end
  -- After a fast drop, the solver can already be pushing the root back
  -- up before we get a frame at ground height. Catch the first crossing.
  local crossing=nil
  if not planted and previousTip.Y-tip.Y>.1 then
   local swept=workspace:Raycast(previousTip,tip-previousTip,test)
   if swept and swept.Normal.Y>.32 then crossing=swept end
  end
  if planted then
   surface=planted.point.Y
  elseif crossing or (loadTime and v<4) or (v<=.5 and (not flight or flight>.045)) then
   -- The humanoid nudges upwards as it settles on grass. That tiny
   -- rebound must not restart compression. Still require tip contact.
   local hit=floorHit(tip,.24,.08,true)
   if crossing and (not hit or crossing.Position.Y>hit.Position.Y) then hit=crossing end
   local leaf,tree=crossLeaves(previousTip,tip)
   if leaf and (not hit or leaf.Y>hit.Position.Y) then
    planted={point=leaf,part=tree}
    surface=leaf.Y
   else
    local recovered=false
    if not hit and math.abs(v)<.55 and hum.FloorMaterial~=Enum.Material.Air
     and (not flight or flight>=duration*.8) then
     stuckTime+=dt
     if stuckTime>=.05 then
      hit=resolveEdge(tip)
      recovered=hit~=nil
      stuckTime=0
     end
    else
     stuckTime=0
    end
    if hit then
     surface=hit.Position.Y
     -- Keep free movement on the meadow and beach. Plant the tip on
     -- props so it cannot slide off a sloped roof during compression.
     if recovered or (crossing and (v>.5 or surface-tip.Y>.15)) or owner or pending or (hit.Instance.Name~="Meadow" and hit.Instance.Name~="Beach") then
      planted={point=hit.Position,part=hit.Instance}
     end
    end
   end
  else
   stuckTime=0
  end
  previousTip=tip
  if not surface then loadTime=nil end
  if surface then
   stuckTime=0
   floorY=surface
   flight=nil
   launch=nil
   if planted then
    if not holdingPhysics then
     hum:ChangeState(Enum.HumanoidStateType.Physics)
     holdingPhysics=true
    end
    local shift=planted.point-tip
    if shift.Magnitude>.001 then root.CFrame+=shift end
    root.AssemblyLinearVelocity=Vector3.zero
    previousTip=planted.point
    v=0
   end
   if active then
    loadTime=(loadTime or 0)+dt
    if loadTime>=contact and not owner then
     local power=if pending then pending.power else 0
     if pending then
      launch=pending.aim
      pending=nil
      charge=0
     end
     if launch or planted then
      local direction=launch or manualDirection
      hum:Move(direction,false)
      local velocity=root.AssemblyLinearVelocity
      local target=direction*hum.WalkSpeed
      root:ApplyImpulse(V(target.X-velocity.X,0,target.Z-velocity.Z)*root.AssemblyMass)
     end
     local bonus=altitudeBonus(power)
     h=height()+power*4.5+bonus*4.5
     duration=.633+.021*(h-1.85)+bonus*.27
     gravity=8*h/(duration*duration)
     takeoffY=root.Position.Y
     holdingPhysics=false
     hum:ChangeState(Enum.HumanoidStateType.Freefall)
     root:ApplyImpulse(Vector3.yAxis*root.AssemblyMass*(4*h/duration-v))
     planted=nil
     -- Continue from the last visible spring pose on release, especially
     -- after a held jump or on a client rendering only 30 frames/sec.
     releasePhase=math.clamp(phase,38,48)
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
   if desired>1 and flight>.045 and v<.5 then
    -- The solver stopped the rider. Never keep pushing into a ceiling.
    flight=nil
    launch=nil
   else
    -- Correct small differences from the humanoid floor solver only on Y.
    local miss=takeoffY+4*h*t*(1-t)-root.Position.Y
    local adjust=desired-v+math.clamp(10*miss,-3,3)
    if math.abs(adjust)>.08 then
     root:ApplyImpulse(Vector3.yAxis*root.AssemblyMass*adjust)
    end
   end
  elseif flight then
   -- Crossing the launch elevation is not a landing. Keep the descending
   -- pose and ease back to world gravity if we fall past the platform.
   launch=nil
  end
  if holdingPhysics and not planted then
   holdingPhysics=false
   hum:ChangeState(Enum.HumanoidStateType.Freefall)
  end
  local dropBlend=if flight then math.clamp((flight-duration)/.18,0,1) else 0
  lift.Force=if planted then Vector3.yAxis*root.AssemblyMass*workspace.Gravity
   elseif flight then up*root.AssemblyMass*(workspace.Gravity-gravity)*(1-dropBlend) else Vector3.zero
 end
 -- Roblox already orbits on Left/Right. Follow that heading once per
 -- frame, including the last camera update before the key was released.
 local wasTurning=false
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
  local leaf,_,leafNormal=trees.top(root.Position,y-25,y+.05)
  if leaf and (not hit or leaf>hit.Position.Y) then
   hit={Position=V(root.Position.X,leaf,root.Position.Z),Normal=leafNormal or Vector3.yAxis}
  end
  local gap=if hit then math.max(0,y-hit.Position.Y) else 30
  if planted then
   y=planted.point.Y
  elseif loadTime then
   y=floorY
  elseif hit and hit.Normal.Y>.32 and (math.abs(y-hit.Position.Y)<.065
   or (previousTip.Y>=hit.Position.Y and y<hit.Position.Y)) then
   y=hit.Position.Y
  end
  shade(hit,gap)
  -- Retiming the Blender tracks from actual flight and contact prevents
  -- animation drift when the next platform has a different height.
  if flight then
   -- Frames 48 and 0 match. Finish extending without snapping the
   -- rider's body upright on the same frame the root starts climbing.
   local elapsed=flight+dt
   if elapsed<.04 and releasePhase<48 then
    phase=releasePhase+(48-releasePhase)*elapsed/.04
   else
    phase=38*math.clamp(flight/duration,0,1)
   end
  elseif loadTime then
   if owner or pending then
    phase=38+(4+2*charge)*math.min(loadTime/.055,1)
   else
    -- Frame 38 is impact, 44 is maximum compression, 48 is extended.
    -- Leave the final fraction of the stroke for the takeoff blend.
    local t=math.clamp(loadTime/contact,0,1)
    local eased=t*t*(3-2*t)
    phase=38+10*(.15*t+.85*eased)
   end
  end
  local targetWeight=if flight or loadTime then 1 else 0
  weight+=(targetWeight-weight)*(1-math.exp(-32*dt))
  guide(y)
  local move=if (owner or pending) and loadTime then aim else hum.MoveDirection
  if move.Magnitude>.05 then moved=true end
  local turn=0
  local turning=not Gui.MenuIsOpen and not UIS:GetFocusedTextBox()
   and camera.CameraSubject==hum and camera.CameraType==Enum.CameraType.Custom
   and (UIS:IsKeyDown(Enum.KeyCode.Left) ~= UIS:IsKeyDown(Enum.KeyCode.Right))
  if turning or wasTurning then
   yaw=heading(camera.CFrame.LookVector)
  elseif moved and move.Magnitude>.05 then
   local diff=heading(move)-yaw
   turn=math.atan2(math.sin(diff),math.cos(diff))
   yaw+=turn*(1-math.exp(-15*dt))
  end
  wasTurning=turning
  bend+=(move.Magnitude*.092-bend)*(1-math.exp(-9*dt))
  bank+=(math.clamp(turn,-1,1)*.084-bank)*(1-math.exp(-11*dt))
  local pivot=if planted then planted.point else V(root.Position.X,y,root.Position.Z)
  local tip=CFrame.new(pivot)*CFrame.Angles(0,yaw,0)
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
 Run:BindToRenderStep("PogoInput",Enum.RenderPriority.Input.Value+5,control)
 local connection=Run.PreSimulation:Connect(physics)
 Run:BindToRenderStep("AviFlight",Enum.RenderPriority.Camera.Value-1,render)
 current=function()
  cancel()
  Run:UnbindFromRenderStep("PogoInput")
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
