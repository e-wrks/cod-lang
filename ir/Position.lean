import Core

/- The three required inputs of SourceStorage.source_position. See Core.md. -/
namespace CoDIR.Core.Position

-- Links in this fragment have no relation to position in either list.
def index : Link .input := ⟨35⟩
def start : Link .input := ⟨12⟩
def byte : Link .input := ⟨47⟩
def lines : Link .input := ⟨22⟩
def given : Link .input := ⟨19⟩
def low : Link .localValue := ⟨7⟩
def pick : Link .element := ⟨4⟩
def siteKey : Link .call := ⟨20⟩
def wordType : Id .type := ⟨3, 6⟩

def atBytes (first past : Nat) (revision : Nat := 1) : Span :=
  ⟨⟨⟨.samePackage, "bundled/pcl/SourceStorage.cod"⟩, revision⟩, first, past⟩

def result : Payload := .fields [
  ⟨⟨31⟩, ⟨"line", atBytes 427 431⟩, .writable, .value (.nominal wordType)⟩,
  ⟨⟨32⟩, ⟨"byte_column", atBytes 440 451⟩, .writable, .value (.nominal wordType)⟩]

def signature : Signature := ⟨{}, ⟨[], []⟩, [index, start, byte], .payload result, ⟨[], []⟩⟩

abbrev Formals := Std.HashMap (Link .input) Formal

def formals : Formals := {
  (index, ⟨.named ⟨"line_index", atBytes 357 367⟩, .ordinary (.value (.nominal wordType)), none⟩),
  (start, ⟨.named ⟨"line_start", atBytes 376 386⟩, .ordinary (.value (.nominal offset)), none⟩),
  (byte, ⟨.named ⟨"offset", atBytes 399 405⟩, .ordinary (.value (.nominal offset)), none⟩)}

-- The declaration and its unique public names are supplied. Search only
-- its own inputs. A positional argument is legal throughout the initial
-- in-position prefix, even if a previous operand had a written label.
def candidate (table : Formals) (position : Link .input) (displaced : Bool)
    (label : Option Name) : Option (Link .input) :=
  match label with
  | none => if displaced then none else some position
  | some name => signature.inputs.find? fun key =>
      match table[key]? with
      | some ⟨.named declared, _, _⟩ => declared.spelling == name.spelling
      | _ => false

-- Check a written triple against the selected signature. A full lookup
-- in declaration order also rules out a repeated or missing destination.
def bindThree (table : Formals) (a b c : Argument) : Option BoundInputs := do
  let [p, q, r] := signature.inputs | none
  let x ← candidate table p false a.label
  let y ← candidate table q (x != p) b.label
  let z ← candidate table r (x != p || y != q) c.label
  guard (x == a.formal && y == b.formal && z == c.formal)
  guard (a.slot != b.slot && a.slot != c.slot && b.slot != c.slot)
  let slots := [(x, a.slot), (y, b.slot), (z, c.slot)]
  signature.inputs.mapM fun key => do
    return (key, .prepared (← slots.lookup key))

def bind (table : Formals) (call : Call) : Option BoundInputs := do
  guard (call.callerDefaults.isEmpty && call.definitionDefaults.isEmpty)
  let [a, b, c] := call.explicitArguments | none
  bindThree table a b c

theorem positionalLast (table : Formals) (a b c : Argument) (bound : BoundInputs)
    (ok : bindThree table a b c = some bound) (last : c.label = none) :
    [a.formal, b.formal, c.formal] = signature.inputs := by
  simp [bindThree, signature, Option.bind_eq_some_iff, guard, last] at ok
  obtain ⟨x, _, y, _, z, h, ⟨rfl, rfl, rfl⟩, _⟩ := ok
  simp [candidate] at h
  grind [signature]

theorem declarationOrder (table : Formals) (a b c : Argument) (bound : BoundInputs)
    (ok : bindThree table a b c = some bound) :
    bound.map Prod.fst = signature.inputs := by
  simp [bindThree, signature, Option.bind_eq_some_iff, guard] at ok
  grind [signature]

