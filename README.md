# Exhibit A
Two-player online co-op museum heist. Team: Eduardo Goncalvez, Alex Waisman, Jonathan Serrano.

**Engine:** Godot 4.7.2 (Standard, GDScript). Everyone must use this exact version.

## Gameplay video
Youtube Link: https://www.youtube.com/watch?v=BoGC_a5e9mE

## Team
- Eduardo Goncalvez (PID: 6526311)
- Alex Waisman (PID: 6529880)
- Jonathan Serrano (PID: 6524435)

## Concept
Exhibit A is a two-player online co-op heist game in the “friendslop” style of Lethal Company and R.E.P.O. Two thieves break into a museum after hours to steal its most valuable artifacts before the night runs out.

Getting in takes teamwork. Players solve puzzles that need both of them at once, like holding two pressure plates down together to open the vault. Security guards and the museum’s librarian patrol the halls with flashlights, and getting caught ends the heist. Every noise draws their attention, which cuts both ways: a careless player gives the team away, but a well-thrown object can lure a guard out of the way.

Once they have an artifact, players must carry it out and load it into the getaway van before time runs out. The museum is built from hand-designed rooms, each with its own puzzle or guards, and the host arranges them in a new order on every run. A Signal Jammer gadget opens up another way past the museum's security.

## Objective
Steal **The Last Book of Alexandria** and get it into the Trojan Van before the museum opens.

