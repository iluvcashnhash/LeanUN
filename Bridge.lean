import Article27
import Panel

namespace LeanUN
-- A profile selects whether the challenged seat is recounted. All other votes
-- stay fixed. The ballot must fail initially and the selected seat must cover every veto without breaking the threshold.
def singleSeat (i : Seat) : Mask := fun j => j == i

theorem panel_bridge (b : Ballot) (i : Seat) (before : ¬ passes false b)
    (covers : covered (singleSeat i) b)
    (margin : 9 + lost (singleSeat i) b ≤ yesCount b)
    (row : Pattern) (x : Item) :
    x ∈ row ↔ passes false
      (if x ∈ row then replaceVotes (singleSeat i) b else b) := by
  by_cases h : x ∈ row
  · rw [if_pos h]
    exact iff_of_true h ((recount_iff _ _).mpr ⟨margin, covers⟩)
  · rw [if_neg h]
    exact iff_of_false h before

-- The same ballot changes outcome depending on the question and party set.
theorem worked_example :
    passes true oneVeto ∧ ¬ passes false oneVeto ∧
    scenario ⟨.chapterVI, singleSeat 0⟩ oneVeto ∧
    ¬ scenario ⟨.other, singleSeat 0⟩ oneVeto ∧
    ¬ scenario ⟨.chapterVI, singleSeat 5⟩ oneVeto := by decide
end LeanUN
