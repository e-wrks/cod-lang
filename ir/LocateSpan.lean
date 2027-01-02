import Search

/- The two live destinations of locate_span. See Core.md for the
   caller's supplied arguments and the scope of the observations. -/
namespace CoDIR.Core.Position.LocateSpan

def pointType : Id .type := ⟨3, 10⟩
def lineTable : Id .type := ⟨3, 9⟩
def source : Link .input := ⟨60⟩
def starts : Link .input := ⟨61⟩
def left : Link .input := ⟨62⟩
def right : Link .input := ⟨63⟩
def start : Link .input := ⟨64⟩
def finish : Link .input := ⟨65⟩
def checkOrder : Link .point := ⟨44⟩
def checkEnd : Link .point := ⟨45⟩
def reversedSpan : Link .point := ⟨46⟩
def beyondEnd : Link .point := ⟨47⟩
def ordered : Link .call := ⟨31⟩
def withinSize : Link .call := ⟨32⟩
def locateStart : Link .call := ⟨33⟩
def locateFinish : Link .call := ⟨34⟩
def frame : Link .scope := ⟨12⟩
def locateFamily : Id .family := ⟨1, 10⟩

-- Callee inputs, including Position.lines and Position.given. The
-- record members are distinct from the two structural result fields.
def input : Link .input := ⟨23⟩
def output : Link .input := ⟨24⟩
def row : Link .field := ⟨33⟩
def col : Link .field := ⟨34⟩
def storeLine : Link .point := ⟨25⟩
def storeColumn : Link .point := ⟨48⟩

private def atSpan (i j : Nat) : Span :=
  ⟨⟨⟨.samePackage, "compiler/SourcePosition.cod"⟩, 1⟩, i, j⟩

def caller : Body :=
  let order := atSpan 2275 2295
  let size := atSpan 2300 2326
  let fail := Operation.raiseError Distance.assertionFailed ⟨[], .propagate⟩
  let s := Owner.parameter ⟨34⟩
  let r := Owner.parameter ⟨35⟩
  let shared := fun ty => Storage.borrow ⟨.nominal ty, s, .readOnly, .required⟩
  let target := Storage.borrow ⟨.nominal pointType, r, .writable, .required⟩
  let firstCall : Call := {
    site := atSpan 2331 2382, scope := frame
    writtenName := some ⟨⟨"locate_source_position", atSpan 2331 2353⟩, ⟨7⟩⟩
    target := .lexical locateFamily, substitution := [.argument (.owner s), .argument (.owner r)]
    explicitArguments := [
      ⟨⟨90⟩, atSpan 2354 2360, none, input, .selected (.read (.input source)) (shared bytes)⟩,
      ⟨⟨91⟩, atSpan 2362 2367, none, lines, .selected (.read (.input starts)) (shared lineTable)⟩,
      ⟨⟨92⟩, atSpan 2369 2374, none, given, .selected (.read (.input left)) (.value (.nominal offset))⟩,
      ⟨⟨93⟩, atSpan 2376 2381, none, output, .selected (.read (.input start)) target⟩]
    callerDefaults := [], definitionDefaults := [], effects := ⟨[], []⟩, failures := []
    completion := .void ⟨[], .nextCall locateFinish⟩ }
  let secondCall : Call := { firstCall with
    site := atSpan 2387 2438
    writtenName := some ⟨⟨"locate_source_position", atSpan 2387 2409⟩, ⟨7⟩⟩
    explicitArguments := [
      ⟨⟨94⟩, atSpan 2410 2416, none, input, .selected (.read (.input source)) (shared bytes)⟩,
      ⟨⟨95⟩, atSpan 2418 2423, none, lines, .selected (.read (.input starts)) (shared lineTable)⟩,
      ⟨⟨96⟩, atSpan 2425 2429, none, given, .selected (.read (.input right)) (.value (.nominal offset))⟩,
      ⟨⟨97⟩, atSpan 2431 2437, none, output, .selected (.read (.input finish)) target⟩]
    completion := .void ⟨[], .returnTo frame⟩ }
  { scope := frame, entry := .next checkOrder
    points := (∅ : Distance.Points)
      |>.insert checkOrder ⟨order, frame, .test (.result ordered)
        ⟨[], .next checkEnd⟩ ⟨[], .next reversedSpan⟩, []⟩
      |>.insert checkEnd ⟨size, frame, .test (.result withinSize)
        ⟨[], .nextCall locateStart⟩ ⟨[], .next beyondEnd⟩, []⟩
      |>.insert reversedSpan ⟨order, frame, fail, []⟩
      |>.insert beyondEnd ⟨size, frame, fail, []⟩
    calls := (∅ : Std.HashMap (Link .call) Call)
      |>.insert locateStart firstCall |>.insert locateFinish secondCall
    constructions := {}, locals := {}, installations := {} }

