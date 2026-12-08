# HW #5 verification tools

Debug tools that collect the evidence the HW #5 brief and the HW #4 feedback ask for. They live in
`scripts/debug/` and only **read** the game: nothing in them changes the heist, apart from the headless
`--path-check` run, which hosts an empty game of its own and quits.

| Tool | Feedback / brief item it answers | Where it writes |
|---|---|---|
| **Frame-time logger** (F6) | Brief §4: "record a representative performance measure … explain the measurement method" | `perf_summary.csv`, `perf_<date>_<time>.csv` |
| **Guard path check** (automatic, F7, or headless) | HW #4: "retest guard movement through doorframes and puzzle areas" | `path_check.txt` |
| **Guard stuck log** (automatic during a heist) | HW #4: same | `guard_stuck.csv` |
| **Restart check** (automatic, 2.5 s into every heist) | HW #4: "reset every carried item on restart … verify both host and client stay synchronized after a new run" | `run_checks_host.txt`, `run_checks_client.txt` |

**Where the logs go:** `%APPDATA%\Godot\app_userdata\exhibit-a\verify\` (printed in the Output panel when the
game starts). Two instances on one computer share this folder.

**When they're on:** in every debug build (running from the editor, F5) and in any build started with
`-- --verify`. In an exported release build, start it as `ExhibitA.exe -- --verify`.

**Keys:** F6 starts/stops a frame-time recording · F7 runs the path check again (host) · F9 shows/hides the
overlay (bottom left), which shows the latest result of each tool.

**Files:** `scripts/debug/debug_tools.gd` (the hub, the overlay, shared helpers), `frame_time_logger.gd`,
`guard_watch.gd` (path check, stuck log, headless batch), `run_check.gd`. The only change outside that folder
is six lines in `scripts/main.gd` that add the hub as `Main/DebugTools` on every peer.

---

## 1. Frame-time logger

**Method (copy into the report):** each rendered frame's time is measured with the engine's microsecond clock
from one frame to the next, so it includes rendering and any wait for vsync. A recording covers a stated play
segment, started and stopped with F6. Reported: average frame time and frame rate, median, 95th and 99th
percentile, worst frame, the "1 % low" (the frame rate over the slowest 1 % of frames), and the number of frames
over 33.3 ms (two 60 Hz frames, a visible stutter) and over 50 ms.

Each recording's row in `perf_summary.csv` also records the machine and settings: OS, CPU and thread count, GPU,
renderer and driver, Godot version, window size, 3D render scale, vsync, the graphics level (and whether it was
Auto or picked), the run's rooms, the room and timer at the start and end of the segment, and notes (e.g. if the
graphics level changed mid-recording or the path check ran during it). The per-frame file lets you plot frame
time against time.

**How to take the measurement for the report:**
1. Use the release build you'll submit (`-- --verify`), host on the test machine, seed 42.
2. Agree on a segment, e.g. *plaza → vault door, one normal run*. Press F6 on the plaza, play the segment,
   press F6 at the vault door.
3. Do it 3 times and report each row (or the median of the three) and the worst frame. Note any stutter you
   saw and where.

Vsync is on by default, so the average is capped at the monitor's refresh rate: it shows that the game keeps
up, not how much headroom there is. The worst frame and the stutter count are the numbers to discuss.

## 2. Guard path check

Runs on the host about 2 s after every build (once every room has its navmesh and the librarian has her route),
again on F7, or headless. It asks the navigation server for every path a guard is meant to walk:
- each room from its entry to its exit, and each doorway into the next room;
- every night staff's patrol loop (start → point 1 → … → back to point 1);
- every leg of the librarian's route through the whole museum.

A path that doesn't arrive is a **PROBLEM**, unless a shut exit gate is in the way (**expected** until the gate
opens). Then it sweeps a capsule the size of a guard's body (radius 0.4 m) along every arriving path. If the body
hits something, it's swept again 0.1 m thinner: if that one passes, the body only **brushes** a corner (it slides
past); if not, the body **doesn't fit** (PROBLEM), the HW #4 bug.

**Headless run (no window, about 1–5 min):**

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- --path-check --patrol-soak=120
```

