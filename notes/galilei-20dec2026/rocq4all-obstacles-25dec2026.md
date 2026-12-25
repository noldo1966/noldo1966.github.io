# Rocq4All safe checker on the GRH Lean export: the fourth and fifth obstacles, two declarations that do not finish

Arnoldo Miranda, 25 December 2026. Written with Claude (Anthropic) as assistant. These notes continue the findings of 23 December 2026 (version 8); nothing has been sent to the Rocq4All authors yet.

Version checked: Rocq4All d20242d, safe checker built in the project's Docker image (SHA-256 5444bc95ea12a1481742a56c41e2253fffacc4363550a434a5556005e3b23a3b), with the settings of our earlier note (OCAMLRUNPARAM=o=120,s=32M, compact matcher, carried index, stack unlimited, one pinned CPU). Linux container (Colima on macOS); also macOS native.

In short. Neither obstacle is a wrong answer: in both, the safe checker accepts nothing false and rejects nothing true; it simply does not finish a declaration that the fast checker finishes in a fraction of a second. The fourth (bernoulli 4 = -1/30) is evaluation without sharing. The fifth (AddChar.FiniteField.primitiveChar) is a comparison of two equal types, one written with let variables and one with their values, that the safe checker answers by unfolding the outer definition first, and that leads it into the construction of the complex numbers.

# Part I. The fourth obstacle: bernoulli 4 = -1/30

## 1. What stalls (fourth obstacle)

On the GRH export, with fixF_eq assumed (our second obstacle), the safe checker accepts 65,415 of 65,641 declarations and then does not finish the next one:

  _private.Mathlib.NumberTheory.ModularForms.LevelOne.DimensionFormula.0.ModularForm.E₄_qExpansion_coeff_one._proof_1_1

This is the statement bernoulli 4 = -1/30, proved by `decide +kernel`: its proof is of_decide_eq_true applied to Eq.refl true, so a checker must evaluate `decide (bernoulli 4 = -1/30)` to `true`.

- Linux: it ran at least 3,312 s (55 minutes) with memory flat at 1.18 GiB, until our 90-minute limit stopped the run.
- macOS native: at least 900 s, the same.
- The fast checker accepts it: in a cut-down file holding only this declaration and what it depends on (2,499 records), the fast checker takes 0.05 to 0.13 s for it. The safe checker had not finished it after 600 s, in every run below.

## 2. What we measured

To measure without changing what the checker decides, we rebuilt the safe checker from the built tree with the Makefile's own commands. An unchanged control copy, relinked and then recompiled, gave 5444bc95... byte for byte each time. We then added counters to a second copy only: lines added to pipeline/ln_argument_memo.ml and, for the last count, the evaluator wrapped in a labelling function at 7 lines of the extracted TemplateLNSameHeadShortcut.ml. No answer, key, limit or control flow was changed. Each run stopped 600 s into the declaration.

- Stacks (gdb, four snapshots): a cycle of OracleWhnfEvaluator.interpret, TemplateLNSameHeadShortcut.guarded_step, guarded_rule_cached, Ln_argument_memo.compute and share_exact, repeated about 80 times on a stack of 2,200 to 3,200 frames. The depth does not grow.
- The Exact memo (fuel below 4096): about 600 million lookups in 600 s, 0.2% hits. Of the misses, 89% were a (context, term) pair already computed at another remaining fuel, and 11% one already computed at the same fuel but not stored, because the table had reached its 65,536-entry limit.
- No new evaluator was started during the declaration. The conversion entered an evaluator 7,906 times between our last report before the declaration started and about 23 s into it, and never after that.
- Who asked: 97.7% of the misses were requests from whnf_step, inside guarded_step, for the weak head form of a subterm. The natural-number rule accounts for 2.3%; the comparison inside a dependent match (case_reply, guard_compare) for none.
- What was asked for, by the head of the term: unfolded definition bodies and constructors (about half), then numerals (OfNat.ofNat, instOfNatNat, literals), the natural-to-rational cast chain (Nat.cast, NatCast.natCast, Rat.instNatCast, Rat.ofInt, Rat.den), instance projections (HAdd, Add, HMul, HSub, HMod), and the recursion's control flow (Bool.rec, PSigma.rec, dite, Decidable.decide). Terms headed by Rat.add, Rat.sub, Rat.mul, Rat.inv and Rat.div together were only 0.13% of the lookups, about 770 lookups per rational operation.
- Two variants, run only to test the reading, not proposed as changes: an Exact limit of 8,388,608 instead of 65,536 raised the hits to 44% and memory to 42 GiB, then stopped progressing; sending every evaluator to the Deep table gave 4.5 billion lookups at 43% hits in 900 s. Neither finished the declaration.

