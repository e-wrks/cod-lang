/- Billing's @quote(shipment), with one concrete Shipment signature and flat tariffs.
   See ../design/CoDIR.md, “Executable semantic reference”. -/
namespace Billing

structure SymbolId where
  key : Nat
  deriving DecidableEq, Repr

inductive FamilyId where
  | named (symbol : SymbolId)
  | anonymous (site : Nat)
  deriving DecidableEq, Repr

structure MethodId where
  key : Nat
  deriving DecidableEq, Repr

structure Method where
  id : MethodId
  price : UInt64
  deriving DecidableEq

inductive Access where
  | identity
  | proc
  deriving DecidableEq

structure Binding where
  symbol : SymbolId
  access : Access

structure World where
  names : List (String × Binding) := []
  methods : List (FamilyId × Method) := []

inductive Failure where
  | conflict | unknownName | identityOnly | noMethod | noHandler
  deriving Repr

-- The inputs are authorized imports. Only names carry access. The single
-- Shipment method, when present, belongs to the receiving world's family.
def World.importProc (w : World) (name : String) (s : SymbolId)
    (incoming : Option Method) : Except Failure World := do
  let b := Binding.mk s .proc
  if let some prior := w.names.lookup name then
    if prior.symbol != s then throw .conflict
  let bound := { w with names := (name, b) :: w.names }
  match incoming, w.methods.lookup (.named s) with
  | none, _ => return bound
  | some m, none => return { bound with methods := (.named s, m) :: w.methods }
  | some m, some prior =>
    if m != prior then throw .conflict
    return bound

structure Family where
  id : FamilyId
  shipment : Option Method

structure Quote where
  symbol : SymbolId
  family : FamilyId
  method : MethodId
  price : UInt64
  deriving Repr

def World.resolve (w : World) (name : String) : Except Failure Binding := do
  let some b := w.names.lookup name | throw .unknownName
  return b

def World.lexicalFamily (w : World) (name : String) : Except Failure (SymbolId × Family) := do
  let b ← w.resolve name
  if b.access == .identity then throw .identityOnly
  let id := FamilyId.named b.symbol
  return (b.symbol, ⟨id, w.methods.lookup id⟩)

-- There is only one possible signature here. Look for it inside the chosen family.
def Family.quote (f : Family) (s : SymbolId) : Except Failure Quote := do
  let some m := f.shipment | throw .noMethod
  return ⟨s, f.id, m.id, m.price⟩

def World.lexical (w : World) (name : String) : Except Failure Quote := do
  let (s, f) ← w.lexicalFamily name
  f.quote s

abbrev Handlers := List (SymbolId × Family)

def World.installProc (w : World) (name : String) (active : Handlers) :
    Except Failure Handlers := do
  let (s, f) ← w.lexicalFamily name
  if f.shipment.isNone then throw .noMethod
  return (s, f) :: active

def World.installBody (w : World) (name : String) (site : Nat) (body : Method)
    (active : Handlers) : Except Failure Handlers := do
  let b ← w.resolve name
  return (b.symbol, ⟨.anonymous site, some body⟩) :: active

def World.behave (w : World) (name : String) (active : Handlers) :
    Except Failure Quote := do
  let b ← w.resolve name
  let some f := active.lookup b.symbol | throw .noHandler
  f.quote b.symbol

def engine (s : SymbolId) : World :=
  { names := [("@quote", ⟨s, .identity⟩)] }

def receive (s : SymbolId) (first second : String × Option Method) : Except Failure World := do
  let w ← World.importProc {} first.1 s first.2
  w.importProc second.1 s second.2

theorem bothAliases (s : SymbolId) (m : Method) (a b : String) (different : a ≠ b) :
    (do
      let w ← receive s (a, none) (b, some m)
      let w' ← receive s (b, some m) (a, none)
      return [← w.lexical a, ← w.lexical b, ← w'.lexical a, ← w'.lexical b]) =
    pure (List.replicate 4 (Quote.mk s (.named s) m.id m.price)) := by
  simp [receive, World.importProc, World.lexical, World.lexicalFamily, World.resolve,
        Family.quote, List.lookup, beq_eq_false_iff_ne.mpr different,
        beq_eq_false_iff_ne.mpr (Ne.symm different)]

