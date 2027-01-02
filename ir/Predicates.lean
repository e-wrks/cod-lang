import Graph
import Std.Data.HashMap.Lemmas

/- Closed function inputs in RuneInput.rune_end. See Coverage.md for the
   supplied family, source and decoding facts. -/
namespace CoDIR.Predicates

abbrev Formals := Std.HashMap (Link .input) Formal
abbrev Selections := Std.HashMap (Link .argument) FunctionValue

def rune : Id .type := ⟨1, 1⟩
def bool : Id .type := ⟨1, 2⟩
def offset : Id .type := ⟨1, 3⟩
def head : Link .input := ⟨17⟩
def tail : Link .input := ⟨6⟩

def span (file : String) (lo hi : Nat) : Span := ⟨⟨⟨.samePackage, file⟩, 1⟩, lo, hi⟩
def library := span "bundled/pcl/RuneInput.cod"
def client := span "workloads/predicates/Spelling.cod"

def unary (slot : Link .input) : Signature :=
  ⟨{}, ⟨[], []⟩, [slot], .payload (.single (.value (.nominal bool))), ⟨[], []⟩⟩

def runeEnd : Signature :=
  ⟨{}, ⟨[.owner ⟨1⟩ ⟨"S", library 528 529⟩ .readOnly], []⟩,
   [head, tail, ⟨7⟩, ⟨8⟩, ⟨9⟩], .payload (.single (.value (.nominal offset))), ⟨[], []⟩⟩

def runeInput : Input := .ordinary (.value (.nominal rune))
def inputs : Formals := {
  (head, ⟨.named ⟨"head", library 377 381⟩, .function (unary ⟨21⟩), none⟩),
  (tail, ⟨.named ⟨"tail", library 402 406⟩, .function (unary ⟨22⟩), none⟩),
  (⟨21⟩, ⟨.unnamed (library 387 391), runeInput, none⟩),
  (⟨22⟩, ⟨.unnamed (library 412 416), runeInput, none⟩),
  (⟨7⟩, ⟨.named ⟨"source", library 431 437⟩, .ordinary (.borrow
    ⟨.nominal ⟨1, 4⟩, .parameter ⟨1⟩, .readOnly, .required⟩), none⟩),
  (⟨8⟩, ⟨.named ⟨"first", library 462 467⟩, .ordinary (.value (.nominal offset)), none⟩),
  (⟨9⟩, ⟨.named ⟨"limit", library 480 485⟩, .ordinary (.value (.nominal offset)), none⟩)}

def methodInputs : Formals := {
  (⟨31⟩, ⟨.named ⟨"r", client 286 287⟩, runeInput, none⟩),
  (⟨32⟩, ⟨.named ⟨"r", client 367 368⟩, runeInput, none⟩)}

-- The caller supplies complete closed candidates. Only the nested function
-- type requires a positional formal. The method may give its input a name.
def inputSite (table : Formals) (s : Signature) : Option FormalSite := do
  guard (s.ownerSets.isEmpty && s.parameters.binders.isEmpty && s.parameters.requirements.isEmpty)
  let [slot] := s.inputs | none
  let some ⟨site, .ordinary (.value (.nominal t)), none⟩ := table[slot]? | none
  guard (t == rune)
  return site

def returnsBool (s : Signature) : Bool :=
  match s.result with
  | .payload (.single (.value (.nominal t))) =>
      t == bool && s.effects.incoming.isEmpty && s.effects.checked.isEmpty
  | _ => false

def pick (table : Formals) (use : FamilyUse) (kind : CallableKind)
    (methods : List (Id .method × Method)) : Option FunctionValue := do
  let [(key, method)] := methods.filter fun (_, m) =>
    (inputSite table m.signature).isSome | none
  let .function := kind | none
  guard (returnsBool method.signature)
  return ⟨use, key⟩

-- Two matching inputs leave a tie even if exactly one result is Boolean.
theorem tied (table : Formals) (use : FamilyUse) (a b : Id .method × Method)
    (ha : (inputSite table a.2.signature).isSome)
    (hb : (inputSite table b.2.signature).isSome) :
    pick table use .function [a, b] = none := by
  simp [pick, ha, hb]