## 3. What the source says (d20242d)

- TemplateConversionPartial.v, whnf_step (lines 352 to 389): one step, then call_whnf on the result. Beta (line 309) and let (line 357) substitute the term without evaluating it.
- TemplateLNSameHeadShortcut.v: guarded_rule_cached is the only caller of share_evaluation, which is the identity in Rocq (line 145) and is replaced at extraction by pipeline/ln_argument_memo.ml.
- ln_argument_memo.ml: the Exact table's key includes the remaining fuel (its comment: "The evaluator can visit one term at many budgets"), and the table stops taking entries at 65,536. docs/nat-whnf-rule.md section 9.10 explains why the fuel must be in that key: share_exact also stores failed probes.

## 4. Our reading

The evaluator does not share evaluated results: the same subterms (casts, numerals, instance projections, unfolded bodies) are brought to weak head form again each time the reduction needs them. That is call-by-name evaluation. The memo is the only sharing, and for this computation it cannot serve: entries are keyed by the remaining fuel, so the same subterm reached with another budget is a miss, and the table is full early. The fuel bounds the depth of the computation, not the total work. We have not measured whether each repeated term is a copy made by substitution or the same subterm reached along another path; either way the result is computed again.

## 5. What we did not do

We did not change the checker that was benchmarked, its rules, or any proof. The counting copies and the two variants were built separately, kept apart from rocq4all-work, and only measured. We did not try to fix this.

## 6. Possible directions (ours, for discussion)

- Sharing of evaluated results inside the verified evaluator (call-by-need, or an environment machine with shared closures), with its correctness proved against the present evaluator.
- A memo key without the fuel for answers that succeeded, keeping the fuel only for failed probes (the Deep table already records the fuel used with each answer).
- We have not yet checked whether main after d20242d (e63fe9e) or the branch fully-annotated-syntax, whose README describes a work budget shared across each declaration, changes this. We plan to.

# Part II. The fifth obstacle: AddChar.FiniteField.primitiveChar

## 7. What stalls

With the fourth obstacle and 20 other theorems made axioms (21 in all: g2_g3_eq_eisenstein of obstacle 1, WellFounded.fixF_eq of obstacle 2, and 19 theorems whose proofs contain a computation that our scan of the export rated high risk (5) or medium risk (14); Appendix B.1), we ran the safe checker on the full GRH export:

- It accepted 75,982 declarations in a row (36.2% of the export's 210,114 items; before this, the furthest it had reached on the full export was 7,086).
- The next one, AddChar.FiniteField.primitiveChar, ran 7,251 s (2 hours) without finishing; memory was flat at 27.8 GiB. The fast checker takes 0.0025 s for it.
- It reproduces on the declaration's own closure (200 MB, 35,898 declarations): the safe checker accepts the 36,000 items before it in about 9 minutes and then does not finish primitiveChar (stopped at 1,205 s); the fast checker accepts the whole file in 55 s, primitiveChar in 0.004 s.

primitiveChar is a definition, not a theorem, so it cannot be assumed the way the 21 theorems were. Nothing numeric is computed in it: F and F' are arbitrary fields. Its body is a chain of lets: p := ringChar F; pp := Nat.toPNat p _; hp₂; ψ := AddChar.primitiveZModChar pp F' _ _; ψ' := the composition of ψ with the trace map Algebra.trace from F to ZMod p, an additive character into CyclotomicField (PNat.val (PrimitiveAddChar.n ψ)) F'; hψ', a proof about ψ'; and the result AddChar.PrimitiveAddChar.mk ... ψ' _.

## 8. What we measured

The same rebuild procedure as for Part I: every counting or tracing copy was rebuilt from the built tree beside an unchanged control copy, which gave 5444bc95... byte for byte every time; only lines were added, to pipeline/ln_inner_memo.ml (or, for the first count, ln_argument_memo.ml), never changing an answer, a key, a limit or the control flow.

- Not the fourth obstacle's mechanism: during primitiveChar the evaluator's argument memo had at most 131,071 lookups in 600 s (432 million during bernoulli 4). Two stack snapshots were in the kernel's own conversion and head reduction (TemplateLNKernelConversion, TemplateLNKernelSubstitution), not in OracleWhnfEvaluator.
- Volume: 34.7 million requests to the kernel's comparison and head reduction in 581 s, about 60,000 a second, steady; the mix of the most frequent requests is the same to the first decimal at 11 s and at 581 s. Their answer cache (Ln_inner_memo) could look up 72.2% of the requests and answered 2.3%.
- What is reduced: the construction of Mathlib's real and complex numbers (CauSeq.Completion.Cauchy, Real.wrapped, Complex.re, Complex.im), quotients (Quot.lift, Setoid.r), Classical.choice, and finite sets (Multiset, List.filter).
- Why those can appear at all, from the export: of the 51 constants in primitiveChar's body, only CyclotomicField, CyclotomicField.instField and AddChar.primitiveZModChar lead to Complex.re by unfolding definitions, all through Polynomial.cyclotomic (Mathlib defines it from the complex cyclotomic polynomial: "if h : n = 0 then 1 else Polynomial.map (Int.castRingHom R) ⋯.choose").
- Expected against supplied types in the body, from the export: 160 pairs; 14 written differently; 6 still different once each let variable is replaced by its value (instance chains on F, ZMod p against ZMod (PNat.val pp), a CharP statement). None of these involves CyclotomicField.

## 9. The root comparison

A trace of primitiveChar's first 300 kernel requests (Appendix B.4) shows where it starts:

- Request 116: checking the last let, hψ'. Its declared type is a statement about the let variable ψ' (Eq (AddChar F (CyclotomicField ...)) ψ' 1). The type of its value, the auxiliary lemma primitiveChar._proof_5, is the same statement with ψ' written out (compAddMonoidHom ...) and, inside it, pp and ψ written out. Replacing the let variables by their values makes the two identical (it is one of the 8 pairs above that differ only that way).
- Requests 119 and 124: going down, both sides reach CyclotomicField (PNat.val (PrimitiveAddChar.n (ZMod (PNat.val pp)) ... ψ)) F', one with the let variables pp and ψ, the other with their values. The first difference is deep inside: Nat.toPNat (ringChar F) _ against the variable pp.
- Requests 125 to 128: the quick structural check fails, so both sides are reduced at the top: CyclotomicField itself is unfolded, to the splitting field of Polynomial.cyclotomic (a quotient of an MvPolynomial over Polynomial.SplittingFieldAux), and not the let variables in its argument.

Earlier in the trace (requests 0 to 115), 36 comparisons of the same kind (a let variable against its value, or two instance chains) are each settled in a few requests: where the difference is at the top, reducing the let variable gives its value at once.

## 10. Why it does not end

Once CyclotomicField is unfolded, a second trace (Appendix B.4) shows the rest:

1. Two copies of Polynomial.cyclotomic n F' are compared and unfolded to Polynomial.map (Int.castRingHom F') (Exists.choose ...).
2. Exists.choose reduces to Classical.choice, an axiom, so both sides are stuck, and the two stuck terms are compared argument by argument.
3. The first argument is a type: the statement that the chosen integer polynomial maps to the complex cyclotomic polynomial. The checker compares that statement in full.
4. Inside it: List.filter by structural recursion, keeping the nonzero coefficients of a complex polynomial, each test decided by Classical.choice (Classical.propDecidable); then the real and imaginary parts of the coefficients, real addition, and Cauchy sequences of rationals.
5. In 178 of 181 comparisons in that window (and 150 of 150 two minutes later), the two sides print identically three levels deep: they differ further down (the let variables), so the quick check fails at every level and both sides are reduced again.
6. The same sequence of requests appears again two minutes later, under 14 more binders (variable #15 has become #29): the work repeats one level deeper each time.

## 11. What the source says (d20242d)

- TemplateConversionPartial.v, template_partial_shortcut (lines 52 to 89): the quick check. Two terms pass if they are written identically, or equal after one surface step, or have the same shape with parts that pass. It does no reduction.
- TemplateLNKernelConversion.v, dispatch_comparison (lines 693 to 710) and comparison_in_kernel_with (lines 4597 to 4601): if the quick check fails, both sides are reduced to weak head normal form (exposure_request), and the results are compared (dispatch_residuals, line 671; compare_neutral_step, line 198), each argument pair as a new request.
- TO_REVIEW.md, note 4, "Lazy delta" (lines 2738 to 2747): "Lean compares `c a` with `c b` before unfolding `c`." In the safe checker the structural oracle "performs no reduction"; "Reduction within the base comparator does not restart the structural oracle. Full speculation would need strong normalisation, which is not assumed."
- prototype/fast-checker/fast_constant.ml, lazy_delta (from line 990): the fast checker unfolds one side at a time by definitional height and, for the same constant at the same height, compares the arguments first.
- pipeline/ln_inner_memo.ml: the answer cache matches only terms that are the same object in memory, and is emptied at 65,536 entries (line 107).

## 12. Our reading, and possible directions

The fifth obstacle follows from the design choice of note 4. Comparing CyclotomicField a F' with CyclotomicField b F', where a and b are equal once a let variable is replaced by its value, Lean and the fast checker compare a with b first and finish at once. The safe checker's quick check needs a and b written identically; when it fails, the safe checker unfolds CyclotomicField on both sides, and from there the comparison of two equal but differently written terms goes down into the construction of the complex numbers, one level deeper each time, without end in practice. The trigger is ordinary Lean output: an auxiliary lemma stated with the let values written out, checked against a let whose declared type uses the let variables.

What we did not do: we did not change the benchmarked checker, its rules or any proof, and we did not try to fix this. The counting and tracing copies were built separately and only measured.

Possible directions (ours, for discussion):
- Let the quick check, or a step before reduction, replace let variables by their values (zeta) when two terms differ only there; in this case that settles the root comparison at once.
- For two applications of the same unfoldable constant, try the arguments before unfolding (Lean's lazy delta), as note 4 discusses, with whatever bound on speculation its proof needs.
- A small test for their suite: a definition whose let variable sits inside the argument of an unfoldable type constructor (here CyclotomicField), with an auxiliary lemma stated with the value written out.

Appendix B lists every step of Part II with its files, checksums and figures; Appendix A those of Part I. The files themselves are available on request.

---

## Appendix A. Inputs, checkers and steps

### A.1 Inputs (SHA-256, first 8 hex digits)
| Input | Items | SHA-256 | What it is |
|---|---|---|---|
| Full GRH export, g2_g3_eq_eisenstein assumed | 210,114 | 78653588 | the benchmark export (5.17 GB), with the theorem of obstacle 1 made an axiom (one line) |
| Reproducer C | 65,641 | f88ec971 | export of the closure of g2_g3_eq_eisenstein, with g2_g3_eq_eisenstein and WellFounded.fixF_eq made axioms |
| Closure of _proof_1_1 | 63,063 records | 9e4c9f6b | everything _proof_1_1 depends on; with fixF_eq assumed: ca72f060 |
| Cut-down file | 2,499 records | 0bb51761 | the closure reduced to the declarations _proof_1_1 depends on (all name, level and expression lines kept) |

### A.2 Checkers
- Safe checker 5444bc95 (full: 5444bc95ea12a1481742a56c41e2253fffacc4363550a434a5556005e3b23a3b): Rocq4All d20242d, built in Docker image rocq4all-tools:16dec2026-stdlib (OCaml 4.14.2 with flambda), volume rocq4all-work. Never modified.
- macOS safe checker 8c8d73fb: the same build relinked natively with a 512 MiB stack (used in Step 20, macOS).
- Fast checker: the project's fast build, same commit.
- Counting copies, built separately in their own Docker volumes (never in rocq4all-work):

| Step | Checker | Change to the counted copy |
|---|---|---|
| 25 | ad35c5c9 | ln_argument_memo.ml: 54 lines added (counters) |
| 26 | variants a and b (checksums in the Step 26 results folder) | a: the two 65,536 limits set to 8,388,608; b: the 4096 threshold set to 0 (all evaluators to the Deep table). Test only. |
| 27b | 3ed2b7dd | Step 25's counters plus 43 lines (counts by head definition) |
| 27c | 2440a756 | ln_argument_memo.ml: 149 lines added in all; TemplateLNSameHeadShortcut.ml: 7 lines changed (each only wraps the evaluator ev in a labelling function), 1 added |

### A.3 How the counting copies were made identical to the benchmarked checker
1. Copy the built tree pipeline/_build into a new volume, twice: "control" and "counted".
2. Leave out 18 test programs (runtime_tests.ml, main_legacy.ml and 16 others) added to _build after its build had finished; compiling them shifts OCaml's label numbering for later files.
3. Compile order: read from the build itself, as the modification times of each .cmi (from .mli) and .o (from .ml) between the start of the Makefile's second pass and its end (373 .ml and 347 .mli files, no ties). Compile all files in one ocamlopt call in that order, as the Makefile does.
4. Archive order: the module order in their pipeline.cmxa (ocamlobjinfo), 371 modules. Link with the Makefile's command.
5. Run every tool with LC_ALL=C.
6. Check: the control copy, relinked and then recompiled, must give 5444bc95 byte for byte, or the script stops before building the counted copy. It did, in Steps 25 (version 6), 26, 27b and 27c.

Note: their build re-prints some .ml files with OCaml's own printer (the built ln_argument_memo.ml, 53dead23, equals ocamlc -dsource of the source file, a4c346c6), so patches were written against the built files. Their extracted modules named List and Int hide OCaml's standard ones, so added code uses Stdlib.

### A.4 Settings in every run
OCAMLRUNPARAM=o=120,s=32M; ROCQ4ALL_COMPACT_MATCHER=1; ROCQ4ALL_CARRIED_INDEX=1; ulimit -s unlimited; taskset -c 1 (one CPU); --lean --template-first. Linux container (Ubuntu 24.04.5, arm64) under Colima on a MacBook Pro (macOS 26.7.3, arm64, 64 GB).

### A.5 The steps
| Step | Question | Script | Result note | Key figures |
|---|---|---|---|---|
| 20 | Does reproducer C finish with obstacles 1 to 3 handled? | Step 20 - reproducer C to the end (Linux container; macOS native) | Step 20 - reproducer C to the end result ... _v2 | 65,415 of 65,641 accepted; discriminant_T_invariant 902 s (Linux), 800 s (macOS); _proof_1_1 at least 3,312 s (Linux), 900 s (macOS), memory flat 1.18 GiB |
| 22 | Is _proof_1_1 alone slow, and what is it? | Step 22 - fourth obstacle closure export and both checkers; decoder | Step 22 - fourth obstacle closure result and decoding | fast checker ACCEPT of the closure in 136 s; decoded: bernoulli 4 = -1/30 by decide +kernel |
| 23 | Where is the safe checker while it runs? | Step 23 - cut-down file then both checkers and gdb snapshots _v2; cut-down tool | Step 23 - gdb snapshots result and reading of the source | fast checker 0.05 to 0.13 s; safe checker over 600 s; four stacks of 2,243 to 3,192 frames; one five-function cycle |
| 25 | Does the memo recompute? | Step 25 - counting copy ... _v6; counters tool _v3 | Step 25 - counting copy result | 619.8 million lookups in 600 s; 0.2% hits; misses 89.2% other fuel, 10.8% not stored; table full at 65,536 |
| 25b | Why did an early control rebuild differ? | Step 25b - why the control rebuild differs | Step 25b - ... result | 18 late test files shift label numbering; found at runtime_tests.o |
| 26 | Do a larger table or the Deep table help? | Step 26 - two test variants; variants tool | Step 26 - two test variants result | a: 43.8% hits, 42.18 GiB, no progress after 17 s; b: 4.5 billion lookups, 42.7% hits, 1.89 GiB; neither finished in 900 s |
| 27a | How often does the export reuse inputs and lets? | Step 27a - how often each input and let is used | Step 27a - inputs and lets result | Rat.add: 8 lets, inputs used 12 times each (with proofs); Rat.mul 10; Rat.inv 13 |
| 27b | Which definitions are re-evaluated? | Step 27b - counts by definition | Step 27b - counts by definition result | 506 million lookups, 99.8% misses over 612 heads; Rat.add/sub/mul/inv/div 0.13% of lookups |
| 27c | Who asks for the re-evaluations? | Step 27c - counts by caller; labels tool | Step 27c - counts by caller result | whnf_step 97.7% of misses; natural-number rule 2.3%; guard_compare 0; no new evaluator |

Every step's results folder holds its log, the diffs of every changed file, the build logs and the checker's own output.

### A.6 Source references (d20242d)
- safechecker/theories/template-typechecker/TemplateConversionPartial.v: whnf_step, lines 352 to 389; beta, line 309; let, line 357.
- safechecker/theories/template-typechecker/TemplateLNSameHeadShortcut.v: guarded_step, lines 133 to 138; share_evaluation (identity), line 145; guarded_rule_cached, lines 148 to 172.
- pipeline/SyntaxSharingExtract.v, line 84: share_evaluation extracted as Ln_argument_memo.share_evaluation.
- pipeline/ln_argument_memo.ml: Exact key with fuel (lines 38 to 46), limit 65,536 (line 73), share_evaluation (lines 144 to 157).
- docs/nat-whnf-rule.md, section 9.10: why the fuel is in the Exact key.

---

## Appendix B. The fifth obstacle: inputs, checkers and steps

### B.1 Inputs (SHA-256, first 8 hex digits)
| Input | Items | SHA-256 | What it is |
|---|---|---|---|
| Full GRH export, 21 theorems assumed | 210,114 | 9a6bd8c9 | the benchmark export with g2_g3_eq_eisenstein, WellFounded.fixF_eq and 19 proofs by computation made axioms: E₄_qExpansion_coeff_one._proof_1_1, E₆_qExpansion_coeff_one._proof_1_1, IsSplitPrimeToDisc.exists_place_above_ne._proof_1_19 and _proof_1_20, instNontrivialInfinitePlaceOfStablyUnram._proof_1 (high risk), and ZMod.χ₄._proof_3, _proof_4, ZMod.χ₈._proof_3, _proof_4, ZMod.isQuadratic_χ₈, FiniteField.two_pow_card, IsAppellHumbert.thetaSpace_two_eq_span, GaussianInt.prime_of_nat_prime_of_mod_four_eq_three, VectorField.fderivWithin_apply_lieBracket_of_isSymmSndFDerivWithinAt, Data.finrank_ker_one_sub_centralGen_le, Columns.hasType_markOperator, FiniteField.exists_root_sum_quadratic, Nat.sum_four_squares_of_two_mul_sum_four_squares (private), exists_hasSum_vacuumCoeff_at_place (medium risk) |
| Closure of primitiveChar | 35,898 declarations (3,919,324 lines, 200 MB) | afefcc0d | lake env leanexport of the declaration's closure (Lean 4.35.0) |
| The same, fixF_eq assumed | the same | a68d8174 | the only one of the 21 in this closure; the closure is already minimal, so this is also the cut-down file |

### B.2 Checkers
| Step | Checker | Change to the copy |
|---|---|---|
| 21, 29 | 5444bc95 | none (the benchmarked safe checker) |
| 29b | 2440a756 | the Step 27c counting copy (Appendix A.2) |
| 29c | b4d38f2d | ln_inner_memo.ml (as built, cb67485b): 60 lines added (counts by kind and head, cache hits) |
| 29d (b) | b830eaff | ln_inner_memo.ml: 82 lines added (two windows of 300 requests) |
| 29e | fbe57182 | ln_inner_memo.ml: 80 lines added (the first 300 requests, with the first place each comparison differs) |

In Steps 29c, 29d (b) and 29e the control copy relinked and rebuilt to 5444bc95 byte for byte before the counted copy was built.

### B.3 The steps
| Step | Question | Script (SHA-256) | Result note | Key figures |
|---|---|---|---|---|
| 21 v2 | How far does the safe checker get on the full export with 21 theorems assumed? | Step 21 - full GRH export with 21 theorems assumed Linux container _v2 (de125fd9) | Step 21 - full GRH run with 21 theorems assumed result | 75,982 accepted (36.2%); primitiveChar over 7,251 s, 27.8 GiB; fast checker 0.0025 s |
| 29 | Does it reproduce alone, and what is primitiveChar? | Step 29 - fifth obstacle closure cut-down decoding and both checkers (c049cef7) | Step 29 - fifth obstacle result | closure 200 MB; fast checker ACCEPT in 55 s, primitiveChar 0.004 s; safe checker 36,000 items in about 9 min, primitiveChar over 1,205 s; a definition |
| 29b | Is it the evaluator again? Where is the time? | Step 29b - counts by caller and stack snapshots during primitiveChar (d9fa7213) | Step 29b - counts and snapshots result | at most 131,071 argument-memo lookups in 600 s; stacks in kernel conversion and head reduction |
| 29c (a) | What does their conversion code do? | reading only | Step 29c - reading their conversion code for the fifth obstacle | quick check, then reduce both sides; no lazy delta (note 4); fast checker has it |
| 29c (b) | What is compared and reduced, and does the cache help? | Step 29c - kernel request counts during primitiveChar (3931dddf) | Step 29c - kernel request counts result | 34.7 million requests in 581 s; 72.2% looked up, 2.3% answered; real and complex numbers, quotients, Classical.choice |
| 29d (a) | Which constants can lead to the complex numbers? | Step 29d - unfolding chains from primitiveChar (a9310ce0) | its report | 3 of 51: CyclotomicField, CyclotomicField.instField, AddChar.primitiveZModChar, through Polynomial.cyclotomic |
| 29d (a2) | Where do expected and supplied types differ? | Step 29d - expected and supplied types in primitiveChar (0b97321b) | Step 29d a2 - expected and supplied types result | 160 pairs; 14 written differently; 6 still different after replacing lets; none in CyclotomicField |
| 29d (b) | What is the checker doing when it reaches the complex numbers? | Step 29d - request trace during primitiveChar (2950fa27) | Step 29d b - request trace result | cyclotomic polynomials compared; Classical.choice's type argument compared in full; 178 of 181 look-alike comparisons; #15 becomes #29 in two minutes |
| 29e | Which comparison starts it? | Step 29e - first requests of primitiveChar trace (09d8373c) | Step 29e - first requests trace result | request 116, the type check of hψ'; let variables against their values inside CyclotomicField; unfolded at requests 125 to 128 |

### B.4 The requests that support each claim (in the trace files of Steps 29d (b) and 29e)
In the traces, #7 is the let variable p, #8 is pp, #10 is ψ and #11 is ψ' (read from the comparisons: #7 is compared with ringChar F, #8 with Nat.toPNat (ringChar F) _, #11 with compAddMonoidHom ...).
- Root (section 9): Step 29e, request 116 (sorted comparison: Eq (AddChar F (CyclotomicField ...)) (compAddMonoidHom ...) 1 against Eq (AddChar F (CyclotomicField ...)) #11 1; first difference Nat.toPNat (ringChar F) _ against #8).
- Same, one level down: Step 29e, requests 119 (AddChar ... against AddChar ...) and 124 (CyclotomicField (PNat.val (PrimitiveAddChar.n ... (written out))) against CyclotomicField (PNat.val (PrimitiveAddChar.n ... #10)); first difference Nat.toPNat ... against #8).
- CyclotomicField unfolded: Step 29e, requests 125 and 126 (both sides reduced), 127 (Quot against Quot), 128 (MvPolynomial (Polynomial.SplittingFieldAux ... (Polynomial.cyclotomic ...)) ...).
- Small comparisons settled quickly: Step 29e, requests 4 to 6 (ringChar F against #7), 47 to 60 (two instance chains), 84 to 86 (ZMod #7 against ZMod (PNat.val #8)).
- Cyclotomic polynomials compared and stuck on Classical.choice: Step 29d (b), requests 207 to 213 and 238 to 259.
- Into the complex numbers: Step 29d (b), requests 466 to 516 (List.filter with PProd and List.below; Classical.choice (Decidable (c = 0)) for complex c; Complex.re and Complex.im; Real.wrapped; CauSeq.Completion.Cauchy over Rat).
- Deeper and deeper: Step 29d (b), requests 478 to 516 against 8,710,869 to 8,710,897 (the same sequence, #15 become #29).

### B.5 Source references (d20242d)
- safechecker/theories/template-cumulativity-checker/TemplateConversionPartial.v: template_partial_shortcut, lines 52 to 89.
- safechecker/theories/template-typechecker/TemplateLNKernelConversion.v: compare_neutral_step, line 198; dispatch_residuals, line 671; dispatch_comparison, lines 693 to 710; comparison_in_kernel_with, lines 4597 to 4601; expose_in_kernel, line 4612.
- TO_REVIEW.md, note 4 "Lazy delta", lines 2738 to 2747.
- prototype/fast-checker/fast_constant.ml: deq_main, line 968; lazy_delta, line 990.
- pipeline/ln_inner_memo.ml: share, line 75; the 65,536-entry limit, line 107.
