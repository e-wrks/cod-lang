import Core

/- The control points of Spelling.named, at the boundary of its primitive
   operations. See Core.md for the supplied results and valid spans. -/
namespace CoDIR.Core.Named

abbrev Points := Std.HashMap (Link .point) Point

-- Input 4 is the readonly SourceBytes loan from word. The primitive
-- sites supply distance != size, first + i and the unequal-byte test.
def source : Link .input := ⟨4⟩
def owner : Link .owner := ⟨3⟩
def size : Link .localValue := ⟨3⟩
def index : Link .localValue := ⟨4⟩
def lengthDiffers : Link .call := ⟨2⟩
def plusIndex : Link .call := ⟨3⟩
def byteDiffers : Link .call := ⟨4⟩
def lengthType : Id .type := ⟨3, 5⟩
def frame : Link .scope := ⟨2⟩
def interval : Link .construction := ⟨1⟩
def visit : Link .traversal := ⟨1⟩
def entry : Link .point := ⟨4⟩
def loopHead : Link .point := ⟨5⟩
def selectByte : Link .point := ⟨6⟩
def compareByte : Link .point := ⟨7⟩
def reject : Link .point := ⟨8⟩
def accept : Link .point := ⟨9⟩

private def point (start stop : Nat) (op : Operation) : Point :=
  ⟨⟨⟨⟨.samePackage, "compiler/Spelling.cod"⟩, 1⟩, start, stop⟩, frame, op, []⟩

def bounds : Initialization :=
  .range (.literal (.integer (.nominal lengthType) 0)) (.read (.localValue size)) .exclusive

def points : Points :=
  (∅ : Points)
  |>.insert entry (point 510 544 (.test (.result lengthDiffers)
      ⟨[], .next reject⟩ ⟨[], .next loopHead⟩))
  |>.insert loopHead (point 563 675 (.iterate visit
      ⟨.constructed interval, index, ⟨[], .next selectByte⟩, ⟨[], .next accept⟩⟩))
  |>.insert selectByte (point 609 626 (.selectElement ⟨1⟩
      ⟨.input source, .result plusIndex, .parameter owner, .readOnly⟩ ⟨[], .next compareByte⟩))
  |>.insert compareByte (point 609 655 (.test (.result byteDiffers)
      ⟨[], .next reject⟩ ⟨[], .resume visit⟩))
  |>.insert reject (point 546 558 (.returnValue (.literal (.boolean false)) ⟨[], .returnTo frame⟩))
  |>.insert accept (point 680 691 (.returnValue (.literal (.boolean true)) ⟨[], .returnTo frame⟩))

-- Keep the comparison and both returns. Redirect only its mismatch edge.
def skipMismatch : Points :=
  points.modify compareByte fun p =>
    match p.operation with
    | .test cond _ same => { p with operation := .test cond same same }
    | _ => p

structure Outcome where
  endpoint : Link .point
  answer : Bool
  pairs : Nat
  deriving DecidableEq

private def branch (g : Points) (key : Link .point) (site : Link .call)
    (different : Bool) : Option Destination := do
  let some ⟨_, _, .test (.result k) ⟨[], yes⟩ ⟨[], no⟩, []⟩ := g[key]? | none
  guard (k == site)
  return if different then yes else no

private def finish (g : Points) (pc : Destination) (pairs : Nat) : Option Outcome := do
  let .next key := pc | none
  let some ⟨_, _, .returnValue (.literal (.boolean answer)) ⟨[], .returnTo scope⟩, []⟩ :=
    g[key]? | none
  guard (scope == frame)
  return ⟨key, answer, pairs⟩

abbrev ReadByte := Nat → Option UInt8

private def step (g : Points) (pc : Destination) (readByte : ReadByte)
    (pos : Nat) (b : UInt8) : Option Destination := do
  let .next key := pc | none
  let some ⟨_, _, .selectElement _
      ⟨.input src, .result k, .parameter role, .readOnly⟩ ⟨[], .next test⟩, []⟩ := g[key]? | none
  guard (src == source && k == plusIndex && role == owner)
  let actual ← readByte pos
  branch g test byteDiffers (actual != b)

-- The remaining UTF-8 bytes measure the exclusive range. Only a
-- resume edge to this traversal advances the index by one.
private def scan (g : Points) (traversal : Link .traversal) (body done : Destination)
    (readByte : ReadByte) (start i : Nat) : List UInt8 → Option Outcome
  | [] => finish g done i
  | b :: rest => do
    let next ← step g body readByte (start + i) b
    match next with
    | .resume k =>
      guard (k == traversal)
      scan g traversal body done readByte start (i + 1) rest
    | other => finish g other (i + 1)

def run (g : Points) (readByte : ReadByte) (start stop : Nat) (text : List UInt8) :
    Option Outcome := do
  let pc ← branch g entry lengthDiffers (stop - start != text.length)
  let .next key := pc | none
  let some p := g[key]? | none
  match p.operation with
  | .iterate k ⟨.constructed range, item, ⟨[], body⟩, ⟨[], done⟩⟩ =>
    let .range (.literal (.integer (.nominal ty) 0)) (.read (.localValue limit))
      .exclusive := bounds | none
    guard (range == interval && ty == lengthType && item == index && limit == size)
    scan g k body done readByte start 0 text
  | _ => finish g pc 0

