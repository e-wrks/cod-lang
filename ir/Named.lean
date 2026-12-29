import Core

/- The control points of Spelling.named, and the operands of its byte
   comparison. See Core.md for the primitive operations and valid spans. -/
namespace CoDIR.Core.Named

abbrev Points := Std.HashMap (Link .point) Point

-- Input 4 is the readonly SourceBytes loan from word. Input 5 is first,
-- input 6 is past and input 7 is the spelling.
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

-- Binary primitive sites from the prepared body. Each pair is in argument
-- order. The two input roles are independent even if the owners coincide.
abbrev Uses := List (Link .call × Operand × Operand)

def spelling : Link .input := ⟨7⟩
def spellingOwner : Link .owner := ⟨4⟩
def readText : Link .call := ⟨5⟩
def wordType : Id .type := ⟨3, 6⟩
def byteType : Id .type := ⟨3, 7⟩

def uses : Uses :=
  [(plusIndex,
    .selected (.read (.input ⟨5⟩)) (.value (.nominal offset)),
    .selected (.read (.localValue index)) (.value (.nominal lengthType))),
   (readText,
    .selected (.read (.input spelling))
      (.borrow ⟨.nominal string, .parameter spellingOwner, .readOnly, .required⟩),
    .selected (.toBacking (.nominal lengthType) (.read (.localValue index)))
      (.value (.nominal wordType))),
   (byteDiffers,
    .selected (.read (.element ⟨1⟩)) (.value (.nominal byteType)),
    .selected (.result readText) (.value (.nominal byteType)))]

-- Both reads remain. Only the second operand of != changes.
def repeatedByte : Uses :=
  uses.map fun (k, a, b) => (k, a, if k == byteDiffers then a else b)

-- The loop index can be converted to an offset through UInt64. This
-- yields an in-bounds index here, but loses the start of the span.
def unshifted : Points :=
  points.modify selectByte fun p =>
    match p.operation with
    | .selectElement id elem next =>
      let raw := Source.toBacking (.nominal lengthType) (.read (.localValue index))
      let moved := { elem with index := .fromBacking (.nominal offset) raw }
      { p with operation := .selectElement id moved next }
    | _ => p

private def sourceIndex (args : Uses) (expr : Source) (start i : Nat) : Option Nat := do
  match expr with
  | .result k =>
    guard (k == plusIndex)
    let some (.selected (.read (.input base)) (.value (.nominal a)),
              .selected (.read (.localValue step)) (.value (.nominal b))) := args.lookup k | none
    guard (base == ⟨5⟩ && a == offset && step == index && b == lengthType)
    return start + i
  | .fromBacking (.nominal ty) (.toBacking (.nominal fromTy) (.read (.localValue slot))) =>
    guard (ty == offset && fromTy == lengthType && slot == index)
    return i
  | _ => none

private def operand (element : Link .element) (x y : α) (arg : Operand) : Option α := do
  let .selected src (.value (.nominal ty)) := arg | none
  guard (ty == byteType)
  match src with
  | .read (.element id) =>
    guard (id == element)
    return x
  | .result k =>
    guard (k == readText)
    return y
  | _ => none

-- Passing a reader that returns its own coordinates observes origins.
-- The loop uses the same operation with actual bytes.
def atPoint (g : Points) (pc : Destination) (args : Uses)
    (read : Borrow → Nat → Option α) (start i : Nat) :
    Option (Link .point × α × α) := do
  let .next key := pc | none
  let some ⟨_, _, .selectElement element array ⟨[], .next test⟩, []⟩ := g[key]? | none
  let ⟨.input src, expr, .parameter role, .readOnly⟩ := array | none
  let x ← read ⟨src, role⟩ (← sourceIndex args expr start i)
  let some (.selected (.read (.input textSlot))
        (.borrow ⟨.nominal ty, .parameter textRole, .readOnly, .required⟩),
      .selected (.toBacking (.nominal brand) (.read (.localValue slot)))
        (.value (.nominal target))) := args.lookup readText | none
  guard (ty == string && brand == lengthType && slot == index && target == wordType)
  let y ← read ⟨textSlot, textRole⟩ i
  let (a, b) ← args.lookup byteDiffers
  return (test, ← operand element x y a, ← operand element x y b)

theorem operands (read : Borrow → Nat → Option α) (start i : Nat) :
    atPoint points (.next selectByte) uses read start i = (do
      let x ← read ⟨source, owner⟩ (start + i)
      let y ← read ⟨spelling, spellingOwner⟩ i
      return (compareByte, x, y)) := by
  simp only [atPoint, points, entry, loopHead, selectByte, compareByte, reject, accept,
    Std.HashMap.getElem?_insert]
  simp [point]
  rfl

theorem sourceTwice (read : Borrow → Nat → Option α) (start i : Nat) :
    atPoint points (.next selectByte) repeatedByte read start i = (do
      let x ← read ⟨source, owner⟩ (start + i)
      let _ ← read ⟨spelling, spellingOwner⟩ i
      return (compareByte, x, x)) := by
  simp only [atPoint, points, entry, loopHead, selectByte, compareByte, reject, accept,
    Std.HashMap.getElem?_insert]
  simp [point]
  rfl