- `--path-check` checks seed 42 plus the first seeds that bring in every other pool room (today: 42 and 2), each
  with the gates as at the start and again with every gate and the vault door open (the way back).
  `--path-check=42,7,13` checks those seeds instead.
- `--patrol-soak=120` also runs an empty heist on each seed for 120 s (half with gates shut, half open) and
  reports stuck events, plus how far each guard walked and how long she spent in each room. The librarian's
  route covers every room, so a room she's **NEVER IN** means she can't get there.
- Exit code 0 = no problems, 1 = problems. The full report is in `path_check.txt`.

### Result on `hw5/verification-tools` (= `934f6c7` + the tools), 2026-12-08

| Seed | Pool rooms | Paths checked | Problems | Patrol soak, 120 s |
|---|---|---|---|---|
| 42 | Laser Corridor > Sculpture Hall > Security Office | 62 | 14 (7 with gates shut, 7 open), all in or into the Sculpture Hall | 0 stuck events. Librarian: vault 96 s, Security Office 20 s, Sculpture Hall 2 s, **never in the lobby or the Laser Corridor** |
| 2 | Twin Archives > Security Office > Sculpture Hall | 62 | 14, all in or into the Sculpture Hall | 0 stuck events. Librarian: vault 114 s, Sculpture Hall 5 s, **never in the lobby, Twin Archives or the Security Office** |

**Twin Archives, the Laser Corridor, the Security Office, the lobby and the vault: no problems.** The library
furniture and doorway corners that caught the librarian in HW #4 now pass. The Laser Corridor's shield case is
only a brush.

**The Sculpture Hall is broken by the HW #4 pathing fix itself.** Baking the rooms for a 0.5 m agent (was 0.25)
closes the gaps between its props:
- The bench stands 1.7 m inside the doorway, in the middle. The doorway link and the librarian's route point
  (1.5 m inside the doorway) both land on it, 1.1 m from any walkable floor. So no path crosses the doorway into
  the Sculpture Hall.
- The middle row (statue, plinths, rope, statue, "Do not touch" sign) splits the floor into a west half and an
  east half. The night staff there can't finish their loop, and skips to the points they can reach.
- So whenever the Sculpture Hall is in a run, the librarian is confined to the rooms behind it: in seed 42 she
  never reaches the Laser Corridor or the lobby.

A/B check: with the Sculpture Hall baked at 0.25 m again (reverted afterwards), the hall connects (1 problem
instead of 7). But a guard's body then doesn't fit past the "Do not touch" sign, which is the HW #4 bug. So the fix is
in the room's layout, not in the radius. This affects the `hw5-baseline` build too.

### Fix (branch `hw5/sculpture-hall-pathing`) and result

Measured from the props' collision shapes, two props closed the only two crossings of the hall's middle row:
- the **bench** (1.8 × 0.5 m, 0.45 m high) sat 0.95 m from the entry wall, sealing the doorway and the south
  crossing;
- the **"Do not touch" sign** stood in the 1.3 m gap between the north statue and the Discus Thrower, sealing
  the north crossing.

The bench moved to the entry wall's west side, (-3.4, -1.0), clear of the doorway and the patrol corner. The
sign moved to the rope in front of the north statue, (0.6, -6.85), inside the middle row that was already
closed. Nothing else changed: the statues, plinths, crates, waypoints and the 0.5 m radius stay as they were.

