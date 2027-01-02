import Supplies

/- Formation.default_cap supplies accept and absent. The named path
   forwards both to public_member. The wildcard takes accept through
   all_symbols first. Each relay has its own declaration links. -/
namespace CoDIR.Supplies.CapRelay

private def src (first width : Nat) : Span :=
  ⟨⟨⟨.samePackage, "compiler/Formation.cod"⟩, 1⟩, first, first + width⟩
private def name (s : String) (first : Nat) : FormalSite :=
  .named ⟨s, src first s.utf8ByteSize⟩

def selector : Id .type := ⟨3, 1⟩
def origin : Id .type := ⟨3, 2⟩
def requirement : Id .type := ⟨3, 3⟩
abbrev Role := Link .owner
abbrev Inputs := List (Link .input × Formal)
private def loan (t : Id .type) (p : Role) := ref t p .readOnly

-- Public labels belong to the signatures. The literal's last local
-- is named member. It receives the formal named offered.
private def success (k a first b c : Nat) (x y z : Role) : Inputs := [
  (⟨k⟩, ⟨name "accept" a, callback [⟨k + 1⟩, ⟨k + 2⟩, ⟨k + 3⟩], none⟩),
  (⟨k + 1⟩, ⟨name "selector" first, .ordinary (loan selector x), none⟩),
  (⟨k + 2⟩, ⟨name "origin" b, .ordinary (loan origin y), none⟩),
  (⟨k + 3⟩, ⟨name "offered" c, .ordinary (loan requirement z), none⟩)]
private def miss (k a first : Nat) (x : Role) : Inputs := [
  (⟨k⟩, ⟨name "absent" a, callback [⟨k + 1⟩], none⟩),
  (⟨k + 1⟩, ⟨name "selector" first, .ordinary (loan selector x), none⟩)]

-- In order, select_symbols, all_symbols and public_member.
def declarations (last : Role := ⟨32⟩) : Inputs :=
  success 10 299926 299937 299981 300018 ⟨11⟩ ⟨12⟩ ⟨12⟩ ++ miss 14 300068 300079 ⟨11⟩ ++
  success 20 298550 298561 298605 298642 ⟨21⟩ ⟨22⟩ ⟨22⟩ ++
  success 30 292446 292457 292501 292538 ⟨31⟩ ⟨32⟩ last ++ miss 34 292588 292599 ⟨31⟩

-- Supplied correspondences into the enclosing context, before any
-- particular runtime regions are chosen. N and D are independent.
def roles : List (Role × Role) :=
  [(⟨11⟩, n), (⟨12⟩, d), (⟨21⟩, n), (⟨22⟩, d), (⟨31⟩, n), (⟨32⟩, d)]

private def parameter (table : Inputs) (slot : Link .input) :
    Option (String × Id .type × Role) := do
  let ⟨.named label, .ordinary (.borrow ⟨.nominal t, .parameter role, .readOnly, .required⟩), none⟩
    ← table.lookup slot | none
  return (label.spelling, t, ← roles.lookup role)

private def signature (table : Inputs) (slot : Link .input) : Option (List (Link .input)) := do
  let ⟨_, .hereBody ⟨sets, ⟨[], []⟩, inputs, .void, ⟨[], []⟩⟩, none⟩ ← table.lookup slot | none
  guard sets.isEmpty
  return inputs

-- Only these monomorphic void callbacks. Check both complete lists,
-- then pass the original supply, including its activation and site.
abbrev Frame := List (Link .input × PreparedArgument)
def forward (table : Inputs) (frame : Frame) (arg : Argument) :
    Option (Link .input × PreparedArgument) := do
  let .forwarded source := arg.operand | none
  guard arg.label.isNone
  let .hereBody live ← frame.lookup source | none
  let offered ← signature table source
  let required ← signature table arg.formal
  guard (offered.length == required.length)
  for a in offered, b in required do
    let left ← parameter table a
    let right ← parameter table b
    guard (left == right)
  return (arg.formal, .hereBody live)

private def edge (slot first source target : Nat) : Argument :=
  ⟨⟨slot⟩, src first 6, none, ⟨target⟩, .forwarded ⟨source⟩⟩

def relay (table : Inputs) (wild : Bool) (frame : Frame) : Option Frame := do
  if wild then
    -- The wildcard supplies a fresh assertion on absence. No absence
    -- body can be reached for a spelling drawn from this public table.
    let via ← forward table frame (edge 1 300413 10 20)
    return [← forward table [via] (edge 2 299530 20 30)]
  return [← forward table frame (edge 3 300757 10 30),
          ← forward table frame (edge 4 300765 14 34)]