-- Importing @other last puts its method first in the list searched by @quote.
theorem unrelatedTariff (s t : SymbolId) (different : s ≠ t)
    (carrier other : MethodId) (price : UInt64) :
    (do
      let w ← receive s ("@quote", none) ("@rate", some ⟨carrier, price⟩)
      let w ← w.importProc "@other" t (some ⟨other, price⟩)
      let active ← w.installProc "@rate" []
      return [← w.lexical "@quote", ← (engine s).behave "@quote" active]) =
    pure (List.replicate 2 (Quote.mk s (.named s) carrier price)) := by
  have h : FamilyId.named s ≠ .named t := by simp [different]
  simp [receive, World.importProc, World.lexical, World.lexicalFamily, World.resolve,
        World.installProc, World.behave, engine, Family.quote, List.lookup,
        beq_eq_false_iff_ne.mpr h,
        beq_eq_false_iff_ne.mpr (Ne.symm h)]

theorem access (s : SymbolId) :
    (engine s).lexical "@quote" = .error .identityOnly ∧
    (do
      let w ← World.importProc {} "@quote" s none
      w.lexical "@quote") = .error .noMethod := by
  constructor <;> rfl

-- A second route can repeat a contribution. A different definition at the
-- same signature conflicts even if it charges exactly the same price.
theorem repeatedRoute (s : SymbolId) (m : Method) :
    (do
      let w ← receive s ("@quote", some m) ("@rate", some m)
      return w.methods) = pure [(.named s, m)] := by
  simp [receive, World.importProc, List.lookup]

theorem equalPriceConflict (s : SymbolId) (i j : MethodId) (price : UInt64) (h : i ≠ j) :
    receive s ("@quote", some ⟨i, price⟩) ("@rate", some ⟨j, price⟩) =
      .error .conflict := by
  simp [receive, World.importProc, List.lookup, Ne.symm h]
  rfl

theorem unrelatedHandler (s t : SymbolId) (different : s ≠ t) (f : Family) (outer : Handlers) :
    (engine s).behave "@quote" ((t, f) :: outer) = (engine s).behave "@quote" outer := by
  simp [engine, World.behave, World.resolve, List.lookup, beq_eq_false_iff_ne.mpr different]

structure Charges where
  before : Quote
  during : Quote
  lexical : Quote
  deriving Repr

def billing (s : SymbolId) (carrier temporary : Method) (site : Nat)
    (outer : Handlers) : Except Failure Charges := do
  let w ← receive s ("@quote", none) ("@rate", some carrier)
  let installed ← w.installProc "@quote" outer
  let before ← (engine s).behave "@quote" installed
  let inner ← w.installBody "@rate" site temporary installed
  return ⟨before, ← (engine s).behave "@quote" inner, ← w.lexical "@quote"⟩

theorem activeAndLexical (s : SymbolId) (carrier temporary : Method) (site : Nat)
    (outer : Handlers) :
    billing s carrier temporary site outer =
      pure ⟨⟨s, .named s, carrier.id, carrier.price⟩,
            ⟨s, .anonymous site, temporary.id, temporary.price⟩,
            ⟨s, .named s, carrier.id, carrier.price⟩⟩ := by
  simp [billing, receive, World.importProc, World.lexical, World.lexicalFamily, World.resolve,
        Family.quote, World.installProc, World.installBody, engine, World.behave, List.lookup]

-- A price-only comparison cannot detect calling the lexical tariff instead.
def equalPrices := billing ⟨1⟩ ⟨⟨2⟩, 10⟩ ⟨⟨3⟩, 10⟩ 4 []

example : (do
    let q ← equalPrices
    return (q.during.price == q.lexical.price, q.during.method == q.lexical.method)) =
    pure (true, false) := by rfl

#eval equalPrices

end Billing
