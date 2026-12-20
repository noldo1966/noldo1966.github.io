# Findings for the Rocq4All authors: building and testing Rocq4All's latest commit on a new machine

Date: 20 Dec 2026, version 7. Version 7 adds to section 5.1 the tests that passed in the Linux clean rebuild, and why the earlier behavior tests apply to its checker. Version 6 added one result to version 5, and changed nothing else: the Linux clean rebuild (verification level 2) passed on 20 Dec 2026, and gave a checker identical to the first Linux build (sections 1, 5 and 7). Version 5 replaced version 4 completely. It is reorganized (summary, environments, what was changed, causes, results, questions, appendices) and adds the verification of both builds (section 5) and the test-suite findings that came from it. Recorded at Arnoldo Miranda's request, so that a note to the Rocq4All authors (and to Galilei Labs) can be exact.

Every item was observed on Arnoldo Miranda's Mac, in a Linux container or natively on macOS (section 2), or read from the public sources named: clones of rocq-prover/rocq, rocq-prover/stdlib, rocq-prover/equations, MetaRocq/metarocq and MetaRocq/Rocq4All, read 18 and 19 Dec 2026. Log and script file names refer to the folder "Rocq4All GRH check 18 Dec 2026" on that Mac.

Terms used throughout:
- **Rocq4All**: the MetaRocq/Rocq4All repository, a fork of MetaRocq that builds a verified checker for Lean proofs (the "fast checker", `pipeline/fast_checker.exe`).
- **CI (continuous integration)**: the automatic build a project runs on every change.
- **opam**: the OCaml package manager; a **switch** is one opam installation of a compiler and packages.
- **flambda**: an optimizing mode of the OCaml compiler, chosen when the compiler is installed.
- **Extraction**: Rocq's translation of verified definitions into OCaml; the checker is the extracted code plus hand-written OCaml around it.

## 1. Summary

- **The build.** Rocq4All's latest commit, d20242d (main, 18 Dec 2026, 06:44 UTC), builds and passes its own build tests with the official Rocq, Stdlib and Equations of 16 Dec 2026. It needs 20 one-line changes to Rocq4All and a port of 4 MetaRocq commits to Rocq4All's OCaml plugin (section 3). Nothing in Rocq, Stdlib, Equations or OCaml was changed. It builds in two environments, each from a fresh, clean clone: a Linux container and native macOS (section 2). macOS needs one more line change and one build setting. On Linux the build is reproducible: a clean rebuild gave a byte-identical checker (section 5.1).
- **What was changed, by kind.** No change touches a definition that is extracted into the checker. Of the 20 lines:
  - 16 are inside proofs that end in `Qed`;
  - 1 is a lemma statement (a `Prop`), restored to its original meaning;
  - 2 are in Rocq test files;
  - 1 is in an OCaml test program.

  The OCaml patch changes the plugin that Rocq runs during the build. Everything it produces passes through Rocq's kernel like any other definition. The macOS items change a build script, a build setting and the test runner, never the proofs.
- **Verification (section 5).**
  - **Proof hygiene: identical in both environments.** No unfinished proofs. The three main soundness theorems rest on 34 axioms, `structural_guard_checker_correct` on 33.
  - **The fast checker on Rocq4All's 67 Lean test files:** gave all 57 expected verdicts, with identical verdicts on Linux and macOS.
  - **Rocq4All's full runtime test suite** (33 commands in `pipeline/Makefile`):
    - Linux, test programs compiled without flambda: 33 of 33.
    - macOS, without flambda: 31 of 33. The 2 failures come from a memory cap that macOS refuses (section 5.4).
- **Two findings about the test suite.**
  - **Six runtime tests fail whenever the test programs are compiled with flambda**, on both systems, and pass without it. Rocq4All's own CI uses an OCaml with flambda but never runs these tests: they were added after its last successful run.
  - **On macOS, the Python test code cannot set the limits it asks for.** The stack request is refused even at its current value, and the memory cap is refused.
- **Root cause of the build failures.** Rocq4All follows Rocq's development branch, but nothing builds it there. MetaRocq, from which Rocq4All split on 9 Jul 2025, is built by Rocq's own CI, so Rocq developers fix MetaRocq when they break it. None of those fixes reached Rocq4All. Nine of the ten causes are upstream changes from 6 Nov to 12 Dec 2026 (section 4).
- **Reproducibility.** No outside reader can reproduce a Rocq4All result from what is published. The tool versions are not recorded (section 6.1), and d20242d does not build unchanged with any one date's Rocq, Stdlib and Equations (section 4.3).

## 2. Build environments

Both builds ran on one Mac, Arnoldo Miranda's MacBook Pro. The environment record was read on 19 Dec 2026 at 19:22 local time ("Step 6 - environment record 19 Dec 2026 1922.md").