-- Keep slots in writing order. Reading once can save a scalar, or just
-- preserve the operand so we can examine where each value came from.
def prepare (call : Call) (read : Operand → α) : List (Link .argument × α) :=
  call.explicitArguments.map fun a => (a.slot, read a.operand)

theorem writtenOrder (call : Call) (read : Operand → α) :
    (prepare call read).map Prod.fst = call.explicitArguments.map (·.slot) := by
  simp [prepare, Function.comp_def]

def enter (saved : List (Link .argument × α)) (bound : BoundInputs) : Option (List α) :=
  bound.mapM fun (_, source) =>
    match source with
    | .prepared key => saved.lookup key
    | .definition _ => none

-- Following each input to its argument and then observing that operand
-- agrees with observing in writing order and using only the saved results.
theorem fromSaved (call : Call) (read : Operand → α) (bound : BoundInputs) :
    enter (prepare call read) bound = (enter (prepare call id) bound).map (List.map read) := by
  have lookup (key : Link .argument) :
      (prepare call read).lookup key = ((prepare call id).lookup key).map read := by
    unfold prepare
    induction call.explicitArguments with
    | nil => rfl
    | cons a rest ih =>
      simp only [List.map_cons, List.lookup_cons]
      cases key == a.slot <;> simp [ih]
  unfold enter
  induction bound with
  | nil => rfl
  | cons pair rest ih =>
    rcases pair with ⟨_, key | _⟩
    · rw [List.mapM_cons, List.mapM_cons, ih]
      simp only [lookup]
      generalize (List.mapM _ rest : Option (List Operand)) = tail
      cases (prepare call id).lookup key <;> cases tail <;> rfl
    · simp

deriving instance ReflBEq, LawfulBEq for Id

def lineIndex : Operand := .selected (.read (.localValue low)) (.value (.nominal wordType))
def lineStart : Operand := .selected (.read (.element pick)) (.value (.nominal offset))
def requested : Operand := .selected (.read (.input given)) (.value (.nominal offset))

-- Normal edge from the selected element to the call at siteKey.
def selection (owner : Owner) : Operation :=
  .selectElement pick ⟨.input lines, .read (.localValue low), owner, .readOnly⟩
    ⟨[], .nextCall siteKey⟩

-- Caller-specific evidence. The owner's identity plays no part in binding.
def origins (selection : Operation) (args : List Operand) : Bool :=
  match selection, args with
  | .selectElement key ⟨.input base, .read (.localValue i), _, .readOnly⟩ ⟨[], .nextCall target⟩,
    [.selected (.read (.localValue n)) (.value (.nominal t)),
     .selected (.read (.element e)) (.value (.nominal u)),
     .selected (.read (.input v)) (.value (.nominal w))] =>
    key == pick && base == lines && i == low && target == siteKey &&
    n == low && e == key && v == given && t == wordType && u == offset && w == offset
  | _, _ => false

def accepts (op : Operation) (call : Call) : Bool :=
  match (bind formals call).bind (enter (prepare call id)) with
  | some args => origins op args
  | none => false

theorem supplied (op : Operation) (call : Call) (ok : accepts op call = true)
    (read : Operand → α) :
    (∃ owner, op = selection owner) ∧
    (bind formals call).bind (enter (prepare call read)) =
      some [read lineIndex, read lineStart, read requested] := by
  unfold accepts at ok
  cases h : bind formals call with
  | none => simp [h] at ok
  | some bound =>
    rw [Option.bind_some, fromSaved]
    simp only [h, Option.bind_some] at ok
    split at ok
    · rename_i args found
      rw [found]
      unfold origins at ok
      split at ok
      · simp [and_assoc] at ok
        obtain ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩ := ok
        exact ⟨⟨_, rfl⟩, rfl⟩
      · contradiction
    · contradiction

