import LocateSpan

/- The reader's own try_locate_line, reached while rendering a finding.
   The table comes from a live read. See Core.md for supplied operations. -/
namespace CoDIR.Core.Position.ReaderLine

open Distance (Points)

def frame : Link .scope := ⟨15⟩
def source : Link .input := ⟨80⟩
def starts : Link .input := ⟨81⟩
def atByte : Link .input := ⟨82⟩
def position : Link .input := ⟨83⟩
def pastSlot : Link .input := ⟨84⟩
def owner : Owner := .parameter ⟨40⟩
def following : Link .localValue := ⟨16⟩
def zero : Link .element := ⟨6⟩
def nextStart : Link .element := ⟨7⟩

-- Supplied primitive sites in the two short-circuit tests and the LF store.
def beyond : Link .call := ⟨36⟩
def empty : Link .call := ⟨37⟩
def nonzero : Link .call := ⟨38⟩
def locate : Link .call := ⟨39⟩
def hasNext : Link .call := ⟨40⟩
def tooFar : Link .call := ⟨41⟩
def later : Link .call := ⟨42⟩
def minusLength : Link .call := ⟨43⟩

def checkSize : Link .point := ⟨49⟩
def checkCount : Link .point := ⟨50⟩
def readFirst : Link .point := ⟨51⟩
def checkFirst : Link .point := ⟨52⟩
def early : Link .point := ⟨53⟩
def checkLine : Link .point := ⟨54⟩
def readNext : Link .point := ⟨55⟩
def saveNext : Link .point := ⟨56⟩
def checkNext : Link .point := ⟨57⟩
def checkOffset : Link .point := ⟨58⟩
def late : Link .point := ⟨59⟩
def storeLF : Link .point := ⟨60⟩
def storeEOF : Link .point := ⟨61⟩
def done : Link .point := ⟨62⟩

private def span (lo hi : Nat) : Span :=
  ⟨⟨⟨.samePackage, "bundled/pcl/IndexedSource.cod"⟩, 1⟩, lo, hi⟩

private def point (lo hi : Nat) (op : Operation) : Point := ⟨span lo hi, frame, op, []⟩
private def next (pc : Link .point) : ExitPath := ⟨[], .next pc⟩
private def result (value : Bool) : Operation :=
  .returnValue (.literal (.boolean value)) ⟨[], .returnTo frame⟩

def points : Points :=
  let line := Place.field (.input position) LocateSpan.row .writable (.value (.nominal wordType))
  (∅ : Points)
  |>.insert checkSize (point 909 929 (.test (.result beyond) (next early) (next checkCount)))
  |>.insert checkCount (point 933 955 (.test (.result empty) (next early) (next readFirst)))
  |>.insert readFirst (point 959 974 (.selectElement zero
      ⟨.input starts, .literal (.integer (.nominal wordType) 0), owner, .readOnly⟩ (next checkFirst)))
  |>.insert checkFirst (point 959 990 (.test (.result nonzero) (next early) ⟨[], .nextCall locate⟩))
  |>.insert early (point 992 1004 (result false))
  |>.insert checkLine (point 1073 1099 (.test (.result hasNext) (next readNext) (next storeEOF)))
  |>.insert readNext (point 1123 1143 (.selectElement nextStart
      ⟨.input starts, .read line, owner, .readOnly⟩ (next saveNext)))
  |>.insert saveNext (point 1111 1143 (.initialize (.localValue following)
      (.transferBits (.read (.element nextStart))) (next checkNext)))
  |>.insert checkNext (point 1156 1174 (.test (.result tooFar) (next late) (next checkOffset)))
  |>.insert checkOffset (point 1180 1193 (.test (.result later) (next storeLF) (next late)))
  |>.insert late (point 1196 1208 (result false))
  |>.insert storeLF (point 1217 1244 (.assign (.input pastSlot)
      (.transferBits (.result minusLength)) (next done)))
  |>.insert storeEOF (point 1266 1285 (.assign (.input pastSlot)
      (.transferBits (.size (.input source))) (next done)))
  |>.insert done (point 1296 1307 (result true))

