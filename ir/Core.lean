import Graph
import Std.Data.HashMap.Lemmas

/- The direct caller in lookup/Methods.cod. See Core.md for scope and assumptions. -/
namespace CoDIR.Core

-- Local evidence for the fixed signatures of word and named in one
-- interpretation. The numbers have no significance outside this example.
def context : InterpretationRef := ⟨0⟩
def named : Id .family := ⟨1, 1⟩
def selected : Id .method := ⟨2, 1⟩
def bytes : Id .type := ⟨3, 1⟩
def string : Id .type := ⟨3, 2⟩
def offset : Id .type := ⟨3, 3⟩
def bool : Id .type := ⟨3, 4⟩
def n : Link .owner := ⟨1⟩
def t : Link .owner := ⟨2⟩
def text : Link .input := ⟨1⟩
def site : Link .input := ⟨2⟩
def name : Link .input := ⟨3⟩
def first : Link .field := ⟨1⟩
def past : Link .field := ⟨2⟩
def lo : Link .localValue := ⟨1⟩
def hi : Link .localValue := ⟨2⟩
def scope : Link .scope := ⟨1⟩
def invoke : Link .call := ⟨1⟩

def span (start stop : Nat) : Span :=
  ⟨⟨⟨.samePackage, "workloads/booter/lookup/Methods.cod"⟩, 1⟩, start, stop⟩

def word : Body :=
  let a := span 1083 1093
  let b := span 1095 1104
  let bits := Storage.value (.nominal offset)
  let result := Storage.value (.nominal bool)
  let call : Call := {
    site := span 1071 1111, scope, writtenName := some ⟨⟨"named", span 1071 1076⟩, ⟨1⟩⟩
    target := .lexical named,
    substitution := [.argument (.owner (.parameter n)), .argument (.owner (.parameter t))]
    explicitArguments := [
      ⟨⟨1⟩, span 1077 1081, none, ⟨4⟩, .selected (.read (.input text))
        (.borrow ⟨.nominal bytes, .parameter n, .readOnly, .required⟩)⟩,
      ⟨⟨2⟩, a, none, ⟨5⟩, .selected (.read (.localValue lo)) bits⟩,
      ⟨⟨3⟩, b, none, ⟨6⟩, .selected (.read (.localValue hi)) bits⟩,
      ⟨⟨4⟩, span 1106 1110, none, ⟨7⟩, .selected (.read (.input name))
        (.borrow ⟨.nominal string, .parameter t, .readOnly, .required⟩)⟩]
    callerDefaults := [], definitionDefaults := [], effects := ⟨[], []⟩, failures := []
    completion := .normal (.single result) .deliver ⟨[], .next ⟨3⟩⟩ }
  { scope, entry := .next ⟨1⟩
    points := {
      (⟨1⟩, ⟨a, scope, .initialize (.localValue lo)
        (.transferBits (.read (.field (.input site) first .readOnly bits))) ⟨[], .next ⟨2⟩⟩, []⟩),
      (⟨2⟩, ⟨b, scope, .initialize (.localValue hi)
        (.transferBits (.read (.field (.input site) past .readOnly bits))) ⟨[], .nextCall invoke⟩, []⟩),
      (⟨3⟩, ⟨span 1064 1111, scope, .returnValue (.result invoke) ⟨[], .returnTo scope⟩, []⟩)}
    calls := {(invoke, call)}
    locals := {(lo, ⟨⟨"site.first", a⟩, scope, .readOnly, bits⟩),
               (hi, ⟨⟨"site.past", b⟩, scope, .readOnly, bits⟩)}
    constructions := {}, installations := {} }

abbrev Choices := Std.HashMap (Link .call) PreparedTarget

def choices : Choices :=
  {(invoke, .family ⟨context, named⟩ (.selected (.ordinary selected)))}

-- Only the third operand changes. The past read remains in the body.
def miswired : Body :=
  { word with calls := word.calls.modify invoke fun call =>
      { call with explicitArguments := call.explicitArguments.modify 2 fun arg =>
          { arg with operand := .selected (.read (.localValue lo)) (.value (.nominal offset)) } } }

deriving instance DecidableEq, ReflBEq, LawfulBEq for Link

structure Projection where
  base : Link .input
  field : Link .field
  deriving DecidableEq

private def readField (body : Body) (pc : Destination) :
    Option (Link .localValue × Projection × Destination) := do
  let .next key := pc | none
  let some ⟨_, region, .initialize (.localValue slot)
    (.transferBits (.read (.field (.input base) field .readOnly (.value (.nominal kind)))))
    ⟨[], next⟩, []⟩ := body.points[key]? | none
  let some ⟨_, home, .readOnly, .value (.nominal ty)⟩ := body.locals[slot]? | none
  guard (region == body.scope && home == body.scope && kind == offset && ty == offset)
  return (slot, ⟨base, field⟩, next)

-- The prepared operation and the return must refer to the very call reached
-- from entry. This case only admits a direct Boolean result with no cleanup.
private def returning (body : Body) (targets : Choices) (pc : Destination) :
    Option (List Argument) := do
  let .nextCall key := pc | none
  let some (.family use (.selected (.ordinary method))) := targets[key]? | none
  guard (use.interpretation == context && use.family == named && method == selected)
  let some call := body.calls[key]? | none
  let .lexical family := call.target | none
  let [.argument (.owner (.parameter a)), .argument (.owner (.parameter b))] := call.substitution | none
  guard (family == named && a == n && b == t && call.scope == body.scope)
  guard (call.callerDefaults.isEmpty && call.definitionDefaults.isEmpty &&
    call.effects.incoming.isEmpty && call.effects.checked.isEmpty && call.failures.isEmpty)
  let .normal (.single (.value (.nominal ty))) .deliver ⟨[], .next last⟩ := call.completion | none
  let some ⟨_, region, .returnValue (.result result) ⟨[], .returnTo home⟩, []⟩ :=
    body.points[last]? | none
  guard (ty == bool && result == key && region == body.scope && home == body.scope)
  guard (call.explicitArguments.all fun arg => arg.label.isNone)
  return call.explicitArguments

