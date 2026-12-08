# Exhibit A: HW #5 final design and testing report

**Team:** Eduardo Goncalvez (6526311), Alex Waisman (6529880), Jonathan Serrano (6524435)
**Builds:** baseline `hw5-baseline` = `934f6c7` (2026-12-01) · revised `hw5-revised` = ⟦TO FILL⟧ · release `hw5-final` = ⟦TO FILL⟧.
Godot 4.7.2 stable (Standard, GDScript), Windows 11.
**Continuity:** the same approved concept (two-player online co-op museum heist), team and technology path
(Godot 4.7.2, GDScript, host-authoritative ENet) as HW #3 and HW #4.

> **Draft status (delete this box before submitting).** Every ⟦TO FILL⟧ is either a team decision or a result
> that doesn't exist yet. Fill it only from real sessions and real checks. The brief doesn't accept invented testers or
> observations. Filled already: the intended experience, P4's Round 1 session, what the HW #4 fixes changed,
> and the guard path-check results. Sources: `hw5_playtest_log.csv`, `hw5_playtest_kit.md`,
> `hw5_verification_tools.md`, `hw5_release_verification.md`.

---

## 1. Intended experience and definition of done

**Intended experience:** *two players should feel tense but in control as they cover for each other to get the
book out, and should understand why they were caught or why a risk paid off.*