| Check | Before | After |
|---|---|---|
| Path check, seeds 42 and 2 (gates shut and open) | 28 problems, all in or into the Sculpture Hall | **0 problems** (3 legs blocked by the shut Twin Archives gate, as expected; the shield case only brushes) |
| Path check, seeds 1, 3, 5, 7, 11, 13 | not run | **0 problems** |
| Patrol soak 120 s, seed 42: where the librarian went | vault 96 s, Security Office 20 s, Sculpture Hall 2 s; never in the lobby or the Laser Corridor | **every room**: lobby 6 s, Laser Corridor 16 s, Sculpture Hall 17 s, Security Office 17 s, vault 61 s |
| Patrol soak 120 s, seed 2 | vault 114 s, Sculpture Hall 5 s; never in the lobby, Twin Archives or the Security Office | **every room**: lobby 6 s, Twin Archives 16 s, Security Office 17 s, Sculpture Hall 17 s, vault 61 s |
| Stuck events in the soaks | 0 | 0 |

Still to check by playing: that a chase through the Sculpture Hall's doorway and crossings doesn't snag (the
stuck log records it), and that the moved bench and sign look right.

## 3. Guard stuck log

While a heist runs (host), a guard who is trying to walk (she has a destination and isn't pausing, looking
around, sizing someone up or tackling) but moves less than 0.3 m in 1.5 s is logged as stuck. When she gets
going again (or gives up, or the heist ends) the event is closed with its duration and how it ended. The
overlay shows the count and the longest. `guard_stuck.csv` columns: stamp, run, guard, kind, state (PATROL /
INVESTIGATE / CHASE), room, position, destination, timer, seconds stuck, how it ended.

During a playtest or the walk-through, the count shows whether the librarian still catches on furniture or
doorframes **while chasing**. The headless soak can't test that, since nobody is chased.

## 4. Restart check (host and client)

2.5 s into every heist (the first and every restart), **each** peer checks what a new run must start with and
logs PASS/FAIL for each item:
- nobody carries an item (every hotbar is empty);
- every player has slot 1 picked;
- one jammer, with 2 charges, and one crowbar;
- a $0 haul, no loot pocketed, no display case broken;
- the book locked in the vault;
- exit gates and the vault door shut;
- no alert, and the timer restarted.

Each peer also takes a **fingerprint** of the shared state, built only from replicated values:
- the rooms and their night staff;
- every loot item, case, gate and door;
- every carryable (holder, slot, room, jammer charges);
- each player's picked slot and held items;
- the heist state.

The client sends its fingerprint to the host, which compares them field by field and shows **MATCH (n fields)**
or **MISMATCH**, listing every difference, on both screens and in both logs. If the client's never arrives
(e.g. it didn't get the run's rooms), the host logs that after 10 s. Both peers must run with the tools on.

**Procedure for the HW #4 feedback table (two instances, about 10 min):**
1. Debug → Customize Run Instances → 2 instances, F5. Host in one (seed 42), join in the other. F9 on both.
2. Run 1: overlay should read `reset: 12/12 pass · sync: MATCH`.
3. Before losing, load up on purpose:
   - the **host** picks up the jammer and fires one charge (1/2 left), and keeps the Heel in hand;
   - the **client** picks up the crowbar, selects slot 2, and pockets loot;
   - break a case; ideally one player carries the book when the heist ends.
4. Lose (get caught, or F2 on the host). Press **Restart on the client**. Check both overlays: all reset checks
   PASS, and sync MATCH.
5. Repeat the load-up, then lose again and press **Restart on the host**. That gives two consecutive restarts.
6. Edge case: both press Restart at the same moment.
7. Copy the relevant lines of `run_checks_host.txt` / `run_checks_client.txt` into the report's appendix, and
   look at what's on screen too (the hotbar icons, the HUD). The check reads the game's state, not the pixels.

---

## What these tools can't check

- What players see on screen (icons, HUD text, models). The restart check reads the state those come from,
  so still look at both screens.
- Movement smoothness of the client's view of a guard (only the host's guards are checked).
- Anything during a chase in the headless run: no players there. Use the stuck log in real play for that.
- Multiplayer over a real network: the restart check works there too, but the headless run is host-only.
