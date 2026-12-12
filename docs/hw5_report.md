# Exhibit A: HW #5 final design and testing report

**Team:** Eduardo Goncalvez (6526311), Alex Waisman (6529880), Jonathan Serrano (6524435)
**Builds:** baseline `hw5-baseline` = `934f6c7` (2026-12-01) · revised `hw5-revised` = `4eeef9d` (2026-12-10) · release `hw5-final` = ⟦TO FILL⟧.
Godot 4.7.2 stable (Standard, GDScript), Windows 11.
**Continuity:** the same approved concept (two-player online co-op museum heist), team and technology path
(Godot 4.7.2, GDScript, host-authoritative ENet) as HW #3 and HW #4.

> **Draft status (delete this box before submitting).** Every ⟦TO FILL⟧ is either a team decision or a result
> that doesn't exist yet. Fill it only from real sessions and real checks. The brief doesn't accept invented testers or
> observations. Filled already: the intended experience, all five Round 1 testers (P4–P8, four sessions), what the HW #4 fixes
> changed, the guard path-check results, the revisions as built (section 5), and Round 2 with P5 returning
> (section 6). Sources: `hw5_playtest_log.csv`, `hw5_playtest_kit.md`,
> `hw5_verification_tools.md`, `hw5_release_verification.md`.

---

## 1. Intended experience and definition of done

**Intended experience:** *two players should feel tense but in control as they cover for each other to get the
book out, and should understand why they were caught or why a risk paid off.*

