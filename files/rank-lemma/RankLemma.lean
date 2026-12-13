/-
Step 5 - SMR example: every spectral point on two-leg tensors equals rank.
Full Lean proof. 13 December 2026, version 4.

Compile history on Arnoldo's Mac, 13 Dec 2026:
  v1: two errors (`Basis` renamed `Module.Basis` in current Mathlib; a
      follow-on error in the injectivity step). Both fixed in v2.
  v2: no errors, no `sorry`; one style warning: "`try` can be removed",
      on the line `try rfl`. That meant: keep `rfl`, drop `try`.
  v3: Claude misread the warning and deleted the whole line, leaving the goal
      `↑(f.rangeRestrict v) = f v` open (error at line 180; axiom list then
      showed `sorryAx`).
  v4 (this file): the line is `rfl`, with no `try`. `#print axioms` kept.

Changes from Step 4:
  * `Tensor2.dsum`, `Tensor2.kron`, `Tensor2.one`, `Tensor2.ident` are now
    `abbrev` (reducible definitions) instead of `def`. Their meaning is
    unchanged. This lets Lean see, when it multiplies matrices, that sizes
    such as `(Tensor2.ident r).m` and `r` are the same number.
  * The theorem statement `SpectralPoint2.eq_rank` is unchanged.
  * The `sorry` is replaced by a proof, split into the lemmas
    `ident_zero`, `ident_succ`, `F_ident`, `rank_factor`, and the theorem.

STATUS: version 4 (this file) to be compiled. Each lemma is
separate, so a compile error points to one lemma. The correspondence with
the human proof is recorded in
"Step 5 - SMR rank lemma human and Lean correspondence 13 Dec 2026_v1.md".
-/
import Mathlib

open Matrix

variable (K : Type*) [Field K]

/-- A two-leg tensor over `K`: an `m × n` matrix, with its sizes recorded. -/
structure Tensor2 where
  m : ℕ
  n : ℕ
  M : Matrix (Fin m) (Fin n) K

namespace Tensor2

variable {K}

/-- `N` is a restriction of `T`: `N = A * T * B` for some matrices `A` and `B`
(independent linear maps on the two legs). -/
def Restricts (N T : Tensor2 K) : Prop :=
  ∃ (A : Matrix (Fin N.m) (Fin T.m) K) (B : Matrix (Fin T.n) (Fin N.n) K),
    N.M = A * T.M * B

/-- Direct sum: the block-diagonal matrix, with `Fin a ⊕ Fin b` reindexed to
`Fin (a + b)`. -/
abbrev dsum (S T : Tensor2 K) : Tensor2 K :=
  ⟨S.m + T.m, S.n + T.n,
    Matrix.reindex finSumFinEquiv finSumFinEquiv (Matrix.fromBlocks S.M 0 0 T.M)⟩

/-- Tensor (Kronecker) product, with `Fin a × Fin b` reindexed to `Fin (a * b)`. -/
abbrev kron (S T : Tensor2 K) : Tensor2 K :=
  ⟨S.m * T.m, S.n * T.n,
    Matrix.reindex finProdFinEquiv finProdFinEquiv
      (Matrix.kroneckerMap (· * ·) S.M T.M)⟩

/-- The unit tensor: the `1 × 1` matrix `1`. -/
abbrev one : Tensor2 K := ⟨1, 1, 1⟩

/-- The `r × r` identity matrix as a tensor. -/
abbrev ident (r : ℕ) : Tensor2 K := ⟨r, r, 1⟩

end Tensor2

/-- A spectral point on two-leg tensors over `K`, in Strassen's sense:
monotone under restriction, additive on direct sums, multiplicative on
tensor products, and equal to `1` on the unit tensor. -/
structure SpectralPoint2 where
  F : Tensor2 K → ℝ
  mono : ∀ N T : Tensor2 K, Tensor2.Restricts N T → F N ≤ F T
  add : ∀ S T : Tensor2 K, F (Tensor2.dsum S T) = F S + F T
  mul : ∀ S T : Tensor2 K, F (Tensor2.kron S T) = F S * F T
  unit : F Tensor2.one = 1

variable {K}

namespace SpectralPoint2

/-! ### Human proof, Step 0: `F (I_0) = 0` -/

