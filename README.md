# Reach the High

Open [places/jump.rbxl](places/jump.rbxl) in Roblox Studio and press Play to start bouncing with Avi. Avi bounces automatically. Roblox may require access to the experience's uploaded meshes and textures.

## Controls

- **Desktop** — Steer with WASD. Move the cursor left or right to turn Avi and the camera together. The farther from centre, the faster the turn. Return to the middle to stop turning. Hold Space or the left mouse button to charge, then release to jump straight ahead. Move the cursor below halfway down the screen for a shorter jump. Press P to pause or resume bouncing and U to spend energy on an upgrade.
- **Touch** — Steer with the thumbstick. Hold the **Hold & Aim** button, drag in the direction you want to jump, then lift your finger. Tap with two fingers to upgrade.
- **Gamepad** — Use the left stick and hold A to charge. Release A to jump. Press Y to upgrade.

Holding during flight loads the next jump. On landing, Avi stays compressed until you release. A full charge takes 0.72 seconds and adds 4.5 studs of height. On touch, drag farther for more horizontal travel.

## Source and assets

- `src/` mirrors the five Studio scripts by service for review and diffs.
- `assets/` holds the Blender projects for Avi and the island. See [asset credits](assets/Polyfork-Credits.txt) for mesh attribution.
- [First Bounce](places/First-Bounce.rbxlx) is the earlier standalone obstacle course.

## Saving changes

Studio and GitHub have separate histories. After each completed change, use Studio's **File → Download a Copy** to refresh `places/jump.rbxl`, update the affected script mirrors and assets, playtest, then commit and push the changes together. Editing files under `src/` does not automatically update the place.