| Item | Linux container build | Native macOS build |
|---|---|---|
| Hardware | MacBookPro18,2, Apple M1 Max, 10 cores (8 performance + 2 efficiency), 64 GB memory | same Mac |
| Host system | macOS 26.7.3 (build 25G342), Darwin 25.6.0 arm64 | same |
| Virtual machine | colima 0.10.3 (lima 2.3.1), Apple Virtualization (vz), file sharing virtiofs; Ubuntu 24.04.4 LTS, Linux kernel 6.8.0-117-generic aarch64; 8 CPUs, 48 GiB memory, 120 GiB disk | none |
| Container | Docker client 29.10.2, engine 29.5.2. Image `rocq4all-tools:16dec2026-stdlib` (id sha256:466b1de46b39...), built on `ubuntu:24.04` (sha256:b70dd3c4c010...). Container system Ubuntu 24.04.5 LTS, kernel shared with the virtual machine. | none |
| C library and compiler | glibc 2.39; gcc 13.3.0 | Apple clang 21.0.0; Xcode command-line tools 26.6 |
| Shell and make | GNU bash 5.2.21; GNU make 4.3 | Homebrew GNU bash 5.3.20 and GNU make 4.4.1, given to the build through a private folder of links. macOS ships bash 3.2 and make 3.81, too old. |
| Python | 3.12.3 | Homebrew Python 3.15 (3.15.2 when the environment was recorded, 3.15.3 at the test runs) |
| Stack limit | unlimited | at most 65,520 KB (the macOS hard limit) |
| opam | 2.1.5, switch `rocq4all` | 2.6.1, switch `rocq4all` |
| OCaml | 4.14.2 with flambda (`ocaml-variants.4.14.2+options`, `ocaml-option-flambda`) | 4.14.2 with flambda; the bytecode form `ocamlopt.byte` used for compiling (setting M2, section 3.3) |
| Rocq, Stdlib, Equations, micromega plugin | the commits in section 2.1 | the same commits |
| Other packages | dune 3.23.1, ocamlfind 1.9.8, zarith 1.14 | the same versions |
| Source tree | Docker volume `rocq4all-work`, path `/work/Rocq4All`, d20242d plus the changes of section 3 | `~/rocq4all-macos-19dec2026`, a fresh clone of d20242d, confirmed clean (`git status --porcelain --ignored` empty) before the changes |

### 2.1 Tools (all official, all unchanged)

| Piece | Source | Commit |
|---|---|---|
| Rocq | github.com/rocq-prover/rocq | 9c3d5d471579b4e98f4727c717ae28a84998bc05 (16 Dec 2026; reports itself as "9.4+alpha", kernel string `V9.4+alpha-1392-g9c3d5d4`) |
| Stdlib | github.com/rocq-prover/stdlib | 3a0303d905f6fa5b3897810e864a0b236ab7c473 |
| Equations | github.com/rocq-prover/equations | 79c9c7757ef40c24aee1b5ef015b9eb603e0fcd7 |
| rocq-micromega-plugin (required by Stdlib) | github.com/rocq-prover/micromega-plugin | not pinned by Stdlib's package. opam took the branch head, 6220106d4778f8a7bdb3907404691b2c51559634 (17 Dec 2026, 14:08 UTC), the latest commit on both install days (18 and 19 Dec 2026). |
| Rocq4All | github.com/MetaRocq/Rocq4All | d20242d462de3cd8b51f67a6f9fed5d0d180057c |

Galilei Labs' own public repositories (github.com/galilei-labs, read 19 Dec 2026) do pin their tools:
- their `metarocq` fork requires Rocq `>= 9.2 & < 9.3` and builds it in CI;
- `fv-example` takes Rocq from a Nix snapshot fixed by `flake.lock` and builds every push from a clean checkout.

None of their repositories uses Rocq4All. The gaps in section 6.1 are Rocq4All's.

## 3. What was changed

This section answers one question exactly: was the source changed, or the code that builds it? Both were, in the places listed, and every item has a kind. The 20 lines are listed with old text, new text and reason in "Step 3 - fix list for Rocq4All d20242d 19 Dec 2026_v11.tsv". Each old line was checked against the original commit before it was replaced.

### 3.1 Rocq4All source (both builds)

| Fix | File | Line | Change | Kind |
|---|---|---|---|---|
| 1, 2 | common/theories/Universes.v | 560, 561 | `destruct ... as [p l]`, `as [p0 l0]` | proof script (proof ends `Qed`, line 595) |
| 3 to 8 | common/theories/LoopChecking/Model.v | 935, 1010, 1152, 1218, 1271, 1532 | `destruct ... as [p l]` | proof script (each proof ends `Qed`) |
| 9, 10 | common/theories/LoopChecking/Deciders.v | 1804, 1826 | `destruct cl as [t0 p]`, `destruct cl0 as [t0 p]` | proof script (`Qed`, line 1837) |
| 11 | template/theories/QuoteTests.v | 12 | adds `From Stdlib Require Vector.` | test file |
| 12 | export/theories/ExportTests.v | 26 | adds `From Stdlib Require Vector.` | test file |
| 13 | safechecker/theories/template-typechecker/TemplateLNSpineSubstitution.v | 39 | `assert ((S k <=? i) = false)` | proof script (`Qed`, line 72) |
| 14, 15 | safechecker/theories/pcuic-typechecker/PCUICSafeConversionHeadProgress.v | 747, 748 | `refine (head_step_fix_progress Γ t _ guards T typed v step coverage computed).` | proof script (`Qed`, line 749) |
| 16 | safechecker/theories/nested-checker/TemplateNestedPositivityTermination.v | 2426 | `Relation_Operators.clos_trans` in the statement of `nested_typed_frontier_inspection_path` | lemma statement (a `Prop`). Restores the meaning the name had before Equations PR #645 (cause 9). |
| 17 to 19 | same file | 2429, 2430, 2432 | `Relation_Operators.clos_trans`, `Relation_Operators.t_step`, `Relation_Operators.t_trans` | proof script (`Qed`, line 2435) |
| 20 | prototype/fast-checker/cache_tests.ml | 280 | `Sys.opaque_identity "same"` | OCaml test program |

