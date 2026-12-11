# HW #5 handoff: what's done, and how to finish and submit

Written 2026-12-11, when Eduardo handed the rest of HW #5 to Alex and Jonathan. Everything below is on `main`
as of the commit that adds this file. The assignment brief is `CAP4052_HW5_Final_Project_Phase_III.pdf` on
Canvas (it isn't in the repo). The full plan, with the rubric points per section, is
[hw5_plan.md](hw5_plan.md); this file is the short version of what's left.

---

## 1. Where things stand

**Playtesting is finished.** Both rounds the brief asks for are done and logged. Don't add sessions unless
you want to; any new one must follow the kit word for word.

| Round | Build | Sessions |
|---|---|---|
| Round 1 (new testers) | `hw5-baseline` = `934f6c7` | P4 (S4), P5 (S5), P6 (S6), P7 + P8 (S7) |
| Round 2 (returning tester) | `hw5-revised` = `4eeef9d` | P5 again (S8, 2026-12-10) |

**The three revisions are built, tested in Round 2 and written up** in the report (§5 and §6).

**After Round 2,** three bugs P5 found were fixed (PR #96): the librarian pinning players in a corner, a
Security Office hiding pocket too narrow to enter, and the librarian stuck under doorway arches. They're
tested in headless simulations but **not yet played in the game** (step 1 below).

**Don't move the `hw5-baseline` or `hw5-revised` tags.** The sessions were played on those exact commits, and
the report and log cite them. The release gets a new tag, `hw5-final`.

---

## 2. Where everything is

| What | File |
|---|---|
| The report (4–6 pp + appendices), 26 `⟦TO FILL⟧` left | [hw5_report.md](hw5_report.md) |
| Raw playtest records, one row per tester per session | [hw5_playtest_log.csv](hw5_playtest_log.csv) |
| Facilitator kit: questions, protocol, script, debrief, Round 2 checklist | [hw5_playtest_kit.md](hw5_playtest_kit.md) |
| Release checklist to fill in (smoke test, edge cases, performance, clean package) | [hw5_release_verification.md](hw5_release_verification.md) |
| How to run the debug tools (frame times, path check, stuck log, restart check) | [hw5_verification_tools.md](hw5_verification_tools.md) |
| Polish and accessibility audit (feeds report §8) | [hw5_polish_audit.md](hw5_polish_audit.md) |
| The full HW #5 plan and the deliverables list | [hw5_plan.md](hw5_plan.md) |
| Submission zip builder | `tools/make_submission.py` |
| README (a deliverable too) | [../README.md](../README.md) |

Session recordings are on Eduardo's PC, not in the repo. Everything needed from them is in the CSV; ask
Eduardo if you need to check a moment. Never put testers' names in the repo: use their IDs (P4–P8).

---

## 3. What's left, in order

### Step 1. Play-test the PR #96 fixes (two instances, about 15 min)
Run two instances from the editor (Debug → Customize Run Instances → 2), host on one and join on the other.
Type `42` in the main menu's **Room seed** field before hosting (README → "Trying a specific run").
- [ ] Hide in a Lobby corner while the librarian is looking: she catches you within a
      couple of seconds, she doesn't stand outside the corner.
- [ ] Squeeze into the Security Office pocket by the door, behind the crates.
- [ ] Get chased out of the vault and back through the museum: she never stalls under a doorway arch.

Write the results into report §6 (the `⟦TO FILL⟧` under "Fixes from this session") and §2 (guard movement
row). If something fails, fix it before step 2.

### Step 2. Check the 2 path-check problems on seed 2
Run the headless path check:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --path-check --patrol-soak=120
```

Seed 42 is clean. Seed 2 reports 2 problems at the **Twin Archives exit gate** (`ExitGate/Leaf/Body`); they're
on the code before PR #96 too. The likely cause is that the librarian walks through her own small door in the
gate (the wicket, PR #89) and the check's sweep doesn't open it. If that's it, say so in report §2 and §9.
If she really gets stuck there in play, it needs a fix.

### Step 3. Freeze and tag `hw5-final`
Only fixes from now on. When steps 1–2 pass, tag the release commit and push the tag:

```
git tag hw5-final <commit>
git push origin hw5-final
```

Write the commit into the report's header (`hw5-final` = `⟦TO FILL⟧`) and the release verification log.
**The video, README, report and zip must all describe this same build.**

### Step 4. Release verification (fill in [hw5_release_verification.md](hw5_release_verification.md))
On the `hw5-final` build:
- [ ] Smoke test from host **and** client: launch → full heist → end → Restart → Restart → Exit.
- [ ] Two restarts in a row with items held (stowed, in hand, the book, a used jammer charge, loot). The
      restart check writes MATCH/MISMATCH to `run_checks_host.txt` / `run_checks_client.txt`.
- [ ] Edge cases: both players press Restart at once; the timer hits 0 as the book reaches the van; a catch
      during delivery; input during the getaway cutscene.
- [ ] Guard path check on the release build (step 2's command).
- [ ] Performance: F6 starts and stops a recording over a stated segment (e.g. plaza → vault door, seed 42).
      Record OS, CPU, GPU, RAM and graphics level. Results go to `perf_summary.csv`.
- [ ] Clean package: build the zip (step 7), unzip it into a fresh folder, import it with Godot 4.7.2, run
      two instances and play. Best done by a second person on another PC.

The logs land in `%APPDATA%\Godot\app_userdata\exhibit-a\verify\`. Copy the numbers into report §9.

### Step 5. Finish the report ([hw5_report.md](hw5_report.md))
Search for `⟦TO FILL` (26 left). They group like this:
- **Team decisions:** confirm the definition of done (§2) and the two test questions (§3); any HW #4
  feedback item still open.
- **From the playtest log:** challenge and fairness (§7): catches per attempt, time left on wins, where players
  were caught; limitations.
- **From a walk-through of `hw5-final`:** readable goals, controls and end states; feedback for refused actions;
  colour-only and sound-only cues and their second cue (§8). The polish audit has most of it.
- **From step 4:** the verification table and the performance table (§9), plus the appendix logs.
- **Reflection (§10):** what worked, what testing changed, remaining limitations (match the README's).
- Delete the "Draft status" box at the top before submitting.

Keep the report's rules: observations and interpretations apart, paraphrases marked as paraphrases, never
invent data (write `not recorded`).

### Step 6. Update the README
- [ ] **New video link** (the current one is the HW #4 video).
- [ ] A **Phase III changes** section: the three revisions, the HW #4 feedback fixes, the Round 1 polish
      (crosshair, aim assist, controls card, jammer message, hint contrast), the gadget pick-up card, and the
      PR #96 librarian and Security Office fixes.
- [ ] **Known limitations:** update the HW #4 bug list (the librarian line still says "still to confirm in
      play"), and add anything steps 1–4 find.
- [ ] Tested OS and **hardware** (from the performance run), entry point, build/run steps.
- [ ] Debug keys F1–F4: they're documented under "Debug shortcuts (testing only)"; keep that or remove them.
- [ ] Contributions and the GenAI statement (tools, sample prompts, how you verified) up to date.

### Step 7. Record the video (3–5 min, final build)
Upload as unlisted on YouTube. It should show: launch, the objective and controls, play with a meaningful
choice (the jammer: spend a charge on the grid or keep it for the exit), feedback, an end state and a restart.
Name the Phase III changes out loud or on screen.

### Step 8. Build the zip and submit
```
python tools/make_submission.py --ref hw5-final
```
Needs Python 3 and Pillow. It reads every file from the tagged commit (not your working copy), shrinks textures
to stay under Canvas's 50 MB, and writes `CAP4052_HW5_Goncalvez_Waisman_Serrano.zip`. Check its size, do the
clean-package test (step 4) on this exact zip, then upload it to Canvas with the video link.

---

## 4. Rules to keep

- **Godot 4.7.2 Standard, GDScript only.** Never upgrade the project, never edit `.godot/`, no addons.
- **The host is the referee:** clients only send requests; the host changes shared state.
- **After any code change:** run `godot --headless --quit` and the path check, and play two instances.
- **New engine systems** go into README → "Godot-provided systems".
- **Godot's own noise:** opening the project changes `project.godot` and many `.import` files. Don't commit
  those unless you meant to change them.
- Work on a branch, open a PR, merge into `main`.