theorem ident_zero (φ : SpectralPoint2 K) :
    φ.F (Tensor2.ident 0) = 0 := by
  -- `I_0 ⊕ I_0` and `I_0` are restrictions of each other: every matrix with
  -- zero rows is equal to every other one of the same shape.
  have h1 : φ.F (Tensor2.dsum (Tensor2.ident 0) (Tensor2.ident 0))
      ≤ φ.F (Tensor2.ident 0) := by
    apply φ.mono
    unfold Tensor2.Restricts
    refine ⟨0, 0, ?_⟩
    exact Matrix.ext fun i _ => (Nat.not_lt_zero _ i.2).elim
  have h2 : φ.F (Tensor2.ident 0)
      ≤ φ.F (Tensor2.dsum (Tensor2.ident 0) (Tensor2.ident 0)) := by
    apply φ.mono
    unfold Tensor2.Restricts
    refine ⟨0, 0, ?_⟩
    exact Matrix.ext fun i _ => (Nat.not_lt_zero _ i.2).elim
  have h3 := φ.add (Tensor2.ident 0) (Tensor2.ident 0)
  linarith

/-! ### Human proof, Step 1: `I_(r+1) = I_r ⊕ 1`, so `F (I_(r+1)) = F (I_r) + 1` -/

/-- The block matrix `[[I_r, 0], [0, 1]]`, after reindexing, is `I_(r+1)`. -/
theorem dsum_ident_one_M (r : ℕ) :
    (Tensor2.dsum (Tensor2.ident r) (Tensor2.one : Tensor2 K)).M
      = (1 : Matrix (Fin (r + 1)) (Fin (r + 1)) K) := by
  show Matrix.reindex finSumFinEquiv finSumFinEquiv
      (Matrix.fromBlocks (1 : Matrix (Fin r) (Fin r) K) 0 0
        (1 : Matrix (Fin 1) (Fin 1) K)) = 1
  rw [Matrix.fromBlocks_one]
  simp

theorem ident_succ (φ : SpectralPoint2 K) (r : ℕ) :
    φ.F (Tensor2.ident (r + 1)) = φ.F (Tensor2.ident r) + 1 := by
  have hblk := dsum_ident_one_M (K := K) r
  -- `I_(r+1)` and `I_r ⊕ 1` are restrictions of each other (take `A = B = 1`).
  have h1 : φ.F (Tensor2.ident (r + 1))
      ≤ φ.F (Tensor2.dsum (Tensor2.ident r) Tensor2.one) := by
    apply φ.mono
    unfold Tensor2.Restricts
    refine ⟨(1 : Matrix (Fin (r + 1)) (Fin (r + 1)) K),
      (1 : Matrix (Fin (r + 1)) (Fin (r + 1)) K), ?_⟩
    rw [hblk]
    simp
  have h2 : φ.F (Tensor2.dsum (Tensor2.ident r) Tensor2.one)
      ≤ φ.F (Tensor2.ident (r + 1)) := by
    apply φ.mono
    unfold Tensor2.Restricts
    refine ⟨(1 : Matrix (Fin (r + 1)) (Fin (r + 1)) K),
      (1 : Matrix (Fin (r + 1)) (Fin (r + 1)) K), ?_⟩
    rw [hblk]
    simp
  have h3 := φ.add (Tensor2.ident r) Tensor2.one
  have h4 := φ.unit
  linarith

/-- Human proof, Step 1 (induction): `F (I_r) = r`. -/
theorem F_ident (φ : SpectralPoint2 K) (r : ℕ) :
    φ.F (Tensor2.ident r) = (r : ℝ) := by
  induction r with
  | zero =>
    rw [Nat.cast_zero]
    exact φ.ident_zero
  | succ r ih =>
    rw [φ.ident_succ r, ih, Nat.cast_succ]

end SpectralPoint2

/-! ### Human proof, Steps 2 to 4: rank factorization with one-sided inverses -/

