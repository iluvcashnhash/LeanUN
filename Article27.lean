import LeanUN
namespace A27
open LeanUN

inductive Group where
  | dialogue | regional | mixed | mission | inquiry | excluded
  deriving DecidableEq
inductive Scope where
  | express | settlement | mixed | extended
  deriving DecidableEq

-- The express-only baseline assumes no express invocation in the input.
def basis (s : Scope) (g : Group) : Basis :=
  match s,g with
  | .express,_ => .other
  | _,.regional => .article52para3
  | _,.dialogue => .chapterVI
  | .mixed,.mixed | .extended,.mixed | .extended,.mission
  | .extended,.inquiry => .chapterVI
  | _,_ => .other

-- X has no vote for the tally. It remains distinct from abstention in the source.
abbrev Roll := Seat → Option Vote
def tally (r : Roll) : Ballot := fun i => (r i).getD .abstain

theorem missing_neutral (r : Roll) (i : Seat) (h : r i = none) (m : Mask) :
    replaceVotes m (tally r) i = .abstain := by
  simp [replaceVotes, tally, h]

-- A single exact characterization for every subset, including non-vetoing voters.
theorem criterion (b : Ballot) (y : Nat) (hy : yesCount b = 9 + y)
    (fail : ¬ passes false b) (d : Basis) (hd : d ≠ .procedure) (m : Mask) :
    scenario ⟨d,m⟩ b ↔
    (d = .chapterVI ∨ d = .article52para3) ∧ covered m b ∧ lost m b ≤ y := by
  cases d with
  | procedure => contradiction
  | other =>
    have h := LeanUN.no_duty ⟨.other,m⟩ b (Or.inl rfl)
    rw [h]
    simp only [reduceCtorEq, false_or, false_and]
    exact iff_false_intro fail
  | chapterVI | article52para3 =>
    change passes false (replaceVotes m b) ↔ _
    rw [recount_iff, hy]
    simp only [reduceCtorEq, or_true, true_or, true_and, Nat.add_le_add_iff_left]
    exact and_comm

-- The two bases produce identical tallies when the same members are parties.
theorem same_mask (b : Ballot) (m : Mask) :
    scenario ⟨.chapterVI,m⟩ b ↔ scenario ⟨.article52para3,m⟩ b := Iff.rfl

-- One test includes the surviving support and the final outcome.
abbrev matchesResult (g : Group) (s : Scope) (b : Ballot) (m : Mask)
    (y : Nat) (ok : Bool) :=
  yesCount (replaceVotes (duty ⟨basis s g,m⟩) b) = y ∧
  decide (scenario ⟨basis s g,m⟩ b) = ok

end A27