theorem spanIgnored (read : Borrow → Nat → Option α) (start i : Nat) :
    atPoint unshifted (.next selectByte) uses read start i = (do
      let x ← read ⟨source, owner⟩ i
      let y ← read ⟨spelling, spellingOwner⟩ i
      return (compareByte, x, y)) := by
  simp only [atPoint, unshifted, points, entry, loopHead, selectByte, compareByte, reject, accept,
    Std.HashMap.getElem?_modify, Std.HashMap.getElem?_insert]
  simp [point]
  rfl

-- At the same numeric position and with a common actual owner the
-- two reads still select different inputs.
theorem sharedOwner (actual : Link .owner → α) (common : actual spellingOwner = actual owner)
    (i : Nat) :
    atPoint points (.next selectByte) uses
        (fun loan pos => some (loan.input, actual loan.owner, pos)) 0 i =
      some (compareByte, (source, actual owner, i), (spelling, actual owner, i)) := by
  simp [operands, common]

private theorem sameReads (read : Borrow → Nat → Option α) (start i : Nat) :
    atPoint skipMismatch (.next selectByte) uses read start i =
      atPoint points (.next selectByte) uses read start i := by
  simp only [atPoint, skipMismatch, points, entry, loopHead, selectByte, compareByte, reject, accept,
    Std.HashMap.getElem?_modify, Std.HashMap.getElem?_insert]
  rfl

private def step (g : Points) (args : Uses) (pc : Destination) (readByte : ReadByte)
    (start i : Nat) (b : UInt8) : Option Destination := do
  let read := fun (base : Borrow) (pos : Nat) =>
    if base = ⟨source, owner⟩ then readByte pos
    else if base = ⟨spelling, spellingOwner⟩ ∧ pos = i then some b else none
  let (test, x, y) ← atPoint g pc args read start i
  branch g test byteDiffers (x != y)

-- The remaining UTF-8 bytes measure the exclusive range. Only a
-- resume edge to this traversal advances the index by one.
private def scan (g : Points) (args : Uses) (traversal : Link .traversal) (body done : Destination)
    (readByte : ReadByte) (start i : Nat) : List UInt8 → Option Outcome
  | [] => finish g done i
  | b :: rest => do
    let next ← step g args body readByte start i b
    match next with
    | .resume k =>
      guard (k == traversal)
      scan g args traversal body done readByte start (i + 1) rest
    | other => finish g other (i + 1)

def run (g : Points) (readByte : ReadByte) (start stop : Nat) (text : List UInt8)
    (args := uses) : Option Outcome := do
  let pc ← branch g entry lengthDiffers (stop - start != text.length)
  let .next key := pc | none
  let some p := g[key]? | none
  match p.operation with
  | .iterate k ⟨.constructed range, item, ⟨[], body⟩, ⟨[], done⟩⟩ =>
    let .range (.literal (.integer (.nominal ty) 0)) (.read (.localValue limit))
      .exclusive := bounds | none
    guard (range == interval && ty == lengthType && item == index && limit == size)
    scan g args k body done readByte start 0 text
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

private theorem iteration (readByte : ReadByte) (start i : Nat) (b x : UInt8)
    (available : readByte (start + i) = some x) :
    step points uses (.next selectByte) readByte start i b =
      some (if x != b then .next reject else .resume visit) := by
  simp only [step, operands]
  simp only [branch, points, compareByte, reject, accept,
    Std.HashMap.getElem?_insert]
  simp [point, guard, available, source, spelling]

private abbrev walk (readByte : ReadByte) (start i : Nat) :=
  scan points uses visit (.next selectByte) (.next accept) readByte start i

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
    simp [walk, scan, iteration _ _ _ b b head, guard, Nat.add_assoc, Nat.add_comm 1] at tail ⊢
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
  simp [walk, scan, iteration _ _ _ y x diff, ne, rejected]

-- Reading a different byte now takes the very same back edge as equality.
theorem changedEdge (readByte : ReadByte) (start i : Nat) (b x : UInt8)
    (available : readByte (start + i) = some x) :
    step skipMismatch uses (.next selectByte) readByte start i b = some (.resume visit) := by
  simp only [step, sameReads, operands]
  simp only [branch, skipMismatch, points, compareByte,
    reject, accept, Std.HashMap.getElem?_modify, Std.HashMap.getElem?_insert]
  simp [point, guard, available, source, spelling]

private def compareWith (other : Points) (args : Uses) (input : String)
    (start stop : Nat) (s : String) :=
  let src := input.toUTF8
  let check := fun g ops => (run g (fun i => src[i]?) start stop s.toUTF8.data.toList ops).map
    fun r => (r.answer, r.pairs)
  (check points uses, check other args)

private def probe := compareWith skipMismatch uses "x SourceLines" 2

#eval probe 13 "SourceLine"
#eval probe 13 "XourceLines"
#eval probe 13 "SourceLineX"
#eval probe 13 "SourceLines"
#eval probe 2 ""

#eval compareWith points repeatedByte "a界" 1 4 "畍"
#eval compareWith points repeatedByte "a界" 1 4 "界"
#eval compareWith points repeatedByte "a界" 1 4 "a"
#eval compareWith points repeatedByte "a界" 4 4 ""
#eval compareWith unshifted uses "x SourceLines" 2 13 "SourceLines"
#eval compareWith unshifted uses "a界!" 1 4 "界"
#eval compareWith unshifted uses "a界!" 0 1 "a"
#eval compareWith unshifted uses "a界!" 5 5 ""

end CoDIR.Core.Named