**The OCaml patch.** File "Step 3 - OCaml port from MetaRocq for Rocq4All d20242d 19 Dec 2026_v2.diff": 7 files in `template/src`, 84 lines added, 32 removed.
- **What `template/src` is:** Rocq4All's OCaml plugin. Rocq runs it during the build, for example for `MetaRocq Run` commands that quote a definition and add a new one. It is not part of the checker program.
- **What the patch carries:** MetaRocq commits 01861c0f, 4ef1bd81, 560e18c6 and dd98398d, as written. MetaRocq's path `src/template-src/` is mapped to Rocq4All's `template/src/`.
- **Two adjustments were needed:**
  - one changed line of 01861c0f placed by hand (`run_template_monad.ml` line 288: the same code, with different comments around it);
  - the helper `subst_mentry_univs` copied unchanged from MetaRocq's main branch. The new code calls it, and Rocq4All never had it.
- **Checked:** every Rocq function the new code uses exists with that type in Rocq 9c3d5d4.
- **Why it can't silently change the checker:** definitions the plugin adds go through Rocq's kernel like any other definition.

### 3.2 What no change did

- No lemma statement was weakened.
- No proof was removed or replaced by an axiom.
- No definition that is extracted into the checker was touched.
- Rocq, Stdlib, Equations and OCaml are exactly as published.
- Rocq4All's own build commands were used unchanged: `./configure.sh local`, then `make -k -j 8 fast-checker`.

### 3.3 macOS only

| Item | Where | Change | Kind |
|---|---|---|---|
| M1 | prototype/fast-checker/build.sh line 167 | `ulimit -s unlimited` becomes `ulimit -s unlimited 2>/dev/null \|\| ulimit -s "$(ulimit -Hs)"` | build script |
| M2 | no file | every OCaml compile uses `OCAMLFIND_COMMANDS="ocamlopt=ocamlopt.byte"` and `OCAMLRUNPARAM=l=1G` | build setting |
| M3 | pipeline/run_tests.sh line 65 | use `/usr/bin/time` only if it accepts `-f` (GNU time): `if /usr/bin/time -f %e -o /dev/null true 2>/dev/null; then ...` | test runner script |
| M4 | pipeline/run_tests.sh line 286 | `sed -i` becomes `sed -i.bak ... && rm -f ....bak` | test runner script |
| M5 | no Rocq4All file: a Python start-up file (`sitecustomize.py`) loaded only during the test run | a stack-limit request that macOS refuses is recorded and ignored instead of crashing the test | test environment |
| GNU timeout | no file | Homebrew coreutils' `gtimeout` given to the tests as `timeout` | installed tool |

**Why each is needed:**
- **M1:** macOS refuses an unlimited stack, and `build.sh` runs under `set -euo pipefail`, so it stopped at that line. The new line is the fallback Rocq4All already uses in `pipeline/Makefile` (lines 84, 87, 88 and 172).
- **M2:** see section 5.2.
- **M3 and M4:** macOS's own `time` and `sed` are the BSD versions. BSD `time` has no `-f`, and BSD `sed -i` needs a suffix.
- **M5:** see section 5.4.

Also, `build.sh` needs bash 4 features (`declare -A`, `mapfile`, `${x^}`).

### 3.4 Tested and not adopted

- **Fix 21 (not adopted):** `Sys.opaque_identity` in `numeral_candidate_tests`, in the manner of fix 20. The test still failed with it, so it was dropped (section 5.3).
- **Route B (not taken):** building with Rocq 9c3d5d4 with PR #22919 reverted (`git revert -m 1 a2bae422c`). It would have removed cause 1 at once, but it changes Rocq rather than Rocq4All and does nothing for causes 2 to 10. Arnoldo Miranda chose route A, fixing Rocq4All spot by spot, on 19 Dec 2026.

## 4. Why the build failed: the chain of causes

### 4.1 The ten causes, in the order the build met them

| # | Upstream change (merged, UTC) | What it broke in Rocq4All | Upstream fix Rocq4All lacks | Remedy here |
|---|---|---|---|---|
| 1 | Rocq PR #22919 "Find inlining hints by walking the modtype structure instead of delta resolver" (27 Nov 2026, 15:36) | `destruct` without names now names the pieces of `LevelExpr.t` `t0`, `t1` instead of `p`, `p0`; 10 proof lines use the old names | MetaRocq ee07172a (26 Nov 2026, Gaëtan Gilbert), "More explicit name generation in some destructs": the same 10 lines | fixes 1 to 10 |
| 2 | Rocq PR #22643 "Add unification universe levels ℓi" (30 Nov 2026, 10:00) | OCaml plugin: `UState.Monomorphic_entry` now takes 2 arguments (`plugin_core.ml` line 291) | MetaRocq 01861c0f (18 Nov 2026, Matthieu Sozeau) | OCaml patch |
| 3 | Rocq PR #22881 (1 Dec 2026, 07:38) | OCaml plugin: `Global.constant_of_delta_kn` removed (`denoter.ml` line 112) | MetaRocq 4ef1bd81 (25 Nov 2026, Gaëtan Gilbert) | OCaml patch |
| 4 | Rocq PR #22960 (2 Dec 2026, 12:44) | OCaml plugin: the caller now chooses scheme polymorphism | MetaRocq 560e18c6 (2 Dec 2026, Pierre-Marie Pédrot) | OCaml patch |
| 5 | Rocq PR #22509 (6 Nov 2026): raw universe names print as `Foo:123`, not `Foo.123` | plugin crash `Anomaly "Uncaught exception Failure("int_of_string")"` at `MetaRocq Run`, `safechecker/theories/nested-checker/PCUICNativeTypingData.v` line 560 | MetaRocq dd98398d (21 Sep 2026, Gaëtan Gilbert), `constr_denoter.ml` | OCaml patch |
| 6 | Equations PR #645 "equations-on-corelib" (12 Dec 2026, merge c3c7ea9): Equations no longer loads Stdlib's `Vector` | `Vector.t` not found: `template/theories/QuoteTests.v` line 35, `export/theories/ExportTests.v` line 213 | MetaRocq 0325aaf6 (12 Dec 2026, Matthieu Sozeau), "Compatibility with Equations on Corelib" | fixes 11, 12 |
| 7 | Rocq PR #22711 "[parsing] Remove the recovery mechanism" (8 Dec 2026, 21:19, Pierre Roux; deprecated since 9.2 with warning `level-tolerance`) | `assert (S k <=? i = false)` no longer parses (`<=?` and `=` are both at level 70, with no associativity): `TemplateLNSpineSubstitution.v` line 39 | none needed upstream | fix 13 |
| 8 | Equations PR #645 (as in 6): `From Equations Require Import Equations` now also exports `Equations.Prop.Relations`, with its own `ltof` and `well_founded_ltof` | out of memory: `PCUICSafeConversionHeadProgress.v` lines 747 and 748 | none (Rocq4All's own file) | fixes 14, 15 |
| 9 | Equations PR #645 (as in 6): the same module has its own `clos_trans` | `Unable to unify "Acc (Relation_Operators.clos_trans ?A ?R) ?x"` with the lemma's `clos_trans`: `TemplateNestedPositivityTermination.v` line 2462 | none (Rocq4All's own file) | fixes 16 to 19 |
| 10 | none: a Rocq4All test against the OCaml compiler | `prototype/fast-checker/cache_tests.ml` line 285, `assert (a != b)`, fails | none | fix 20 |