**Definition of done** (written before adding any HW #5 work; ⟦TO FILL: team confirms or trims⟧):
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
| Reset every carried item on restart. | Hotbar slots track their item by instance id, so a freed item no longer leaves its icon behind. On restart the host empties every hotbar and puts each player back on slot 1. `hotbar.gd`, `carryable.gd`, `main.gd`, `player.gd`; commit `77ed151`. | **Restart check** (`scripts/debug/run_check.gd`): 2.5 s into every heist, both peers check 12 reset rules (empty hotbars, slot 1, jammer at 2 charges, $0 haul, book in the vault, gates shut, timer restarted…). ⟦TO FILL: result of two consecutive restarts from both host and client, with items held at the loss (procedure in `hw5_verification_tools.md` §4), plus what both screens showed.⟧ |
| Retest guard movement through doorframes and puzzle areas. | Rooms bake their navmesh for a 0.5 m agent (was 0.25 m; a guard is 0.4 m wide). A shut exit gate switches off the next room's entry link. Guards skip patrol points they can't reach, and give up on a point after 1.5 s without moving. Commit `77ed151`. **HW #5:** the new path check showed that the 0.5 m bake split the Sculpture Hall. The bench and the "Do not touch" sign were moved out of the guards' way (PR #74). | **Guard path check**: every room, doorway, patrol and librarian route leg, with a guard-sized body swept along each path. Before the Sculpture Hall fix: 14 problems per seed, all in or into that hall. The librarian never reached the Lobby or the Laser Corridor on seed 42. After: **0 problems on seeds 42, 2, 1, 3, 5, 7, 11 and 13**, and in a 120 s patrol soak the librarian visits every room, with 0 stuck events. The Twin Archives furniture and the doorframes that caught her in HW #4 now pass. ⟦TO FILL: play-test chases through every doorway, the Twin Archives, the Laser Corridor, the vault frame and the Sculpture Hall, plus the stuck-log count (`guard_stuck.csv`).⟧ |
| Verify host and client stay synchronized after a new run. | The host builds every run. Spawners replicate the rooms, staff, loot and carryables to the client (unchanged from HW #4). | **Restart check fingerprint**: after each restart the client sends a fingerprint of the run (rooms, staff, loot, cases, gates, carryables, held items, heist state) and the host compares it field by field: MATCH or a list of the differences. ⟦TO FILL: results for restarts pressed by the client, by the host, and by both at once.⟧ |
| (praise) Strong cooperative heist and thorough playtesting. | Kept the structure. HW #5 testing follows the same protocol (section 3). | n/a |

⟦TO FILL: any item that stays unresolved, with its effect on the release.⟧

## 3. Test questions and protocol

| | Q-Balance | Q-Usability |
|---|---|---|
| **Question** | Is the Signal Jammer a limited resource players spend on purpose? | Can a new pair find the objective and the route to it without help? |
| **Why** | In HW #4 Round 1, 0 of 2 sessions found the jammer without a hint. The baseline adds a pop-up over it and shows its charges ("2/2"). | P4 needed a hint about the vault. In HW #4, S1 "weren't sure where the book was". |
| **Measures** | Jammer picked up; noticed the pop-up; unaided use; grid method and crossing seconds; alarms; charges after the grid and at the end; what they said about the charges. | Hints (and what about); seconds stuck (≥ 60 s triggers a hint); time to reach the vault; debrief "Where were you uncertain?". |

⟦TO FILL: team confirms both questions (kit §1).⟧

- **Build:** Round 1 on `hw5-baseline` (`934f6c7`); Round 2 on `hw5-revised`. Every log row records the tag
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
| P4 / R1 (S4, 2026-12-01) / `934f6c7` | Seed 42, book to the van, 4:30 per attempt. New to the game. Partner: a teammate who gave no leading or hints. | Attempt 1 (scored): caught in the Vault room, 1:11 left. Attempt 2 (not scored): won, 1:38 left. Noticed the jammer pop-up (read it aloud) and picked the jammer up; **unaided jammer use: N**. Grid: switches, 10 s, 0 alarms. Charges: 2/2 after the grid and 2/2 at the end. Hints: 1. | Crossed on the pressure pads with the partner and never fired the jammer. Debrief: "[My partner] and I stepped on the pads to keep it open." About the jammer (paraphrase): it appeared to have two uses and helped with lasers. **Assistance:** 1 hint about the vault, given after the grid (off-script; exact words not recorded). |
| ⟦TO FILL: P5⟧ | | | |
| ⟦TO FILL: P6⟧ | | | |

**Q-Balance:** ⟦TO FILL: counts across the three testers, e.g. "x of 3 fired the jammer unaided; y of 3
finished with both charges"⟧. P4 understood the purpose and the charge limit but crossed on the switches, which
cost nothing. In this build the grid stays off once the book is taken (`laser_corridor.gd`), so a saved charge
has no later use.
**Q-Usability:** ⟦TO FILL: "x of 3 needed a hint about the route or the vault"⟧. P4 needed 1 hint about the vault.
**Other problems seen:** ⟦TO FILL⟧

## 5. Revisions (three evidence-based improvements)

⟦TO FILL: choose from the Round 1 evidence, not ahead of it. At least one balance change and one usability or
polish change, plus a third distinct one. Two cosmetic changes to the same cue count as one.⟧

| Problem / session evidence | Change / expected effect (area, file, build) | Retest / interpretation |
|---|---|---|
| ⟦Balance: e.g. "P4, P5, P6 crossed on the switches and finished with 2/2 charges"⟧ | ⟦Candidate: re-arm the laser grid for the way out (`laser_corridor.gd`), so a saved charge has a use. Expected: pairs keep a charge for the exit, and the first crossing still takes ≤ 15 s.⟧ | ⟦Round 2⟧ |
| ⟦Usability: e.g. "x of 3 needed a hint about the vault"⟧ | ⟦Candidate: a clearer cue for the route or objective to the vault⟧ | ⟦Round 2⟧ |
| ⟦Third: candidate, the Sculpture Hall pathing (technical, affects play). Evidence: path check, 14 problems per seed, and the librarian confined to the rooms behind the hall.⟧ | Bench and sign moved out of the guards' way (`sculpture_hall_room.tscn`, PR #74). Expected: the librarian can patrol and chase through the hall. | Path check: 0 problems on 8 seeds; the librarian reaches every room in the soak. ⟦TO FILL: whether Round 2 players were chased through the hall, and the stuck log.⟧ |

When several changes ship together, the Round 2 comparison can't separate their effects. Say so in section 6.

## 6. Round 2 retest (revised build, `hw5-revised`)

⟦TO FILL: at least one Round 1 tester returns. Retest at least two revisions, including the balance change, with
the same task, seed and measures.⟧

| Measure | Round 1 (same tester) | Round 2 |
|---|---|---|
| ⟦e.g. jammer charges at the end⟧ | | |
| ⟦e.g. grid method, seconds, alarms⟧ | | |
| ⟦e.g. hints about the vault⟧ | | |

- **Interpretation:** ⟦TO FILL⟧
- **Limitations:** the returning tester already knows the route and the grid, so faster play alone doesn't show
  that a change worked. ⟦TO FILL: partner, sample size, changed conditions, anything off-script.⟧

## 7. Balance rationale

**Tradeoffs the game keeps** (each with a consequence the player can see):
- **Jammer now or later:** two charges per heist. Spend one at the grid to skip the switch hand-off, or save
  it. ⟦TO FILL: how the balance revision changes the value of saving a charge.⟧
- **Crack a case or not:** a case holds $1,500–$5,000 (small loot is $150–$500). But breaking one makes noise
  heard within 10 m, and the librarian hears it from anywhere and comes.
- **Who carries the book:** it takes both hands. The carrier can't throw or use a gadget, so the partner has
  to cover.

**Challenge and fairness:** ⟦TO FILL from the logs: catches per attempt, time left on wins, where players were
caught, and whether they could say why (the intended experience's "understand why").⟧ The tunables, if the
evidence calls for them: `GuardBudget.ROOMS_PER_STAFF` (2), `TIME_PER_ROOM` (30 s) and `BASE_DURATION` (180 s),
the noise radii, and the librarian's chase speed (4.5 m/s, between sneaking at 2.5 and walking at 5).
**Limitations:** ⟦TO FILL⟧

## 8. Usability, feedback and polish

- **Readable goals, controls, state and end states:** ⟦TO FILL: walk-through results: the objective card, the
  controls on Tab, the top bar, prompts, the end card.⟧
- **Feedback for refused actions:** ⟦TO FILL: e.g. a full hotbar, or a case without the crowbar.⟧
- **Cues that rely only on colour or sound, and their second cue:** ⟦TO FILL: plate lamps, laser on/off, the
  alert state, "She's coming…".⟧
- **Intentional omissions:** staff reuse the player body. ⟦TO FILL: anything else.⟧

## 9. Verification and performance

All checks, with the build, setup and result, are in the **release verification log**
(`hw5_release_verification.md`). Summary:

| Check | Result |
|---|---|
| Smoke test (launch → full heist → end → Restart → Restart → Exit), from host and client | ⟦TO FILL⟧ |
| Two consecutive restarts with items held (restart check: reset rules and host/client MATCH) | ⟦TO FILL⟧ |
| Edge case(s): ⟦e.g. both players press Restart at once; the timer hits 0 during delivery⟧ | ⟦TO FILL⟧ |
| Guard path check on the release build | ⟦TO FILL⟧ |
| Clean package: unzip into a fresh folder, import with Godot 4.7.2, two instances, play | ⟦TO FILL⟧ |

**Performance.** *Method:* the frame-time logger (F6) measures each frame with the engine's microsecond clock,
from one frame to the next, over a stated segment. It reports the average, median, 95th and 99th percentile, the
worst frame, the 1 % low, and the frames over 33.3 ms and 50 ms. Vsync is on, so the average is capped at the
monitor's refresh rate; the worst frame and the stutter counts matter more. *Segment:* ⟦TO FILL, e.g. plaza →
vault door, seed 42, three runs⟧.

| Machine (OS, CPU, GPU, RAM, graphics level) | Avg ms (fps) | Worst ms | 1 % low fps | Frames > 33 ms |
|---|---|---|---|---|
| ⟦TO FILL⟧ | | | | |

⟦TO FILL: any visible stutter and where.⟧

## 10. Reflection

⟦TO FILL: what worked in the final design, what the testing changed, and the remaining limitations and known
issues (they match the README's known issues).⟧

---

## Appendices

- **A. Raw playtest records:** `hw5_playtest_log.csv`. Every session and attempt, the hints and assistance, and
  the debrief answers.
- **B. Release verification log:** `hw5_release_verification.md`.
- **C. Tool output:** the relevant lines of `path_check.txt`, `run_checks_host.txt` and `run_checks_client.txt`,
  `guard_stuck.csv` and `perf_summary.csv`. ⟦TO FILL: paste them from the release build.⟧
- **D. Verification tools:** `hw5_verification_tools.md` (what each tool checks and how).
