# Reach the High

Open [places/jump.rbxl](places/jump.rbxl) in Roblox Studio and press Play to start bouncing with Avi. Avi bounces automatically. Roblox may require access to the experience's uploaded meshes and textures.

## Controls

- **Desktop** — Move with WASD. Tap or hold the left and right arrows to turn Avi and the camera in place. Hold Space or the left mouse button to charge, then release to jump straight ahead. Cursor position has no effect on steering or jump distance. Press P to pause or resume bouncing and U to spend energy on an upgrade.
- **Touch** — Steer with the thumbstick. Hold the **Hold & Aim** button, drag in the direction you want to jump, then lift your finger. Tap with two fingers to upgrade.
- **Gamepad** — Use the left stick and hold A to charge. Release A to jump. Press Y to upgrade.

Holding during flight loads the next jump. On landing, Avi stays compressed until you release. A vertical meter fills while you hold and turns gold at full charge (0.72 seconds). On grass this adds 4.5 studs of height. Higher launch surfaces increase charged jump height and airtime, up to another 4.5 studs and about 0.36 seconds at 24.25 studs above the meadow. Ordinary bounces stay the same. On touch, drag farther for more horizontal travel.

## Editing the island

Open [jump.rbxl](places/jump.rbxl) in Studio. From the repository root, run `rojo serve` and connect the Rojo plugin to localhost on port 34872. The project maps the active gameplay scripts, landing geometry and island layout. The saved place supplies the meshes, lighting, spawn and other Studio settings. A standalone Rojo build contains only the mapped scripts.

Edit [levels/Island.luau](levels/Island.luau) and start a fresh playtest. Each row gives an object name, reusable template name, world position, dimensions, yaw, collision and shadow settings. Change the first vector to move a prop. To add a second instance, copy its row and give the first field a new name. Keep the template name unchanged.

The server builds the level from ServerStorage.IslandModels before replacing the Workspace preview during Play. In Edit mode select a mesh in the Workspace folder to move it individually. A changed transform or size takes precedence over its corresponding script value during Play. Return the object to its LayoutCFrame or LayoutSize attribute to clear that override. Studio drags are saved in the place and do not rewrite the Luau file. The original grouped scene is in ServerStorage.IslandBackup. The old installer in src/ServerStorage is historical and excluded from sync.

The Vertical Farm Tower replaces the lighthouse at the original coordinates. Its [Studio model](assets/FarmTower.rbxm) is synced into IslandModels by Rojo, with a solid tower mesh, tinted glass and roof-floor colliders. The [original mesh](assets/VerticalFarmTower-source.glb), [prepared GLB](assets/VerticalFarmTower.glb) and [palette](assets/textures/VerticalFarmTower.png) are saved in the repository. Roblox model asset 72847261663860 is the original import package. The lighthouse is retained in ServerStorage as a backup.

## Collision checks

Run [check_pogo.luau](tools/check_pogo.luau) in the Studio client command bar during a fresh solo playtest. It moves the rider through eight landing cases and a frame-by-frame spring check and restores the starting position. Keep movement and charge controls released during the checks. The test is excluded from the game. Run [check_prop_edges.luau](tools/check_prop_edges.luau) to check multiple landing positions per prop. Set its optional name pattern to run a smaller batch.

Every island prop except the lagoon has solid Roblox collision, including the foliage, flowers, parasol, balloons and clouds. The spatially indexed mesh triangles refine the spring contact on those irregular surfaces. The replicated rider has physical parts approximating the visible pad, spring, body and head. Run [prepare_solid_props.luau](tools/prepare_solid_props.luau) in Studio Edit mode after importing new island meshes to select precise collision fidelity. Run `python3 tools/bake_trees.py` after replacing any of these meshes in the source GLB, and update the Rojo mapping if the generated module list changes. Moving, rotating or scaling an existing prop requires no rebake.

## Saving changes

Commit script and layout edits directly. When changing Studio-only assets or refreshing the standalone snapshot, download a copy into places/jump.rbxl and commit it as well. Rojo sync and Git pushes do not publish the experience.

The original Blender projects and the separated [prop meshes](assets/Island-Props.glb) are in assets. The import package (76157257259681) stays in ServerStorage. The templates use corrected transforms, collision and individual [color maps](assets/textures) for 14 prop types. Grass, water, sand and clouds use native colors. Reimporting the raw package does not recreate those adjustments. See [asset credits](assets/Polyfork-Credits.txt).
