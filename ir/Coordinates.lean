import LocateSpan

/- Bind the two UInt64 fields of source_position at both ends.
   The declaration, expression calls and fresh local links are supplied. -/
namespace CoDIR.Core.Position.Coordinates
open Distance

-- Look only in the selected declaration. In this example both fields
-- have the same storage and public names are unique.
def resolve (label : Name) : Option (Link .field) := do
  let .payload (.fields fields) := signature.result | none
  let f ← fields.find? (·.name.spelling == label.spelling)
  return f.slot

structure Returned where
  site : Span
  expression : Link .call
  label : Name

structure Local where
  site : Span
  name : Name
  slot : Link .localValue
  label : Option Name := none

def receiver (item : Local) : Option (Receiver .field) := do
  return ⟨item.site, ← resolve (item.label.getD item.name), .fresh item.slot⟩

-- Supply the two operations once each. The column's selected expression
-- starts with byte_distance. Both paths use its original test and exits.
def returning (items : List Returned) : Option (Points × Destination) := do
  let [a, b] := items | none
  let x ← resolve a.label
  let y ← resolve b.label
  guard (x != y)
  let step := fun (item : Returned) key next =>
    Point.mk item.site positionScope (.prepareField key (.result item.expression) ⟨[], next⟩) []
  if a.expression == lineAdd && b.expression == columnAdd then
    return (points.insert saveLine (step a x (.nextCall distance))
      |>.insert saveColumn (step b y (.next publish)), .next saveLine)
  guard (a.expression == columnAdd && b.expression == lineAdd)
  return (points.insert saveColumn (step a x (.next saveLine))
    |>.insert saveLine (step b y (.next publish)), .nextCall distance)

def receiving (items : List Local) : Option Completion := do
  let .payload contract := signature.result | none
  let .normal _ _ next := original.completion | none
  return .normal contract (.receiveFields (← items.mapM receiver)) next

-- Each edit moves whole items. The unedited declaration stays fixed.
def operands (columnFirst : Bool) : List Returned :=
  if columnFirst then
    [⟨atBytes 476 520 7, columnAdd, ⟨"byte_column", atBytes 524 535 7⟩⟩,
     ⟨atBytes 537 551 7, lineAdd, ⟨"line", atBytes 555 559 7⟩⟩]
  else
    [⟨atBytes 476 490, lineAdd, ⟨"line", atBytes 494 498⟩⟩,
     ⟨atBytes 500 544, columnAdd, ⟨"byte_column", atBytes 548 559⟩⟩]

def locals (columnFirst : Bool) : List Local :=
  if columnFirst then
    [{site := atBytes 1291 1309 8, name := ⟨"byte_column", atBytes 1295 1306 8⟩, slot := ⟨9⟩},
     {site := atBytes 1311 1322 8, name := ⟨"line", atBytes 1315 1319 8⟩, slot := ⟨8⟩}]
  else
    [{site := atBytes 1291 1302, name := ⟨"line", atBytes 1295 1299⟩, slot := ⟨8⟩},
     {site := atBytes 1304 1322, name := ⟨"byte_column", atBytes 1308 1319⟩, slot := ⟨9⟩}]

-- Local names can differ from source labels. Use the same two local
-- links for l and c, with the later field reads renamed accordingly.
def renamed : List Local :=
  [⟨atBytes 1291 1311 9, ⟨"c", atBytes 1295 1296 9⟩, ⟨9⟩, some ⟨"byte_column", atBytes 1300 1311 9⟩⟩,
   ⟨atBytes 1313 1326 9, ⟨"l", atBytes 1317 1318 9⟩, ⟨8⟩, some ⟨"line", atBytes 1322 1326 9⟩⟩]

