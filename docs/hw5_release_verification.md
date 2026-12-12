# HW #5 release verification log

The brief's section 4 checks, run on the **release build** before submitting. Record every row from a real run:
pass, fail, or not run. A **fail** gets fixed and checked again, and both attempts are kept (add a row for the
recheck). The report's section 9 summarizes this log.

**How to run with the tools on:** from the editor (F5, debug build), or start an exported build with
`-- --verify`. F9 shows the overlay, F6 records frame times, and the logs go to
`%APPDATA%\Godot\app_userdata\exhibit-a\verify\` (details in `hw5_verification_tools.md`).

---

## Build and environment

| | Value |
|---|---|
| Release tag / commit | `hw5-final` / the commit with that tag (`git log -1 --oneline hw5-final`; `SUBMISSION_BUILD.txt` in the zip gives its ID) |
| Release candidate checked below | `main` at `ae6131c` plus the `vault_puzzle.gd` fix (branch `hw5/release-fixes`). `hw5-final` should differ from it only in documents |
| Run from | The Godot 4.7.2 editor binary on a copy of the project (`--path`), so a debug build with the tools on. Headless for the checks; a 1152×648 window for the performance runs |
| Godot | 4.7.2 stable, Standard edition |
| Machine A (host) | Windows 11 Pro (build 26300), AMD Ryzen 7 9700X (8 cores, 16 threads), 31 GB RAM. Two GPUs: the CPU's built-in AMD Radeon Graphics (stands in for a weak laptop; Auto picked Low) and an NVIDIA GeForce RTX 5070 (Auto picked High) |
| Machine B (client) | Second instance on machine A, headless |
| Hand-play machine | Windows 11 Home (build 26300), AMD Ryzen 9 5900X, 64 GB RAM, NVIDIA GeForce RTX 5060 Ti. Both instances |
| Network | One PC, two instances (127.0.0.1) |
| Tested by / date | Alex Waisman, 2026-12-11: test scripts on a copy of the project, no hand play (sections 2–6). Hand play: Jonathan Serrano, 2026-12-11: two instances on one PC from the editor (debug build), seed 42, two sessions: the host carried the book in the first, the client in the second (sections 1, 5.2 and 5.3), and a check of rows 2.4–2.11 |

---

## 1. Smoke test (launch → full play → end → restart → exit)

Seed 42. Play a normal heist, no debug keys.

| # | Check | Expected | Host | Client | Notes |
|---|---|---|---|---|---|
| 1.1 | Launch | Main menu, with the objective and controls card beside it | ☑ | ☑ | Two instances from the editor |
| 1.2 | Host, join | The client joins by IP. Both players spawn by the van, and the timer starts when the second player joins | ☑ | ☑ | Seed 42; the verify log shows the session start with MATCH on both peers |
| 1.3 | Start of heist | Objective and controls card on screen until you first move, then 4 s more (since 4e2bd35); holding Tab shows it again | ☑ | ☑ | Second session: the card stayed up until the first move, then for a few seconds; holding Tab showed it again |
| 1.4 | Full heist | Lobby → three rooms → both vault plates → the book → back out → van | ☑ | ☑ | Two sessions on seed 42: in the first the host carried the book, in the second the client did |
| 1.5 | Win | Getaway scene, then the end card "HEIST COMPLETE!" with the time and haul | ☑ | ☑ | Both heists won: the game ended when the book reached the van |
| 1.6 | Lose | A catch gives "BUSTED" with the reason; so does the timer reaching 0 | not recorded | not recorded | Caught in the Lobby corner test (5.2), but the end card wasn't noted. Timer reaching 0: not run |
| 1.7 | Restart #1 | A new run starts with no relaunch. Overlay: `reset: 12/12 pass · sync: MATCH` | ☑ | ☑ | Verify log, 18:09: 12/12 pass, MATCH (44 fields) on both peers |
| 1.8 | Restart #2 (in a row) | Same as 1.7 | ☑ | ☑ | Verify log, 18:56: 12/12 pass, MATCH (44 fields) on both peers. The second restart of the first session, after more play, not straight after the first. Second session: Restart pressed twice in a row, but the verify log has only one restart entry for it (19:28, 12/12, MATCH) |
| 1.9 | Exit | **Quit** on the end card, on the main menu, or "Quit game" in the Esc menu (since 2026-12-08), or closing the window. The client's closing doesn't break the host; the host's closing returns the client to the menu | ☑ | ☑ | Both windows closed. Quit from the end card, and what the other window did after the first close: not recorded |

## 2. Critical actions, rules and state

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 2.1 | Vault plates | The vault opens only while both plates are pressed. Each plate lights its lamp on the vault door | ☑ (script) | Host on one plate, client on the other: the vault opened, in five runs. Lamps not checked (headless) |
| 2.2 | The book | Picking it up takes both hands. The top bar shows its state ("locked in the vault", "vault open!", "carried by your partner") on both screens | ☑ (script) | Host and client each carried it in different runs; both peers had the same book state and holder. The top bar not checked (headless) |
| 2.3 | Drop zone | The book in the van wins. Nothing else does | ☑ (script) | The book carried onto the drop zone: WON, "Donation withdrawn.", on both peers |
| 2.4 | Laser grid: switches | Holding a switch opens the grid. Walking through the live beams raises the alarm | ☑ | Hand play: holding a fuse box turned the grid off, and crossing then didn't set off the alarm. Walking through the live beams did |
| 2.5 | Laser grid: jammer | One charge jams the grid; the hotbar shows 1/2. At 0 charges: "Jammer empty" and a dud sound | ☑ | Script: one charge fired by the client left 1 on both peers. Fired at the grid in the performance walks (section 6). Hand play: the hotbar showed 1/2 after one charge, and firing with none left gave "Jammer empty" and the dud sound |
| 2.6 | Crowbar | Prying a case open is loud ("She's coming…") and pays out its prize. Without the crowbar the case doesn't open. **No message found in the code for this:** check what a player sees | ☑ | Script: the host pried a case: broken, prize taken, haul $1,500 on both peers. Without a crowbar, aiming at a shut case shows "Locked. A crowbar would open it" under the crosshair (walk-through screenshot). Prying without the crowbar in hand not tried. Hand play: "Locked. A crowbar would open it" without the crowbar, and "She's coming…" when the case was pried open |
| 2.7 | Throwables | A thrown Heel or coin makes a noise that draws a nearby guard | ☑ | Hand play: guards went toward the noise of a thrown item |
| 2.8 | Hotbar | Keys 1–4 and the mouse wheel select a slot. A full hotbar refuses a pickup with "Hotbar full: drop something [G]" | ☑ | Hand play: keys 1–4 and the wheel switched slots, and a full hotbar refused the pickup with the message |
| 2.9 | Guards | A staff member who sees a player rings her bell, and the librarian comes. The librarian catches a player | ☑ | Hand play: the guard called the librarian and she came to the location. The catch was seen in the Lobby corner test (5.2) |
| 2.10 | HUD consistency | The timer, haul, alert and book state match on both screens all the way through | ☑ | Hand play: they matched in both windows |
| 2.11 | Collision | No walking through walls, props or shut gates; no getting stuck on the normal path | ☑ | Hand play: walls, props and shut gates stopped the player, with no getting stuck |

## 3. Restarts and sync (HW #4 feedback)

Procedure: `hw5_verification_tools.md` §4. Before each loss, load up on purpose: the host holds the jammer
fired once (1/2) and the Heel; the client holds the crowbar, picks slot 2 and pockets loot; a case is broken;
one player carries the book.

| # | Restart pressed by | Reset checks (host / client) | Sync | Screens match (hotbars, HUD, book) | Notes |
|---|---|---|---|---|---|
| 3.1 | Client | ☑ 12/12 / ☑ 12/12 | ☑ MATCH (44 fields) | ☑ state | Script, after a win. Held at the end: client jammer (1/2) and a coin on slot 2, host crowbar, a case broken ($1,500); the host delivered the book. Both peers then showed empty hotbars on slot 1, 2 charges, $0, the book locked. Screens not checked (headless) |
| 3.2 | Host (right after 3.1) | ☑ 12/12 / ☑ 12/12 | ☑ MATCH (44 fields) | ☑ state | Script, after a catch, the same items held, the client carrying the book |
| 3.3 | Both at the same moment | ☑ 12/12 / ☑ 12/12 | ☑ MATCH (44 fields) | ☑ state | Script, after the timer ran out, the same items held. Both pressed at once: one restart (run 4), not two. The host restarted twice more after the edge cases: 12/12 and MATCH both times |

Paste the matching lines of `run_checks_host.txt` and `run_checks_client.txt` into the report's appendix C.

## 4. Edge cases

| # | Case | Expected | Result | Notes |
|---|---|---|---|---|
| 4.1 | The timer reaches 0 just as the book reaches the van | One end state only, on both screens. **The win:** "Donation withdrawn." | ☑ (script) | The carrier put on the drop zone and the timer set to 0 in the same frame: WON on both peers, one end-state change |
| 4.2 | A catch during delivery (the carrier is caught at the van) | One end state only, on both screens | ☑ (script) | The carrier put on the drop zone and caught in the same frame: LOST on both peers (the client reads "you caught…"), one end-state change, the book not delivered |
| 4.3 | Both players press Restart at once | One new run, with matching state (also row 3.3) | ☑ (script) | Row 3.3 |
| 4.4 | Input during the getaway scene (move, throw, Tab, Esc) | Nothing breaks. The end card appears after the scene, and Restart works | ☐ | Script, client: move, jump, sneak, interact, throw, drop, slot keys and a mouse turn moved them 0.00 m, the win held, and Restart worked after. Tab and Esc not sent |
| 4.5 | The host closes the window during the getaway scene | The client returns to the menu and doesn't get stuck on the scene | ☐ | Not run |

## 5. Guards

| # | Check | Result | Notes |
|---|---|---|---|
| 5.1 | Headless path check on the release commit (`-- --path-check --patrol-soak=120`): 0 problems, and the librarian reaches every room | ☑ | Seed 42: 0 problems (62 paths). Seed 2: 2 problems, both at the shut Twin Archives gate she crosses by her wicket; the sweep ignores her exception for its leaf (report section 2). With it honoured: 0. In the 120 s soaks she visited all five rooms on both seeds |
| 5.2 | Chased through every doorway, the Twin Archives, the Laser Corridor, the vault frame and the Sculpture Hall: the guards follow without snagging | ☑ (partly) | Hand play, seed 42: chased out of the vault and back through the vault frame, the Sculpture Hall, the Laser Corridor, the Security Office and the Lobby: no stall at a doorway or a wall. Twin Archives: not recorded (no seed 2 run). Also: hidden in a Lobby corner while seen, caught within a couple of seconds; got into the Security Office pocket while chased, and she lost track of the player |
| 5.3 | `guard_stuck.csv` after the sessions above: count and longest | ☑ | Soaks (no players): 0 stuck events on both seeds. After hand play (two sessions, seed 42): 1 stuck event in the second session (19:26, seed 42): the librarian chasing, outside the rooms at (33.2, 29.3), stuck 3.1 s, then got moving again on her own; not noticed while playing |

## 6. Performance

Method: `hw5_verification_tools.md` §1. Release build, seed 42, the same segment three times.
Segment: the van on the plaza (picking up the jammer) → front door → Lobby → Hall of Arms (the jammer fired at the grid) → Sculpture Hall → Security Office → the vault door, about 20 s at walking speed. A test script walked the host's player along the navmesh path and called the logger's `start()`/`stop()` (the same as F6); a headless client was connected; the guards patrolled, blinded so a catch couldn't cut a run short. Run from the editor binary (debug build), not an export.

| Run | Machine | Avg ms (fps) | Median ms | Worst ms | 1 % low fps | Frames > 33 ms | > 50 ms | Visible stutter (where) |
|---|---|---|---|---|---|---|---|---|
| 1 | A, built-in AMD Radeon, Low | 21.08 (47) | 21.57 | 66.17 | 34.8 | 1 | 1 | Not watched. The 66 ms frame is 10.3 s in, when the jammer first fired that session |
| 2 | A, built-in AMD Radeon, Low | 20.69 (48) | 21.26 | 26.49 | 40.2 | 0 | 0 | Not watched |
| 3 | A, built-in AMD Radeon, Low | 20.66 (48) | 21.28 | 25.32 | 41.5 | 0 | 0 | Not watched |
| 1 | A, RTX 5070, High | 5.62 (178) | 5.55 | 11.17 | 111.8 | 0 | 0 | Not watched |
| 2 | A, RTX 5070, High | 5.81 (172) | 5.61 | 19.51 | 78.5 | 0 | 0 | Not watched |
| 3 | A, RTX 5070, High | 5.96 (168) | 5.78 | 11.79 | 99.0 | 0 | 0 | Not watched |

The full rows, with the machine details, are in `perf_summary.csv`. The monitor runs at 180 Hz with vsync on, so the RTX 5070 runs sit at the cap. On the built-in GPU, Windows copies each frame to the monitor on the RTX card, which a laptop with only that GPU doesn't do.

## 7. Clean package

| # | Check | Result | Notes |
|---|---|---|---|
| 7.1 | The zip is named `CAP4052_HW5_Goncalvez_Waisman_Serrano.zip` | ☑ | Trial zip built from `dde183a` with `--max-side 896`: 46.9 MB. At the default 1024 it was 50.8 MB, over Canvas's 50 MB |
| 7.2 | No `.godot/`, `.git/`, `.claude/`, exports or other caches inside | ☑ | Trial zip: file list checked, none inside |
| 7.3 | Unzip into a fresh folder, open it with Godot 4.7.2 (the first import finishes without errors), and run it following only the README's steps | ☑ | Trial zip: the first import (headless, Godot 4.7.2) finished with 0 errors. Then opened from the Project Manager and run in two instances, as in the README (Jonathan Serrano, 2026-12-11) |
| 7.4 | Two instances (or two PCs): host, join, a full heist, a restart | ☑ (partly) | Trial zip, two instances on one PC (Jonathan Serrano, 2026-12-11): host and join, 12/12 and MATCH at the start, the jammer and the crowbar worked, and the heist ended with the librarian's catch and its animation. Not recorded: a win and a restart from the unzipped copy |
| 7.5 | Checked by a second person, or on a second PC | not run | |

## 8. Same build everywhere

| # | Check | Result |
|---|---|---|
| 8.1 | The video, README, report and zip all come from `hw5-final` (same commit) | ☑ The README, report and zip come from the tag. The video was recorded before the last document edits, on the same game code |
| 8.2 | The README's tested OS, hardware and engine match section "Build and environment" above | ☑ |
| 8.3 | The README's known issues match what this log found | ☑ |
| 8.4 | The debug keys F1–F4 (debug builds only) are removed, or documented in the README | ☑ Documented (README, "Debug shortcuts") |

---

## Failures and rechecks

| # | What failed | Fix (commit) | Recheck result |
|---|---|---|---|
| 1 | Restart with a player on a vault plate: `SCRIPT ERROR: Cannot call method 'is_server' on a null value` (`vault_puzzle.gd`, line 20). The vault is being freed and its plates let go | `vault_puzzle.gd` ignores a plate change once the vault has left the tree, as `twin_plate_gate.gd` already does (branch `hw5/release-fixes`) | ☑ Re-run, six runs: 0 script errors, 12/12 and MATCH every run |
