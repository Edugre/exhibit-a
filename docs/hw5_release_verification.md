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
| Release tag / commit | `hw5-final` / ⟦TO FILL⟧ (`git log -1 --oneline`) |
| Run from | ⟦editor F5 / exported .exe⟧ |
| Godot | 4.7.2 stable, Standard edition |
| Machine A (host) | ⟦OS, CPU, GPU, RAM, graphics level (Auto or picked)⟧ |
| Machine B (client) | ⟦same, or "second instance on machine A"⟧ |
| Network | ⟦one PC, two instances / LAN / internet⟧ |
| Tested by / date | ⟦names, date⟧ |

---

## 1. Smoke test (launch → full play → end → restart → exit)

Seed 42. Play a normal heist, no debug keys.

| # | Check | Expected | Host | Client | Notes |
|---|---|---|---|---|---|
| 1.1 | Launch | Main menu, with the objective and controls card beside it | ☐ | ☐ | |
| 1.2 | Host, join | The client joins by IP. Both players spawn by the van, and the timer starts when the second player joins | ☐ | ☐ | |
| 1.3 | Start of heist | Objective and controls card on screen for the first 8 s; Tab shows it again | ☐ | ☐ | |
| 1.4 | Full heist | Lobby → three rooms → both vault plates → the book → back out → van | ☐ | ☐ | |
| 1.5 | Win | Getaway scene, then the end card "HEIST COMPLETE!" with the time and haul | ☐ | ☐ | |
| 1.6 | Lose | A catch gives "BUSTED" with the reason; so does the timer reaching 0 | ☐ | ☐ | |
| 1.7 | Restart #1 | A new run starts with no relaunch. Overlay: `reset: 12/12 pass · sync: MATCH` | ☐ | ☐ | |
| 1.8 | Restart #2 (in a row) | Same as 1.7 | ☐ | ☐ | |
| 1.9 | Exit | **There's no in-game Exit button: you exit by closing the window.** The client's closing doesn't break the host; the host's closing returns the client to the menu | ☐ | ☐ | |

## 2. Critical actions, rules and state

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 2.1 | Vault plates | The vault opens only while both plates are pressed. Each plate lights its lamp on the vault door | ☐ | |
| 2.2 | The book | Picking it up takes both hands. The top bar shows its state ("locked in the vault", "vault open!", "carried by your partner") on both screens | ☐ | |
| 2.3 | Drop zone | The book in the van wins. Nothing else does | ☐ | |
| 2.4 | Laser grid: switches | Holding a switch opens the grid. Walking through the live beams raises the alarm | ☐ | |
| 2.5 | Laser grid: jammer | One charge jams the grid; the hotbar shows 1/2. At 0 charges: "Jammer empty" and a dud sound | ☐ | |
| 2.6 | Crowbar | Prying a case open is loud ("She's coming…") and pays out its prize. Without the crowbar the case doesn't open. **No message found in the code for this:** check what a player sees | ☐ | |
| 2.7 | Throwables | A thrown Heel or coin makes a noise that draws a nearby guard | ☐ | |
| 2.8 | Hotbar | Keys 1–4 and the mouse wheel select a slot. A full hotbar refuses a pickup with "Hotbar full: drop something [G]" | ☐ | |
| 2.9 | Guards | A staff member who sees a player rings her bell, and the librarian comes. The librarian catches a player | ☐ | |
| 2.10 | HUD consistency | The timer, haul, alert and book state match on both screens all the way through | ☐ | |
| 2.11 | Collision | No walking through walls, props or shut gates; no getting stuck on the normal path | ☐ | |

## 3. Restarts and sync (HW #4 feedback)

Procedure: `hw5_verification_tools.md` §4. Before each loss, load up on purpose: the host holds the jammer
fired once (1/2) and the Heel; the client holds the crowbar, picks slot 2 and pockets loot; a case is broken;
one player carries the book.

| # | Restart pressed by | Reset checks (host / client) | Sync | Screens match (hotbars, HUD, book) | Notes |
|---|---|---|---|---|---|
| 3.1 | Client | ☐ / ☐ | ☐ | ☐ | |
| 3.2 | Host (right after 3.1) | ☐ / ☐ | ☐ | ☐ | |
| 3.3 | Both at the same moment | ☐ / ☐ | ☐ | ☐ | |

Paste the matching lines of `run_checks_host.txt` and `run_checks_client.txt` into the report's appendix C.

## 4. Edge cases

| # | Case | Expected | Result | Notes |
|---|---|---|---|---|
| 4.1 | The timer reaches 0 just as the book reaches the van | One end state only, on both screens ⟦which one wins? write down what happens⟧ | ☐ | |
| 4.2 | A catch during delivery (the carrier is caught at the van) | One end state only, on both screens | ☐ | |
| 4.3 | Both players press Restart at once | One new run, with matching state (also row 3.3) | ☐ | |
| 4.4 | Input during the getaway scene (move, throw, Tab, Esc) | Nothing breaks. The end card appears after the scene, and Restart works | ☐ | |
| 4.5 | The host closes the window during the getaway scene | The client returns to the menu and doesn't get stuck on the scene | ☐ | |

## 5. Guards

| # | Check | Result | Notes |
|---|---|---|---|
| 5.1 | Headless path check on the release commit (`-- --path-check --patrol-soak=120`): 0 problems, and the librarian reaches every room | ☐ | |
| 5.2 | Chased through every doorway, the Twin Archives, the Laser Corridor, the vault frame and the Sculpture Hall: the guards follow without snagging | ☐ | |
| 5.3 | `guard_stuck.csv` after the sessions above: count and longest | ☐ | |

## 6. Performance

Method: `hw5_verification_tools.md` §1. Release build, seed 42, the same segment three times.
Segment: ⟦e.g. plaza (F6) → vault door (F6)⟧.

| Run | Machine | Avg ms (fps) | Median ms | Worst ms | 1 % low fps | Frames > 33 ms | > 50 ms | Visible stutter (where) |
|---|---|---|---|---|---|---|---|---|
| 1 | A | | | | | | | |
| 2 | A | | | | | | | |
| 3 | A | | | | | | | |
| ⟦optional⟧ | B | | | | | | | |

The full rows, with the machine details, are in `perf_summary.csv`.

## 7. Clean package

| # | Check | Result | Notes |
|---|---|---|---|
| 7.1 | The zip is named `CAP4052_HW5_Goncalvez_Waisman_Serrano.zip` | ☐ | |
| 7.2 | No `.godot/`, `.git/`, `.claude/`, exports or other caches inside | ☐ | |
| 7.3 | Unzip into a fresh folder, open it with Godot 4.7.2 (the first import finishes without errors), and run it following only the README's steps | ☐ | |
| 7.4 | Two instances (or two PCs): host, join, a full heist, a restart | ☐ | |
| 7.5 | Checked by a second person, or on a second PC | ☐ | ⟦who / which PC⟧ |

## 8. Same build everywhere

| # | Check | Result |
|---|---|---|
| 8.1 | The video, README, report and zip all come from `hw5-final` (same commit) | ☐ |
| 8.2 | The README's tested OS, hardware and engine match section "Build and environment" above | ☐ |
| 8.3 | The README's known issues match what this log found | ☐ |
| 8.4 | The debug keys F1–F4 (debug builds only) are removed, or documented in the README | ☐ |

---

## Failures and rechecks

| # | What failed | Fix (commit) | Recheck result |
|---|---|---|---|
| | | | |