-- Original revision and five single-line edits. The declaration is
-- unchanged throughout. Only the supplied expression occupies arg.site.
def call (revision past : Nat) (args : List Argument) : Call := {
  site := atBytes 1328 past revision, scope := ⟨9⟩
  writtenName := some ⟨⟨"source_position", atBytes 1328 1343 revision⟩, ⟨6⟩⟩
  target := .lexical ⟨1, 9⟩, substitution := []
  explicitArguments := args, callerDefaults := [], definitionDefaults := []
  effects := ⟨[], []⟩, failures := []
  completion := .normal result (.receiveFields [
    ⟨atBytes 1291 1302 revision, ⟨31⟩, .fresh ⟨8⟩⟩,
    ⟨atBytes 1304 1322 revision, ⟨32⟩, .fresh ⟨9⟩⟩]) ⟨[], .next ⟨25⟩⟩ }

def a : Argument := ⟨⟨17⟩, atBytes 1344 1347, none, index, lineIndex⟩
def b : Argument := ⟨⟨81⟩, atBytes 1349 1359, none, start, lineStart⟩
def c : Argument := ⟨⟨53⟩, atBytes 1361 1367, none, byte, requested⟩

def original := call 1 1368 [a, b, c]
def displaced := call 2 1392 [
  { a with site := atBytes 1344 1347 2 },
  { c with site := atBytes 1349 1355 2, label := some ⟨"offset", atBytes 1359 1365 2⟩ },
  { b with site := atBytes 1367 1377 2, label := some ⟨"line_start", atBytes 1381 1391 2⟩ }]
def cycle := call 3 1406 [
  { b with site := atBytes 1344 1354 3, label := some ⟨"line_start", atBytes 1358 1368 3⟩ },
  { c with site := atBytes 1370 1376 3, label := some ⟨"offset", atBytes 1380 1386 3⟩ },
  { a with site := atBytes 1388 1391 3, label := some ⟨"line_index", atBytes 1395 1405 3⟩ }]
def inPosition := call 4 1382 [
  { a with site := atBytes 1344 1347 4, label := some ⟨"line_index", atBytes 1351 1361 4⟩ },
  { b with site := atBytes 1363 1373 4 }, { c with site := atBytes 1375 1381 4 }]
def reversed := call 5 1406 [
  { c with site := atBytes 1344 1350 5, label := some ⟨"offset", atBytes 1354 1360 5⟩ },
  { b with site := atBytes 1362 1372 5, label := some ⟨"line_start", atBytes 1376 1386 5⟩ },
  { a with site := atBytes 1388 1391 5, label := some ⟨"line_index", atBytes 1395 1405 5⟩ }]
def repaired := call 6 1406 [
  { b with site := atBytes 1344 1354 6, label := some ⟨"line_start", atBytes 1358 1368 6⟩ },
  { a with site := atBytes 1370 1373 6, label := some ⟨"line_index", atBytes 1377 1387 6⟩ },
  { c with site := atBytes 1389 1395 6, label := some ⟨"offset", atBytes 1399 1405 6⟩ }]

-- Show both directions using ordinal positions only for display.
def positions (site : Call) : Option (List Nat × List Nat) := do
  let bound ← bind formals site
  let args := site.explicitArguments
  let forward := args.map fun arg => signature.inputs.idxOf arg.formal
  let written := (prepare site id).zipIdx.map fun ((k, _), pos) => (k, pos)
  let back ← enter written bound
  return (forward, back)

#guard positions original == some ([0, 1, 2], [0, 1, 2])
#guard positions inPosition == some ([0, 1, 2], [0, 1, 2])
#guard positions displaced == some ([0, 2, 1], [0, 2, 1])
#guard positions reversed == some ([2, 1, 0], [2, 1, 0])
#guard positions repaired == some ([1, 0, 2], [1, 0, 2])
#guard positions cycle == some ([1, 2, 0], [2, 0, 1])

-- Mutate graph edges in place, retaining the locations of the edits.
def withoutLastLabel (site : Call) : Call :=
  { site with explicitArguments := site.explicitArguments.modify 2 fun arg =>
    { arg with label := none } }