def positionCall : Call :=
  let shared := fun ty => Storage.borrow ⟨.nominal ty, owner, .readOnly, .required⟩
  let p := Owner.parameter ⟨41⟩
  let out := Storage.borrow ⟨.nominal LocateSpan.pointType, p, .writable, .required⟩
  { site := span 1009 1064, scope := frame
    writtenName := some ⟨⟨"locate_source_position", span 1009 1031⟩, ⟨6⟩⟩
    target := .lexical LocateSpan.locateFamily, substitution := [.argument (.owner owner), .argument (.owner p)]
    explicitArguments := [
      ⟨⟨111⟩, span 1032 1038, none, LocateSpan.input,
        .selected (.read (.input source)) (shared bytes)⟩,
      ⟨⟨112⟩, span 1040 1045, none, lines,
        .selected (.read (.input starts)) (shared LocateSpan.lineTable)⟩,
      ⟨⟨113⟩, span 1047 1053, none, given, .selected (.read (.input atByte)) (.value (.nominal offset))⟩,
      ⟨⟨114⟩, span 1055 1063, none, LocateSpan.output, .selected (.read (.input position)) out⟩]
    callerDefaults := [], definitionDefaults := [], effects := ⟨[], []⟩, failures := []
    completion := .void (next checkLine) }

-- The indexed error carries the offending subscript and logical count.
-- Missing graph evidence is none, distinct from either Boolean result.
inductive Exit where
  | returned (value : Bool)
  | outOfBounds (index count : Nat)
  | raised (error : Id .type)
  deriving BEq

structure Observation where
  writes : List ScalarDelivery
  exit : Exit

private def branch (g : Points) (pc : Link .point) (test : Link .call) (value : Bool) :
    Option Destination := do
  let some ⟨_, _, .test (.result k) ⟨[], yes⟩ ⟨[], no⟩, []⟩ := g[pc]? | none
  guard (k == test)
  return if value then yes else no

private def finish (g : Points) (pc : Link .point) (writes : List ScalarDelivery) :
    Option Observation := do
  let some ⟨_, _, .returnValue (.literal (.boolean v)) ⟨[], .returnTo scope⟩, []⟩ := g[pc]? | none
  guard (scope == frame)
  return ⟨writes, .returned v⟩

def offsetValue (q : Nat) : Scalar := .integer (.nominal offset) q

private def store (g : Points) (pc : Link .point) (writes : List ScalarDelivery)
    (target : ScalarTarget .payload) (size : Nat) (followingStart : Option Nat) :
    Option Observation := do
  let some ⟨_, _, .assign (.input slot) (.transferBits rhs) ⟨[], .next endAt⟩, []⟩ := g[pc]? | none
  guard (slot == pastSlot)
  let value ← match rhs with
    | .size (.input base) => do
      guard (base == source)
      pure size
    | .result op => do
      -- The selected ByteOffset minus ByteLength operation needs
      -- 1 <= byte_distance(0, next). The prior test gives q < next.
      let some (n + 1) := followingStart | none
      guard (op == minusLength)
      pure n
    | _ => none
  finish g endAt (writes ++ [.write target (offsetValue value)])

-- The point writes have happened before either test of next.
def validate (g : Points) (pc : Link .point) (writes : List ScalarDelivery)
    (target : ScalarTarget .payload) (size q n : Nat) : Option Observation := do
  let .next second ← branch g pc tooFar (size < n) | none
  if second == late then return ← finish g second writes
  let .next dest ← branch g second later (q < n) | none
  if dest == late then return ← finish g dest writes
  store g dest writes target size (some n)

-- The diagnostic owns an ordinary point here. Read the payload
-- actually written in this activation, selected by target and field.
def readMember (writes : List ScalarDelivery) (record : RecordSelection)
    (field : Link .field) : Option Nat := do
  let .lexical activation object := record | none
  writes.findSome? fun
    | .write (.field (.lexical a t) key) (.integer (.nominal ty) (.ofNat n)) =>
      if a == activation && t == object && key == field && ty == wordType then some n else none
    | _ => none

-- The edit uses the zero-based index of the current line
-- where the one-based line number selects the next start.
def previous : Link .call := ⟨44⟩

def afterPosition (g : Points) (pc : Link .point) (writes : List ScalarDelivery)
    (record : RecordSelection) (target : ScalarTarget .payload) (table : Array Nat)
    (size q : Nat) : Option Observation := do
  let line ← readMember writes record LocateSpan.row
  let .next dest ← branch g pc hasNext (line < table.size) | none
  if dest == storeEOF then return ← store g dest writes target size none
  let some ⟨_, _, .selectElement e ⟨.input base, index, _, .readOnly⟩ ⟨[], .next save⟩, []⟩ :=
    g[dest]? | none
  guard (base == starts)
  let i ← match index with
    | .read (.field (.input slot) key _ _) => do
      guard (slot == position)
      readMember writes record key
    | .result op => do
      guard (op == previous && line > 0)
      pure (line - 1)
    | _ => none
  let some n := table[i]? | return ⟨writes, .outOfBounds i table.size⟩
  let some ⟨_, _, .initialize (.localValue slot) (.transferBits (.read (.element use)))
      ⟨[], .next test⟩, []⟩ := g[save]? | none
  guard (slot == following && e == use)
  validate g test writes target size q n