1. Walk in through the front doors and the lobby, then through **three of the four rooms below, picked and shuffled for this run**.
2. In the gallery at the back, stand on the two empty statue plates **at the same time** (one player each) to swing open the portrait door to the vault.
3. Pick up the book and carry it all the way back out of the museum. Puzzle doors stay open for the way back, but the laser grid comes back on (HW #5).
4. Step onto the painted drop zone next to the van while carrying it.

The rooms between the lobby and the gallery come from this pool:

| Room | What stands in your way |
|---|---|
| Sculpture Hall | A night guard on a long patrol, on runs that keep one. Crates and draped statues give cover. (HW #5: the bench and the "Do not touch" sign moved out of the guards' way, so the librarian can cross the hall again.) |
| Twin Archives | The exit only opens if both players press their plates **within 2 seconds of each other**, from alcoves where they can't see each other. A lamp over the exit shows each press. |
| Laser Corridor | A laser grid that sets off the alarm. Hold the fuse box on one side while your partner crosses, then swap (HW #5: the boxes are hidden behind crates), or spend a jammer charge to cross together. A night guard too, on runs that keep one. |
| Security Office | A night guard's patrol, on runs that keep one, and a gap behind the crates to duck into. |

You have **3 minutes, plus 30 seconds for every room between the lobby and the gallery** (4½ minutes). The librarian roams the whole museum with her flashlight: if she spots you, she gives chase, and if she catches either of you, the heist fails. Her night staff patrol the rooms with lanterns, but only a few of them each night: one for every two rooms behind the lobby (so two in a normal run), always one in the vault gallery and the rest in rooms drawn at random. They never catch you, but if one is sure they've seen you they ring a hand bell, and she comes. Throw the Heel of Achilles or a coin to make a noise and lure them away: every run scatters two heels and six coins at random through the museum's rooms, and some coins turn up outside by the fountains and the ambrosia cart.

- **Win:** the book is delivered to the drop zone.
- **Lose:** the guard catches a player, or the timer runs out.
- After either outcome, either player can press **Restart** to play again together. A restart builds a new run with a new room order.

## Controls
| Action | Key |
|---|---|
| Move | W A S D |
| Look | Mouse |
| Jump | Space |
| Sneak (move slower, crouched) | Ctrl |
| Interact: pick up the book; pick up the heel, a coin, the jammer or the crowbar into your hotbar; pocket loot; drop the book; step into or out of a closet | E |
| Hold a fuse box to keep the Hall of Arms' laser grid off | Hold E |
| Zoom in, to read a label or look closer | Hold right mouse button |
| Pick the hotbar slot in your hand | 1 – 4 / mouse wheel |
| Use what's in your hand: throw the heel or a coin, fire the jammer, pry open a display case with the crowbar | Left mouse button |
| Fire the Signal Jammer from anywhere in your hotbar (brings it to hand) | Q |
| Put down what's in your hand (for your partner, say) | G |
| Show the objective and controls (also shown on the menu, and at the start of every heist until you first move, plus 4 seconds) | Hold Tab |
| Free / recapture the mouse | Esc / click |

## Implemented features
- **Online co-op for two players:** one player hosts, the other joins by IP. The host runs all game rules and both screens stay in sync.
- **A museum of rooms behind a full museum exterior.** The heist starts on the plaza at night in front of a Fifth Avenue-style museum front, built at true scale from OpenStreetMap data, with the getaway van parked at the curb. The block is walkable all the way round, with traffic, pigeons, fountains and sound. Inside, a lobby leads through the run's rooms to the gallery and vault at the back.
- **Procedural room ordering (HW #4):** every run, the host shuffles the four pool rooms with a seeded shuffle and keeps three that fit the building, in that order. The client gets the host's rooms, including after a restart or when joining late. The host can type a seed in the menu (a number, or any word) to get the same rooms, in the same order and with the same night staff, every run that session; left empty, every run draws a new one.
- **Four pool rooms (HW #4):** Sculpture Hall, Twin Archives, Laser Corridor and Security Office (see the table above). Each has its own props and lighting, and most have a brass plaque over the doorway naming the room.
- **Cooperative puzzles:** two pressure plinths that must be held at the same time open the vault door, and each plinth lights a picture lamp on the door while it is pressed. Twin Archives asks for two presses within 2 seconds from rooms apart. The Laser Corridor asks the players to hand the grid's power off between them: a fuse box on each side, hidden behind a crate (HW #5), cuts the power only while someone holds E on it. The grid stays armed for the way out too, and a facilities memo in the Lobby says where the boxes are. The vault's plinths carry dusty shoe prints (HW #5), and no heel ever lies in the vault gallery.
- **Room sounds (HW #4):** every room hums at its own pitch; clocks tick in the lobby and the archives, floorboards creak and pages rustle in Twin Archives, the security office buzzes under its tubes with radio chatter from the desk, and the laser grid hums while it's on and zaps when someone walks into it.
- **Objective and controls card (HW #4):** the job and every key, beside the main menu, on screen at the start of each heist until you first move (plus 4 seconds; HW #5), and whenever you hold Tab ("Hold Tab: controls" on the HUD). It says what to do, never how to solve a room.
- **Hotbar (HW #4):** four slots at the bottom of the screen for everything you pick up: the heel, coins and the jammer, each shown by a small model of itself. Pick a slot with 1–4 or the mouse wheel; what's in it is in your hand, for you to throw or fire, and the rest stays stowed. A new pickup goes into the first free slot (and into your hand if it was empty), and a full bar refuses more until you put something down (G). The host decides what's in each slot; which slot is in hand is your own choice, synced like your movement, so your partner sees what you're holding. The book takes both hands: the bar keeps its contents but nothing is in hand until you put the book down.
- **Loot and the crowbar (stretch goal: scoring):** small valuables lie about every room (the Ring of Gyges, a lapis scarab, a victor's laurel, Charon's purse, the Owl of Athena, Brutus's dagger, $150 to $500). E pockets one into the team's shared haul, shown at the top of the screen; they don't take hotbar slots. Each room marks a few spots and half of them are filled from the run's seed, so the room seed replays the loot too. The display cases hold the big prizes (Coins of Troy $1,500, an amphora with a familiar wooden horse $2,500, the Shield of Achilles $5,000) behind their glass. One crowbar waits on the bench inside the getaway van: in hand, left click pries a case open. It creaks, the glass shatters on both screens, every guard within 10 m comes to look, and the librarian hears it anywhere and hurries over. The haul only counts if you get away with the book: the end card says "Non-refundable" or "left on the floor".
- **Signal Jammer gadget (HW #4):** one jammer per heist, waiting on the bench inside the getaway van with its LED blinking (walk up the van's ramp into its lit cargo bay). Either player picks it up (E) into their hotbar; G puts it down for the other. It has two charges for the whole heist, which go wherever it goes; fire it with the left mouse button while it's in hand, or Q from anywhere in the bar. A charge switches off every jammable thing within 6 m for 6 seconds, which right now means laser grids. The hotbar shows the charges left. Everyone can see it working: stowed, the jammer rides on its holder's belt; in hand, it stays up in your view and in your hand for your partner, and kicks when you fire it, a ring of light sweeps out to its range with a burst of radio static on both screens, and a jammed grid throws sparks while its beams sputter. A use that jams nothing just clicks.
- **Hiding closets (HW #5):** one tall louvred closet per room. E steps in, E steps out; inside you can look out through the slats but not move, and guards can't see you. Hiding doesn't wipe her memory: if the librarian is right behind you (within about 0.6 s), she saw which door it was and pulls you out; otherwise she searches where she last saw you and goes back to patrol. The one carrying the book can't get in.
- **Zoom, loot rim and crouch (HW #5):** hold right click to zoom in; loot shows a gold rim while you aim at it, so it reads apart from the exhibits; sneaking crouches your view and your body for your partner.
- **Artifact:** pick up, carry, drop, and deliver the book. Only one player can hold it at a time, and it takes both hands: whatever's in your hotbar stays stowed while you carry it.
- **Guard AI:** patrols a waypoint loop, detects players with a flashlight vision cone blocked by walls, chases (through doorways into other rooms), investigates noises and last-seen positions, then returns to patrol. The librarian and the night staff are both built on it: only the librarian chases and catches, and her catching a player ends the heist.
- **The librarian and her staff:** there is one librarian, the boss. She walks a route through every room of the run, built after each build, and starts each heist in the vault. The rooms' night staff see exactly as she does but never chase or catch: when one is sure they've seen someone, they ring a hand bell (again every 3 s while they can still see them), every player gets "She's coming…" on screen, and she hurries to where the player was seen. Design: docs/boss_and_staff.md.
- **Throwable and noise:** the Heel of Achilles can be thrown. Its impact makes a noise that sends any guard within 8 m to investigate. Each run places two heels and six coins at random: heels on spots inside the museum, coins inside or on the plaza by the fountains and the ambrosia cart.
- **Heist rules:** a countdown of 3 minutes plus 30 seconds per pool room, win/lose outcomes, and a synchronized restart that builds a new run and resets the players, book, throwables and jammer charges.
- **HUD:** time remaining, artifact status (locked / vault open / carried by you or your partner / dropped / in the van), guard alert indicator, waiting-for-partner message, and the end screen.
- **Getaway cutscene** on a win: the van gallops off down the avenue before the end screen appears.
- **More ways to sneak and distract:** fountain coins are a second, quieter throwable. Standing still on an empty plinth outside passes you off as a statue, unless the guard was already watching you. A flock of pigeons scared into the air brings her over.
- **She Will Know alarm:** once the book leaves its stand, the floodlights go red, a bell and siren start, and the stone librarian on the roof turns to watch.
- **Weather:** the host rolls clear, rain or snow for every heist (or picks one in the menu), and both players see the same night.
- **Library card end screen:** the result is typed onto the book's library card and stamped.
- **Opening shot:** the menu opens on a camera move from the moon down to the curb.
- **Graphics levels:** Low, Medium and High, picked per computer and lowered automatically on a weak laptop. The menu can override it.

## Phase III changes (HW #5)
From our two HW #5 playtest rounds (testers P4–P8) and the HW #4 feedback. The evidence for each change is in
`docs/hw5_report.md`.

**The three revisions** (made after Round 1, retested in Round 2 on `hw5-revised`):
- **Balance: hidden fuse boxes, and a grid that comes back on.** The laser grid's free floor switches became fuse
  boxes hidden behind crates, which cut the power only while someone holds E on them. The grid re-arms once the
  book leaves the vault, so a saved jammer charge has a use on the way out.
- **Usability: plinths that read as standing spots.** Dusty shoe prints on both vault plinths, and no heel ever
  lies in the vault gallery (testers took the plinths for places to put the heels).
- **Onboarding: a controls card that waits.** The objective and controls card stays up until you first move,
  then 4 s more, and the top bar says "Hold Tab: controls".

**HW #4 feedback fixes:**
- A restart empties every hotbar and puts each player back on slot 1.
- Guard pathing: the rooms' navmeshes fit the guards' real width, a shut gate switches off the next room's
  link, and guards skip points they can't reach. The Sculpture Hall's bench and sign moved out of their way.
- Both fixes are checked by new debug tools (debug builds, or `-- --verify`): a guard path check that sweeps a
  guard-sized body along every route (F7, `--path-check`), and a restart check that tests 12 reset rules and
  compares a 44-field fingerprint of the run on host and client after every restart (overlay on F9). Details:
  `docs/hw5_verification_tools.md`.

**From the playtesters' feedback:** a crosshair; easier pick-ups (small items count as aimed at within 6°); the
view can't flip over when you look up; the jammer's "nothing to jam" message under the crosshair; darker, larger
hint bubbles that wait to be read; a card when you pick up the jammer or the crowbar; zoom on right click; a
gold rim on loot; a crouch while sneaking; a hiding closet in every room; and a memo in the Lobby about the fuse
boxes. The librarian also lets herself through shut puzzle gates by a small door (PR #89).

**After Round 2** (PR #96): the librarian can no longer pin players in a corner she can't reach (seen within
3 m, they're caught; out of reach for 2 s, she gives up and searches), she no longer stalls under doorway
arches in a chase, and the crate pocket in the Security Office is wide enough to get into.

**Release fix:** a restart with someone standing on a vault plate no longer prints a script error.

## Technology stack & dependencies
- **Godot 4.7.2 stable**, Standard edition, scripted entirely in **GDScript**.
- **Networking:** Godot's high-level multiplayer API over ENet (UDP port 7777).
- **Assets:** Blender (all models made for this project, exported as glTF `.glb` and `.gltf`). Most HW #4 and exterior assets are built by our own Python scripts that run Blender in the background, with textures and sounds drawn by Python (numpy, scipy, Pillow). These are asset tools only, not part of the game.
- **Version control:** Git and GitHub.
- No addons, Asset Library plugins, or third-party packages.

## How to build / run
**Tested on:** Windows 11, Godot 4.7.2 stable (Standard edition, GDScript), on an AMD Ryzen 7 9700X with 31 GB RAM: an NVIDIA GeForce RTX 5070 (the High level, 168–178 fps at 1152×648, at the 180 Hz vsync cap) and the CPU's built-in AMD Radeon Graphics (Low, about 48 fps). Also hand-played on Windows 11 Home with an AMD Ryzen 9 5900X, 64 GB RAM and an NVIDIA GeForce RTX 5060 Ti (frame rate not measured). **Entry point:** `scenes/main.tscn`, set as the main scene in `project.godot`, so pressing F5 (or Run Project) starts it.

1. Install **Godot 4.7.2 stable (Standard)** from godotengine.org.
2. Extract the zip file and open `project.godot` from the Godot Project Manager (Import).
3. **Two players on one machine:** Debug → Customize Run Instances → Enable Multiple Instances, set to 2, then press F5. Click **Host** in one window and **Join** in the other (leave the address blank for `127.0.0.1`).
4. **Two machines on the same network:** each player runs the project. One clicks **Host**; the other types the host's local IP address and clicks **Join**. The host's firewall must allow UDP port 7777.
5. The heist starts automatically once both players are connected.

### The submission zip
Canvas takes 50 MB at most, and the repository's assets are far bigger, so the zip is built by a script from the
committed files: `python tools/make_submission.py --ref hw5-final --max-side 896` (needs Python 3 and Pillow) writes
`CAP4052_HW5_Goncalvez_Waisman_Serrano.zip`, about 47 MB. It reads every file from the tagged release commit, not
from the working folder, so the zip is exactly that build; `SUBMISSION_BUILD.txt` inside it names the commit.
Compared with the repository, it:
- leaves out the Git, editor and coding-agent settings and our internal planning notes, which are on GitHub;
- leaves out the asset source files (`.blend` files and large images under `source/` folders), but keeps the
  Python scripts that generate the assets;
- leaves out the textures Godot extracts from `.glb` models, which Godot writes again on the first import;
- scales textures larger than 896 px down to 896 (UI images are untouched), and stores the opaque textures
  inside `.glb` models as JPEG.

So the game in the zip looks a little softer up close than the repository build. The full-resolution project is
on GitHub: https://github.com/Edugre/exhibit-a. We checked that a fresh import of the zip gives no errors and
that the game runs: we played it in two instances from the unzipped copy until the librarian caught us.

### Trying a specific run
**In the game:** before hosting, type a seed (a number, or any word) in the main menu's **Room seed** field. Every run that session, including after a Restart, gets the same rooms in the same order, with the same night staff and loot. Leave it empty for a new run each time. Our playtests all used seed `42`.

**In the editor:** the host's Output panel prints each run as `Museum run N (seed S): room, room, …`. On `World/Museum` in `scenes/main.tscn`, set **Debug Seed** to replay a run, or **Debug Order** to pick the rooms yourself (0 Sculpture Hall, 1 Twin Archives, 2 Laser Corridor, 3 Security Office).

### Debug shortcuts (testing only)
When the game runs from the editor (a debug build), the **host** has four shortcuts during a heist, for testing
the end states and restarts quickly. They aren't part of normal play, and an exported release build ignores them.

| Key | Effect |
|---|---|
| F1 | End the heist as a win |
| F2 | End the heist as a loss ("caught by the guard") |
| F3 | Turn the alert on or off |
| F4 | Hand the book to the host (to try the van) |

### Graphics levels
The game picks Low, Medium or High for each computer and steps down by itself if it runs slowly. The Graphics option in the menu overrides that. Low is built for weak laptops: it draws at a lower resolution and scales up, and the floodlights and their shadows come from a baked texture instead of real lights.

## Engine abstraction disclosure
| Engine features used | External packages/assets | Systems our team wrote |
|---|---|---|
| Rendering, lighting, particles, and animation playback | None. All models, textures, and sounds were made for this project (see Asset credits). | Heist rules: timer, win/lose outcome, restart (`game_state.gd`) |
| Physics: CharacterBody3D, RigidBody3D, Area3D, raycasts | | Cooperative plinth puzzle and vault door (`vault_puzzle.gd`, `pressure_plate.gd`, `vault_door.gd`) |
| Navigation mesh and NavigationAgent3D pathfinding | | Guard decisions: patrol, vision cone, suspicion, chase, investigate, catch (`guard.gd`) |
| High-level multiplayer: ENet, RPCs, MultiplayerSpawner/Synchronizer | | Artifact ownership, carrying, dropping, delivery (`artifact.gd`, `drop_zone.gd`) |
| glTF import, skeletons, AnimationPlayer | | Noise and distraction rules (`noise_system.gd`, `throwable.gd`) |
| UI controls (Label, Button, containers) | | Host authority and networking flow (`network_manager.gd`, `main.gd`, `player.gd`), HUD (`hud.gd`) |
| RandomNumberGenerator (a seeded random source) | | Procedural room ordering: our own Fisher–Yates and the fit-the-building rule (`room_order.gd`), and building the museum from rooms (`museum_layout.gd`, `room.gd`) |
| CSG geometry, runtime navmesh baking, NavigationLink3D | | Room puzzle rules: the two-press timing gate and exit gates that open for the way back (`twin_plate_gate.gd`, `room_gate.gd`) |
| Area3D overlap detection | | Gadget and laser rules: jammer charges and range, the laser alarm, and the switch hand-off (`gadget_jammer.gd`, `laser_grid.gd`, `laser_corridor.gd`) |

### Godot-provided systems
   - High-level multiplayer (ENetMultiplayerPeer, RPCs)
   - The IP singleton's `get_local_addresses()` (the host's waiting screen shows the address a partner on another computer joins; we pick the local-network ones)
   - MultiplayerSpawner / MultiplayerSynchronizer (player spawning and position/rotation sync; the HW #4 rooms are spawned the same way, so a late joiner and a restart get the host's rooms)
   - CharacterBody3D physics and CSG geometry
   - NavigationRegion3D and NavigationAgent3D (navigation mesh baking and the guard's pathfinding)
   - Navigation layers on NavigationLink3D/NavigationAgent3D and physics collision exceptions (the librarian's key: she crosses a shut puzzle gate through its wicket, players and staff can't)
   - RayCast3D (detecting what the player is looking at)
   - Physics ray queries (guard line of sight, stopping her flashlight beam at walls, placing a dropped book)
   - Area3D (detecting players on the pressure plates and in the laser grid's beams)
   - glTF scene import, Skeleton3D skinning and AnimationPlayer (player and guard models)
   - BoneAttachment3D, SpotLight3D and Tween (guard flashlight and lens glare)
   - GPUParticles3D and OmniLight3D (smoke, sparks and ember glow on the artifact)
   - GPUParticles3D and a second Camera3D (the van's exhaust and the getaway shot)
   - RigidBody3D, continuous collision and contact monitoring (throwable physics and impacts)
   - AudioStreamPlayer3D (the heel's landing sound, the staff's hand bell)
   - AudioStreamPlayer and a looping AudioStreamWAV (the chase music while the librarian is after someone)
   - SubViewport with its own 3D world, WorldEnvironment fog and additive CanvasItemMaterial (the librarian's jumpscare when she catches you)
   - StaticBody3D with box, cylinder, convex and concave collision shapes (the museum exterior, including the smooth ramp under the stairs and the block's full outline)
   - Spatial and sky shaders, ShaderMaterial (the exterior's world-space limestone, carved stone, cast bronze, windblown banners, pigeon wings, asphalt, plaza paving, leaves, flags, steam, headlamp pools, night glass, the distant city's windows, fountain water and jets, and night sky)
   - WorldEnvironment, tonemapping, SSAO, glow and fog (the exterior's night look)
   - DirectionalLight3D and shadowed SpotLight3D (moonlight and floodlights on the exterior)
   - SpotLight3D projector texture (the window's star lattice thrown across the terrace)
   - GPUParticles3D (moths round the exterior's lamps and the archives' reading lamps, steam from the street, sparks off a jammed laser grid, dust drifting in the rooms' light)
   - Decal (worn floor in front of exhibits and scuffed doorway thresholds, and the shoe prints on the vault's plinths)
   - SkeletonModifier3D and its influence (the sneak crouch, bent on top of whatever clip is playing)
   - Camera3D field of view (the zoom on right click)
   - Material overlay with grown, front-culled faces (the gold rim on loot you're aiming at)
   - Sprite3D and GradientTexture2D (the glint on loot), one-shot GPUParticles3D (glass shards from a broken case)
   - Render layers and a ReflectionProbe cull mask (the laser beams are left out of the Hall of Arms' reflections, so its bronze doesn't glow red)
   - Transparent unshaded materials and Tween (the jammer's pulse sweeping out to its range)
   - MultiMeshInstance3D (the pigeons, plaza trees and traffic, drawn in batches)
   - AudioStreamPlayer and AudioStreamPlayer3D (the city's soundscape, fountains, crickets, pigeons and car horns, and each room's background sound)
   - Looping WAV import (the room hums, clocks, fluorescent buzz and laser hum)
   - Global shader uniforms and a shader include (the alarm, rain and snow reaching every exterior material at once)
   - MultiMeshInstance3D with the fall worked out in the vertex shader (rain and snow, no simulation)
   - Screen-space reflections (puddles, on High only)
   - SystemFont, StyleBoxTexture and Tween (the library card and the alarm's words)
   - SubViewport with its own World3D, StyleBoxFlat and containers (the hotbar's slots, each icon a live render of the item's own model)
   - GradientTexture2D and a Camera3D move (the opening shot behind the menu)
   - Automatic mesh LOD from the glTF importer (carved stone at a distance)
   - Viewport 3D scaling with FSR, FXAA and MSAA (the graphics levels in scripts/exterior_quality.gd)
   - ConfigFile (remembering the graphics level and the player's settings: master, ambience and effects volume, fullscreen, field of view, mouse sensitivity, inverted mouse Y and hint bubbles)
   - Audio buses (default_bus_layout.tres: Ambience and Effects under Master), AudioServer bus volume and DisplayServer window mode (the volume sliders and fullscreen setting), HSlider, CheckButton and OptionButton (the settings window, in the main menu and the Esc menu)
   - Camera3D.unproject_position, CanvasItem custom drawing, Tween and a SubViewport with its own World3D (the hint bubbles: a circle drawn over the item with its model turning inside, which unfolds into a card when aimed at)
   - Physics interpolation fraction (drawing the camera and models between physics steps, so movement is smooth on fast screens)
   - ReflectionProbe with custom ambient light (the rooms' dim indoor air at night)
   - NavigationServer3D baking from collision shapes (the guard's map of the steps and plaza out to the curb, and each room's map when it is built)
   - NavigationRegion3D baked at runtime per room, and NavigationLink3D through each doorway (HW #4 rooms: guards can follow you from room to room)
   - RandomNumberGenerator with a seed (the random source for the room shuffle, so a run can be replayed from its seed)
   - Spatial shaders (the interior's world-space parquet, marble, plaster and carved cornice, so they work on plain CSG boxes; the laser beams, drawn as added light with a flicker; the Security Office's CCTV screens, cutting between cameras through static)
   - Material overlays with a multiplying blend (the Sculpture Hall statues' grime, laid over the same marble players turn into), and alpha-scissor, two-sided materials with backlight (Icarus's feathers)
   - Label3D (the pop-up hints over the jammer, crowbar, Heel and the Twin Archives plates)
   - Debug verification tools (HW #5, debug builds or `-- --verify` only): Time's microsecond clock (frame times), NavigationServer3D path queries and PhysicsDirectSpaceState3D shape casts (the guard path check), FileAccess and JSON (the logs, and the host/client fingerprint), and the OS/RenderingServer machine info recorded with each performance measurement

### Systems we wrote
- Heist timer, outcome and synchronized restart. The timer is 180 s plus 30 s for each pool room in the run, set by the host when the heist starts (scripts/game_state.gd)
- Host/join flow, player spawning and restart respawns (scripts/network_manager.gd, scripts/main.gd)
- Pressure plate puzzle condition and vault door (scripts/vault_puzzle.gd, scripts/pressure_plate.gd, scripts/vault_door.gd)
- Procedural room ordering: each run shuffles the finished pool rooms with our own seeded Fisher–Yates, then keeps rooms in that order while they still fit the 60 m behind the front doors, up to three. A restart draws a new seed; the host prints each run's seed and order (scripts/room_order.gd)
- Museum layout: the host builds the rooms in a line from the front doors (lobby, then the gallery and vault) when it starts hosting and again on every restart, and tells the artifact, drop zone and spawning where things are (scripts/museum_layout.gd)
- Room contract for HW #4: how rooms line up door to door, what each room provides, and the exit gate that stays open once the artifact is taken (scripts/room.gd, scripts/room_gate.gd, scripts/room_catalog.gd, scenes/rooms/room_template.tscn)
- Two-plate timing gate for Twin Archives: the gate opens when both plates are pressed within 2 seconds of each other (scripts/gates/twin_plate_gate.gd). A lamp over the exit for each plate shows each player when the other pressed, worked out by every peer from what it already receives (scripts/gates/twin_plate_lamps.gd)
- Guard AI: patrol, vision cone, suspicion, chase, investigation, catch (scripts/guard.gd)
- The librarian and her staff: one roaming boss with a route built from the rooms, and staff who ring for her instead of catching (scripts/boss.gd, scripts/staff.gd)
- Noise system and throw impact rule (scripts/noise_system.gd, scripts/throwable.gd)
- Artifact pickup, carrying and dropping (scripts/artifact.gd)
- Delivery and win condition (scripts/drop_zone.gd)
- Player movement and interaction requests (scripts/player.gd)
- Loot and scoring: pocketing adds to one shared haul, which only counts on a win; half of each room's loot spots, rounded up, filled by our Fisher–Yates on the run's seed; a case breaks only for a crowbar in its holder's hand within 2.6 m, makes a 10 m noise and brings the librarian from anywhere (scripts/loot.gd, scripts/loot_plan.gd, scripts/display_case.gd, scripts/crowbar.gd, scripts/hotbar.gd, scripts/game_state.gd)
- Throwable placement: every run draws 2 heels and 6 coins with our Fisher–Yates on the run's seed; heels go only on indoor spots (each room's ThrowableSpots and the LootSpots the loot left empty), coins on what's left indoors together with the plaza's CoinSpots by the fountains and the ambrosia cart. The host draws, and the spots travel in each room's spawn data (scripts/throwable_plan.gd, scripts/museum_layout.gd)
- How many guards a run gets: at most one night staff per room, one staff for every two rooms behind the lobby (rounded up), the vault gallery's first, the rest drawn from the run's seed with our Fisher–Yates; the host decides and sends each room's staff with the room, so the client builds the same ones (scripts/guard_budget.gd, scripts/museum_layout.gd)
- Hotbar: four slots the host fills in pickup order (first free slot, refused when full), the in-hand slot chosen by its owner and synced, and the host checking the holder before any throw or drop (scripts/carryable.gd, scripts/hotbar.gd)
- Pop-up hints (HW #5): a hint over the jammer, the crowbar, the Heel and each Twin Archives plate says where it is and what it does. Each peer shows it the first time its own player walks into that room, through the furniture, then fades it out; picking the item up removes it. It's on-screen help only, so nothing is sent over the network (scripts/item_hint.gd, contains_point in scripts/room.gd)
- HUD and end screen (scripts/hud.gd), and the library card it fills in (scripts/library_card.gd)
- Verification tools (HW #5, read-only, debug builds): a frame-time logger with its statistics, a guard path check that sweeps a guard-sized body along every patrol and route path, a stuck log, and a restart check that tests every reset rule and compares a host and client fingerprint of the run (scripts/debug/, docs/hw5_verification_tools.md)
- Pigeons as an alarm: a scared flock calls the guard (scripts/pigeon_noise.gd). The host runs the flock and tells the client, so both players see the same birds (scripts/exterior_pigeons.gd)
- Passing for a statue on the plinths outside (scripts/player.gd, scripts/guard.gd)
- Fountain coins as a second, quieter throwable (scenes/coin.tscn, scripts/throwable.gd)
- Signal Jammer gadget: one jammer per heist, a thing in the museum that either player can pick up and put down for the other (scripts/jammer_pickup.gd). It has 2 charges for the whole heist; the host decides who holds it and spends its charges. The host checks the charges and the range (6 m), spends a charge only when something is jammed, and disables every jammable object in range for 6 seconds (scripts/gadget_jammer.gd, scripts/gadget_hud.gd). The host tells every peer when a charge is spent and what it jammed, and each peer plays the pulse and the jammed look from that (scripts/jam_pulse.gd, scripts/signal_jammer_model.gd, show_jammed in scripts/laser_grid.gd)
- Laser grid: walking through an active grid sets off an alarm, a loud noise (20 m) that sends guards to look, repeated every 1.5 s while someone stays in the beams. It is on while powered and not jammed; standing in it when it comes back on trips it at once (scripts/laser_grid.gd)
- Laser Corridor room rule: a switch on each side of the grid drops it while anyone stands on it, so the players hand off (one holds the near switch while the other crosses, then the far switch brings the first one over), or spend a jammer charge to cross together. Once the artifact is taken, the grid stays off for the way back. The switches are floor pads, so standing on one doesn't pass you off as a statue the way the plinths do (scripts/laser_corridor.gd, scenes/rooms/laser_corridor_room.tscn)
- Weather per heist, rolled by the host and sent to the client (scripts/exterior_weather.gd)
- The She Will Know alarm, played by each peer from the artifact state it already has (scripts/exterior_alarm.gd)
- Graphics levels and the automatic step down (scripts/exterior_quality.gd)
- Cosmetic exterior life: flickering lanterns, front doors that open for anyone near them, traffic that obeys the signal and honks at people in the road, and the opening shot (scripts/exterior_flicker.gd, scripts/exterior_doors.gd, scripts/exterior_traffic.gd, scripts/menu_camera.gd). Each peer runs its own, and none of it touches game state
- Cosmetic interior life: the Security Office's tube light over the desk is on its way out, and stutters now and then without ever going fully dark (scripts/ambient/failing_light.gd). Each peer runs its own, and none of it touches game state

## Known limitations
- Sneaking only slows the player down. It doesn't yet affect how quickly the guard notices you or make footsteps quieter.
- Exactly two players. There is no lobby or matchmaking: the client must type the host's IP address. Playing across different networks needs UDP port 7777 forwarded on the host's router, or both players on the same VPN (for example Tailscale), joining with the host's VPN address.
- If the host quits, the client is sent back to the main menu; the session can't continue without the host.
- There are two throwables, the heel and the fountain coins. Laser grids are the only thing the Signal Jammer can switch off so far.
- The whole game takes place at night.
- Bugs found in our HW #4 playtests, and where they stand in HW #5:
  - After a Restart, a player kept the items that were in their hotbar. Fixed: a restart empties every hotbar.
  - The librarian could get stuck in the library puzzle, and on frames while chasing. Fixed: on the release build the guard path check finds 0 problems on seed 42, and 120 s patrol soaks give 0 stuck events. Round 2 found two chase problems the path check can't see (pinning players in a corner she couldn't reach, and stalling under doorway arches). Both were fixed after it (PR #96). They pass a simulated chase, and in hand play on the release build (seed 42) she caught a player hiding in a corner within a couple of seconds and didn't stall in any doorway. The stuck log recorded one 3.1 s stall in that play, outside the rooms, after which she got moving again on her own.
  - The night staff's animations broke when they saw a player. The staff now have their own model with a clip for every state (notice, then aim the flashlight); not seen in the HW #5 sessions.
  - The player model sometimes glitched during the escape. Likely cause: the getaway camera showed your own first-person body, and the van's bay floor goes when it drives off. Both thieves are now hidden during the getaway. Not seen in sessions S5 and S6, where the partner watched for it.
- The guard path check reports 2 problems on seed 2, at the shut Twin Archives gate. The librarian crosses that gate through her wicket, which the check's sweep doesn't model; with it modelled there are 0, and in a run she crosses it with 0 stuck events.
- On a weak GPU (tested on the built-in Radeon of a Ryzen 7 9700X), the game runs at about 48 fps on Low, with one 66 ms hitch when the jammer first fired that session.

## Asset credits
- Player and guard characters (`assets/characters/`): made for this project in Blender. Editable sources are in `assets/characters/source/`.
- The Heel of Achilles, its tag and its landing sound (`assets/throwable/`): made for this project, the heel in Blender and the sound generated by script. Editable source is in `assets/throwable/source/`.
- The statue plinths, their labels and the marble (`assets/plates/`): made for this project in Blender. Editable source is in `assets/plates/source/`.
- The portrait door and its label (`assets/door/`): made for this project in Blender. Editable source is in `assets/door/source/`.
- The Last Book of Alexandria and its display stand (`assets/artifact/`): made for this project in Blender. Editable source is in `assets/artifact/source/`.
- Trojan Van, drop zone and road (`assets/getaway/`): made for this project in Blender. Editable source is in `assets/getaway/source/`.
- Museum exterior (`assets/exterior/`): made for this project in Blender. Editable source is in `assets/exterior/source/`.
- The museum's outline, street layout and the positions of trees, benches and the obelisk come from OpenStreetMap data, © OpenStreetMap contributors, available under the Open Database License (openstreetmap.org/copyright).
- Lettering on the exterior's banners, carvings and signs is set in Palatino Linotype and Arial, rendered into the textures.
- The exterior's sounds (`assets/exterior/*.wav`), including the alarm and the card's stamp: made for this project, generated by script from noise and sine waves.
- The library card and its stamps (`ui/library_card.png`, `ui/stamp_*.png`): made for this project, drawn by script (`assets/exterior/source/tools/make_card.py`).
- Interior surfaces (`assets/interior/kit/`): made for this project. The parquet, marble and plaster are drawn by script (`assets/interior/source/tools/make_kit.py`), and the carved cornice reuses the exterior's moulding maps.
- Conservation crates and the draped statue (`assets/interior/crates/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/crates_build.py`, using Blender's cloth simulation for the drop cloth), with the texture drawn by script (`make_crates_art.py`). The stencils and labels are set in Impact, Courier New, Arial Black and Ink Free, rendered into the texture.
- Sculpture Hall statues, Homer's pier and Icarus's wings (`assets/interior/sculpture/`): made for this project. Venus, the Discus Thrower and Homer are carved by script as distance fields in plain numpy (`assets/interior/source/tools/sculpture_figures.py`), then thinned, unwrapped and baked in Blender by script (`sculpture_build.py`, using Cycles to bake the shadow in the fine carving). They wear the plates' marble (`assets/plates/statue_marble.tres`) under a grime layer drawn by script (`make_sculpture_art.py`), which also draws the green marble pier, the feathers, wax and straps, and the brass labels. The labels are set in Georgia, rendered into the texture.
- Glass display cases (`assets/interior/cases/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/cases_build.py`), with the texture drawn by script (`make_cases_art.py`). The curators' cards and the brass plate are set in Palatino Linotype, rendered into the texture.
- Archive bookcases (`assets/interior/shelves/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/shelves_build.py`), with the spines and the rest of the texture drawn by script (`make_shelves_art.py`). Spine titles and shelf marks are set in Palatino Linotype, rendered into the texture.
- Twin Archives furniture: card catalogues, scroll racks, reading table, library chairs, rolling ladder and banker's lamps (`assets/interior/archives/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/archives_build.py`), with the wood, drawers, scrolls, open books and green glass drawn by script (`make_archives_art.py`). Labels and the table's sign are set in Courier New and Palatino Linotype, rendered into the texture.
- Rope barriers, gallery bench, wet-floor sign, "Do not touch" stand and "Gallery closed" sign (`assets/interior/barrier_bench/`, `assets/interior/signs/`): made for this project. Modelled in Blender by script (`barrier_bench_build.py`, `signs_build.py`), with the textures drawn by script (`barrier_bench_art.py`, `signs_art.py`); lettering set in Palatino Linotype and Arial, rendered into the texture.
- Doorway arches, exit jambs and room plaques (`assets/interior/doorways/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/doorway_build.py`), with the stone, the owl keystone and the engraved brass drawn by script (`make_doorway_art.py`). The room names are set in Palatino Linotype, rendered into the texture.
- Framed paintings, title labels and picture lights (`assets/interior/paintings/`): made for this project. The six paintings are laid out and then repainted stroke by stroke by script (`assets/interior/source/tools/make_paintings_art.py`), which also draws the gilt frames and labels; modelled in Blender by script (`paintings_build.py`). Titles are set in Palatino Linotype, rendered into the texture.
- Pendant lamps, office light panels, EXIT signs, wall vents and the ceiling fan (`assets/interior/fixtures/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/fixtures_build.py`), with the texture drawn by script (`make_fixtures_art.py`). The signs are set in Arial Bold and Palatino Linotype, rendered into the texture.
- Laser grid posts and switch pads (`assets/interior/laser/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/laser_build.py`), with the texture and the switch label drawn by script (`laser_art.py`); the beam shader is ours (`laser_beam.gdshader`). Lettering is set in Arial and Palatino Linotype, rendered into the texture.
- The rooms' sounds (`assets/interior/sounds/`): the hums, clocks, fluorescent buzz, radio chatter, creaks, page rustles and the laser's hum and zap. Made for this project, generated by script from noise and sine waves (`assets/interior/source/tools/make_room_sounds.py`).
- The Hermes Signal Jammer and its sounds (`assets/gadget/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/gadget_build.py`), with the texture drawn and the pulse and dud sounds generated by script from noise and sine waves (`gadget_art.py`). Lettering is set in Arial and Palatino Linotype, rendered into the texture.
- Lobby set: ticket desk, coat check with its rack and coats, donation box, museum map and two banners (`assets/interior/lobby/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/lobby_build.py`), with the texture, signs, map and banners drawn by script (`lobby_art.py`). Lettering is set in Palatino Linotype and Arial, rendered into the texture.
- Hall of Arms set: three suits of Greek armour, a spear rack and the Shield of Achilles in its case (`assets/interior/arms/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/arms_build.py`), with the bronze, horsehair crests, painted shields, the shield's rings of stars and dancers, and the labels drawn by script (`arms_art.py`). Labels are set in Palatino Linotype, rendered into the texture.
- Gallery and vault set: Hector's and Helen's empty frames and the vault's empty library shelving (`assets/interior/vault/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/vault_build.py`), with the gilt, steel, cards, labels and the library's sign drawn by script (`vault_art.py`). Lettering is set in Palatino Linotype, rendered into the texture.
- Loot, the crowbar and their sounds (`assets/loot/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/loot_build.py`; the crowbar is sculpted and baked on its own, with its build scripts kept in `assets/loot/source/crowbar.blend`), with the texture drawn and the coin chink, breaking glass and crowbar creak generated by script from noise and sine waves (`loot_art.py`).
- Floor wear decals (`assets/interior/wear/`): made for this project, drawn by script (`assets/interior/source/tools/make_wear_art.py`).
- Security office set: desk, monitor wall, lockers, chair with cardigan, key board (`assets/interior/office/`): made for this project. Modelled in Blender by script (`assets/interior/source/tools/office_build.py`), with the texture and the camera feeds on the screens drawn by script (`make_office_art.py`). Labels and screen text are set in Arial Bold, Consolas Bold and Ink Free, rendered into the texture.

## Contributions
Eduardo Goncalvez (PID: 6526311)
- Project setup: Created the Godot project and organized its folder layout (`project.godot`, `.gitignore`, `.gitattributes`, `.editorconfig`).
- Networking: Implemented the networking features that handle hosting and joining over ENet (`network_manager.gd`, `main.gd`, `main.tscn`).
- Greybox level: Designed the layout of the museum level (`museum.tscn`).
- Game state: Worked on `game_state.gd`, which holds the timer, outcome, and synced restart, and connected it to `hud.gd` and `hud.tscn` to show it on screen.
- Guard AI: Implemented the guard AI, which covers patrol, vision cone, chase, and catching a player (`guard.gd`, `guard.tscn`).
- HW #4 planning: Wrote the HW #4 rooms, team and asset plans that split the work into three tracks (`docs/`).
- HW #4 rooms and ordering: The room contract and template, splitting the museum into rooms, spawning them from the host and rebuilding them on restart, the room ordering rule, and the timer that scales with the run (`room.gd`, `room_gate.gd`, `room_catalog.gd`, `museum_layout.gd`, `room_order.gd`, `game_state.gd`, `entrance_room.tscn`, `vault_room.tscn`).
- HW #4 throwables and props: Placed the throwables in the rooms (B5), and made the rope barriers, bench and signs (`assets/interior/barrier_bench/`, `assets/interior/signs/`).
- HW #4 Hall of Arms and polish: Made the Hall of Arms set (`assets/interior/arms/`), the "Gallery closed" sign, the ceiling fan, the drifting dust and floor wear (`scenes/ambient/`, `assets/interior/wear/`), hung the fixtures in the lobby, Hall of Arms and vault, did a lighting pass on those three rooms, and dressed the gallery and vault (`assets/interior/vault/`).
- HW #4 hotbar: The four-slot hotbar for the throwables and the jammer, with the jammer kept in view while it's in hand (`carryable.gd`, `hotbar.gd`, and changes to `throwable.gd`, `jammer_pickup.gd`, `gadget_jammer.gd` and `player.gd`).
- HW #4 loot and crowbar: Small loot laid out from the seed, the shared haul on the HUD and the end card, the crowbar, and display cases that break open (`loot.gd`, `loot_plan.gd`, `crowbar.gd`, `display_case.gd`, changes to `game_state.gd`, `hud.gd`, `library_card.gd`, `hotbar.gd`, `museum_layout.gd`; the cases split into case, glass and prize in `cases_build.py` and `arms_build.py`; `assets/loot/`).
- HW #4 guard budget: The rule that cuts each run's night staff to one per two rooms (`guard_budget.gd`, `museum_layout.gd`), and the vault door's wall painted to match the gallery (`vault_door.gd`, a rest-space option in the kit's `int_surface.gdshader`).
- HW #5 feedback fixes: hotbars that empty on restart, guard navmeshes baked for the guards' width, and the Sculpture Hall's pathing (`hotbar.gd`, `carryable.gd`, `room.gd`, `guard.gd`, `sculpture_hall_room.tscn`; PRs #72, #74).
- HW #5 verification tools: the frame-time logger, the guard path check and the restart check (`scripts/debug/`, `docs/hw5_verification_tools.md`; PR #73).
- HW #5 playtesting: the playtest kit and session log, both rounds (P4–P8), and the report (`docs/hw5_playtest_kit.md`, `docs/hw5_playtest_log.csv`, `docs/hw5_report.md`).
- HW #5 revisions and polish: the hidden fuse boxes and the re-arming grid, the plinths' shoe prints, the waiting controls card, hint bubbles, the settings menu and audio buses, the walk-in van, the staff's security-guard model and the new crowbar, the librarian's jumpscare and chase music, her wicket through shut gates, the Round 1 polish and the gadget pick-up card (PRs #79–#93).
- HW #5 Round 2 fixes: the librarian's corner standoff and doorway stall, and the Security Office pocket (`guard.gd`, `security_office_room.tscn`; PR #96). The submission script (`tools/make_submission.py`) and the HW #5 handoff.
- HW #5 gameplay video: Edited the final video.

Alex Waisman (PID: 6529880)
- Assets: Made all the 3D models and their textures in Blender, with help from Claude through an MCP connection: the player and guard (`assets/characters/`), the book artifact (`assets/artifact/`), the portrait door (`assets/door/`), the statue plinths (`assets/plates/`), the Heel of Achilles throwable (`assets/throwable/`), and the Trojan Van and drop zone (`assets/getaway/`).
- Character animation: Animated the player and guard models (`player_model.gd`, `guard_model.gd`, `player_model.tscn`, `guard_model.tscn`).
- Artifact: Wrote the logic for the artifact, which handles picking it up and carrying it (`artifact.gd`, `artifact_model.gd`, `artifact.tscn`, `artifact_model.tscn`).
- Win condition: Added the drop zone where players deliver the artifact, and the win scene (`drop_zone.gd`, `drop_zone.tscn`, `trojan_van.gd`, `trojan_van.tscn`, `getaway.tscn`).
- Throwable sound: Added the throwable's landing sound (`assets/throwable/thud.wav`).
- HW #4 interior kit: The shared sizes, surfaces and materials every room is built from: floors, walls, mouldings, skirting, ceiling and wear (`assets/interior/kit/`, `int_surface.gdshader`, `int_dims.py`, `make_kit.py`, `prop_template.tscn`).
- HW #4 rooms: Built Sculpture Hall, Twin Archives and the Security Office (`sculpture_hall_room.tscn`, `twin_archives_room.tscn`, `security_office_room.tscn`).
- HW #4 Twin Archives puzzle: The two-plate timing gate and the lamps over its exit (`gates/twin_plate_gate.gd`, `gates/twin_plate_lamps.gd`), and a fix so plate presses from a room being rebuilt are ignored.
- HW #4 librarian and night staff: Made the librarian the one boss, with night staff who see players and ring a bell to call her (`boss.gd`, `staff.gd`, `staff_model.gd`, `staff.tscn`, `staff_model.tscn`, the bell sound, `docs/boss_and_staff.md`).
- HW #4 props and set dressing: The conservation crates and draped statue, the glass display cases, the archive bookcases, the archive set (card catalogues, a reading table, lamps, chairs, a rolling ladder, scroll racks), the office set (security desk, monitor wall, lockers, key board, chair), the Sculpture Hall statues (Venus, the Discus Thrower, Homer, Icarus's wings and Galatea's empty plinth), framed paintings with labels and picture lights, doorway arches, exit jambs and room plaques, and ceiling fixtures, EXIT signs and wall vents (`assets/interior/`, `scenes/props/`, and the build scripts in `assets/interior/source/tools/`).
- HW #4 ambience: The live CCTV screens and the failing tube light in the Security Office, and moths round the reading lamps in Twin Archives (`cctv_screen.gdshader`, `ambient/failing_light.gd`, `reading_lamp.tscn`).
- HW #4 fixes: The alarm after a restart reads the new run's room lights (`exterior_alarm.gd`), and fixes from two code reviews (`guard.gd`, `player.gd`, `artifact.gd`, `vault_puzzle.gd`, `hud.gd`, `network_manager.gd` and others).
- HW #5 release checks: ran the checks on the release build (the guard path check, the restart and sync checks, the edge cases, frame times on two GPUs and a walk-through), fixed the restart error they found (`vault_puzzle.gd`), and filled in the results (`docs/hw5_release_verification.md`, `docs/hw5_report.md`, this README).


Jonathan Serrano (PID: 6524435)
- Interaction: Implemented the interact raycast on the player, an on-screen prompt, and interactions the host checks before applying (`player.gd`, `player.tscn`).
- Co-op puzzle: Made the logic for the co-op puzzle where two pressure plates that must be held down at the same time to open the vault door. (`pressure_plate.gd`, `pressure_plate.tscn`, `vault_puzzle.gd`, `vault_door.gd`).
- Noise: Added a reusable system that alerts guards when a noise is made, and worked on how the guards react to noise (`noise_system.gd`, `guard.gd`).
- Throwing: Worked on the throwing logic that handles picking up, throwing, the impact noise, and resetting the object (`throwable.gd`, `throwable.tscn`).
- HW #4 Signal Jammer: The gadget's core: its charges, firing it, and switching off jammable things within its range for a few seconds, with the host deciding every use, and its HUD (`gadget_jammer.gd`, `gadget_hud.gd`, `gadget_hud.tscn`, changes to `player.tscn`). Built and tested it against a temporary target, then removed the target once the laser grid replaced it.
- HW #4 laser grid: The laser grid the jammer switches off, and the alarm it raises when a player walks through the beams (`laser_grid.gd`, `laser_grid.tscn`).
- HW #4 Laser Corridor room: The Hall of Arms room around the laser grid, with its switch hand-off (`laser_corridor_room.tscn`, `laser_corridor.gd`).
- HW #4 playtesting: Watched the Round 1 and Round 2 sessions, logged them, and wrote the report's test method, results, revisions and retest sections from them (`docs/hw4_playtest_log.csv`, `docs/hw4_report.md` sections 5–8).
- HW #5 release play-test: Hand-played the release build in two instances on seed 42, from the host and the client: the PR #96 fixes (the librarian's corner catch, the Security Office crate gap as a hiding spot, chases through the doorways), two full heists with restarts, and the guard stuck log. Also checked the critical actions by hand: the laser grid's fuse boxes, the jammer, the crowbar, throwables, the hotbar, the guards, the HUD on both screens and collision. Recorded the results (`docs/hw5_release_verification.md` sections 1, 2 and 5, `docs/hw5_report.md` sections 2, 6 and 9, and this README's known limitations).
- HW #5 gameplay video: Recorded the final gameplay video on the release build, showing the jammer choice, the feedback, the end screen and a restart, and naming the Phase III changes (link at the top of this README).


## GenAI statement

This is a Category 2 assignment. Here is how our team used generative AI, and how we checked it.

### Tools
- **Claude Code** (Anthropic's coding agent, Claude Opus model)
- **Claude through a Blender MCP connection**

### How we used it
- **Game design was ours.** We designed every room and its layout, the puzzles, the guards' behaviour, the gadget, the hotbar, loot and the crowbar, and how they should play together. We specified the rules: what the players must do, what counts as winning or losing, how the guards react, and what each item does.
- **Implementation.** We used Claude Code to turn those designs into code. From our descriptions, it wrote and edited the GDScript, the scenes, and the Python and Blender scripts that generate our props, textures and sounds. When a design needed exact numbers, it suggested options (for example how many night staff a run keeps, and loot values), and we chose, changed or rejected them.
- **Models.** We used Claude through a Blender MCP connection to make the 3D models from our descriptions, then adjusted them by hand.
- **Testing and debugging.** Claude Code ran automated checks after each change and helped us find the causes of the bugs we hit while playing.
- **Documentation.** Claude Code drafted planning docs, commit and pull request text, and parts of the README and report from our builds and notes. We edited and approved them.
- **Not used for playtesting.** Real people outside the team played the game. Every tester, observation, measure and debrief answer in the report comes from our own sessions. AI did not invent or change any of it.

### Representative prompts (as typed)
- "Create a doc plan where three developers can work concurrently with coding agents. State clearly the dependency between steps if necessary."
- "Add a hotbar where the player can hold the throwables and gadgets. When they have a gadget in hand keep it displayed"
- "There are too many guards, we need to find a way to calculate a reduced number of guards inside the museum"
- "Can we make other smaller artifacts around the museums pickable to get more money? We could add a crowbar item that can also open the displays. Plan their implementation"
- "Two bugs I want to finish now, the texture in this sign is wrong and the librarian gets stuck with the guards"
- "Review my noise and guard logic and identify edge cases I should test."
- Blender MCP: "model a guard character: an old librarian with a grey bun, glasses on a chain, a cardigan, a long skirt, and sensible shoes, but very muscular…"

### How we verified it
- Every change went through its own branch and a GitHub pull request, with a description of what changed and how it was tested.
- Before merging, the automated checks had to pass: a headless import and run, host and client tests for multiplayer changes, and screenshots, which we reviewed.
- We played every merged build ourselves and sent back what didn't match our design, such as the crowbar's grip, a guard getting stuck, and a sign's texture.
- Each of us can explain the main systems and our own contributions, including the code Claude Code wrote.
