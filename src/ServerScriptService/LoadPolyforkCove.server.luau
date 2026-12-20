-- Activate the complete imported scene at play time only. Leave Avi and the old island intact if the import is incomplete.
if workspace:FindFirstChild("Breezy Cove") then
 local ok, reason = require(game:GetService("ServerStorage"):WaitForChild("InstallPolyforkCove"))()
 if not ok and reason ~= "Waiting for Polyfork-Cove.glb" then warn(reason) end
end