private theorem lengthBranch (d : Bool) :
    branch points entry lengthDiffers d =
      some (if d then .next reject else .next loopHead) := by
  simp only [branch, points, entry, loopHead, selectByte, compareByte, accept, reject,
    Std.HashMap.getElem?_insert]
  simp [point, guard]

private theorem rejected (n : Nat) :
    finish points (.next reject) n = some ⟨reject, false, n⟩ := by
  simp only [finish, points, entry, loopHead, selectByte, compareByte, reject, accept,
    Std.HashMap.getElem?_insert]
  simp [point, guard]

private theorem iteration (readByte : ReadByte) (pos : Nat) (b x : UInt8)
    (available : readByte pos = some x) :
    step points (.next selectByte) readByte pos b =
      some (if x != b then .next reject else .resume visit) := by
  simp only [step, branch, points, entry, loopHead, selectByte, compareByte, reject, accept,
    Std.HashMap.getElem?_insert]
  simp [point, guard, available]

private abbrev walk (readByte : ReadByte) (start i : Nat) :=
  scan points visit (.next selectByte) (.next accept) readByte start i

theorem differentLength (readByte : ReadByte) (start stop : Nat) (text : List UInt8)
    (h : stop - start ≠ text.length) :
    run points readByte start stop text = some ⟨reject, false, 0⟩ := by
  unfold run
  rw [lengthBranch, bne_iff_ne.mpr h]
  simp only [points, reject, accept, Std.HashMap.getElem?_insert]
  simp [point]
  exact rejected 0

private theorem equalLength (readByte : ReadByte) (start stop : Nat) (text : List UInt8)
    (h : stop - start = text.length) :
    run points readByte start stop text = walk readByte start 0 text := by
  unfold run
  rw [lengthBranch, h]
  simp only [points, loopHead, selectByte, compareByte, accept, reject, Std.HashMap.getElem?_insert]
  simp [point, guard, bounds, walk]
  rfl

-- The reader is unconstrained beyond the matching prefix.
private theorem advance (readByte : ReadByte) (start i : Nat) (same rest : List UInt8)
    (h : ∀ j x, same[j]? = some x → readByte (start + (i + j)) = some x) :
    walk readByte start i (same ++ rest) = walk readByte start (i + same.length) rest := by
  induction same generalizing i with
  | nil => rfl
  | cons b bs ih =>
    have head : readByte (start + i) = some b := h 0 b rfl
    have tail := ih (i + 1) (fun j x eq => by
      rw [Nat.add_assoc, Nat.add_comm 1 j]
      exact h (j + 1) x eq)
    simp [walk, scan, iteration _ _ b b head, guard, Nat.add_assoc, Nat.add_comm 1] at tail ⊢
    exact tail

theorem allEqual (readByte : ReadByte) (start : Nat) (text : List UInt8)
    (h : ∀ j x, text[j]? = some x → readByte (start + j) = some x) :
    run points readByte start (start + text.length) text = some ⟨accept, true, text.length⟩ := by
  have a := advance readByte start 0 text [] (by simpa using h)
  simp only [List.append_nil, Nat.zero_add] at a
  rw [equalLength _ _ _ _ (by omega), a]
  simp only [walk, scan, finish, points, accept, Std.HashMap.getElem?_insert]
  simp [point, guard]

theorem firstMismatch (readByte : ReadByte) (start : Nat) (same rest : List UInt8) (x y : UInt8)
    (h : ∀ j b, same[j]? = some b → readByte (start + j) = some b)
    (diff : readByte (start + same.length) = some x) (ne : x ≠ y) :
    run points readByte start (start + (same ++ y :: rest).length) (same ++ y :: rest) =
      some ⟨reject, false, same.length + 1⟩ := by
  rw [equalLength _ _ _ _ (by omega), advance _ _ 0 same _ (by simpa using h)]
  simp [walk, scan, iteration _ _ y x diff, ne, rejected]

-- Reading a different byte now takes the very same back edge as equality.
theorem changedEdge (readByte : ReadByte) (pos : Nat) (b x : UInt8)
    (available : readByte pos = some x) :
    step skipMismatch (.next selectByte) readByte pos b = some (.resume visit) := by
  simp only [step, branch, skipMismatch, points, entry, loopHead, selectByte, compareByte,
    reject, accept, Std.HashMap.getElem?_modify, Std.HashMap.getElem?_insert]
  simp [point, guard, available]

private def probe (stop : Nat) (s : String) :=
  let src := "x SourceLines".toUTF8
  let check := fun g => (run g (fun i => src[i]?) 2 stop s.toUTF8.data.toList).map
    fun r => (r.answer, r.pairs)
  (check points, check skipMismatch)

#eval probe 13 "SourceLine"
#eval probe 13 "XourceLines"
#eval probe 13 "SourceLineX"
#eval probe 13 "SourceLines"
#eval probe 2 ""

end CoDIR.Core.Named