**How MetaRocq got its fixes.**
- Rocq's CI builds MetaRocq (`dev/ci/ci-basic-overlay.sh`: project metarocq, branch main).
- A Rocq pull request that breaks MetaRocq comes with an "overlay" pointing to the MetaRocq fix. Examples: `dev/ci/user-overlays/22919-SkySkimmer-fix-lost-inl.sh`, `22643-mattam82-univ-level-unif.sh`, `22881-SkySkimmer-decl-aliasing.sh`.
- Rocq4All split from MetaRocq at merge base 9e810007d (9 Jul 2025). Since then Rocq4All has 2,080 commits of its own and MetaRocq 377, none merged across.

### 4.2 The causes in detail

**Cause 1: automatically generated names (fixes 1 to 10).**
- **Where:** the lemma `fold_union_add`, `common/theories/Universes.v` lines 560 to 562. These lines are the same at ec85116ee, the commit the 17 Dec benchmark report used:

  ```
      destruct to_nonempty_list.
      destruct to_nonempty_list.
      rw fold_right_map (fold_right_map _ _ (f p0)).
  ```

- **The error with Rocq 9c3d5d4:** `File "./theories/Universes.v", line 562, characters 45-47: Error: The variable p0 was not found in the current environment.`
- **Search by date** (log "Step 3 - version search log 18 Dec 2026_v2.txt"):
  - Rocq of 23 and 26 Nov 2026 compiles it; Rocq of 27, 28 and 30 Nov does not.
  - Stdlib and Equations are identical in the last good row and the first bad row.
- **Proof states with `Show.`** (log "Step 3 - diagnostic log 18 Dec 2026_v5.txt"):
  - just before the merge of PR #22919 (Rocq 7eca5e573), the pieces are `p : Level.t × nat` and `p0 : Level.t × nat`;
  - at the merge (a2bae422c), they are `t0 : LevelExpr.t` and `t1 : LevelExpr.t`.
- **Why:** before the PR, Rocq showed `LevelExpr.t` unfolded as a pair, and `destruct` names a pair's piece `p`. After it, the type stays folded and its own name `t` is taken, so the pieces become `t0`, `t1`. Rocq's `Set Mangle Names` option exists to detect this kind of dependence.
- **The fixes:**
  - **What they do:** fixes 1 to 10 name the pieces exactly as the proofs expect, so the later lines see the same names under any Rocq version.
  - **How fixes 7, 8 and 10 (and fix 12) were found:** they were predicted by a scan of d20242d, then confirmed by the build. The scan found 18 places that split `to_nonempty_list` without names, 8 of which later use the old names, plus 2 clause splits in `Deciders.v`.
  - **Cross-check:** the 10 lines are the same 10 lines MetaRocq commit ee07172a changes.

**Causes 2 to 5: the OCaml plugin.**
- **Where the build stopped:** build round 19 Dec 2026 0034 stopped in `template/src` with two errors:
  - `Error: Unbound value Global.constant_of_delta_kn` (`denoter.ml` line 112);
  - `Error: The constructor UState.Monomorphic_entry expects 2 argument(s), but is applied here to 1 argument(s)` (`plugin_core.ml` line 291).
- **What fixed them:** the OCaml patch of section 3.1.
- **Why earlier dates also failed:** the `int_of_string` anomaly (cause 5) explains the failure seen earlier with the 26 Nov 2026 tools. PR #22509 was merged on 6 Nov, so every Rocq from 6 Nov onward crashes Rocq4All's plugin at that line unless `constr_denoter.ml` is updated.

**Cause 8: out of memory from two `ltof`s (fixes 14, 15).**
- **The symptom:** `PCUICSafeConversionHeadProgress.v` was killed for lack of memory in three rounds.
- **The measurement:** compiled alone with `-time` and a 40 GiB cap (memory diagnosis 19 Dec 2026 1330), the first 821 steps, to line 746, took 31 seconds. Then the final step of theorem `guarded_head_step_progress`,

  ```
    exact (head_step_fix_progress Γ t
      (Acc_intro_generator 1000 (well_founded_ltof term size) t) guards T typed v step coverage computed).
  ```

  ran for 7.5 minutes, with memory rising steadily to 37.6 GiB, until `Fatal error: out of memory`. (Line 734 of the file says `Local Opaque Acc_intro_generator.`)
