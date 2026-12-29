import Distance

/- The predecessor search in locate_source_position. See Core.md for the
   supplied table and primitive sites. All points live in Lean. -/
namespace CoDIR.Core.Position.Search

abbrev Points := Distance.Points
def high : Link .localValue := ⟨12⟩
def middle : Link .localValue := ⟨13⟩
def probe : Link .element := ⟨5⟩
def owner : Owner := .parameter ⟨33⟩

-- Selected primitives: offset <= source.size, low + 1 < high,
-- low + (high - low) / 2, and the comparison with lines[middle].
def withinSize : Link .call := ⟨26⟩
def more : Link .call := ⟨27⟩
def midpoint : Link .call := ⟨28⟩
def atOrBefore : Link .call := ⟨29⟩
def before : Link .call := ⟨30⟩

def entry : Link .point := ⟨32⟩
def failed : Link .point := ⟨33⟩
def zero : Link .point := ⟨34⟩
def count : Link .point := ⟨35⟩
def initial : Link .point := ⟨36⟩
def head : Link .point := ⟨37⟩
def bisect : Link .point := ⟨38⟩
def selectMiddle : Link .point := ⟨39⟩
def compareStart : Link .point := ⟨40⟩
def moveLow : Link .point := ⟨41⟩
def moveHigh : Link .point := ⟨42⟩
def selectLow : Link .point := ⟨43⟩

private def point (lo hi : Nat) (op : Operation) : Point :=
  ⟨atBytes lo hi, ⟨9⟩, op, []⟩

private def next (key : Link .point) : ExitPath := ⟨[], .next key⟩

def points : Points :=
  (∅ : Points)
  |>.insert entry (point 988 1016 (.test (.result withinSize) (next zero) (next failed)))
  |>.insert failed (point 988 1016 (.raiseError Distance.assertionFailed ⟨[], .propagate⟩))
  |>.insert zero (point 1021 1040 (.initialize (.localValue low)
    (.transferBits (.literal (.integer (.nominal wordType) 0))) (next count)))
  |>.insert count (point 1045 1067 (.initialize (.localValue high)
    (.transferBits (.size (.input lines))) (next initial)))
  |>.insert initial (point 1072 1089 (.initialize (.localValue middle)
    (.transferBits (.read (.localValue low))) (next head)))
  |>.insert head (point 1094 1118 (.test (.result more) (next bisect) (next selectLow)))
  |>.insert bisect (point 1127 1159 (.assign (.localValue middle)
    (.transferBits (.result midpoint)) (next selectMiddle)))
  |>.insert selectMiddle (point 1172 1185 (.selectElement probe
    ⟨.input lines, .read (.localValue middle), owner, .readOnly⟩ (next compareStart)))
  |>.insert compareStart (point 1168 1198 (.test (.result atOrBefore) (next moveLow) (next moveHigh)))
  |>.insert moveLow (point 1211 1224 (.assign (.localValue low)
    (.transferBits (.read (.localValue middle))) (next head)))
  |>.insert moveHigh (point 1254 1268 (.assign (.localValue high)
    (.transferBits (.read (.localValue middle))) (next head)))
  |>.insert selectLow (point 1349 1359 (selection owner))

-- Only the comparison changes. The source-size assertion still admits EOF.
def strict : Points := points.modify compareStart fun p =>
  match p.operation with
  | .test _ yes no => { p with operation := .test (.result before) yes no }
  | _ => p

private def branch (g : Points) (pc : Link .point) (test : Link .call → Option Bool) :
    Option (Link .point) := do
  let some ⟨_, _, .test (.result k) ⟨[], .next yes⟩ ⟨[], .next no⟩, []⟩ := g[pc]? | none
  return if ← test k then yes else no

private def narrow (g : Points) (starts : Array Nat) (q i j : Nat)
    (pc : Link .point) : Option (Nat × Nat) := do
  let some ⟨_, _, .assign (.localValue m) (.transferBits (.result k))
    ⟨[], .next readAt⟩, []⟩ := g[pc]? | none
  guard (m == middle && k == midpoint)
  let mid := i + (j - i) / 2
  let some ⟨_, _, .selectElement e ⟨.input base, .read (.localValue idx), _, .readOnly⟩
    ⟨[], .next cmp⟩, []⟩ := g[readAt]? | none
  guard (e == probe && base == lines && idx == m)
  let value ← starts[mid]?
  let update ← branch g cmp fun op =>
    if op == atOrBefore then some (value <= q)
    else if op == before then some (value < q) else none
  let some ⟨_, _, .assign (.localValue dst) (.transferBits (.read (.localValue src)))
    ⟨[], .next back⟩, []⟩ := g[update]? | none
  guard (src == m && back == head)
  if dst == low then return (mid, j)
  guard (dst == high)
  return (i, mid)