def choose (table : Formals) (use : FamilyUse) (family : FamilyDecl) : Option FunctionValue := do
  let .free := family.owner | none
  let .elaborated contents := family.definition | none
  pick table use family.kind contents.methods.toList

def initial : Name := ⟨"initial", client 278 285⟩
def following : Name := ⟨"following", client 357 366⟩
def family (name : Name) (slot : Link .input) (key : Id .method) (body : Link .body) : FamilyDecl :=
  ⟨name, .free, .function, .elaborated ⟨{(key, ⟨name, unary slot, .checked body⟩)}, []⟩⟩

-- The two bindings are already resolved in Spelling. No name lookup in RuneInput.
def selections (a b : Argument) : Option Selections := do
  let selectOne := fun (arg : Argument) => do
    let some ⟨.named _, .function s, none⟩ := inputs[arg.formal]? | none
    let some (.unnamed _) := inputSite inputs s | none
    guard (returnsBool s)
    let .function use := arg.operand | none
    match use.binding with
    | ⟨1⟩ => choose methodInputs ⟨⟨1⟩, ⟨2, 1⟩⟩ (family initial ⟨31⟩ ⟨3, 1⟩ ⟨8⟩)
    | ⟨2⟩ => choose methodInputs ⟨⟨1⟩, ⟨2, 2⟩⟩ (family following ⟨32⟩ ⟨3, 2⟩ ⟨9⟩)
    | _ => none
  let x ← selectOne a
  let y ← selectOne b
  return {(a.slot, x), (b.slot, y)}

def first : Argument :=
  ⟨⟨45⟩, client 753 760, none, head, .function ⟨⟨"initial", client 753 760⟩, ⟨1⟩⟩⟩
def later : Argument :=
  ⟨⟨14⟩, client 762 771, none, tail, .function ⟨⟨"following", client 762 771⟩, ⟨2⟩⟩⟩

abbrev Holders := Std.HashMap (Link .input) LiveCallable

def save (selected : Selections) (holders : Holders) (arg : Argument) :
    Option PreparedArgument := do
  match arg.operand with
  | .function _ => return .function (← selected[arg.slot]?)
  | .forwarded key =>
      let some (.function value) := holders[key]? | none
      return .function value
  | _ => none

def spelling : Caller := ⟨⟨1⟩, ⟨1⟩⟩

def enter (caller : Caller) (a b : Argument) (selected : Selections) (holders : Holders) :
    Option Activation := do
  let [h, t, _, _, _] := runeEnd.inputs | none
  guard (a.label.isNone && b.label.isNone && a.slot != b.slot && a.formal == h && b.formal == t)
  let .function x ← save selected holders a | none
  let .function y ← save selected holders b | none
  let target := DirectTarget.lexical ⟨⟨2⟩, ⟨2, 3⟩⟩ (.ordinary ⟨3, 3⟩)
  return .invoked (some caller) (.direct target)
    {(a.formal, .function x), (b.formal, .function y)}

-- The two sites in the decoded arm each apply their own closed signature
-- to value. The argument refers to its positional slot, never to Spelling.r.
def applied (site value : Span) (key formal : Link .input) (arg : Link .argument) : Call :=
  { site, scope := ⟨1⟩, writtenName := none, target := .function key, substitution := []
    explicitArguments := [⟨arg, value, none, formal,
      .selected (.read (.localValue ⟨1⟩)) (.value (.nominal rune))⟩]
    callerDefaults := [], definitionDefaults := [], effects := ⟨[], []⟩, failures := []
    completion := .normal (.single (.value (.nominal bool))) .deliver ⟨[], .next ⟨1⟩⟩ }

def onFirst := applied (library 722 733) (library 727 732) head ⟨21⟩ ⟨4⟩
def onLater := applied (library 743 754) (library 748 753) tail ⟨22⟩ ⟨5⟩