- **The experiment** (19 Dec 2026 1408): three test copies of lines 1 to 746 plus one variant, each under `Timeout 90`.
  - Printing the goal with `Set Printing All` shows two different `ltof`s. The hypothesis `computed` (built in `PCUICSafeConversionView.v`) uses `Wf_nat.ltof` and `Wf_nat.well_founded_ltof`. The term written on lines 747 and 748 uses the plain names, which in this file now mean the copies in `Equations.Prop.Relations`.
  - The two `well_founded_ltof` are opaque proofs and cannot be matched, so Rocq unfolds `Acc_intro_generator 1000`, whose expansion does not end.
  - `pose` of the term, and `with_strategy opaque [Acc_intro_generator] exact ...`, both time out on the word `computed`.
  - `refine (head_step_fix_progress Γ t _ guards T typed v step coverage computed)` closes the goal in under 15 seconds.
- **The fix:** fixes 14 and 15 make that change. With them the file compiles alone in seconds (round 1429).

**Cause 9: two `clos_trans`s (fixes 16 to 19).**
- **The failure:** in `TemplateNestedPositivityTermination.v`, line 2462 `now apply Acc_clos_trans.` fails.
- **Why:** Stdlib's lemma is about Stdlib's `Relation_Operators.clos_trans`. But the lemma `nested_typed_frontier_inspection_path` (lines 2424 to 2435) is stated with plain `clos_trans`, which in this file now means the copy in `Equations.Prop.Relations`.
- **A sign of the intended meaning:** the same file already writes `Relation_Operators.clos_trans` in full at lines 1722 to 1818.
- **The fixes:** fixes 16 to 19 write it in full in this lemma and qualify the constructors its proof uses.

**Cause 10: a test that depends on the OCaml compiler (fix 20).**
- **The test:** `test_translation_names` in `prototype/fast-checker/cache_tests.ml` builds the same name twice and requires two distinct objects:

  ```ocaml
    let name () = [LeanQuotient.NStr (Byte_string.of_string "same")] in
    let a = name () and b = name () in
    ...
    assert (a != b);          (* line 285 *)
  ```

- **Why it fails:** with OCaml 4.14.2 and flambda, `name ()` is built only from constants, so the compiler makes it once and returns the same object. The assert fails (round 1506).
- **The check** (19 Dec 2026 1541), with Rocq4All's own `pipeline/byte_string.ml` and these lines:

  | Compiled | Result |
  |---|---|
  | default flags | `a == b` (same object) |
  | `-Oclassic` | `a != b` |
  | with fix 20 | `a != b` |

- **The fix:** fix 20 builds the string at run time (`Sys.opaque_identity "same"`), which is what the test intends. Only the test changes. Section 5.3 shows the same compiler behavior in six more tests.

### 4.3 Consequence for reproducibility

- With the tools of any single date from 6 Nov 2026 on, d20242d does not build unchanged:
  - from 6 to 26 Nov, the proofs of cause 1 compile but the plugin crashes (cause 5);
  - from 30 Nov, the plugin does not compile (causes 2 to 4);
  - from 12 Dec, Equations adds causes 6, 8 and 9.
- So the Rocq that built the checker for the 17 Dec 2026 GRH (Generalized Riemann Hypothesis) benchmark was one of three things, and the benchmark report does not say which:
  - older than 6 Nov 2026;
  - used with changes that are not in the repository;
  - used with compiled files left from earlier builds.
- The checker fingerprints in section 5.1 are not expected to equal the benchmark report's (`eedff4ef...`): the tools and the 20 changes differ.

## 5. Results

Verification was done at the levels below. Levels 1, 2, 3 and 5 were done in both environments. Levels 4 and 6 are not done yet.

| Level | What it shows | Linux container | Native macOS |
|---|---|---|---|
| 1. Build result | the build ends with `BUILD PASSED` and its own tests pass | done | done |
| 2. Clean rebuild | the build works from a fresh, unmodified clone | done (20 Dec 2026): new empty volume, fresh clone confirmed clean, the 20 fixes and the patch, `BUILD PASSED` on the first pass; **checker identical** to the first Linux build | done: fresh clone, confirmed clean |
| 3. Proof hygiene | no unfinished proofs; which axioms the main theorems rest on | done | done |
| 4. Independent proof check | Rocq's separate checker `rocqchk` rechecks the compiled proofs | not done | not done |
| 5. Behavior | the checker and Rocq4All's runtime test suite give the expected answers | done | done |
| 6. The GRH case | both checkers run on the GRH export, with a negative control | not done (Step 4) | not done |

### 5.1 Level 1: the builds

| | Linux container | Native macOS |
|---|---|---|
| Result | `BUILD PASSED` (build round 19 Dec 2026 1543) | `BUILD PASSED` (19 Dec 2026 1759) |
| Build tests (cache, GCD, typed eta, hidden arity, Lean structural guard) | 5 of 5 passed | 5 of 5 passed |
| Checker `pipeline/fast_checker.exe` | 20,564,784 bytes; Linux arm64 | 12,045,296 bytes; "Mach-O 64-bit executable arm64" |
| SHA-256 | `4b43cf8705dd0086521e691141e75bff831d4efabed4e1f796d9f8c0b6443ce7` | `1c220500cc2f8cae42e9a16f9f919ce8b166ead271b1875fd83fe5797e6d2405` |
| Time (10-core Mac) | not measured as one run | the 864 Rocq files in 45 minutes; the OCaml stage with M2 about 60 minutes (in the container, the native compiler took about 13 minutes) |