def supplied (supplier : ActivationRef) : Frame :=
  [(⟨10⟩, .hereBody ⟨supplier, ⟨1⟩⟩), (⟨14⟩, .hereBody ⟨supplier, ⟨2⟩⟩)]

theorem original (supplier : ActivationRef) (wild : Bool) :
    relay declarations wild (supplied supplier) =
      some (if wild then [(⟨30⟩, .hereBody ⟨supplier, ⟨1⟩⟩)]
        else [(⟨30⟩, .hereBody ⟨supplier, ⟨1⟩⟩), (⟨34⟩, .hereBody ⟨supplier, ⟨2⟩⟩)]) := by
  cases wild <;> rfl

theorem lastRole (supplier : ActivationRef) (wild : Bool) :
    relay (declarations ⟨31⟩) wild (supplied supplier) = none := by
  cases wild <;> rfl

-- At public_member use its own N and D substitutions. These three
-- places are site, origin and member at the invocation on line 6617.
private def actual (slot first width formal place : Nat) (t : Id .type) (role : Role) : Argument :=
  ⟨⟨slot⟩, src first width, none, ⟨formal⟩,
    .selected (.read (.localValue ⟨place⟩)) (loan t role)⟩
def invoke : List Argument := [
  actual 5 294327 4 31 1 selector ⟨31⟩,
  actual 6 294333 6 32 2 origin ⟨32⟩,
  actual 7 294341 6 33 3 requirement ⟨32⟩]
def absent := [actual 8 294136 4 35 1 selector ⟨31⟩]

-- Observe only the success capture and entry to the absence body.
def bodies : List (Link .hereBody × HereBody) := [
  (⟨1⟩, ⟨⟨1⟩, scope, .parameters [⟨41⟩, ⟨42⟩, ⟨43⟩], [.localValue ⟨4⟩], .supplier scope⟩),
  (⟨2⟩, ⟨⟨2⟩, scope, .parameters [⟨44⟩], [], .supplier scope⟩)]

-- One row per spelling in each supplied layer, in layer order.
structure Row where
  key : TargetRef
  member : TargetRef
  spelling : String
  published : Bool

def read (site : TargetRef) (hit : Option Row) : Read
  | .localValue ⟨1⟩ => some (selector, .borrow (.present (.managed ⟨8⟩ site) .readOnly))
  | .localValue ⟨2⟩ => hit.map fun r => (origin, .borrow (readonly r.key.index))
  | .localValue ⟨3⟩ => hit.map fun r => (requirement, .borrow (readonly r.member.index))
  | _ => none

-- The mutable layer is a lexical capture in default_cap. Allocation
-- must use its own grant, even with another role in the same region.
def layerRole : Role := ⟨4⟩  -- D declared by default_cap

structure Capture where
  layer : RecordLoan
  grants : List (Role × (RegionRef × Access))

abbrev Captures := List (ActivationRef × Capture)
def destination (g : Group) (env : Captures) : Option TargetRef := do
  let body ← bodies.lookup g.live.site
  let [.localValue ⟨4⟩] := body.captures | none
  let cap ← env.lookup g.live.supplier
  let .present (.managed region layer) .writable := cap.layer | none
  let (held, .writable) ← cap.grants.lookup layerRole | none
  guard (held == region && region.index == 9)
  return layer

inductive Event where
  | mark (selector key member layer : TargetRef)
  | missing (selector : TargetRef)
  | conflict (selector left right : TargetRef)
  deriving BEq

private def target (g : Group) (localSlot : Nat) : Option TargetRef := do
  let .borrow (.present (.managed _ ref) .readOnly) ← g.get ⟨localSlot⟩ | none
  return ref

-- Check for competition before entering either group. A unique hit
-- observes the proposed mark before comparing it with earlier marks.
def publicMember (env : Captures) (frame : Frame) (rows : List Row) (site : TargetRef)
    (spelling : String) : Option Event := do
  let enterAt := enterGroup declarations bodies scope [(⟨31⟩, ⟨8⟩), (⟨32⟩, ⟨9⟩)]
  match rows.filter (fun r => r.published && r.spelling == spelling) with
  | [] =>
    let .hereBody live ← frame.lookup ⟨34⟩ | none
    let g ← enterAt ⟨34⟩ live absent (read site none)
    return .missing (← target g 44)
  | [hit] =>
    let .hereBody live ← frame.lookup ⟨30⟩ | none
    let g ← enterAt ⟨30⟩ live invoke (read site (some hit))
    return .mark (← target g 41) (← target g 42) (← target g 43) (← destination g env)
  | a :: b :: _ => return .conflict site a.key b.key