-- The caller supplies the readonly arrays and the saved offset.
-- The invocation reads those same inputs and writes into the lent point.
private def invokePosition (g : Points) (c inner : Call) (record : RecordSelection)
    (target : ScalarTarget .payload) (table : Array Nat) (size q : Nat) : Option Observation := do
  let .lexical family := c.target | none
  let .void ⟨[], .next pc⟩ := c.completion | none
  let inputs ← c.explicitArguments.mapM fun a => do
    let .selected (.read (.input slot)) _ := a.operand | none
    return (slot, a.formal)
  guard (family == LocateSpan.locateFamily &&
    inputs == [(source, LocateSpan.input), (starts, lines), (atByte, given), (position, LocateSpan.output)])
  let found ← Search.locate Search.points table size q inner
  match found.error, found.receipt with
  | some error, none => return ⟨[], .raised error⟩
  | none, some receipt =>
    let writes ← LocateSpan.writes inner.completion record receipt.deliveries
    afterPosition g pc writes record target table size q
  | _, _ => none

def run (g : Points) (table : Array Nat) (size q : Nat) (pointLoan : RecordLoan)
    (past : PreparedArgument) (inner := original) : Option Observation := do
  let .scalarLoan target .writable := past | none
  let .present record .writable := pointLoan | none
  let .next pc ← branch g checkSize beyond (size < q) | none
  if pc == early then return ← finish g pc []
  let .next dest ← branch g pc empty (table.size == 0) | none
  if dest == early then return ← finish g dest []
  let some ⟨_, _, .selectElement e ⟨.input base, .literal (.integer (.nominal ty) 0), _, .readOnly⟩
    ⟨[], .next test⟩, []⟩ := g[dest]? | none
  guard (base == starts && ty == wordType && e == zero)
  let some first := table[0]? | return ⟨[], .outOfBounds 0 table.size⟩
  match ← branch g test nonzero (first != 0) with
  | .next stop => finish g stop []
  | .nextCall k =>
    guard (k == locate)
    invokePosition g positionCall inner record target table size q
  | _ => none

-- A saved ByteOffset and a readonly loan cannot serve as the destination.
theorem needsWrite (g : Points) (a : Array Nat) (size q : Nat) (p : RecordLoan)
    (t : ScalarTarget .payload) (v : Scalar) :
    run g a size q p (.scalar v) = none ∧
    run g a size q p (.scalarLoan t .readOnly) = none := ⟨rfl, rfl⟩

attribute [local simp] checkSize checkCount readFirst checkFirst early checkLine readNext
  saveNext checkNext checkOffset late storeLF storeEOF done next result point

theorem beyondSource (a : Array Nat) (size q : Nat) (p : RecordSelection)
    (t : ScalarTarget .payload) (bad : size < q) :
    run points a size q (.present p .writable) (.scalarLoan t .writable) =
      some ⟨[], .returned false⟩ := by
  simp only [run, branch, finish, points, Std.HashMap.getElem?_insert]
  simp [bad, guard]

theorem lateMiss (writes : List ScalarDelivery) (t : ScalarTarget .payload)
    (size q n : Nat) (bad : size < n ∨ n ≤ q) :
    validate points checkNext writes t size q n = some ⟨writes, .returned false⟩ := by
  simp only [validate, branch, finish, points, Std.HashMap.getElem?_insert]
  by_cases h : size < n
  · simp [guard, h]
  · simp [guard, h, Nat.not_lt.mpr (bad.resolve_left h)]

theorem lineEnd (writes : List ScalarDelivery) (t : ScalarTarget .payload)
    (size q n : Nat) (inside : n ≤ size) (after : q < n) :
    validate points checkNext writes t size q n =
      some ⟨writes ++ [.write t (offsetValue (n - 1))], .returned true⟩ := by
  cases n with
  | zero => omega
  | succ n =>
    simp only [validate, branch, store, finish, points, Std.HashMap.getElem?_insert]
    simp [guard, Nat.not_lt.mpr inside, after]