-- Count at most one loop test per table entry. Each successful
-- iteration strictly shrinks [i,j). Exit reads the final element anew.
def scan (g : Points) (starts : Array Nat) (q i j : Nat) : Nat → Option (Nat × Nat)
  | 0 => none
  | fuel + 1 => do
    let pc ← branch g head fun k => if k == more then some (i + 1 < j) else none
    if pc == selectLow then
      let some ⟨_, _, .selectElement key ⟨.input base, .read (.localValue idx), _, .readOnly⟩
        ⟨[], .nextCall dest⟩, []⟩ := g[pc]? | none
      guard (key == pick && base == lines && idx == low && dest == siteKey)
      return (i, ← starts[i]?)
    let (a, b) ← narrow g starts q i j pc
    scan g starts q a b fuel

def locate (g : Points) (starts : Array Nat) (size q : Nat) (site := original) :
    Option Distance.Observation := do
  let pc ← branch g entry fun k => if k == withinSize then some (q <= size) else none
  let some p := g[pc]? | none
  match p.operation with
  | .raiseError error ⟨[], .propagate⟩ => return ⟨[], some error, none⟩
  | .initialize (.localValue a) (.transferBits (.literal (.integer (.nominal t) 0)))
      ⟨[], .next limit⟩ =>
    let some ⟨_, _, .initialize (.localValue b) (.transferBits (.size (.input base)))
      ⟨[], .next copy⟩, []⟩ := g[limit]? | none
    let some ⟨_, _, .initialize (.localValue m) (.transferBits (.read (.localValue src)))
      ⟨[], .next loop⟩, []⟩ := g[copy]? | none
    guard (a == low && t == wordType && b == high && base == lines && m == middle &&
      src == a && loop == head)
    let (index, first) ← scan g starts q 0 starts.size starts.size
    Distance.afterSearch site index first q
  | _ => none

attribute [local simp] entry failed zero count initial head bisect selectMiddle compareStart
  moveLow moveHigh selectLow