def named (env : Captures) (supplier : ActivationRef) (rows : List Row)
    (items : List (TargetRef × String)) : Option (List Event) := do
  let frame ← relay declarations false (supplied supplier)
  items.mapM fun (site, spelling) => publicMember env frame rows site spelling

def wildcard (env : Captures) (supplier : ActivationRef) (rows : List Row)
    (site : TargetRef) : Option (List Event) := do
  let frame ← relay declarations true (supplied supplier)
  let mut seen := []
  let mut events := []
  for row in rows do
    if row.published && !seen.contains row.spelling then
      seen := row.spelling :: seen
      let event ← publicMember env frame rows site row.spelling
      events := event :: events
  return events.reverse

-- DefaultParsing's public @reject and private @active. The supplied
-- targets are local to each read. The numbers are abstract identities.
def parsing : List Row := [
  ⟨⟨6⟩, ⟨7⟩, "@active", false⟩, ⟨⟨6⟩, ⟨8⟩, "@reject", true⟩]
def captured (layer : Nat) (grant := Access.writable) : Capture :=
  ⟨writable 9 layer, [(d, ⟨9⟩, .readOnly), (layerRole, ⟨9⟩, grant)]⟩
def live : Captures := [(⟨1⟩, captured 11), (⟨2⟩, captured 12)]

-- A miss added before the hit changes the current selector, never
-- the declaring key. Its target index can coincide with the key in D.
theorem laterHit :
    named live ⟨1⟩ parsing [(⟨5⟩, "@active"), (⟨6⟩, "@reject")] =
      some [.missing ⟨5⟩, .mark ⟨6⟩ ⟨6⟩ ⟨8⟩ ⟨11⟩] := by rfl

theorem sameSite :
    wildcard live ⟨1⟩ parsing ⟨31⟩ = some [.mark ⟨31⟩ ⟨6⟩ ⟨8⟩ ⟨11⟩] ∧
    wildcard live ⟨2⟩ parsing ⟨31⟩ = some [.mark ⟨31⟩ ⟨6⟩ ⟨8⟩ ⟨12⟩] := by
  exact ⟨rfl, rfl⟩

-- A second declaring layer. Visit a public spelling just once, but
-- consult both layers before accepting it. A private name cannot hide
-- the other layer's public one. Reuse the wildcard selector throughout.
def competing := parsing ++ [
  ⟨⟨16⟩, ⟨17⟩, "@reject", true⟩, ⟨⟨16⟩, ⟨18⟩, "@active", true⟩,
  ⟨⟨16⟩, ⟨19⟩, "@quit", true⟩]

theorem competition :
    wildcard live ⟨2⟩ competing ⟨31⟩ =
      some [.conflict ⟨31⟩ ⟨6⟩ ⟨16⟩, .mark ⟨31⟩ ⟨16⟩ ⟨18⟩ ⟨12⟩,
            .mark ⟨31⟩ ⟨16⟩ ⟨19⟩ ⟨12⟩] := by rfl

#guard publicMember [] [] competing ⟨14⟩ "@reject" == some (.conflict ⟨14⟩ ⟨6⟩ ⟨16⟩)
#guard (wildcard [] ⟨1⟩ parsing ⟨31⟩).isNone
#guard (wildcard [(⟨1⟩, captured 11 .readOnly)] ⟨1⟩ parsing ⟨31⟩).isNone
#guard (wildcard [(⟨1⟩, ⟨writable 9 11, [(d, ⟨9⟩, .writable),
  (layerRole, ⟨9⟩, .readOnly)]⟩)] ⟨1⟩ parsing ⟨31⟩).isNone
-- Truncating the receiving list or changing just the last target type
-- must both prevent forwarding, before invocation is considered.
private def changed (slot : Link .input) (input : Input) : Inputs :=
  declarations.map fun (k, f) => (k, if k == slot then { f with input } else f)
#guard (relay (changed ⟨30⟩ (callback [⟨31⟩, ⟨32⟩])) true (supplied ⟨1⟩)).isNone
#guard (relay (changed ⟨33⟩ (.ordinary (loan origin ⟨32⟩))) false (supplied ⟨1⟩)).isNone

end CoDIR.Supplies.CapRelay