-- In this caller the first activation reads the two fresh locals to
-- write the result point. Their identities are independent of list order.
def deliver (returnReversed receiptReversed : Bool) (dst : RecordSelection) (low first past : Int) :
    Option (List ScalarDelivery) := do
  let (g, entry) ← returning (operands returnReversed)
  let finish ← receiving (locals receiptReversed)
  let seen ← Distance.run g entry ⟨⟨1⟩, siteKey⟩ finish low first past
  let receipt ← seen.receipt
  LocateSpan.writes finish dst receipt.deliveries

theorem byField (returnReversed receiptReversed : Bool) (dst : RecordSelection)
    (low first past : Int) (ok : first ≤ past) :
    deliver returnReversed receiptReversed dst low first past =
      some [.write (.field dst LocateSpan.row) (Distance.word (low + 1)),
            .write (.field dst LocateSpan.col) (Distance.word (past - first + 1))] := by
  cases returnReversed <;> cases receiptReversed <;>
    simp [deliver, returning, operands, lineAdd, columnAdd,
      receiving, locals, receiver, resolve, signature, result, original, call,
      List.mapM_cons, List.mapM_nil, guard] <;>
    simp only [Distance.run, Distance.resume, successor, points, saveLine, saveColumn,
      publish, checkOrder, lengthReturn, failed, distance, Std.HashMap.getElem?_insert] <;>
    simp [lineAdd, columnAdd, ok, guard] <;>
    simp only [LocateSpan.writes, LocateSpan.store, LocateSpan.stores, LocateSpan.storeLine,
      LocateSpan.storeColumn, Std.HashMap.getElem?_insert] <;>
    simp [receive,
      List.mapM_cons, List.mapM_nil, Std.HashMap.get?_eq_getElem?,
      Std.HashMap.getElem?_insert] <;> rfl

-- Supply the completed search at low 1, lines[low] 7, offset 9.
-- Keep the order of prepared fields separately from the local targets.
def exampleAt (items : List Returned) (inputs : List Local) (site := original) :
    Option (List (Nat × Int) × Option String × Option (List (Nat × Int))) := do
  let (g, entry) ← returning items
  let finish ← receiving inputs
  Distance.inspect (afterSearch { site with completion := finish } 1 7 9 entry g)

#guard [false, true].all fun reverseReturn =>
  let order := operands reverseReturn
  let saved := if reverseReturn then [(32, 3), (31, 2)] else [(31, 2), (32, 3)]
  exampleAt order (locals false) == some (saved, none, some [(51, 2), (52, 3)]) &&
  [locals true, renamed].all fun receipt =>
    exampleAt order receipt == some (saved, none, some [(52, 3), (51, 2)]) &&
    exampleAt order receipt swapSources ==
      some ((if reverseReturn then [] else [(31, 2)]), some "AssertionFailedError", none)

-- Exchange just the two label spellings on the return. Both fields
-- are still UInt64 and both are delivered, but the coordinates change.
def crossed : List Returned :=
  [⟨atBytes 476 490 10, lineAdd, ⟨"byte_column", atBytes 494 505 10⟩⟩,
   ⟨atBytes 507 551 10, columnAdd, ⟨"line", atBytes 555 559 10⟩⟩]

#guard exampleAt crossed (locals false) ==
  some ([(32, 2), (31, 3)], none, some [(51, 3), (52, 2)])

-- A repeated result label cannot supply both fields. Repeating a
-- source label at two distinct fresh destinations is legal.
#guard match operands false, renamed with
  | [a, b], [c, l] =>
    (returning [a, { b with label := a.label }]).isNone &&
    (returning [a]).isNone &&
    (returning [a, { b with label.spelling := "missing" }]).isNone &&
    exampleAt [a, b] [{ c with label := l.label }, l] ==
      some ([(31, 2), (32, 3)], none, some [(52, 2), (51, 2)])
  | _, _ => false

#eval exampleAt (operands true) (locals false)
#eval exampleAt (operands false) (locals true)
#eval exampleAt (operands true) (locals false) swapSources

end CoDIR.Core.Position.Coordinates