**Definition of done** (written before adding any HW #5 work, and kept as written; one item changed later: the staff got their own model, PR #81, see section 8):
- **Core experience:** two players sneak through the Lobby and three seeded rooms, open the vault together,
  and carry the Last Book of Alexandria to the van before the timer runs out. The end card's Restart starts a
  new run with no relaunch.
- **Essential fixes:** the three HW #4 feedback items (section 2). Also the staff animation break and the
  player-model glitch during the escape, or document them as minor if they never block play.
- **Deliberately left out:** grappling, more rooms, matchmaking or a lobby screen, a daytime mode,
  hold-to-throw strength, first-person hands, and real staff character art (staff reuse the player body).
- **Feature freeze:** after the three revisions land (`hw5-revised`), only fixes until submission.

## 2. HW #4 feedback response

The HW #4 feedback praised the cooperative heist and the playtesting, and took off two points for inventory
that persisted after a restart and for guard pathing defects. It asked for three things, one row each:

| Feedback item | Response / implementation | Verification / remaining limitation |
|---|---|---|
| Reset every carried item on restart. | Hotbar slots track their item by instance id, so a freed item no longer leaves its icon behind. On restart the host empties every hotbar and puts each player back on slot 1. `hotbar.gd`, `carryable.gd`, `main.gd`, `player.gd`; commit `77ed151`. | **Restart check** (`scripts/debug/run_check.gd`): 2.5 s into every heist, both peers check 12 reset rules (empty hotbars, slot 1, jammer at 2 charges, $0 haul, book in the vault, gates shut, timer restarted…). Release candidate, two instances on one PC, run by a test script (section 9), seed 42, six runs in a row. Before each of the first three ends, the client held the jammer (fired once, 1/2) and a coin in slot 2, the host held the crowbar and had broken a case ($1,500), and one player carried the book. Restart was pressed by the client, then the host, then both at once. Every run: 12/12 reset rules on both peers, and both peers' state showed empty hotbars on slot 1, 2 charges, $0 and the book locked. This test found one bug: a restart with someone on a vault plate printed a script error (`vault_puzzle.gd`). Fixed before the release (it now ignores plates from a vault on its way out), then re-run with 0 script errors. |
| Retest guard movement through doorframes and puzzle areas. | Rooms bake their navmesh for a 0.5 m agent (was 0.25 m; a guard is 0.4 m wide). A shut exit gate switches off the next room's entry link. Guards skip patrol points they can't reach, and give up on a point after 1.5 s without moving. Commit `77ed151`. **HW #5:** the new path check showed that the 0.5 m bake split the Sculpture Hall. The bench and the "Do not touch" sign were moved out of the guards' way (PR #74). | **Guard path check**: every room, doorway, patrol and librarian route leg, with a guard-sized body swept along each path. Before the Sculpture Hall fix: 14 problems per seed, all in or into that hall. The librarian never reached the Lobby or the Laser Corridor on seed 42. After: **0 problems on seeds 42, 2, 1, 3, 5, 7, 11 and 13**, and in a 120 s patrol soak the librarian visits every room, with 0 stuck events. The Twin Archives furniture and the doorframes that caught her in HW #4 now pass. **Round 2 found chase stalls the path check couldn't see:** chasing P5 out of the vault, the librarian got stuck under a doorway arch. A simulated chase showed it at every doorway, both ways, and a scan found gaps where she could pin a player she couldn't reach. Both are fixed in PR #96 (section 6): 0 stalls in the simulated chase on seeds 42, 2 and 7. A re-run of the path check on 2026-12-11 shows seed 42 clean, but **seed 2 has 2 problems at the Twin Archives exit gate**, on the code before PR #96 too. Checked: it is. The sweep ignores the librarian's collision exception with the shut gate's leaf, which is how her wicket works. With the exception honoured (a test copy of the tool), seeds 42 and 2 both give 0 problems. Run on seed 2 for 150 s, twice with a restart between, she crossed the shut gate 6 times per run, with 0 stuck events. So the 2 problems come from the tool, not the game; the tool is unchanged. **Hand play (2026-12-11, seed 42, two instances on one PC):** chased out of the vault and back through the museum, through the vault frame, the Sculpture Hall, the Laser Corridor, the Security Office and the Lobby, the librarian didn't stall in a doorway or on a wall. Twin Archives: not recorded (not on seed 42; no seed 2 run). `guard_stuck.csv` over both sessions: 1 stuck event in the second session (19:26, seed 42): the librarian chasing, outside the rooms at (33.2, 29.3), stuck 3.1 s, then got moving again on her own; not noticed while playing. |
| Verify host and client stay synchronized after a new run. | The host builds every run. Spawners replicate the rooms, staff, loot and carryables to the client (unchanged from HW #4). | **Restart check fingerprint**: after each restart the client sends a fingerprint of the run (rooms, staff, loot, cases, gates, carryables, held items, heist state) and the host compares it field by field: MATCH or a list of the differences. Same scripted test as row 1: client, host, both at once (one restart, not two), then the host twice more. **MATCH on all 44 fields, every run, on both peers.** |
| (praise) Strong cooperative heist and thorough playtesting. | Kept the structure. HW #5 testing follows the same protocol (section 3). | n/a |

None of the three is left unresolved by these checks. One limit: the path check sweeps patrol routes and can't open the wicket, so chases are covered by the simulated chase (PR #96) and by play.

## 3. Test questions and protocol

| | Q-Balance | Q-Usability |
|---|---|---|
| **Question** | Is the Signal Jammer a limited resource players spend on purpose? | Can a new pair find the objective and the route to it without help? |
| **Why** | In HW #4 Round 1, 0 of 2 sessions found the jammer without a hint. The baseline adds a pop-up over it and shows its charges ("2/2"). | P4 needed a hint about the vault. In HW #4, S1 "weren't sure where the book was". |
| **Measures** | Jammer picked up; noticed the pop-up; unaided use; grid method and crossing seconds; alarms; charges after the grid and at the end; what they said about the charges. | Hints (and what about); seconds stuck (≥ 60 s triggers a hint); time to reach the vault; debrief "Where were you uncertain?". |

Both questions were used unchanged in Round 1 and Round 2 (kit §1).

- **Build:** Round 1 on `hw5-baseline` (`934f6c7`); Round 2 on `hw5-revised` (`4eeef9d`). Every log row records the tag
  and the commit.
- **Task and limit:** the full heist on room seed 42 (Lobby → Hall of Arms (Laser Corridor) → Sculpture Hall
  → Security Office → Gallery + Vault), the book delivered to the van. Each attempt ends at a win, a catch or
  the 4:30 timer. Restarts are allowed, and every attempt is logged. **Scored attempt:** the first one that
  reaches the Hall of Arms; after that the grid and the route are no longer new.
- **Starting instruction (read word for word):** "You and your partner are thieves breaking into a museum at
  night. Your goal is to steal the Last Book of Alexandria from the vault and get it into your van before time
  runs out. If the librarian catches either of you, it's over. Please think out loud as you play. I won't help
  unless you're completely stuck."
- **Participants:** anonymous IDs (P4 onwards), prior familiarity recorded. Team members don't count. When a
  teammate partners, they follow and don't lead, and the log says so.
- **Hints:** only after 60 s stuck. Every hint and every neutral prompt is logged.
- **Debrief:** "How did you get past the lasers?", "What did you understand about the jammer?", "Where were you
  uncertain?", "What did you expect to happen?".
- **Records:** `hw5_playtest_log.csv`, one row per outside tester per session. Observation and interpretation
  are separate columns, and paraphrases are marked as such.

## 4. Round 1 results (baseline, `hw5-baseline`)

| Tester / round / build | Task / familiarity | Outcome / measures | Observation / debrief / assistance |
|---|---|---|---|
| P4 / R1 (S4, 2026-12-01) / `934f6c7` | Seed 42, book to the van, 4:30 per attempt. New to the game. Partner: a teammate who gave no leading or hints. | Attempt 1 (scored): caught by the librarian in the Gallery, 1:11 left, without opening the vault. Attempt 2 (not scored): won, 1:38 left. Noticed the jammer pop-up (read it aloud) and picked the jammer up; **unaided jammer use: N**. Grid: switches, 20 s, 0 alarms. Charges: 2/2 after the grid and 2/2 at the end. Hints: 0 on the scored attempt, 1 on attempt 2. | Stepped on a pad, then asked the partner to cross and press the other one; never fired the jammer. In the Gallery he looked around for a way to open the door and didn't try the Heel of Achilles. Debrief: "[My partner] and I stepped on the pads to keep it open." About the jammer (paraphrase): it appeared to have two uses and was for the lasers; he expected it to shut the grid off but found no need to use it. He wasn't sure what to do in the Gallery to open the vault (paraphrase). **Assistance:** on attempt 2, at about 2:05 (off-script; exact words not recorded), about the vault. |
| P5 / R1 (S5, 2026-12-09) / `934f6c7` | Seed 42, book to the van, 4:30 per attempt. New to the game. Partner: a teammate who followed and gave the hint listed. | Attempt 1 (scored): caught by the librarian in the Gallery, 0:25 left, without opening the vault. Attempt 2 (not scored): won, 0:58 left. Noticed the jammer pop-up on entering the Lobby and picked the jammer up; **unaided jammer use: N**. Grid: switches, 88 s, 0 alarms. Charges: 2/2 after the grid and 2/2 at the end. Hints: 0 on the scored attempt, 1 on attempt 2. | Tried putting the Heel of Achilles on a grid switch as a weight, then asked the partner to stand on it. In the Gallery she tried to solve the plinths with the heel. Debrief (paraphrase): the pop-up and the controls card went too fast to read; she thought the plinths were for an item: "Why would you give me 2 throwables when there are 2 pedestals?" (paraphrase). Suggestions (paraphrase): a crouch for sneaking, a zoom to read labels, hiding places during a chase, clearer loot (she took a display shield for an item), a volume slider. **Assistance:** on attempt 2, at once on entering the Gallery (off-script): "Why don't you try stepping over the pedestal?" |
| P6 / R1 (S6, 2026-12-10) / `934f6c7` | Seed 42, book to the van, 4:30 per attempt. New to the game. Partner: a teammate who followed and gave the hint listed. Session and debrief in Spanish (she doesn't speak English); her answers are the teammate's translation. | Attempt 1 (scored): caught by the librarian in the Gallery, 0:55 left, without opening the vault. Attempt 2 (not scored): won, 0:01 left. Read all the controls (in the menu before joining); stopped at the jammer pop-up and picked the jammer up; **unaided jammer use: N**. Grid: switches, 54 s, 0 alarms. Charges: 2/2 after the grid and 2/2 at the end. Hints: 0 on the scored attempt, 1 on attempt 2. | Stepped on one plate without knowing there was a second, tried a coin as a weight, then asked the partner to cross. In the Gallery she tried the Heel of Achilles on the plinths, as P5 did. On attempt 2 she asked whether the jammer could open the vault, and the librarian got stuck between objects in the Sculpture Hall and couldn't chase her. Debrief (paraphrase, translated): first thought boxes or a coin would hold the plates down; thought the jammer was for cameras or stunning guards, maybe the lasers; felt lost in the Gallery. Suggestions (paraphrase): Spanish and other languages, character customization, a crosshair, a crouch, a bigger pick-up range for loot. **Assistance:** on attempt 2 at 0:35, about the vault plates (off-script: 30 s after entering the Gallery). |
| P7 / R1 (S7, 2026-12-10) / `934f6c7` | Seed 42, book to the van, 4:30 per attempt. New to the game. Partner: P8, another outside tester; no teammate. The facilitator watched their stream and translated from Spanish. | Attempt 1 (scored): P7 caught by the librarian in the Gallery, 0:17 left, without opening the vault. Attempt 2 (not scored): won, 1:46 left. Read the controls in the menu and at the start; picked the jammer up and noticed its 2 charges from the hotbar; **unaided jammer use at the grid: N**. Grid: switches, 15 s, 0 alarms. Charges: 2/2 after the grid and 2/2 at the end. Hints: 0. | Stepped on a plate and asked P8 to take the other. Tried the jammer on the Security Office camera monitors: nothing happened and no charge was used. Found the vault plates unaided from the plinth's red light, but was caught while P8 got onto the other one. On attempt 2 he fired the jammer at the grid at once (7 s, 1/2 left). Looking up continuously flipped his camera over. Debrief (paraphrase, translated): thought the jammer was for cameras, like the Signal Jammer perk in Call of Duty; called the plinth's red light "a good design decision". Took a small artifact for the objective. **Assistance:** none. |
| P8 / R1 (S7, 2026-12-10) / `934f6c7` | As P7 (same session); partner P7. | As P7. Did not pick the jammer up or fire it. | Stood on the second grid plate when P7 asked; saw P7 turn to stone on the plinth and was getting onto the other when he was caught. On attempt 2 threw the Heel of Achilles to distract a guard. Debrief (paraphrase, translated): didn't know anything about the jammer and thought it was for cameras; worried the lasers would come back on at the end; failure: didn't know about the plinths. Suggestions from the pair (paraphrase): a darker museum lit only by the flashlights, gadget pop-ups that stay longer with more contrast (a UI pop-up on pickup), a tutorial or the character talking, more museums, a volume slider, prettier characters; P7: mirrors to reflect the lasers. **Assistance:** none. |

**Q-Balance:** on the scored attempt, 0 of 5 testers (4 of 4 sessions) fired the jammer at the grid, every
session crossed on the switches with 0 alarms (20, 88, 54 and 15 s), and every session finished with both
charges. P4 and P5 knew it was for the lasers; P6, P7 and P8 thought it was mainly for cameras. The switches
cost nothing, and in this build the grid stays off once the book is taken (`laser_corridor.gd`), so a saved
charge has no later use. Once P7 knew what it did, he fired it at the grid at once on attempt 2.
**Q-Usability:** on the scored attempt, 0 of 4 sessions opened the vault: all four were caught by the librarian
in the Gallery, with no hint. P4 looked around without a plan; P5 and P6 tried the Heel of Achilles on the
plinths (it can spawn in the vault gallery); P7 found the plates from the plinth's red light but was caught
before P8 got onto the other. 3 of 4 sessions then got a hint about the plates on attempt 2; S7 needed none.
**Other problems seen:** the jammer pop-up went before P5 could read it, and P7 and P8 found it short and low in
contrast. P5 and P7 couldn't tell loot from display pieces or the book. P6 and P7 found some items hard to pick
up. P5 and P6 tried weights on the switches (the heel, a coin). Firing the jammer away from the grid gives no
feedback (P7). Looking up continuously flips the camera (P7; `player.gd` clamps the pitch after rotating, in both
builds). The librarian got stuck in the Sculpture Hall (P6), the baseline pathing defect fixed in PR #74.
Requests: a volume slider (P4, P5, P7, P8), a crouch (P5, P6), languages (P6), nicer or customizable
characters (P6, P7, P8), a crosshair (P6), a darker museum, a tutorial and more museums (P7, P8).

## 5. Revisions (three evidence-based improvements)

Chosen from P4's and P5's sessions, before P6–P8 played. The later sessions support the balance and usability
rows: S6 and S7 also crossed on the free switches and kept both charges, and neither opened the vault on the
scored attempt (P6 also tried the heel on a plinth). They support the onboarding row less: P6, P7 and P8 read
the controls in the menu before joining; their complaint was the jammer pop-up (short, low contrast), which
the hint-bubble change in section 8 covers. The three graded
revisions are the first three rows. The rest shipped in the same build from the same sessions' feedback
(section 8).

| Problem / session evidence | Change / expected effect (area, file, build) | Retest / interpretation |
|---|---|---|
| **Balance.** P4 and P5 crossed on the free floor switches (20 s and 88 s, 0 alarms) and finished with 2/2 charges. A saved charge had no use: the grid stayed off after the book was taken. | **The grid's switches became hidden fuse boxes, and the grid re-arms for the way out.** Each switch is a small box low on the right-hand wall behind a crate (`grid_panel.gd`, `laser_corridor_room.tscn`). Holding E keeps the grid off only while held, so the two-player relay stays. The grid now stays armed after the book is taken, with a notice to both players (`laser_corridor.gd`). One clue to the boxes: a facilities memo in the Lobby. *Expected:* most pairs fire the jammer at the grid on the way in or out, and pairs that find a box spend real time on it. | **Round 2 (P5, returning):** fired the jammer at the grid on the way in with no hint (Round 1: plates, never fired); 25 s, 0 alarms, 1/2 left. Didn't notice the fuse boxes, though she read the memo. On the way out, chased by the librarian, she ran through the re-armed grid (alarm) and kept 1/2 to the end. **Partly as expected:** the jammer now gets used, but the saved charge wasn't spent on the exit (section 7). |
| **Usability.** 2 of 2 needed a hint about the vault plates. P5 read the plinths as places for the Heel of Achilles: "Why would you give me 2 throwables when there are 2 pedestals?" (paraphrase). | **Vault plinths read as standing spots.** Dusty shoe prints on both plinth tops (`vault_room.tscn`, `make_footprints.py`), and the heels never spawn in the vault gallery (`throwable_plan.gd`, `museum_layout.gd`). *Expected:* the plates are found without a hint, and nobody tries to place an item on them. | **Round 2 (P5):** vault open in 11 s (G 3:18 − V 3:07), 0 hints (Round 1: not opened on the scored attempt; 8 s on attempt 2, after a hint). She said she remembered the puzzle, so this doesn't show the shoe prints worked. **Not shown either way.** |
| **Third (onboarding).** P5 read the controls card at the start but "it passed too fast to read all of it" and never held Tab. | **The controls card stays until the player first moves**, then 4 s more, and the top bar says "Hold Tab: controls" (`hud.gd`). *Expected:* testers read the whole card at the start. | **Round 2 (P5):** didn't read the card at all this time and never held Tab. **Untested** with her: she already knew the controls. |
| HW #4 technical: the Sculpture Hall pathing (path check, 14 problems per seed). In Round 1, P6 saw the librarian stuck there on the baseline. | Bench and sign moved out of the guards' way (`sculpture_hall_room.tscn`, PR #74). | Path check: 0 problems on 8 seeds; the librarian reaches every room in the soak. Round 2 (S8): the log doesn't record whether the chase on the way out went through the hall; in it, the librarian stalled on a doorway arch, fixed in PR #96. `guard_stuck.csv` from the sessions: not recorded. On the release build: 0 stuck events in a 120 s patrol soak on seeds 42 and 2 (section 9). |

When several changes ship together, the Round 2 comparison can't separate their effects. Say so in section 6.

## 6. Round 2 retest (revised build, `hw5-revised`)

P5 returned (session S8, 2026-12-10), with the same partner (Eduardo, a teammate), task, seed 42 and measures as
her Round 1 session (S5). Attempt 1 ended in the Lobby before the Hall of Arms: the librarian pinned the pair in a
corner they couldn't leave except by being caught (a bug, below). So attempt 2 is scored, by the usual rule (the
first attempt that reaches the Hall of Arms). No hints on either attempt, and no neutral prompts.

| Measure (scored attempt) | Round 1 (P5, `hw5-baseline`) | Round 2 (P5, `hw5-revised`) |
|---|---|---|
| Grid on the way in: method, seconds, alarms | Floor plates, 88 s, 0 | **Jammer, 25 s** (4:12 − 3:47), 0 |
| Jammer fired with no hint | No (never fired) | **Yes**, on the way in |
| Charges after the grid / at the end | 2/2 / 2/2 | 1/2 / 1/2 |
| Fuse box found | n/a (plates) | No (read the memo with the zoom, never noticed a box) |
| Way out through the grid | n/a (the grid stayed off) | Ran through the re-armed grid while chased: alarm at 2:45, **1/2 not used** |
| Vault: G − V, hints | Not opened (caught at 0:25); 8 s on attempt 2 after a hint | **11 s** (3:18 − 3:07), 0 hints |
| Controls card / Tab | Read part of it / N | Didn't read it / N |
| Outcome | Caught in the Gallery, 0:25 left | **Won, 2:38 left** (P5 carried the book) |

- **Interpretation:**
  - **Balance:** removing the free plates did what it was meant to on the way in. P5 fired the jammer at the grid without a hint, where in Round 1 she crossed on the plates and never fired. In the debrief (paraphrase): the room's solution "was much more hidden", so the jammer was the better option.
  - **The exit choice didn't happen:** she kept a charge, but on the way out the librarian was chasing her, and she ran through the live grid instead of stopping to jam it. Q6 (paraphrase): she didn't notice the lasers were on, and jamming them while being chased "wouldn't make any sense". So the re-armed grid cost an alarm, not a charge (section 7).
  - **Vault:** the 11 s vault doesn't show the shoe prints worked, because she remembered the puzzle.
  - **Onboarding:** the onboarding change went untested, since she skipped the card.
  - **Difficulty:** she found the run harder because the librarian now patrols more of the museum. The likely cause is the Sculpture Hall pathing fix (PR #74): on the baseline's seed 42 she couldn't get past that hall, so she never reached the Lobby or the Hall of Arms. It isn't the wicket (PR #89): seed 42 has no shut puzzle gate. She liked the added difficulty, and won with more time left than any Round 1 attempt.
  - **New problems:**
    - the librarian can pin players in a Lobby corner;
    - a crate corner in the Security Office looks like a hiding spot but is too narrow to enter;
    - the librarian got stuck on a doorway arch on the way out.

    All three are fixed after Round 2 (PR #96, below), so they're not in the build P5 played.

    She also didn't know the closets could be used for hiding.
- **Fixes from this session** (PR #96, on `main` after the Round 2 tag; it goes into the release build):

  | Bug (P5, S8) | Cause | Fix | Check |
  |---|---|---|---|
  | The librarian pinned the pair in a Lobby corner. The only way out was being caught. | A player's body fits into gaps her navmesh can't enter, since the navmesh keeps 0.5 m off everything. She stopped at the gap's mouth, outside her 1.2 m catch distance, and kept seeing them, so she never gave up. A scan of seeds 42, 2 and 7 found such gaps in every room, up to 2.7 m deep. | At the end of her path she turns to face the player. Seen within 3 m (`CORNER_REACH`), they're caught. Seen but out of reach for 2 s, she gives up and searches (`guard.gd`). | A stand-in player in each room's deepest gap was caught within about 1 s, from up to 2.4 m (seeds 42 and 2). |
  | P5 couldn't get into a pocket in the Security Office that the room's design calls a hiding place. | Its opening was 0.95 m; a player is 1 m across. | Three crates moved 0.35 m back: the opening is 1.3 m (`security_office_room.tscn`). | A player's capsule fits through the opening and inside; before, it was blocked. |
  | She got stuck under a doorway arch, chasing P5 out of the vault. | Each room's navmesh stops short of the doorway and a link joins them. A chase re-plans every step, and from just past the link's start the new path sent her back to it, so she turned on the spot. It happened at every doorway, both ways. The path check only covers patrols, which plan once, so it never showed. | In a chase, a path point that doubles back within 1.6 m of her is skipped (`guard.gd`). | A simulated chase through the whole museum, both ways, on seeds 42, 2 and 7: 0 stalls (before: stuck at the first doorway). Patrol soak: 0 stuck events. |

  **Play-tested** in two instances (2026-12-11, seed 42, two sessions): **Lobby corner:** spotted by the librarian, then hid in a corner: caught within a couple of seconds. **Security Office pocket:** got into the gap behind the crates, and it worked as a hiding spot: she was chasing at the time and lost track of the player inside. **Doorway arch:** chased out of the vault and back through the vault frame, the Sculpture Hall, the Laser Corridor, the Security Office and the Lobby: no stall at any doorway. Twin Archives: not recorded. `guard_stuck.csv`: 1 stuck event in the second session (19:26, seed 42): the librarian chasing, outside the rooms at (33.2, 29.3), stuck 3.1 s, then got moving again on her own; not noticed while playing.
- **Limitations:** the returning tester already knows the route and the grid, so faster play alone doesn't show
  that a change worked. Several changes shipped together (section 5 and section 8: the memo, zoom, loot outline,
  crouch and hiding closets, plus the librarian's wicket through shut gates, PR #89, the Round 1 polish, PR #91, and the gadget pick-up card, PR #93), so Round 2 can't separate their effects; e.g. a faster vault could come from the
  shoe prints or from the tester remembering it. One returning tester (n = 1), partnered by a teammate. She read the
  jammer's hint bubble and pick-up card, and remembered the jammer from Round 1, so "fired with no hint" isn't fully
  unaided. Attempt 1 ended by a bug, so the scored attempt was her second run of the session. Debrief answers are
  paraphrased from the recording.

## 7. Balance rationale

**Tradeoffs the game keeps** (each with a consequence the player can see):
- **Jammer now or later:** two charges per heist. Spend one at the grid on the way in, or save it for the way
  out, now that the grid re-arms once the book is taken. The free alternative is a hidden fuse box: it costs
  time to find, and one player has to stand holding it while the other crosses. In Round 2, P5 saved a charge
  but didn't use it on the exit: chased by the librarian, running through the grid (an alarm) beat stopping to
  jam it. So under pressure, the exit choice is jam or take the alarm, not jam or wait.
- **Hide or run:** a closet hides you from the librarian, but if she's right behind you she saw which door it
  was and pulls you out (`guard.gd`, `HIDDEN_GIVE_UP`). The one carrying the book can't hide.
- **Crack a case or not:** a case holds $1,500–$5,000 (small loot is $150–$500). But breaking one makes noise
  heard within 10 m, and the librarian hears it from anywhere and comes.
- **Who carries the book:** it takes both hands. The carrier can't throw or use a gadget, so the partner has
  to cover.

**Challenge and fairness** (from `hw5_playtest_log.csv`): across the five sessions (S4–S8) the pairs played 10
attempts: 5 ended in a catch, 5 in a win, and none ran out of time. Every catch was by the librarian. In Round 1
(`hw5-baseline`), all four first attempts ended in a catch in the Gallery before the vault was opened, with 1:11,
0:25, 0:55 and 0:17 left. All four second attempts were wins, with 1:38, 0:58, 0:01 and 1:46 left; three of them
came after one hint about the vault. In Round 2 (`hw5-revised`), P5's first attempt ended in a catch in the Lobby at
about 3:05, caused by the corner bug fixed in PR #96, and her second was a win with 2:38 left and no hints. Every
tester who answered gave a reason for their catch (paraphrases): not watching the librarian (P4, P5, P6); not
knowing about the plinths (P8, for the pair); in Round 2, the librarian's patrol and not knowing the closets hide
you (P5). P7's answer was not recorded. *Interpretation:* every Round 1 catch came in the Gallery while the
pair was still working out the plinths, and the testers could say what went wrong, as the intended experience
asks. Once they knew the rule, every pair won. The tunables, if the
evidence calls for them: `GuardBudget.ROOMS_PER_STAFF` (2), `TIME_PER_ROOM` (30 s) and `BASE_DURATION` (180 s),
the noise radii, and the librarian's chase speed (4.5 m/s, between sneaking at 2.5 and walking at 5).
**Limitations:** five outside testers, P5 twice. Every session used seed 42, so one room order. The scored
attempt is each pair's first, so its catches mix learning the vault with the difficulty itself. A teammate
partnered in three of the four Round 1 sessions. S6 and S7 were run in Spanish, so their answers are translations.
Round 2 is one returning tester who knew the puzzles.

## 8. Usability, feedback and polish

- **Readable goals, controls, state and end states** (walk-through of the release candidate, seed 42: a test
  script moved the host's player in a window and we checked the screenshots): the objective and controls card is
  on screen when the heist starts, stays until the first movement key, and goes 4 s later; holding Tab brings it
  back. The top bar shows the timer, the book ("Artifact: locked in the vault"), the haul, the alert state
  ("Quiet") and "Hold Tab: controls". Under a minute the timer turns gold and grows, with "1 minute left. The
  museum opens soon." Picking up the jammer shows its card ("Picked up: Signal Jammer", how to fire it, 2
  charges); the hotbar shows it at 2/2, then 1/2 once fired, with its keys under the bar. Both end cards
  appeared: "HEIST COMPLETE!" and "BUSTED" (title, due date, fine, book, haul and the reason, with a "Privileges
  revoked" stamp), each with Restart and Quit. Not captured: the E prompt on the jammer.
- **Feedback for refused actions** (from the code; the walk-through showed "Locked. A crowbar would open it"
  under the crosshair on a shut case, and the others weren't tried): a full hotbar says
  "Hotbar full: drop something [G]"; the jammer says "Jammer empty", "Nothing to jam here: the jammer shuts down laser grids" (under the
  crosshair since PR #91; it was a small line in a corner, and P7 thought nothing happened) or "You don't have
  the jammer"; carrying the book dims the hotbar with "Both hands on the book"; a taken closet says "Someone's
  already in there". A shut display case used to say nothing without the crowbar in hand. Now it says
  "Pick the crowbar [n] to pry it open" or "Locked. A crowbar would open it". Pickups name what they are
  ("Press E to take: Signal Jammer"; the book: "… (both hands)") instead of "Press E to interact".
- **Cues that rely only on colour or sound, and their second cue** (from the code; the walk-through showed
  "She's coming…" and the timer under 1:00, and the others weren't tried): plate gems change brightness and size as well as red → green; the fuse box lamp brightens and
  its lever swings down; a bell or a broken case shows "She's coming…"; a chase shows "ALERT!"; the grid going
  back on shows "The laser grid is back online"; tripping the grid now shows "Laser alarm tripped!" (it was
  sound and a flash only); while a fuse box is held, the Hall of Arms shows "Laser grid: power cut"; in a
  closet your screen says "Hidden in the closet"; under 1:00 the timer grows and pulses.
- **Changes from Round 1 feedback beyond section 5** (P5's suggestions, same build): a zoom on right click to
  read plaques and the memo; a gold rim on loot while aimed at, so loot reads apart from display pieces; a crouch
  while sneaking (view and body); a hiding closet in every room; "Laser grid: power cut" under the top bar for
  everyone in the Hall of Arms while a fuse box is held. The volume sliders P4 and P5 asked for had already
  shipped after the baseline (in-game settings, PR #82).
- **Changes from P6–P8's feedback** (PR #91, same build): a crosshair (P6); small items count as aimed at
  within 6° of the aim and in reach, with nothing solid in the way (P6, P7: hard to pick things up); the view's
  tilt is clamped before it's applied, so looking up can no longer flip it (P7); the jammer's miss message moved
  under the crosshair and says what it jams (P7); hint bubbles got a darker card, bigger text and a solid
  outline (P7, P8: hard to read against the background). PR #93: picking up the jammer or the crowbar shows a
  card for 8 s with its name and how to use it, once per heist (P7, P8 asked for a pop-up on pick-up).
- **Hint bubbles wait to be read:** the jammer's and the crowbar's bubbles no longer time out unread (P5: "it
  went too fast"). They stay until read or picked up, fade if you walk away, and come back when you return.
- **Intentional omissions:** as planned in section 1: no grappling, no rooms beyond the four, no matchmaking or
  lobby screen (the client joins by IP), no daytime mode, and no hold-to-throw strength. Sneaking only slows you
  down: it doesn't change how fast the guards notice you (README, known limitations). (The staff no longer reuse
  the player body: they have their own security-guard model since PR #81.)

## 9. Verification and performance

All checks, with the build, setup and result, are in the **release verification log**
(`hw5_release_verification.md`). Summary:

| Check | Result |
|---|---|
| Smoke test (launch → full heist → end → Restart → Restart → Exit), from host and client | **Pass from host and client** (hand play, two instances on one PC, seed 42, two sessions): launch, host and join, the controls card, a full heist and a win with the host carrying the book, then again with the client carrying it. Every restart logged gave 12/12 and MATCH on both peers (three in all; in the second session Restart was pressed twice, but only one was logged). Nothing broke. Not recorded: Quit from the end card. |
| Two consecutive restarts with items held (restart check: reset rules and host/client MATCH) | **Pass** (test script, two instances on one PC): restarts by the client, the host and both at once, with items held, then two more; 12/12 and MATCH (44 fields) on both peers in all six runs. It found one bug, a script error when restarting with someone on a vault plate: fixed, re-run with 0 errors. |
| Edge cases (test script): both press Restart at once; the timer hits 0 in the frame the book reaches the van; a catch in that frame; keys during the getaway | **Pass:** one restart, not two. Timer 0 at the van: a win ("Donation withdrawn."), one end state, the same on both. Catch at the van: a loss, one end state, the same on both. During the getaway, movement, jump, sneak, interact, throw, drop, slot keys and a mouse turn moved the client 0.00 m and the win held; Restart worked after it. Not run: the host closing the window during the getaway. |
| Guard path check on the release build | **Seed 42: 0 problems** (62 paths). **Seed 2: 2 problems, at the start only**, both the Twin Archives gate the librarian crosses by her wicket: a limit of the tool (section 2), 0 with the exception honoured. Patrol soak, 120 s each: **0 stuck events** on both seeds. |
| Clean package: unzip into a fresh folder, import with Godot 4.7.2, two instances, play | ⟦TO FILL⟧ |

**Performance.** *Method:* the frame-time logger (F6) measures each frame with the engine's microsecond clock,
from one frame to the next, over a stated segment. It reports the average, median, 95th and 99th percentile, the
worst frame, the 1 % low, and the frames over 33.3 ms and 50 ms. Vsync is on, so the average is capped at the
monitor's refresh rate; the worst frame and the stutter counts matter more. *Segment:* seed 42, from the van on the plaza (picking up the jammer) through the front door, the Lobby,
the Hall of Arms (firing the jammer at the grid), the Sculpture Hall and the Security Office to the vault door:
about 20 s at walking speed, three runs with a restart between. A test script walked the host's player along the
guards' navmesh path in a 1152×648 window, with a headless client connected. The guards patrolled but were blinded
so a catch couldn't cut a run short. It ran from the Godot 4.7.2 editor binary (a debug build), so an export
would be a little faster.

| Machine (OS, CPU, GPU, RAM, graphics level) | Avg ms (fps) | Worst ms | 1 % low fps | Frames > 33 ms |
|---|---|---|---|---|
| Windows 11 Pro, Ryzen 7 9700X, **built-in AMD Radeon Graphics** (weak-laptop stand-in), 31 GB, Auto → Low (render scale 0.9), run 1 | 21.08 (47) | 66.2 | 34.8 | 1 |
| Same, run 2 | 20.69 (48) | 26.5 | 40.2 | 0 |
| Same, run 3 | 20.66 (48) | 25.3 | 41.5 | 0 |
| Same PC, **NVIDIA GeForce RTX 5070**, Auto → High, run 1 | 5.62 (178) | 11.2 | 111.8 | 0 |
| Same, run 2 | 5.81 (172) | 19.5 | 78.5 | 0 |
| Same, run 3 | 5.96 (168) | 11.8 | 99.0 | 0 |

The monitor runs at 180 Hz, so the RTX 5070 runs sit at the vsync cap. On the built-in GPU, Windows copies each
frame to the monitor on the RTX card, which a laptop with only that GPU doesn't do. *Stutter:* the runs were
scripted, so this comes from the frame times, not from watching. The one frame over 33 ms (66 ms, built-in GPU,
run 1) came 10.3 s in, the moment the jammer first fired that session; runs 2 and 3 fire it at the same spot
with no spike, so it's most likely a one-time first use of its effect. Nothing else went over 27 ms.

## 10. Reflection

**What worked.** The co-op vault and the librarian carry the heist. All four Round 1 pairs were caught on their
first attempt and won on their second, and the testers who answered could say why they were caught, which is the
"understand why" in our intended experience. The restart check turned the HW #4 restart and sync feedback into
something we test on every run, not only by eye: 12 reset rules and a 44-field match, on both peers.

**What the testing changed.** Round 1 showed a free way past the grid and a jammer nobody needed, so the switches
became hidden fuse boxes and the grid re-arms; in Round 2 the jammer was spent at the grid. Testers read the
plinths as places for the heels, so they got shoe prints. The controls card now waits for the first move. P6–P8
added the crosshair, easier pick-ups, the camera clamp and the pick-up card. Round 2 found two chase bugs (the
corner and the doorway arch) that the path check couldn't see, because it only sweeps planned patrols; we
fixed them and checked them with a simulated chase.

**Remaining limitations and known issues** (as in the README): Round 2 is one returning tester who remembered
the vault and didn't read the card, so the shoe prints and the waiting card aren't shown to work. The PR #96
chase fixes passed a simulated chase and hand play on seed 42 (not the Twin Archives); that play logged one 3.1 s stall outside the rooms, which cleared on its own. The path check reports 2 problems on seed 2
that come from the tool, not the game (section 2). A weak GPU runs the game at about 48 fps on Low, with one
66 ms hitch when the jammer first fired. Sneaking doesn't change how fast guards notice you, and players join by
IP with no lobby.

---

## Appendices

- **A. Raw playtest records:** `hw5_playtest_log.csv`. Every session and attempt, the hints and assistance, and
  the debrief answers.
- **B. Release verification log:** `hw5_release_verification.md`.
- **C. Tool output:** the relevant lines of `path_check.txt`, `run_checks_host.txt` and `run_checks_client.txt`,
  `guard_stuck.csv` and `perf_summary.csv`, from the release candidate (section 9), 2026-12-11.

  `path_check.txt` (`-- --path-check=42,2 --patrol-soak=120`), summary and problems:
  ```
  seed 42 (pool rooms laser_corridor_room > sculpture_hall_room > security_office_room): 0 problems at the start, 0 on the way back, 62 paths
  seed 42: patrol soak 120 s, no players: 0 stuck events (longest 0.0 s)
  seed 2 (pool rooms twin_archives_room > security_office_room > sculpture_hall_room): 2 problems at the start, 0 on the way back, 62 paths
  seed 2: patrol soak 120 s, no players: 0 stuck events (longest 0.0 s)
  PROBLEM   librarian: start to point 1: a guard's body doesn't fit past twin_archives_room_2/ExitGate/Leaf/Body at (-0.0, -12.3)
  PROBLEM   librarian: point 4 to 5 (twin_archives_room to security_office_room): a guard's body doesn't fit past twin_archives_room_2/ExitGate/Leaf/Body at (-0.0, -11.2)
  librarian walked 187 m: entrance_room 6 s, laser_corridor_room 16 s, sculpture_hall_room 17 s, security_office_room 16 s, vault_room 62 s
  librarian walked 187 m: entrance_room 6 s, twin_archives_room 16 s, security_office_room 16 s, sculpture_hall_room 17 s, vault_room 62 s
  ```
  `run_checks_host.txt` and `run_checks_client.txt`, the sync lines of all six runs (the restarts in rows 3.1–3.3
  of the verification log are runs 1→2, 2→3 and 3→4), and the client's full check of run 2:
  ```
  host  run 1 sync with the client: MATCH (44 fields)     client  run 1 sync with the host: MATCH (44 fields)
  host  run 2 sync with the client: MATCH (44 fields)     client  run 2 sync with the host: MATCH (44 fields)
  host  run 3 sync with the client: MATCH (44 fields)     client  run 3 sync with the host: MATCH (44 fields)
  host  run 4 sync with the client: MATCH (44 fields)     client  run 4 sync with the host: MATCH (44 fields)
  host  run 5 sync with the client: MATCH (44 fields)     client  run 5 sync with the host: MATCH (44 fields)
  host  run 6 sync with the client: MATCH (44 fields)     client  run 6 sync with the host: MATCH (44 fields)

  === 2026-12-11 03:36:30  client  run 2
    rooms: entrance_room_2 > laser_corridor_room_2 > sculpture_hall_room_2 > security_office_room_2 > vault_room_2
    reset checks: 12/12 pass
      PASS  nobody carries an item (every hotbar empty)
      PASS  every player has hotbar slot 1 picked
      PASS  one jammer, with 2 charges: 1 jammers, charges 2
      PASS  one crowbar: 1 crowbars
      PASS  the haul is $0: $0
      PASS  no loot pocketed
      PASS  no display case broken
      PASS  the book is locked in the vault: LOCKED, holder 0
      PASS  exit gates as at the start (shut unless always open)
      PASS  the vault door is shut
      PASS  no alert
      PASS  the timer restarted: 4:28 left of 4:30
  ```
  `guard_stuck.csv`: not written, because there were no stuck events in either soak.

  `perf_summary.csv` (selected columns):
  ```
  gpu,graphics_level,window,render_scale,vsync,seconds,frames,avg_ms,avg_fps,median_ms,p99_ms,worst_ms,one_percent_low_fps,frames_over_33ms,frames_over_50ms
  AMD Radeon(TM) Graphics,Low,1152x648,0.90,on,20.2,956,21.08,47.4,21.57,24.27,66.17,34.8,1,1
  AMD Radeon(TM) Graphics,Low,1152x648,0.90,on,20.1,974,20.69,48.3,21.26,24.04,26.49,40.2,0,0
  AMD Radeon(TM) Graphics,Low,1152x648,0.90,on,20.1,975,20.66,48.4,21.28,23.71,25.32,41.5,0,0
  NVIDIA GeForce RTX 5070,High,1152x648,1.00,on,20.2,3590,5.62,178.0,5.55,7.98,11.17,111.8,0,0
  NVIDIA GeForce RTX 5070,High,1152x648,1.00,on,20.2,3472,5.81,172.0,5.61,11.60,19.51,78.5,0,0
  NVIDIA GeForce RTX 5070,High,1152x648,1.00,on,20.2,3392,5.96,167.9,5.78,9.53,11.79,99.0,0,0
  ```
- **D. Verification tools:** `hw5_verification_tools.md` (what each tool checks and how).
