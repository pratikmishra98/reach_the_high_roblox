-- Run once in Studio Edit mode after importing new island meshes.
-- Collision fidelity is asset/Studio data, alongside the Rojo layout.
local run=game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning(),"Run in Studio Edit mode")
local scene=workspace:WaitForChild("Polyfork Cove")
local templates=game.ServerStorage:WaitForChild("IslandModels")
local history=game:GetService("ChangeHistoryService")
local id=history:TryBeginRecording("Precise island collision")
for _,container in ipairs({templates,scene}) do
 for _,prop in ipairs(container:GetChildren()) do
  if prop:IsA("MeshPart") and prop.Name~="Lagoon" then
   prop.CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition
   if container==scene then
    prop.CanCollide=true
    prop.CanQuery=true
   end
  end
 end
end
if id then history:FinishRecording(id,Enum.FinishRecordingOperation.Commit) end
