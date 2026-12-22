import Std

/-! Article 27, modern 15-seat Council. Lean 4.19.0, standard library only.
    Sources, seat order and interpretation limits are documented in README.md. -/
namespace LeanUN

inductive Vote where
  | yes | no | abstain
  deriving DecidableEq

abbrev Seat := Fin 15
abbrev Ballot := Seat → Vote
abbrev Mask := Seat → Bool
abbrev permanent (i : Seat) := i.val < 5
def count (p : Mask) := (List.finRange 15).countP p
def yesCount (b : Ballot) := count (fun i => b i == .yes)
abbrev clearVeto (b : Ballot) := ∀ i : Seat, permanent i → b i ≠ .no
abbrev passes (procedural : Bool) (b : Ballot) :=
  9 ≤ yesCount b ∧ (procedural = true ∨ clearVeto b)

-- Classification is external evidence. The last three constructors are nonprocedural.
inductive Basis where
  | procedure | chapterVI | article52para3 | other
  deriving DecidableEq

structure Reading where
  basis : Basis
  party : Mask

def duty (r : Reading) : Mask :=
  match r.basis with
  | .chapterVI | .article52para3 => r.party
  | _ => fun _ => false

def complies (r : Reading) (b : Ballot) : Prop :=
  ∀ i, duty r i = true → b i = .abstain

-- Intervention only. The Charter is not assumed to invalidate a recorded vote.
def replaceVotes (m : Mask) (b : Ballot) : Ballot :=
  fun i => if m i then .abstain else b i

abbrev scenario (r : Reading) (b : Ballot) :=
  passes (decide (r.basis = .procedure)) (replaceVotes (duty r) b)

theorem fixed_iff_complies (r : Reading) (b : Ballot) :
    replaceVotes (duty r) b = b ↔ complies r b := by
  constructor
  · intro h i hi
    simpa [replaceVotes, hi] using (congrFun h i).symm
  · intro h
    funext i
    by_cases hi : duty r i = true
    · simp [replaceVotes, hi, h i hi]
    · simp [replaceVotes, hi]

theorem idempotent (m : Mask) (b : Ballot) :
    replaceVotes m (replaceVotes m b) = replaceVotes m b := by
  funext i
  cases h : m i <;> simp [replaceVotes, h]

def lost (m : Mask) (b : Ballot) := count (fun i => m i && b i == .yes)

theorem balance (m : Mask) (b : Ballot) :
    yesCount (replaceVotes m b) + lost m b = yesCount b := by
  unfold yesCount lost count
  induction List.finRange 15 with
  | nil => simp
  | cons i l ih =>
    simp only [List.countP_cons]
    unfold replaceVotes at ih
    cases hm : m i <;> cases hv : b i <;> simp [replaceVotes, hm, hv] <;> omega

abbrev covered (m : Mask) (b : Ballot) :=
  ∀ i : Seat, permanent i → b i = .no → m i = true

theorem veto_iff (m : Mask) (b : Ballot) :
    clearVeto (replaceVotes m b) ↔ covered m b := by
  constructor
  · intro h i hp hn
    apply Decidable.byContradiction
    intro he
    exact h i hp (by simp [replaceVotes, he, hn])
  · intro h i hp
    by_cases hm : m i = true
    · simp [replaceVotes, hm]
    · simp [replaceVotes, hm]
      exact fun hn => hm (h i hp hn)

-- Exact criterion for any subset of seats, including multiple vetoes.
theorem recount_iff (m : Mask) (b : Ballot) :
    passes false (replaceVotes m b) ↔ 9 + lost m b ≤ yesCount b ∧ covered m b := by
  have h := balance m b
  simp only [passes, Bool.false_eq_true, false_or, veto_iff]
  exact and_congr (by omega) Iff.rfl

theorem gain_iff (m : Mask) (b : Ballot) (h : ¬ passes false b) :
    passes false (replaceVotes m b) ↔
      ¬ clearVeto b ∧ covered m b ∧ 9 + lost m b ≤ yesCount b := by
  rw [recount_iff]
  exact ⟨fun ⟨n,c⟩ => ⟨fun v => h ⟨by omega, Or.inr v⟩, c, n⟩,
         fun ⟨_,c,n⟩ => ⟨n,c⟩⟩

theorem loss_iff (m : Mask) (b : Ballot) (h : passes false b) :
    ¬ passes false (replaceVotes m b) ↔ yesCount b < 9 + lost m b := by
  have v : clearVeto b := h.2.resolve_left (by decide)
  have c : covered m b := fun i hp hn => False.elim (v i hp hn)
  rw [recount_iff, and_iff_left c, Nat.not_le]

theorem below_nine (m : Mask) (b : Ballot) (h : yesCount b < 9) (p : Bool) :
    ¬ passes p (replaceVotes m b) := by
  have := balance m b
  intro a
  have := a.1
  omega

theorem seven_block (b : Ballot) (p : Bool)
    (h : 7 ≤ count (fun i => !(b i == .yes))) : ¬ passes p b := by
  have total : yesCount b + count (fun i => !(b i == .yes)) = 15 := by
    unfold yesCount count
    generalize he : List.finRange 15 = l
    have hl : l.length = 15 := by rw [← he, List.length_finRange]
    rw [← hl]
    clear he hl
    induction l with
    | nil => simp
    | cons i l ih =>
      simp only [List.countP_cons, List.length_cons]
      cases hv : b i <;> simp [hv] <;> omega
  intro a
  have := a.1
  omega

theorem veto_blocks (b : Ballot) (i : Seat) (hp : permanent i) (hn : b i = .no) :
    ¬ passes false b := fun h => (h.2.resolve_left (by decide)) i hp hn

def sixOppose (i : Seat) : Vote := if i.val ≥ 9 then .no else .yes
def electedNine (i : Seat) : Vote := if 5 ≤ i.val ∧ i.val < 14 then .yes else .abstain
def oneVeto (i : Seat) : Vote := if i.val = 0 then .no else .yes

theorem six_insufficient : yesCount sixOppose = 9 ∧ passes false sixOppose := by decide
theorem nine_suffice : yesCount electedNine = 9 ∧ passes false electedNine := by decide
theorem fourteen_fail : yesCount oneVeto = 14 ∧ ¬ passes false oneVeto := by decide
theorem reversal_down : passes false sixOppose ∧
    ¬ passes false (replaceVotes (fun i => i.val == 5) sixOppose) := by decide

theorem procedure_nine (b : Ballot) : passes true b ↔ 9 ≤ yesCount b := by
  simp [passes]

theorem no_duty (r : Reading) (b : Ballot)
    (h : r.basis = .other ∨ r.basis = .procedure) :
    scenario r b ↔ passes (decide (r.basis = .procedure)) b := by
  have e : replaceVotes (duty r) b = b := by
    funext i
    rcases h with h | h <;> simp [replaceVotes, duty, h]
  unfold scenario
  rw [e]

end LeanUN