def through (frame : Activation) (call : Call) : Option Invocation := do
  let .function key := call.target | none
  let some ⟨_, .function s, _⟩ := inputs[key]? | none
  let [⟨_, _, none, formal, .selected (.read (.localValue value)) (.value (.nominal t))⟩] :=
    call.explicitArguments | none
  guard (value == ⟨1⟩ && t == rune && s.inputs == [formal])
  let .invoked _ _ slots := frame | none
  let some (.function f) := slots[key]? | none
  return .direct (.lexical f.use (.ordinary f.method))

def invoked (f : FunctionValue) : Invocation := .direct (.lexical f.use (.ordinary f.method))

theorem retained (x y : FunctionValue) :
    (do let frame ← enter spelling first later {(first.slot, x), (later.slot, y)} {}
        return (← through frame onFirst, ← through frame onLater)) =
      some (invoked x, invoked y) := by
  simp [enter, save, through, runeEnd, first, later, head, tail, guard, invoked,
    onFirst, onLater, applied, inputs, unary, Std.HashMap.getElem_insert]

-- After token has already tested its head, both arguments read its tail.
def relay (tokenHead tokenTail : FunctionValue) : Option Activation :=
  let site := span "bundled/pcl/Parsing.cod"
  let a : Argument := ⟨⟨46⟩, site 9259 9263, none, head, .forwarded ⟨41⟩⟩
  let b : Argument := ⟨⟨47⟩, site 9265 9269, none, tail, .forwarded ⟨41⟩⟩
  enter ⟨⟨3⟩, ⟨2⟩⟩ a b {} {(⟨40⟩, .function tokenHead), (⟨41⟩, .function tokenTail)}

theorem bothTail (x y : FunctionValue) :
    (do let frame ← relay x y
        return (← through frame onFirst, ← through frame onLater)) =
      some (invoked y, invoked y) := by
  simp [relay, enter, save, through, runeEnd, head, tail, guard, invoked,
    onFirst, onLater, applied, inputs, unary, Std.HashMap.getElem_insert]

-- Only the two equality tests in Spelling have supplied bodies here.
def test (target : Invocation) (scalar : Nat) : Option Bool := do
  let .direct (.lexical use (.ordinary key)) := target | none
  guard (use.interpretation == ⟨1⟩)
  if use.family == ⟨2, 1⟩ && key == ⟨3, 1⟩ then return scalar == 30028
  if use.family == ⟨2, 2⟩ && key == ⟨3, 2⟩ then return scalar == 128640
  none

-- Successful read_rune results for !界🚀🚀界 in [1,15).
def decoded : List (Nat × Nat × Nat) :=
  [(1, 30028, 4), (4, 128640, 8), (8, 128640, 12), (12, 30028, 15)]

def walk (frame : Activation) (start limit cursor : Nat) : List (Nat × Nat × Nat) → Option Nat
  | [] => if cursor == limit then some limit else none
  | (pos, value, past) :: rest => do
    guard (cursor == pos && cursor < past && past <= limit)
    let call := if cursor == start then onFirst else onLater
    if ← test (← through frame call) value then
      walk frame start limit past rest
    else return cursor

def run (selected : Selections) : Option Nat := do
  walk (← enter spelling first later selected {}) 1 15 1 decoded

def ends : Option (Nat × Nat × Nat) := do
  let selected ← selections first later
  let x ← selected[first.slot]?
  let y ← selected[later.slot]?
  return (← run selected, ← run {(first.slot, y), (later.slot, x)},
    ← run {(first.slot, x), (later.slot, x)})

private theorem singletonList (k : Id .method) (v : Method) :
    ((∅ : Std.HashMap (Id .method) Method).insert k v).toList = [(k, v)] := by
  have p := Std.HashMap.toList_insert_perm
    (m := (∅ : Std.HashMap (Id .method) Method)) (k := k) (v := v)
  simpa using p

theorem threeEnds : ends = some (12, 1, 4) := by
  simp [ends, selections, first, later, inputs, inputSite, returnsBool, choose, pick, unary, methodInputs,
    runeInput, head, tail, family, guard, singletonList, run, enter, save, runeEnd,
    decoded, walk, through, onFirst, onLater, applied, test, Std.HashMap.getElem_insert]
  rfl

#eval ends

end CoDIR.Predicates
