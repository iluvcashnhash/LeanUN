import Std

/- A finite experiment in feature selection. All inputs are explicit below. -/
inductive Item where
  | d1 | d2 | d3 | d4 | d5 | d6
  deriving DecidableEq, Repr
open Item
abbrev Pattern := List Item
def six := [d1,d2,d3,d4,d5,d6]
def subsets : Pattern → List Pattern
  | [] => [[]]
  | c :: cs => let rest := subsets cs; rest ++ rest.map (c :: ·)
def distinguishes (rows : List Pattern) (keep : Pattern) : Bool :=
  (rows.map fun row => row.filter (keep.contains ·)).eraseDups.length == rows.length

-- Four switches change the input. Each pattern lists the switches set to one.
def enabled (alt : Pattern) (level test : Nat) (x : Item) : Bool :=
  let floor := match x with
    | d1 => 2
    | d2 => if alt.contains d2 then 1 else 0
    | d3 | d4 => 1
    | d5 | d6 => if alt.contains x then 3 else 1
  let threshold := match x with
    | d1 => if alt.contains d1 then 3 else 4
    | d2 => 3
    | d3 | d4 => 4
    | d5 | d6 => 2
  decide (floor ≤ level ∧ threshold ≤ test)

def grid := (List.range 3).flatMap fun l => (List.range 5).flatMap fun t =>
  (List.range 3).map fun m => (l,t,m)
def pairs (alt : Pattern) := grid.map fun (l,t,m) =>
  let row := six.filter (enabled alt l t)
  (row, row.filter fun x => m == 1 || (m == 2 && (x == d5 || x == d6)))
def series (alt : Pattern) := (pairs alt).map Prod.snd
theorem dimensions : grid.length = 45 ∧ (subsets six).length = 64 ∧
    (subsets [d1,d2,d5,d6]).length = 16 := by decide
theorem baseline : (series []).eraseDups.length = 6 ∧
    (pairs []).eraseDups.length = 14 := by decide
theorem endpoint : (series [d1,d2,d5,d6]).eraseDups.length = 5 ∧
    (pairs [d1,d2,d5,d6]).eraseDups.length = 9 := by decide

namespace Recode

set_option maxHeartbeats 12000000
set_option maxRecDepth 16384

def universal (w : Pattern) :=
  (subsets [d1,d2,d5,d6]).all fun alt =>
    distinguishes (series alt).eraseDups w

def leftPanel := [d1,d2,d3,d5,d6]
def rightPanel := [d1,d2,d4,d5,d6]

theorem leftWorks : universal leftPanel = true := by decide
theorem rightWorks : universal rightPanel = true := by decide



def bottleneck (w : Pattern) :=
  distinguishes (series [d5]).eraseDups w &&
  distinguishes (series [d6]).eraseDups w

theorem bottleneckList : (subsets six).all (fun w => !bottleneck w ||
    decide (w = leftPanel ∨ w = rightPanel ∨ w = six)) = true := by decide

theorem universalNecessary (w : Pattern) (h : w ∈ subsets six) (u : universal w = true) :
    w = leftPanel ∨ w = rightPanel ∨ w = six := by
  have ub := List.all_eq_true.mp u
  have b : bottleneck w = true := by
    unfold bottleneck
    rw [Bool.and_eq_true]
    exact ⟨ub [d5] (by simp [subsets]), ub [d6] (by simp [subsets])⟩
  have v := List.all_eq_true.mp bottleneckList w h
  simpa [b, Bool.or_eq_true, or_assoc] using v

theorem universalLowerBound (w : Pattern) (h : w ∈ subsets six) (u : universal w = true) :
    5 ≤ w.length := by
  rcases universalNecessary w h u with rfl | rfl | rfl <;> decide
end Recode

namespace Ordered

set_option maxHeartbeats 12000000
set_option maxRecDepth 16384

def allowed := (subsets [d1,d2,d5,d6]).filter
    (fun alt => !alt.contains d5 || alt.contains d6)
def works (w : Pattern) := allowed.all fun alt =>
    distinguishes (series alt).eraseDups w
def panel3 := [d1,d2,d3,d5]
def panel4 := [d1,d2,d4,d5]
theorem twelve : allowed.length = 12 := by decide
theorem enoughA : works panel3 = true := by decide
theorem enoughJ : works panel4 = true := by decide

theorem necessityTable : (subsets six).all (fun w =>
    !distinguishes (series [d6]).eraseDups w ||
    decide (4 ≤ w.length ∧ (w.length = 4 → w = panel3 ∨ w = panel4))) = true := by decide
theorem minimum (w : Pattern) (h : w ∈ subsets six) (ok : works w = true) :
    4 ≤ w.length ∧ (w.length = 4 → w = panel3 ∨ w = panel4) := by
  have one := List.all_eq_true.mp ok [d6] (by simp [allowed,subsets])
  have tab := List.all_eq_true.mp necessityTable w h
  rw [one] at tab
  exact of_decide_eq_true tab
end Ordered