-- Leave both calls and their byte offsets in place. Change one loan.
def twice : Body :=
  { caller with calls := caller.calls.modify locateFinish fun c =>
    { c with explicitArguments := c.explicitArguments.modify 3 fun a =>
      match a.operand with
      | .selected _ storage => { a with operand := .selected (.read (.input start)) storage }
      | _ => a } }

-- Continue the original source_position receipt at point 25.
def stores : Distance.Points :=
  let field := fun key => Place.field (.input output) key .writable (.value (.nominal wordType))
  (∅ : Distance.Points)
  |>.insert storeLine ⟨atBytes 1373 1392, ⟨9⟩, .assign (field row)
      (.transferBits (.read (.localValue ⟨8⟩))) ⟨[], .next storeColumn⟩, []⟩
  |>.insert storeColumn ⟨atBytes 1397 1430, ⟨9⟩, .assign (field col)
      (.transferBits (.read (.localValue ⟨9⟩))) ⟨[], .returnTo ⟨9⟩⟩, []⟩

-- Read each fresh local by its own slot within this invocation.
private def store (target : RecordSelection) (locals : List ScalarDelivery)
    (pc : Link .point) : Option (ScalarDelivery × Destination) := do
  let some ⟨_, _, .assign (.field (.input base) key .writable (.value (.nominal ty)))
    (.transferBits (.read (.localValue slot))) ⟨[], next⟩, []⟩ := stores[pc]? | none
  guard (base == output && ty == wordType)
  let localTarget ← Distance.freshSlots.lookup slot
  let value ← locals.findSome? fun
    | .write (.lexical ⟨1⟩ k) v => if k == localTarget then some v else none
    | _ => none
  return (.write (.field target key) value, next)

def writes (finish : Completion) (target : RecordSelection) (locals : List ScalarDelivery) :
    Option (List ScalarDelivery) := do
  let .normal _ _ ⟨[], .next pc⟩ := finish | none
  let (x, .next second) ← store target locals pc | none
  let (y, .returnTo ⟨9⟩) ← store target locals second | none
  return [x, y]

theorem bothFields (target : RecordSelection) (x y : Scalar) :
    writes original.completion target [.write (.lexical ⟨1⟩ ⟨51⟩) x, .write (.lexical ⟨1⟩ ⟨52⟩) y] =
      some [.write (.field target row) x, .write (.field target col) y] := by
  simp only [writes, store, original, call, stores, storeLine, storeColumn, Std.HashMap.getElem?_insert]
  rfl

-- The origin is the failed assertion or the call propagating an error.
structure Observation where
  written : List ScalarDelivery
  failure : Option (Span × Id .type)

private def test (body : Body) (pc : Link .point) (k : Link .call) (holds : Bool) :
    Option Destination := do
  let some ⟨_, _, .test (.result op) ⟨[], yes⟩ ⟨[], no⟩, []⟩ := body.points[pc]? | none
  guard (op == k)
  return if holds then yes else no

-- Input records are actual loans. The two names may select the same record.
structure Inputs where
  table : Array Nat
  size : Nat
  first : Nat
  past : Nat
  startLoan : RecordLoan
  finishLoan : RecordLoan

private def visit (c inner : Call) (args : Inputs) :
    Option (Observation × Destination) := do
  let .lexical family := c.target | none
  let .void ⟨[], next⟩ := c.completion | none
  let [a, b, x, y] := c.explicitArguments | none
  guard (family == locateFamily && a.formal == input && b.formal == lines &&
    x.formal == given && y.formal == output)
  let .selected (.read (.input s)) _ := a.operand | none
  let .selected (.read (.input t)) _ := b.operand | none
  guard (s == source && t == starts)
  let .selected (.read (.input q)) (.value (.nominal ty)) := x.operand | none
  guard (ty == offset)
  let atByte ← if q == left then some args.first else if q == right then some args.past else none
  let .selected (.read (.input r)) (.borrow ⟨_, _, .writable, .required⟩) := y.operand | none
  let loan ← if r == start then some args.startLoan
    else if r == finish then some args.finishLoan else none
  let .present target .writable := loan | none
  let found ← Search.locate Search.points args.table args.size atByte inner
  match found.receipt, found.error with
  | some receipt, none => return (⟨← writes inner.completion target receipt.deliveries, none⟩, next)
  | none, some error => return (⟨[], some (c.site, error)⟩, .propagate)
  | _, _ => none

def run (body : Body) (args : Inputs) (inner := original) : Option Observation := do
  let .next entry := body.entry | none
  let .next pc ← test body entry ordered (args.first <= args.past) | none
  let edge ← if pc == checkEnd then test body pc withinSize (args.past <= args.size)
    else some (.next pc)
  match edge with
  | .next failed =>
    let some ⟨site, _, .raiseError error ⟨[], .propagate⟩, []⟩ := body.points[failed]? | none
    return ⟨[], some (site, error)⟩
  | .nextCall one =>
    let (a, via) ← visit (← body.calls[one]?) inner args
    match via with
    | .propagate => return a
    | .nextCall two =>
      let (b, exit) ← visit (← body.calls[two]?) inner args
      match exit with
      | .returnTo ⟨12⟩ | .propagate => return ⟨a.written ++ b.written, b.failure⟩
      | _ => none
    | _ => none
  | _ => none