/-- If `M` has rank `r`, then `M = C * D` with `L * C = 1` and `D * R = 1`,
where `C` is `m × r`, `D` is `r × n`, `L` is `r × m`, `R` is `n × r`.
Route: factor the linear map `v ↦ M v` through its range, which has
dimension `r`. -/
theorem rank_factor {m n : ℕ} (M : Matrix (Fin m) (Fin n) K) :
    ∃ (C : Matrix (Fin m) (Fin M.rank) K) (D : Matrix (Fin M.rank) (Fin n) K)
      (L : Matrix (Fin M.rank) (Fin m) K) (R : Matrix (Fin n) (Fin M.rank) K),
      M = C * D ∧ L * C = 1 ∧ D * R = 1 := by
  classical
  -- The linear map `f v = M v` and its range `V`.
  let f : (Fin n → K) →ₗ[K] (Fin m → K) := M.mulVecLin
  let V := LinearMap.range f
  -- In Mathlib, the rank of `M` is by definition the dimension of `V`.
  have hdim : Module.finrank K V = M.rank := rfl
  -- A basis of `V` indexed by `Fin M.rank`, hence `V ≃ (Fin M.rank → K)`.
  let b : Module.Basis (Fin M.rank) K V := (Module.finBasis K V).reindex (finCongr hdim)
  -- `g` : include `V` into `K^m`;  `h` : `K^n → V`, the map `f` with target `V`.
  let g : (Fin M.rank → K) →ₗ[K] (Fin m → K) :=
    V.subtype ∘ₗ b.equivFun.symm.toLinearMap
  let h : (Fin n → K) →ₗ[K] (Fin M.rank → K) :=
    b.equivFun.toLinearMap ∘ₗ f.rangeRestrict
  -- `f = g ∘ h`.
  have hgh : g ∘ₗ h = f := by
    refine LinearMap.ext fun v => ?_
    show ((b.equivFun.symm (b.equivFun (f.rangeRestrict v)) : V) : Fin m → K) = f v
    rw [LinearEquiv.symm_apply_apply]
    rfl
  -- `g` is injective.
  have ginj : Function.Injective g := by
    intro x y hxy
    exact b.equivFun.symm.injective (Subtype.ext hxy)
  -- `h` is surjective.
  have hsurj : Function.Surjective h := by
    intro y
    obtain ⟨v, hv⟩ := LinearMap.mem_range.mp (b.equivFun.symm y).2
    refine ⟨v, ?_⟩
    have hr : f.rangeRestrict v = b.equivFun.symm y := Subtype.ext hv
    show b.equivFun (f.rangeRestrict v) = y
    rw [hr, LinearEquiv.apply_symm_apply]
  -- One-sided inverses of the linear maps (vector spaces over a field).
  obtain ⟨gl, hgl⟩ :=
    LinearMap.exists_leftInverse_of_injective g (LinearMap.ker_eq_bot.mpr ginj)
  obtain ⟨hr, hhr⟩ :=
    LinearMap.exists_rightInverse_of_surjective h (LinearMap.range_eq_top.mpr hsurj)
  -- Translate the four linear maps into matrices.
  refine ⟨LinearMap.toMatrix' g, LinearMap.toMatrix' h,
    LinearMap.toMatrix' gl, LinearMap.toMatrix' hr, ?_, ?_, ?_⟩
  · rw [← LinearMap.toMatrix'_comp, hgh]
    exact (LinearMap.toMatrix'_toLin' M).symm
  · rw [← LinearMap.toMatrix'_comp, hgl, LinearMap.toMatrix'_id]
  · rw [← LinearMap.toMatrix'_comp, hhr, LinearMap.toMatrix'_id]

/-! ### Human proof, Steps 5 and 6, and the Lemma -/

/-- The Lemma: every spectral point on two-leg tensors equals matrix rank.
(The axiom `mul` is not used.) -/
theorem SpectralPoint2.eq_rank (φ : SpectralPoint2 K) (T : Tensor2 K) :
    φ.F T = (T.M.rank : ℝ) := by
  obtain ⟨C, D, L, R, hM, hL, hR⟩ := rank_factor T.M
  -- Step 5a: `T` is a restriction of `I_r` (take `A = C`, `B = D`).
  have h1 : Tensor2.Restricts T (Tensor2.ident T.M.rank) := by
    unfold Tensor2.Restricts
    refine ⟨C, D, ?_⟩
    simp only [Tensor2.ident, Matrix.mul_one]
    exact hM
  -- Step 5b: `I_r` is a restriction of `T` (take `A = L`, `B = R`).
  have h2 : Tensor2.Restricts (Tensor2.ident T.M.rank) T := by
    unfold Tensor2.Restricts
    refine ⟨L, R, ?_⟩
    -- `I_r = (L C)(D R) = L (C D) R = L T R`. The last step uses `congrArg`
    -- rather than `rw [hM]`, because `T.M` also occurs inside the sizes
    -- `Fin T.M.rank` of `L` and `R`, and rewriting it there is not allowed.
    calc (Tensor2.ident T.M.rank).M = (L * C) * (D * R) := by
          simp only [Tensor2.ident, hL, hR, Matrix.one_mul]
      _ = L * (C * D) * R := by simp only [Matrix.mul_assoc]
      _ = L * T.M * R := congrArg (fun X => L * X * R) hM.symm
  -- Step 6: monotonicity both ways, then `F (I_r) = r`.
  rw [← φ.F_ident T.M.rank]
  exact le_antisymm (φ.mono _ _ h1) (φ.mono _ _ h2)

/-! ### Axiom check: the list printed here must not contain `sorryAx`. -/
#print axioms SpectralPoint2.eq_rank