**Reproducible.** The Linux clean rebuild of 20 Dec 2026 (log "Step 7 - Linux container clean rebuild log 20 Dec 2026 1038.txt") started from a new, empty volume and a fresh clone, applied the same 20 fixes and patch (16 files changed, 104 lines added, 52 removed), and produced a checker with the same SHA-256, `4b43cf87…`, byte for byte. So the Linux result depends on nothing left over from the earlier rounds, and anyone with the same tools image, commit and changes gets the same checker.

**How we know the clean rebuild worked, not only that it finished.**
- **Its own tests passed.** Rocq4All's build runs five test programs on the checker it has just built. In the clean rebuild's log all five report success, word for word:
  - "Fast checker cache tests passed"
  - "Fast checker GCD tests passed"
  - "Fast checker typed eta tests passed"
  - "PASS hidden arity, wrong index count and ill-typed erased argument"
  - "PASS Lean structural guard in 1 mode(s)"

  There was no failing test program (no OCaml "Fatal error: exception" and no Python traceback anywhere in the log), and no Rocq error.
- **The earlier behavior test of this checker applies to it unchanged.** The fast checker `pipeline/fast_checker.exe` is byte-identical to the one tested on 19 Dec 2026 (section 5.4), which gave 57 of 57 expected verdicts on Rocq4All's 67 Lean test files. An identical file behaves identically, so that result holds for the clean rebuild's checker without rerunning it. (Rocq4All's runtime test suite of section 5.4 tests other programs, the safe checker `checker.exe` and the test programs, which the fast-checker build does not produce; it was not rerun on the clean tree.)
- **The proof checks of section 5.3** were made on a tree built from the same sources and the same tools.

The two checkers differ because they are different kinds of program. The macOS one is built for macOS on Apple silicon, with the bytecode compiler.

### 5.2 Why macOS needs setting M2

- **The problem:**
  - on macOS the stack can be raised only to the hard limit, 65,520 KB;
  - the extracted file `pipeline/_build/Inputs.ml` (from `pipeline/Inputs.v`; 7,400,920 bytes, 104,740 lines) overflows that stack in the native OCaml compiler: `Fatal error: exception Stack overflow` after 2 min 30 s (stack diagnosis 19 Dec 2026 1729).
- **The remedy:** `ocamlopt.byte` is the same OCaml compiler in bytecode form. Its stack lives in ordinary memory, and it compiled `Inputs.ml` in 15 min 16 s, at a 5.71 GB peak.
- **Comparison of the two compilers on one small file** (`byte_string.ml`):
  - the machine code (`.o`) and the interface (`.cmi`) are identical;
  - the optimization data file (`.cmx`) differs in byte layout, and the only difference `ocamlobjinfo` shows is the line `CRC of implementation` (a checksum of the stored optimization data).
- **Consistency:** M2 compiles every file of the build with the bytecode compiler, so all of them are consistent with one another.

### 5.3 Level 3: proof hygiene

Results are identical in both environments: Linux run 19 Dec 2026 1929, macOS run 19 Dec 2026 2220.

| Check | Result |
|---|---|
| Rocq4All's `checktodos.sh` (unfinished proofs) | PASS: "No admitted proofs found" |
| `Print Assumptions check_template_kernel_environment_sound` | 34 axioms |
| `Print Assumptions run_template_kernel_environment_uniform_sound` | 34 axioms |
| `Print Assumptions check_template_kernel_environment_criterion_sound` | 34 axioms |
| `Print Assumptions structural_guard_checker_correct` | 33 axioms |
| Top-level `Axiom`, `Parameter` and `Conjecture` lines in the `.v` files | 110, for information (listed in the logs) |
| Rocq4All's `checkclosure.py` (statements proved somewhere but assumed elsewhere) | exit 1, a 549-line report: Rocq4All's own to-do list, for information |
| Rocq4All's `tools/check-build-coverage.py --built` | exit 1, as expected: we built the fast-checker target, not `make all` |

**What the axioms are:**
- **The 33:** declarations about Rocq's built-in machine integers, floating-point numbers and strings. They are the primitive types and operations (for example `PrimInt63.sub`, `PrimFloat.div`, `PrimString.get`) and the specification axioms Rocq's library states for them (for example `Uint63Axioms.eqb_correct`, `PrimStringAxioms.compare_spec`).
- **The 34th,** for the three soundness theorems, is `ProofIrrelevance.proof_irrelevance`.

### 5.4 Level 5: behavior

**The fast checker on Rocq4All's Lean test files.**
- **What was run:** 67 files, from `pipeline/fixtures/lean`, its `oracle` folder and its `crafted` folder. The expected verdicts of the crafted files come from Rocq4All's manifest, which gives the verdicts of the safe checker (`checker.exe`).
- **Linux and macOS:** the expected verdict in 57 of 57 cases with one. The verdicts of all 67 files are identical between the two systems (file-by-file comparison of "Step 7 - fast checker verdicts Linux container 19 Dec 2026 1929.tsv" and "... native macOS 19 Dec 2026 2220.tsv").
- **The 10 files with no stated expected verdict:** 9 ACCEPT; `QuotProp32` gives DECLINED.

**Rocq4All's runtime test suite.**
- **What it is:** the `test:` rule of `pipeline/Makefile`, 33 commands at d20242d. It includes `run_tests.sh`, the safe checker's accept/reject suite.
- **How it was run:** `make test` stops at the first failure, so each command was run alone.
- **The comparison:** to separate compiler effects from checker behavior, the same 33 commands were also run with the test programs (and `checker.exe`) rebuilt by OCaml 4.14.2 **without** flambda, in a copy of the built tree.
  - No Rocq file was recompiled. The extracted code is the same, and only the OCaml compiler differs.
  - The Rocq runtime was pinned to the same commit.
  - `run_tests.sh` took `rocq` and `ocamlfind` from the original switch, because its worker tests compile Rocq files and extracted OCaml code.

| Test programs compiled | Linux container | Native macOS |
|---|---|---|
| without flambda | **33 of 33** (run 19 Dec 2026 2121) | **31 of 33** (run 2220): the 2 failures are the memory cap below |
| with flambda (the real builds) | 22 of the first 28 commands (the last 5 were not run with flambda on Linux) | 25 of 33: the 6 flambda failures plus the 2 memory-cap failures |

**Finding 1: six tests assume a compiler without flambda.**
- **Which tests:**
  - `numeral_candidate_tests`;
  - `lean_name_key_tests`, in 3 variants (plain, `ROCQ4ALL_LEAN_NAMES=1`, `ROCQ4ALL_LEAN_NAMES=check`);
  - `context_prefix_tests` (`Failure("context prefix sharing")`);
  - `context_evidence_tests` (`Failure("context evidence test")`).
- **The evidence:** they fail when the test programs are compiled with flambda and pass without it, on both systems. On Linux they passed without flambda in three separate runs (19 Dec 2026 2011, 2047 and 2121).
- **What they test:** memory identity and memory release, that is, whether two values are distinct objects and whether a cache lets go of them. As with fix 20, flambda makes values built from constants into a single permanent object. That changes the answers to those questions, not the checker's verdicts.
- **Two checks that ruled out other explanations:**
  - **A patch in the manner of fix 20** (fix 21, `Sys.opaque_identity` in `numeral_candidate_tests`) did not make it pass. Neither did `-Oclassic`, which reduces inlining but does not stop flambda's constant lifting.
  - **A retention probe** (19 Dec 2026 1947) checked whether the numeral cache keeps values alive. Prepared as the suite prepares its tests, the probe's values were collected in all 5 cases, so the cache does not leak.
- **Rocq4All's own CI never shows this:**
  - `.github/workflows/build.yml` line 40 sets `ocaml_version: '4.14-flambda'`, the same compiler type used here;
  - its command, `make ci` (Makefile line 167), builds and checks coverage but never runs `make -C pipeline test`;
  - the six tests were added on 17 Nov 2026 (`numeral_candidate_tests`, `lean_name_key_tests`) and 23 Nov 2026 (`context_prefix_tests`, `context_evidence_tests`), after the workflow's last successful run on 23 Oct 2026.

**Finding 2: on macOS the Python test code cannot set the limits it asks for.** A probe at the start of the macOS run of 19 Dec 2026 2220 found the following. Homebrew Python 3.15.3 was used, with the stack already raised to the hard limit.
- **What Python reports:** `getrlimit(RLIMIT_STACK)` gives (67,092,480 bytes, 67,092,480 bytes), that is, 65,520 KB.
- **The request macOS refuses:** `setrlimit(RLIMIT_STACK, (hard, hard))`, a request for the value already in force: "ValueError: current limit exceeds maximum limit". This is the form used by `pipeline/prepare_term_test.py` line 17 and most of the 21 places in Rocq4All's Python test code that set the stack.
- **The unlimited request:** `setrlimit(RLIMIT_STACK, (-1, -1))` was refused by Python 3.15 itself: "Cannot convert negative int". This is a Python version difference, not a macOS one. With Python 3.12.3 in the Linux container, the same calls were accepted.
- **The other unlimited form:** `setrlimit(RLIMIT_STACK, (RLIM_INFINITY, RLIM_INFINITY))` was refused: "not allowed to raise maximum limit".

**M5 (section 3.3)** turns a refused stack request into "keep the current stack" and records it. During the run it absorbed 50 refused requests, from 17 test scripts, and every affected test then passed.

**Finding 3: macOS refuses a memory cap, and 2 tests stop on it.**
- **The memory cap:** `resource.setrlimit(resource.RLIMIT_AS, ...)`, set in a function Python runs just before starting the checker (`preexec_fn`).
- **The two failures,** with and without flambda alike:
  - **The `run_tests.sh` subtest "verified arithmetic: real Lean and adversarial bodies".** Its `preexec_fn` (`tools/lean-template-import/tests/test_verified_arithmetic.py` lines 23 to 26) sets only that memory cap, at 2 GiB, for the case `cheap_shared_head`. Python reported "Exception occurred in preexec_fn". All arithmetic cases before it gave their expected ACCEPT or REJECT, and the subtest stopped there.
  - **`tools/tests/test_downstream_arena.py`.** It stops the same way. Its `preexec_fn` (`tools/downstream-arena/arena.py` lines 101 to 108) sets the stack and then the same memory cap. Python hides which call failed. Given the arithmetic case, the memory cap is the likely cause, but this has not been confirmed separately.
- **What it means:** the checker gave no wrong answer. On macOS the test harness cannot apply its memory cap, so the property "stays under 2 GiB" is not tested there.

**Finding 4: two test inputs are outside the fast-checker target.** `pipeline/NatLitNative.v` (13 lines) and `pipeline/NatLitRef.v` (16 lines) are needed only by `natlit_tests`.
- **On macOS:** when the suite was first run in the macOS tree (run 2201), building its test programs would have compiled them, so they were missing or out of date there. They were allowed to compile in run 2220, and no other Rocq file was compiled by the suite.
- **In the Linux tree:** nothing needed compiling.
- **What it means:** this is a note on build targets, not a failure.

## 6. Questions and recommendations

### 6.1 Questions for the authors

1. **Which Rocq, Stdlib and Equations commits built the checker for the 17 Dec 2026 benchmark?** And does d20242d build from a clean checkout (`git clean -xfd`) with them?
2. **Which OCaml do you run the runtime suite with?** In particular, with or without flambda?
3. **Is macOS meant to be supported?** That covers both the build and the test suite.

### 6.2 Recommendations

1. **Pin the tools.** Record the Rocq, Stdlib, Equations and micromega-plugin commits, and the OCaml variant, that each release and each benchmark used, in the repository and in each benchmark report.
   - The README asks only for "Rocq from the `master` branch, with OCaml 4.14" and Equations "from its `main` branch".
   - The 17 Dec 2026 benchmark report (`tools/benchmarks/unified-fast-20261217/README.md`) gives only "Rocq 9.4+alpha", which covers every development commit since the 9.3 branch.
2. **List Stdlib as a dependency.**
   - Rocq4All's first files import it (`From Stdlib Require Import Utf8 List Arith Lia` in `utils`).
   - Without it the build stops at once: `Cannot find a physical path bound to logical path ... with prefix Stdlib.` (log "Step 3 - build log 18 Dec 2026_v2.txt").
3. **Build clean on every commit.**
   - The workflow "Rocq4All CI" is marked on GitHub as "This workflow was disabled manually", with its last successful run on 23 Oct 2026 (github.com/MetaRocq/Rocq4All/actions, read 18 Dec 2026).
   - Re-enable it from a fresh checkout against the pinned tools, and ideally against Rocq's nightly, so breaks show the day they happen.
4. **Run the runtime suite in CI** (`make -C pipeline test`), with the same OCaml variant you use. Under the CI's own `4.14-flambda`, six of its tests fail (section 5.4, finding 1). Either state that the suite needs an OCaml without flambda, or make those tests independent of it, as fix 20 does for `cache_tests.ml`.
5. **Ask to be added to Rocq's CI,** as MetaRocq is, so Rocq developers send overlays for Rocq4All too. Or port MetaRocq's "Adapt to" commits as they appear.
6. **Make proofs independent of generated names.** Name the pieces in `destruct` and `intros`, and check with Rocq's `Set Mangle Names`.
7. **Qualify names that Equations now also defines** where Stdlib's are meant: `ltof`, `well_founded_ltof`, `clos_trans` and its constructors.
8. **Make the build and the tests portable to macOS,** if macOS is meant to be supported:
   - the `ulimit` fallback in `build.sh` (M1), and bash 4 as a stated requirement;
   - a stated stack need for the OCaml build, or `Inputs.v`'s extraction split into smaller files (M2);
   - GNU `time` and `sed` assumptions in `run_tests.sh` (M3, M4), and GNU `timeout`;
   - stack requests in the Python tests that tolerate refusal, without `-1`, which Python 3.15 rejects;
   - memory caps that are skipped where `RLIMIT_AS` is not available.

## 7. Appendices

### A. How to repeat the verification

All scripts are in the folder "Rocq4All GRH check 18 Dec 2026" and are run from Terminal on the Mac. Each prints progress every 30 seconds and writes a dated log next to itself.

| Environment | Script | What it runs | Time |
|---|---|---|---|
| Linux container | "Step 7 - verify the Linux container build 19 Dec 2026_v1.sh" (with "Step 7 - verification core 19 Dec 2026_v1.sh") | level 3 checks, the suite's own `make test`, the fast checker on the 67 Lean test files | not recorded |
| Linux container | "Step 7 - Linux non-flambda test comparison 19 Dec 2026_v3.sh" | all 33 suite commands, test programs compiled without flambda; the build volume is mounted read-only | about 25 min |
| Native macOS | "Step 7 - verify the native macOS build 19 Dec 2026_v3.sh" (with the core, "Step 7 - native macOS runtime suite one by one 19 Dec 2026_v2.sh" and "Step 7 - native macOS stack shim M5 19 Dec 2026_v1.py") | the stack probe; M1, M3 and M4; level 3; the fast checker; all 33 suite commands with flambda (the real build), then without flambda (in a copy, removed afterward) | about 1 hour |

**What success looks like:**
- level 3 as in section 5.3;
- 57 of 57 fast-checker verdicts;
- in the suite, every command passing except those explained in section 5.4.

On macOS, Homebrew bash, GNU make and coreutils must be installed.

### B. Logs behind each result

| Result | Log or file |
|---|---|
| Linux build passed | build round 19 Dec 2026 1543 |
| Linux clean rebuild, identical checker | "Step 7 - Linux container clean rebuild log 20 Dec 2026 1038.txt" |
| macOS build passed | "Step 6 - macOS build log 19 Dec 2026 1759.txt" |
| Environments | "Step 6 - environment record 19 Dec 2026 1922.md" |
| Linux level 3 and fast checker | "Step 7 - verification log Linux container 19 Dec 2026 1929.txt" and its report |
| Six flambda tests: numeral check, retention probe | "Step 7 - numeral cache test check log 19 Dec 2026 1941.txt", "Step 7 - retention probe log 19 Dec 2026 1947.txt" |
| Linux without flambda | "Step 7 - non-flambda test comparison log 19 Dec 2026 2011.txt" and "... 2047.txt" (the first 28 commands), "Step 7 - Linux non-flambda test comparison log 19 Dec 2026 2121.txt" (all 33) |
| macOS verification | "Step 7 - verification log native macOS 19 Dec 2026 2220.txt" and its report (2201: the first attempt, stopped before the suite) |
| Fix lists and patch | "Step 3 - fix list for Rocq4All d20242d 19 Dec 2026_v11.tsv", "Step 6 - macOS fix list for Rocq4All d20242d 19 Dec 2026_v3.tsv", "Step 3 - OCaml port from MetaRocq for Rocq4All d20242d 19 Dec 2026_v2.diff" |

### C. What was not done

- No `rocqchk` run (level 4).
- No checker run on the GRH export yet (Step 4, level 6), with either checker.
- Nothing was sent to the authors or to Galilei Labs, and nothing was posted anywhere.