-- Both checks precede the first call, even if both would fail.
theorem reversed (args : Inputs) (inner : Call) (bad : args.past < args.first) :
    run caller args inner = some ⟨[], some (atSpan 2275 2295, Distance.assertionFailed)⟩ := by
  simp only [run, test, caller, checkOrder, checkEnd, reversedSpan, beyondEnd,
    Std.HashMap.getElem?_insert]
  simp [guard, Nat.not_le.mpr bad]

theorem pastEnd (args : Inputs) (inner : Call) (ok : args.first ≤ args.past)
    (bad : args.size < args.past) :
    run caller args inner = some ⟨[], some (atSpan 2300 2326, Distance.assertionFailed)⟩ := by
  simp only [run, test, caller, checkOrder, checkEnd, reversedSpan, beyondEnd,
    Std.HashMap.getElem?_insert]
  simp [guard, ok, Nat.not_le.mpr bad]

-- Given successful search observations at the two offsets, which
-- records receive their writes? No inequality between bases is needed.
theorem destinations (table : Array Nat) (size f p : Nat) (a b : RecordSelection)
    (order : f ≤ p) (inside : p ≤ size) (r s : FieldReception)
    (prior later : Distance.Pending)
    (one : Search.locate Search.points table size f = some ⟨prior, none, some r⟩)
    (two : Search.locate Search.points table size p = some ⟨later, none, some s⟩)
    (x y u v : Scalar)
    (startValues : r.deliveries = [.write (.lexical ⟨1⟩ ⟨51⟩) x, .write (.lexical ⟨1⟩ ⟨52⟩) y])
    (finishValues : s.deliveries = [.write (.lexical ⟨1⟩ ⟨51⟩) u, .write (.lexical ⟨1⟩ ⟨52⟩) v]) :
    run caller ⟨table, size, f, p, .present a .writable, .present b .writable⟩ =
      some ⟨[.write (.field a row) x, .write (.field a col) y,
             .write (.field b row) u, .write (.field b col) v], none⟩ := by
  simp only [run, test, caller, checkOrder, checkEnd, reversedSpan, beyondEnd, locateStart,
    locateFinish, Std.HashMap.getElem?_insert]
  simp [guard, order, inside, visit, left, right, start, finish, one, two, startValues,
    finishValues, bothFields, frame]

-- Both ordinary records live in the same lexical owner. Observe each
-- write by target, member and value, plus any assertion or call site.
private def sample (f p : Nat) (last := 72) : Inputs :=
  ⟨#[0, 7, 18], 18, f, p, .present (.lexical ⟨8⟩ ⟨71⟩) .writable,
    .present (.lexical ⟨8⟩ ⟨last⟩) .writable⟩

def observe (body : Body) (args : Inputs) (inner := original) :
    Option (List (Nat × Nat × Int) × Option Nat) := do
  let report ← run body args inner
  let changes ← report.written.mapM fun
    | .write (.field (.lexical ⟨8⟩ target) member) (.integer _ value) =>
      some (target.index, member.index, value)
    | _ => none
  let site ← report.failure.mapM fun (site, error) => do
    guard (error == Distance.assertionFailed)
    return site.firstByte
  return (changes, site)

#guard observe caller (sample 7 18) ==
  some ([(71, 33, 2), (71, 34, 1), (72, 33, 3), (72, 34, 1)], none)
#guard observe caller (sample 18 18) ==
  some ([(71, 33, 3), (71, 34, 1), (72, 33, 3), (72, 34, 1)], none)
#guard observe twice (sample 18 18) ==
  some ([(71, 33, 3), (71, 34, 1), (71, 33, 3), (71, 34, 1)], none)
#guard observe caller (sample 7 18 71) ==
  some ([(71, 33, 2), (71, 34, 1), (71, 33, 3), (71, 34, 1)], none)
#guard observe twice (sample 7 18) == observe caller (sample 7 18 71)
#guard observe caller (sample 9 7) == some ([], some 2275)
#guard observe caller (sample 20 19) == some ([], some 2275)
#guard observe caller (sample 7 19) == some ([], some 2300)
#guard observe caller (sample 7 9) ==
  some ([(71, 33, 2), (71, 34, 1), (72, 33, 2), (72, 34, 3)], none)
#guard observe caller (sample 7 9 71) ==
  some ([(71, 33, 2), (71, 34, 1), (71, 33, 2), (71, 34, 3)], none)
#guard observe caller (sample 9 18) swapSources == some ([], some 2331)
#guard observe caller (sample 7 9) swapSources == some ([(71, 33, 2), (71, 34, 1)], some 2387)

#eval observe caller (sample 7 18)
#eval (observe caller (sample 18 18), observe twice (sample 18 18))
#eval observe caller (sample 7 9) swapSources

end CoDIR.Core.Position.LocateSpan
