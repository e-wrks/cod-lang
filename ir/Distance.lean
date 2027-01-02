import Position

/- The two fields of source_position and the assertion in byte_distance.
   Primitive sites and completed search inputs are supplied. See Core.md. -/
namespace CoDIR.Core.Position.Distance

abbrev Points := Std.HashMap (Link .point) Point
def line : Link .field := ⟨31⟩
def column : Link .field := ⟨32⟩
def assertionFailed : Id .type := ⟨3, 8⟩
def lengthType : Id .type := ⟨3, 5⟩

-- Selected sites for line_index + 1, byte_distance(line_start, offset),
-- first <= past, past - first and the final UInt64 addition respectively.
def lineAdd : Link .call := ⟨21⟩
def distance : Link .call := ⟨22⟩
def ordered : Link .call := ⟨23⟩
def subtractOffsets : Link .call := ⟨24⟩
def columnAdd : Link .call := ⟨25⟩

def saveLine : Link .point := ⟨26⟩
def checkOrder : Link .point := ⟨27⟩
def lengthReturn : Link .point := ⟨28⟩
def failed : Link .point := ⟨29⟩
def saveColumn : Link .point := ⟨30⟩
def publish : Link .point := ⟨31⟩
def positionScope : Link .scope := ⟨10⟩
def distanceScope : Link .scope := ⟨11⟩

private def storage (lo hi : Nat) : Span :=
  ⟨⟨⟨.samePackage, "bundled/bytes/Storage.cod"⟩, 1⟩, lo, hi⟩

def points : Points :=
  (∅ : Points)
  |>.insert saveLine ⟨atBytes 476 490, positionScope,
    .prepareField line (.result lineAdd) ⟨[], .nextCall distance⟩, []⟩
  |>.insert checkOrder ⟨storage 440 460, distanceScope,
    .test (.result ordered) ⟨[], .next lengthReturn⟩ ⟨[], .next failed⟩, []⟩
  |>.insert failed ⟨storage 440 460, distanceScope,
    .raiseError assertionFailed ⟨[], .propagate⟩, []⟩
  |>.insert lengthReturn ⟨storage 465 506, distanceScope,
    .returnValue (.fromBacking (.nominal lengthType)
      (.toBacking (.nominal offset) (.result subtractOffsets))) ⟨[], .returnTo distanceScope⟩, []⟩
  |>.insert saveColumn ⟨atBytes 500 544, positionScope,
    .prepareField column (.result columnAdd) ⟨[], .next publish⟩, []⟩
  |>.insert publish ⟨atBytes 467 561, positionScope, .returnFields ⟨[], .returnTo positionScope⟩, []⟩

-- Keep the propagation point but bypass it on a false predicate.
def bypass : Points := points.modify checkOrder fun p =>
  match p.operation with
  | .test condition yes _ => { p with operation := .test condition yes yes }
  | _ => p

abbrev Pending := List (Link .field × Scalar)

-- Observe the prepared prefix even when unwinding discards it.
structure Observation where
  prepared : Pending
  error : Option (Id .type)
  receipt : Option FieldReception

def word (i : Int) : Scalar := .integer (.nominal wordType) i

-- Supplied fresh storage of the two caller locals. A field link selects
-- the value and a local link selects the destination independently.
def freshSlots : List (Link .localValue × TargetRef) := [(⟨8⟩, ⟨51⟩), (⟨9⟩, ⟨52⟩)]

def receive (caller : Caller) (finish : Completion) (fields : Pending) :
    Option FieldReception := do
  let .normal _ (.receiveFields items) _ := finish | none
  let saved := fields.foldl (init := (∅ : Std.HashMap (Link .field) Scalar))
    fun acc (field, value) => acc.insert field value
  let writes ← items.mapM fun item => do
    let .fresh slot := item.target | none
    let some target := freshSlots.lookup slot | none
    return ScalarDelivery.write (.lexical caller.activation target) (← saved.get? item.source)
  return ⟨caller, saved, {}, {}, writes⟩

-- Only the ordinary ByteLength return reaches the caller's + 1 site.
-- Out-of-domain arithmetic on a damaged edge is outside the example.
def resume (g : Points) (caller : Caller) (finish : Completion)
    (pending : Pending) (low first past : Int) (op : Operation) : Option Observation := do
  match op with
  | .raiseError error ⟨[], .propagate⟩ => return ⟨pending, some error, none⟩
  | .returnValue (.fromBacking (.nominal toType)
      (.toBacking (.nominal fromType) (.result k))) ⟨[], .returnTo frame⟩ =>
    guard (toType == lengthType && fromType == offset && k == subtractOffsets &&
      frame == distanceScope && first <= past)
    let some ⟨_, _, .prepareField field (.result add) ⟨[], .next next⟩, []⟩ := g[saveColumn]? | none
    guard (add == columnAdd)
    -- When the column was written first, the line operand still
    -- awaits preparation. A failed distance never reaches it.
    let saved := pending ++ [(field, word (past - first + 1))]
    let (all, last) ← match pending with
      | [] => do
        let some ⟨_, _, .prepareField key (.result call) ⟨[], .next last⟩, []⟩ := g[next]? | none
        guard (call == lineAdd)
        pure (saved ++ [(key, word (low + 1))], last)
      | [_] => pure (saved, next)
      | _ => none
    let some ⟨_, _, .returnFields ⟨[], .returnTo scope⟩, []⟩ := g[last]? | none
    guard (scope == positionScope)
    return ⟨all, none, some (← receive caller finish all)⟩
  | _ => none