#guard (positions (withoutLastLabel repaired)).isNone
#guard (positions (withoutLastLabel reversed)).isNone
#guard (positions (withoutLastLabel displaced)).isNone
#guard (positions { original with explicitArguments := [a, b] }).isNone
#guard (positions { original with explicitArguments := [a, b, c, c] }).isNone
#guard (positions { original with explicitArguments := [a, b, { c with slot := b.slot }] }).isNone
-- Add a no-value request to the three operands, rename only the last
-- label, or supply offset twice even with both formal edges agreeing.
#guard (positions { call 7 1379 [
    { a with site := atBytes 1344 1347 7 }, { b with site := atBytes 1349 1359 7 },
    { c with site := atBytes 1361 1367 7 }] with
    definitionDefaults := [(.named (atBytes 1369 1378 7) ⟨"offset", atBytes 1372 1378 7⟩, byte)]
    }).isNone
#guard (positions (call 8 1376 [
  { a with site := atBytes 1344 1347 8 }, { b with site := atBytes 1349 1359 8 },
  { c with site := atBytes 1361 1367 8, label := some ⟨"past", atBytes 1371 1375 8⟩ }])).isNone
#guard (positions (call 9 1388 [
  { a with site := atBytes 1344 1347 9 },
  { c with site := atBytes 1349 1355 9, label := some ⟨"offset", atBytes 1359 1365 9⟩ },
  { b with site := atBytes 1367 1377 9, label := some ⟨"offset", atBytes 1381 1387 9⟩,
           formal := byte }])).isNone

-- Swap graph links while keeping both written labels. Changing the
-- expressions instead is legal binding but wrong for this caller.
def swapLinks : Call :=
  let args := displaced.explicitArguments.modify 1 fun arg => { arg with formal := start }
  { displaced with explicitArguments := args.modify 2 fun arg => { arg with formal := byte } }

def swapSources : Call :=
  let args := displaced.explicitArguments.modify 1 fun arg => { arg with operand := lineStart }
  { displaced with explicitArguments := args.modify 2 fun arg => { arg with operand := requested } }

#guard (positions swapLinks).isNone
#guard (positions swapSources).isSome
#guard !accepts (selection .static) swapSources
#guard [original, inPosition, displaced, reversed, repaired, cycle].all fun site =>
  accepts (selection .static) site && accepts (selection (.parameter ⟨33⟩)) site
#guard !accepts (.selectElement pick ⟨.input lines, .read (.localValue ⟨8⟩), .static, .readOnly⟩
  ⟨[], .nextCall siteKey⟩) displaced

-- The final selection supplies the live low and the element read there.
def readInputs (i first atByte : Int) : Operand → Option PreparedArgument
  | .selected (.read (.localValue k)) _ =>
    if k == low then some (.scalar (.integer (.nominal wordType) i)) else none
  | .selected (.read (.element k)) _ =>
    if k == pick then some (.scalar (.integer (.nominal offset) first)) else none
  | .selected (.read (.input k)) _ =>
    if k == given then some (.scalar (.integer (.nominal offset) atByte)) else none
  | _ => none

def sample := readInputs 1 7 9

def values (site : Call) : Option (List Int × List Int) := do
  let bound ← bind formals site
  let saved : PreparedArguments ← (prepare site sample).mapM fun (key, value) => do
    return (key, ← value)
  let entered ← enter saved bound
  let bits : PreparedArgument → Option Int
    | .scalar (.integer _ n) => some n
    | _ => none
  return (← saved.mapM (bits ·.2), ← entered.mapM bits)

#guard values cycle == some ([7, 9, 1], [1, 7, 9])
#guard values displaced == some ([1, 9, 7], [1, 7, 9])
#guard values swapSources == some ([1, 7, 9], [1, 9, 7])
#eval positions cycle
#eval values displaced

end CoDIR.Core.Position