private theorem step (a : Array Nat) (q i j : Nat) (h : i + (j - i) / 2 < a.size) :
    narrow points a q i j bisect =
      let m := i + (j - i) / 2
      some (if a[m]'h ≤ q then (m, j) else (i, m)) := by
  simp only [narrow, branch, points, point, next, Std.HashMap.getElem?_insert]
  by_cases hit : a[i + (j - i) / 2] ≤ q
  · simp [guard, h, hit, Nat.not_lt.mpr hit]
  · simp [guard, h, hit, Nat.lt_of_not_le hit, low, high]

private theorem again (a : Array Nat) (q i j fuel : Nat) (moreLeft : i + 1 < j) :
    scan points a q i j (fuel + 1) = (narrow points a q i j bisect).bind fun (x, y) =>
      scan points a q x y fuel := by
  have go : branch points head (fun k => if k == more then some (i + 1 < j) else none) =
      some bisect := by
    simp only [branch, points, point, next, Std.HashMap.getElem?_insert]
    simp [moreLeft]
  rw [scan, go]
  rfl

private theorem finish (a : Array Nat) (q i j fuel : Nat) (done : ¬ i + 1 < j)
    (hi : i < a.size) : scan points a q i j (fuel + 1) = some (i, a[i]) := by
  rw [scan]
  simp only [branch, points, point, next, Std.HashMap.getElem?_insert]
  simp [done, selection, guard, hi]

-- The current low qualifies. All starts from high onwards are too late.
-- Each branch decreases the width by at least one.
private theorem bounded (a : Array Nat) (q : Nat)
    (sorted : ∀ j k (hj : j < a.size) (hk : k < a.size), j ≤ k → a[j] ≤ a[k])
    (fuel i j : Nat) (lt : i < j) (inside : j ≤ a.size) (enough : j - i ≤ fuel)
    (left : a[i]'(by omega) ≤ q)
    (right : ∀ k (hk : k < a.size), j ≤ k → q < a[k]) :
    ∃ k, ∃ hk : k < a.size, scan points a q i j fuel = some (k, a[k]) ∧
      a[k] ≤ q ∧ ∀ m (hm : m < a.size), k < m → q < a[m] := by
  induction fuel generalizing i j with
  | zero => omega
  | succ f ih =>
    by_cases big : i + 1 < j
    · let m := i + (j - i) / 2
      have hm : m < a.size := by unfold m; omega
      rw [again a q i j f big, step a q i j hm]
      by_cases hit : a[i + (j - i) / 2] ≤ q
      · simp only [ite_eq_left hit, Option.bind_some]
        exact ih m j (by omega) inside (by omega) hit right
      · simp only [ite_eq_right hit, Option.bind_some]
        apply ih i m (by omega) (by omega) (by omega) left
        intro k hk le
        exact Nat.lt_of_lt_of_le (Nat.lt_of_not_le hit) (sorted m k hm hk le)
    · exact ⟨i, by omega, finish a q i j f big (by omega), left,
        fun k hk le => right k hk (by omega)⟩

-- Offset validation precedes even the first line-table read.
theorem outside (a : Array Nat) (size q : Nat) (site : Call) (bad : size < q) :
    locate points a size q site = some ⟨[], some Distance.assertionFailed, none⟩ := by
  simp only [locate, branch, points, point, next, Std.HashMap.getElem?_insert]
  simp [Nat.not_le.mpr bad]

theorem predecessor (a : Array Nat) (size q : Nat) (site : Call)
    (nonempty : 0 < a.size) (first : a[0] = 0)
    (sorted : ∀ j k (hj : j < a.size) (hk : k < a.size), j ≤ k → a[j] ≤ a[k])
    (ok : q ≤ size) :
    ∃ i, ∃ hi : i < a.size, a[i] ≤ q ∧ (∀ j (hj : j < a.size), i < j → q < a[j]) ∧
      locate points a size q site = Distance.afterSearch site i a[i] q := by
  obtain ⟨i, hi, found, left, right⟩ :=
    bounded a q sorted a.size 0 a.size nonempty (by omega) (by omega) (by simp [first])
      (by intros; omega)
  refine ⟨i, hi, left, right, ?_⟩
  simp [points, point, next] at found
  unfold locate
  simp only [branch, points, point, next, Std.HashMap.getElem?_insert]
  simp [ok, guard, found]

-- For the original call, follow the selected index and both offsets
-- through argument binding, the distance assertion and reception.
theorem delivered (a : Array Nat) (size q : Nat)
    (nonempty : 0 < a.size) (first : a[0] = 0)
    (sorted : ∀ j k (hj : j < a.size) (hk : k < a.size), j ≤ k → a[j] ≤ a[k])
    (ok : q ≤ size) :
    ∃ i, ∃ hi : i < a.size, a[i] ≤ q ∧ (∀ j (hj : j < a.size), i < j → q < a[j]) ∧
      ((locate points a size q).bind (·.receipt)).map (·.deliveries) =
        some [.write (.lexical ⟨1⟩ ⟨51⟩) (Distance.word (i + 1 : Int)),
              .write (.lexical ⟨1⟩ ⟨52⟩) (Distance.word ((q : Int) - a[i] + 1))] := by
  obtain ⟨i, hi, left, right, handoff⟩ := predecessor a size q original nonempty first sorted ok
  refine ⟨i, hi, left, right, ?_⟩
  rw [handoff]
  apply Distance.freshWrites ⟨⟨1⟩, siteKey⟩ i a[i] q (by omega)

private def coordinates (g : Points) (starts : Array Nat) (size q : Nat) (site := original) :
    Option (Int × Int) := do
  let some r := (← locate g starts size q site).receipt | none
  let [.write (.lexical _ ⟨51⟩) (.integer _ x),
       .write (.lexical _ ⟨52⟩) (.integer _ y)] := r.deliveries | none
  return (x, y)

-- At byte 9 the last middle is 2 but the caller needs element 1.
private def samplePair (q : Nat) :=
  (coordinates points #[0, 7, 18] 18 q, coordinates strict #[0, 7, 18] 18 q)

#guard samplePair 6 == (some (1, 7), some (1, 7))
#guard samplePair 7 == (some (2, 1), some (1, 8))
#guard samplePair 9 == (some (2, 3), some (2, 3))
#guard samplePair 18 == (some (3, 1), some (2, 12))
#guard [points, strict].all fun g => coordinates g #[0] 0 0 == some (1, 1)
#guard [original, displaced, cycle].all fun site =>
  coordinates points #[0, 7] 10 7 site == some (2, 1) &&
  coordinates points #[0, 7] 10 9 site == some (2, 3) &&
  coordinates points #[0, 7] 10 10 site == some (2, 4) &&
  coordinates points #[0, 7, 11] 11 11 site == some (3, 1)

-- The earlier failure leaves no prepared line. Reversing only the two
-- offsets after a valid search leaves a line but still no receipt.
#guard match locate points #[0, 7, 18] 18 19 with
  | some ⟨[], some error, none⟩ => error == Distance.assertionFailed
  | _ => false
#guard match locate points #[0, 7, 18] 18 9 swapSources with
  | some ⟨[(field, .integer _ 2)], some error, none⟩ =>
    field == Distance.line && error == Distance.assertionFailed
  | _ => false

#eval [6, 7, 9, 18].map samplePair

end CoDIR.Core.Position.Search