def successor (g : Points) (first past : Int) : Option (Link .point) := do
  let some ⟨_, _, .test (.result k) ⟨[], yes⟩ ⟨[], no⟩, []⟩ := g[checkOrder]? | none
  guard (k == ordered)
  let .next next := if first <= past then yes else no | none
  return next

def run (g : Points) (entry : Destination) (caller : Caller) (finish : Completion)
    (low first past : Int) : Option Observation := do
  let pending ← match entry with
    | .next key => do
      let some ⟨_, _, .prepareField field (.result add) ⟨[], .nextCall site⟩, []⟩ := g[key]? | none
      guard (add == lineAdd && site == distance)
      pure [(field, word (low + 1))]
    | .nextCall site => do
      guard (site == distance)
      pure []
    | _ => none
  let next ← successor g first past
  let some p := g[next]? | none
  resume g caller finish pending low first past p.operation

theorem interrupted (caller : Caller) (finish : Completion) (low first past : Int)
    (bad : past < first) :
    run points (.next saveLine) caller finish low first past =
      some ⟨[(line, word (low + 1))], some assertionFailed, none⟩ := by
  simp only [run, successor, resume, points, saveLine, checkOrder, failed, lengthReturn, saveColumn,
    publish, Std.HashMap.getElem?_insert]
  simp [Int.not_le.mpr bad, guard]

theorem completed (caller : Caller) (finish : Completion) (low first past : Int)
    (ok : first ≤ past) :
    run points (.next saveLine) caller finish low first past =
      let fields := [(line, word (low + 1)), (column, word (past - first + 1))]
      (receive caller finish fields).map (fun r => ⟨fields, none, some r⟩) := by
  simp only [run, successor, resume, points, saveLine, checkOrder, failed, lengthReturn, saveColumn,
    publish, Std.HashMap.getElem?_insert]
  simp [ok, guard]
  cases receive caller finish [(line, word (low + 1)), (column, word (past - first + 1))] <;> rfl

theorem freshWrites (caller : Caller) (low first past : Int) (ok : first ≤ past) :
    ((run points (.next saveLine) caller original.completion low first past).bind
      (·.receipt)).map (·.deliveries) =
      some [.write (.lexical caller.activation ⟨51⟩) (word (low + 1)),
            .write (.lexical caller.activation ⟨52⟩) (word (past - first + 1))] := by
  rw [completed _ _ _ _ _ ok]
  simp only [original, call, receive, List.foldl_cons, List.foldl_nil, List.mapM_cons,
    List.mapM_nil, Std.HashMap.get?_eq_getElem?, Std.HashMap.getElem?_insert, line, column]
  rfl

-- The search supplies the index and the selected line start. The offset
-- operand still reads the original input of locate_source_position.
def afterSearch (site : Call) (index first atByte : Int)
    (entry := Destination.next saveLine) (g := points) : Option Observation := do
  let bound ← bind formals site
  let [some (.scalar (.integer (.nominal t) i)), some (.scalar (.integer (.nominal u) x)),
       some (.scalar (.integer (.nominal v) y))] ←
    enter (prepare site (readInputs index first atByte)) bound | none
  guard (t == wordType && u == offset && v == offset)
  run g entry ⟨⟨1⟩, siteKey⟩ site.completion i x y

-- Display the prepared fields and writes by their separate keys.
-- A missing receipt differs from successful delivery to an empty list.
def inspect (out : Option Observation) :
    Option (List (Nat × Int) × Option String × Option (List (Nat × Int))) := do
  let some report := out | none
  let fields ← report.prepared.mapM fun (key, value) => do
    let .integer _ i := value | none
    return (key.index, i)
  let writes ← match report.receipt with
    | none => some none
    | some r => do
      let entries ← r.deliveries.mapM fun delivery => do
        let .write (.lexical _ target) (.integer _ i) := delivery | none
        return (target.index, i)
      pure (some entries)
  let name := report.error.map fun id =>
    if id == assertionFailed then "AssertionFailedError" else "other"
  return (fields, name, writes)

-- Change just the receiving list. Retain each receiver's own source
-- and destination links when reversing it.
private def edit (f : List (Receiver .field) → List (Receiver .field)) : Call :=
  match displaced.completion with
  | .normal p (.receiveFields items) next =>
    { displaced with completion := .normal p (.receiveFields (f items)) next }
  | _ => displaced

-- Isolate the callee with supplied search results on line 2.
private def lineTwo (site : Call) (q : Int) (entry := Destination.next saveLine) :=
  afterSearch site 1 7 q entry

#guard [original, displaced, cycle].all fun site =>
  inspect (lineTwo site 9) == some ([(31, 2), (32, 3)], none, some [(51, 2), (52, 3)])
#guard inspect (lineTwo (edit List.reverse) 9) ==
  some ([(31, 2), (32, 3)], none, some [(52, 3), (51, 2)])
#guard inspect (lineTwo (edit (·.take 1)) 9) ==
  some ([(31, 2), (32, 3)], none, some [(51, 2)])
#guard inspect (lineTwo (edit (fun _ => [])) 9) ==
  some ([(31, 2), (32, 3)], none, some [])
#guard [displaced, swapSources].all fun site => inspect (lineTwo site 7) ==
  some ([(31, 2), (32, 1)], none, some [(51, 2), (52, 1)])
#guard inspect (lineTwo swapSources 9) == some ([(31, 2)], some "AssertionFailedError", none)
#guard inspect (lineTwo swapSources 9 (.nextCall distance)) ==
  some ([], some "AssertionFailedError", none)
#guard successor points 9 7 == some failed
#guard successor bypass 9 7 == some lengthReturn

#eval inspect (lineTwo displaced 9)
#eval inspect (lineTwo swapSources 9)

end CoDIR.Core.Position.Distance