-- Start at the callee's two received locals. Use the actual stores
-- before reading the line, including on a malformed next start.
theorem useWrittenLine (activation : ActivationRef) (object : TargetRef)
    (t : ScalarTarget .payload) (a : Array Nat) (size q line : Nat) (col : Int) :
    let p := RecordSelection.lexical activation object
    let x := Distance.word line
    let y := Distance.word col
    let written := [ScalarDelivery.write (.field p LocateSpan.row) x,
                    .write (.field p LocateSpan.col) y]
    (LocateSpan.writes original.completion p
      [.write (.lexical ⟨1⟩ ⟨51⟩) x, .write (.lexical ⟨1⟩ ⟨52⟩) y]).bind
      (fun changes => afterPosition points checkLine changes p t a size q) =
      if h : line < a.size then validate points checkNext written t size q a[line]
      else some ⟨written ++ [.write t (offsetValue size)], .returned true⟩ := by
  dsimp only
  rw [LocateSpan.bothFields]
  have act : (activation == activation) = true := by
    change (activation.index == activation.index) = true
    simp
  have obj : (object == object) = true := by
    change (object.index == object.index) = true
    simp
  simp only [afterPosition, branch, store, finish, points, Std.HashMap.getElem?_insert]
  by_cases inside : line < a.size <;>
    simp [readMember, Distance.word, act, obj, guard, inside]

private def changeIndex (index : Source) : Points := points.modify readNext fun p =>
  match p.operation with
  | .selectElement key item exit =>
    { p with operation := .selectElement key { item with index } exit }
  | _ => p

-- Project just the observations of the diagnostic caller. Match the
-- whole owner, destination and nominal type before displaying values.
private def observe (table : Array Nat) (size q : Nat) (g := points) (inner := original) :
    Option (List (String × Int) × Exit) := do
  let report ← run g table size q (.present (.lexical ⟨8⟩ ⟨71⟩) .writable)
    (.scalarLoan (.lexical ⟨8⟩ ⟨73⟩) .writable) inner
  let values ← report.writes.mapM fun (d : ScalarDelivery) => match d with
    | .write (.field (.lexical ⟨8⟩ ⟨71⟩) key) (.integer (.nominal ty) n) => do
      guard (ty == wordType)
      if key == LocateSpan.row then return ("line", n)
      guard (key == LocateSpan.col)
      return ("column", n)
    | .write (.lexical ⟨8⟩ ⟨73⟩) (.integer (.nominal ty) n) => do
      guard (ty == offset)
      return ("past", n)
    | _ => none
  return (values, report.exit)

private def hit (line column past : Int) : Option (List (String × Int) × Exit) :=
  some ([("line", line), ("column", column), ("past", past)], .returned true)

private def sample := #[0, 7, 18]
#guard observe sample 18 6 == hit 1 7 6
#guard observe sample 18 9 == hit 2 3 17
#guard observe #[0, 7] 18 9 == hit 2 3 18
#guard observe sample 18 18 == hit 3 1 18
#guard observe #[0] 0 0 == hit 1 1 0
#guard observe sample 18 9 points swapSources == some ([], .raised Distance.assertionFailed)
#guard observe sample 18 19 == some ([], .returned false)
#guard observe #[] 18 9 == some ([], .returned false)
#guard observe #[1] 18 9 == some ([], .returned false)
#guard observe #[0, 7, 19] 18 9 == some ([("line", 2), ("column", 3)], .returned false)
#guard observe sample 18 9 (changeIndex (.result previous)) ==
  some ([("line", 2), ("column", 3)], .returned false)
#guard observe sample 18 9 (changeIndex (.read (.field (.input position)
    LocateSpan.col .writable (.value (.nominal wordType))))) ==
  some ([("line", 2), ("column", 3)], .outOfBounds 3 3)

-- The edited input ends its mixed call with "lines[low] -> )".
-- The reader's own source_position remains unchanged.
private def edited := #[0, 67, 78, 79, 130, 181, 182, 266, 329, 418, 463, 562, 564, 565,
  597, 641, 642, 671, 688, 712, 714, 715, 793, 889, 984, 1017, 1041, 1068, 1090, 1119,
  1160, 1199, 1225, 1242, 1269, 1279, 1285, 1383, 1407, 1445, 1447]
#guard observe edited 1447 1381 == hit 37 97 1382

#eval (observe edited 1447 1381).map Prod.fst
#eval [observe sample 18 19, observe #[0, 7, 19] 18 9, observe sample 18 9].map
  (fun report => report.map Prod.fst)

end CoDIR.Core.Position.ReaderLine