-- Retain which input supplies a readonly loan, as well as the owner role
-- that accompanies it. Different roles need not have different actual owners.
structure Borrow where
  input : Link .input
  owner : Link .owner
  deriving DecidableEq

private def borrow (arg : Argument) (ty : Id .type) : Option Borrow := do
  let .selected (.read (.input slot)) (.borrow ⟨.nominal target, .parameter role, .readOnly, .required⟩) :=
    arg.operand | none
  guard (target == ty)
  return ⟨slot, role⟩

structure Inputs where
  reads : List (Link .localValue × Projection)
  source : Borrow
  start : Operand
  stop : Operand
  spelling : Borrow

def inputs (body : Body) (targets : Choices) : Option Inputs := do
  let (x, a, next) ← readField body body.entry
  let (y, b, next) ← readField body next
  guard (x != y)
  let [source, left, right, spelling] ← returning body targets next | none
  guard ([source.formal, left.formal, right.formal, spelling.formal] ==
    [⟨4⟩, ⟨5⟩, ⟨6⟩, ⟨7⟩])
  return ⟨[(x, a), (y, b)], ← borrow source bytes,
    left.operand, right.operand, ← borrow spelling string⟩

private def localKey (operand : Operand) : Option (Link .localValue) := do
  let .selected (.read (.localValue key)) (.value (.nominal ty)) := operand | none
  guard (ty == offset)
  return key

-- Check the origin of the value at each use, independently of its bits.
def accepts (body : Body) (targets : Choices) : Bool :=
  match inputs body targets with
  | none => false
  | some args =>
    decide (args.source = ⟨text, n⟩ ∧
            (localKey args.start).bind (args.reads.lookup ·) = some ⟨site, first⟩ ∧
            (localKey args.stop).bind (args.reads.lookup ·) = some ⟨site, past⟩ ∧
            args.spelling = ⟨name, t⟩)

-- Evaluate both reads first. The call receives the contents of the local
-- slots named by its operands. No field is read again at the call.
def run (body : Body) (targets : Choices) (read : Projection → α)
    (callNamed : Borrow → α → α → Borrow → Bool) : Option Bool := do
  let args ← inputs body targets
  let slots := args.reads.map fun (key, field) => (key, read field)
  let a ← slots.lookup (← localKey args.start)
  let b ← slots.lookup (← localKey args.stop)
  return callNamed args.source a b args.spelling

private theorem readSlot (reads : List (Link .localValue × Projection))
    (key : Link .localValue) (read : Projection → α) :
    (reads.map fun (k, p) => (k, read p)).lookup key = (reads.lookup key).map read := by
  induction reads with
  | nil => rfl
  | cons pair rest ih =>
    rcases pair with ⟨k, p⟩
    simp only [List.map_cons, List.lookup_cons]
    cases key == k <;> simp [ih]

-- Projection itself is a possible reading. Numeric readings can give both
-- fields the same value, including for an empty span.
theorem ordered (body : Body) (targets : Choices) (ok : accepts body targets = true)
    (read : Projection → α) (callNamed : Borrow → α → α → Borrow → Bool) :
    run body targets read callNamed =
      some (callNamed ⟨text, n⟩ (read ⟨site, first⟩) (read ⟨site, past⟩) ⟨name, t⟩) := by
  unfold accepts at ok
  split at ok
  · contradiction
  · rename_i args found
    have ⟨source, left, right, spelling⟩ := of_decide_eq_true ok
    cases a : localKey args.start <;> simp [a] at left
    cases b : localKey args.stop <;> simp [b] at right
    simp [run, found, a, b, readSlot, left, right, source, spelling]

theorem accepted : accepts word choices = true := by
  simp [accepts, inputs, word, readField, returning, choices, invoke, scope,
    lo, hi, guard, Std.HashMap.getElem?_insert]
  rfl

theorem wordResult (read : Projection → α) (callNamed : Borrow → α → α → Borrow → Bool) :
    run word choices read callNamed =
      some (callNamed ⟨text, n⟩ (read ⟨site, first⟩) (read ⟨site, past⟩) ⟨name, t⟩) :=
  ordered word choices accepted read callNamed

-- Both reads and the call still succeed. The callee gets first twice.
theorem repeatedFirst (read : Projection → α) (callNamed : Borrow → α → α → Borrow → Bool) :
    accepts miswired choices = false ∧
    run miswired choices read callNamed =
      some (callNamed ⟨text, n⟩ (read ⟨site, first⟩) (read ⟨site, first⟩) ⟨name, t⟩) := by
  simp [accepts, run, inputs, miswired, word, readField, returning, choices,
    invoke, scope, lo, hi, guard, Std.HashMap.getElem?_insert, Std.HashMap.getElem?_modify]
  constructor <;> rfl

-- A probe for the length test only. Equal offsets can hide the bad edge.
private def lengthMatches (body : Body) (upper length : Nat) : Option Bool :=
  run body choices (fun p => if p.field == past then upper else 2)
    (fun _ a b _ => b == a + length)

#eval (accepts word choices, accepts miswired choices)
#eval (lengthMatches word 13 11, lengthMatches miswired 13 11)
#eval (lengthMatches word 2 0, lengthMatches miswired 2 0)

end CoDIR.Core
