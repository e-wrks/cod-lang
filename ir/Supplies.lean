import Graph

/- Revision.parse_source, after selection of form and deliver. Both
   callback bodies are single-brace groups in the same supplier. -/
namespace CoDIR.Supplies

private def span (file : String) (lo hi : Nat) : Span :=
  ⟨⟨⟨.samePackage, "compiler/" ++ file ++ ".cod"⟩, 1⟩, lo, hi⟩
private def form := span "Formation"
private def discovery := span "Discovery"

-- The enclosing signatures supply W and N for form, const D for deliver.
-- These links identify binders in the receiving world.
def w : Link .owner := ⟨1⟩
def n : Link .owner := ⟨2⟩
def d : Link .owner := ⟨3⟩
def bindings : Id .type := ⟨1, 1⟩
def request : Id .type := ⟨1, 2⟩
def fileOrigin : Id .type := ⟨1, 3⟩
def bool : Id .type := ⟨1, 4⟩
def ref (t : Id .type) (owner : Link .owner) (access : Access) : Storage :=
  .borrow ⟨.nominal t, .parameter owner, access, .required⟩
def bit := Storage.value (.nominal bool)
def callback (slots : List (Link .input)) : Input :=
  .hereBody ⟨{}, ⟨[], []⟩, slots, .void, ⟨[], []⟩⟩

def fromFile : Link .input := ⟨10⟩
def found : Link .input := ⟨20⟩
def formals : List (Link .input × Formal) := [
  (fromFile, ⟨.named ⟨"from_file", form 371304 371313⟩, callback [⟨11⟩, ⟨12⟩], none⟩),
  (⟨11⟩, ⟨.named ⟨"dest", form 371318 371322⟩, .ordinary (ref bindings w .writable), none⟩),
  (⟨12⟩, ⟨.named ⟨"request", form 371342 371349⟩, .ordinary (ref request n .writable), none⟩),
  (found, ⟨.named ⟨"found", discovery 17680 17685⟩, callback [⟨21⟩, ⟨22⟩, ⟨23⟩], none⟩),
  (⟨21⟩, ⟨.named ⟨"entries", discovery 17690 17697⟩, .ordinary (ref bindings d .readOnly), none⟩),
  (⟨22⟩, ⟨.named ⟨"parent", discovery 17719 17725⟩, .ordinary bit, none⟩),
  (⟨23⟩, ⟨.named ⟨"origin", discovery 17736 17742⟩, .ordinary (ref fileOrigin d .readOnly), none⟩)]

-- The source, run and scratch captures are fixed. The variable captures
-- are the enclosing group's dest and request. Neither body owns a return.
def scope : Link .scope := ⟨1⟩
def dest : Link .input := ⟨31⟩
def query : Link .input := ⟨32⟩
def outer : HereBody := ⟨⟨1⟩, scope, .parameters [dest, query],
  [.input ⟨40⟩, .input ⟨41⟩, .input ⟨42⟩, .input ⟨43⟩], .supplier scope⟩
def inner : HereBody := ⟨⟨2⟩, scope, .parameters [⟨33⟩, ⟨34⟩, ⟨35⟩],
  [.input query, .input dest, .input ⟨41⟩, .input ⟨42⟩, .input ⟨43⟩], .supplier scope⟩

def outerArgs : List Argument := [
  ⟨⟨51⟩, form 377031 377036, none, ⟨11⟩, .selected (.read (.localValue ⟨1⟩)) (ref bindings w .writable)⟩,
  ⟨⟨52⟩, form 377038 377044, none, ⟨12⟩, .selected (.read (.localValue ⟨2⟩)) (ref request n .writable)⟩]
def innerArgs : List Argument := [
  ⟨⟨61⟩, discovery 18753 18760, none, ⟨21⟩, .selected (.read (.localValue ⟨3⟩)) (ref bindings d .readOnly)⟩,
  ⟨⟨62⟩, discovery 18762 18775, none, ⟨22⟩, .selected (.read (.field (.localValue ⟨4⟩) ⟨1⟩ .writable bit)) bit⟩,
  ⟨⟨63⟩, discovery 18777 18783, none, ⟨23⟩, .selected (.read (.localValue ⟨5⟩)) (ref fileOrigin d .readOnly)⟩]

abbrev Owners := List (Link .owner × RegionRef)
abbrev Read := Place → Option (Id .type × PreparedArgument)

def accepts (owners : Owners) (declared passed : Storage) (t : Id .type)
    (arg : PreparedArgument) : Bool :=
  match declared, passed, arg with
  | .value (.nominal a), .value (.nominal b), .scalar (.boolean _) =>
    a == bool && b == bool && t == bool
  | .borrow ⟨.nominal a, .parameter x, ax, .required⟩,
    .borrow ⟨.nominal b, .parameter y, ay, .required⟩, .borrow (.present (.managed r _) az) =>
    a == t && b == t && x == y && owners.lookup x == some r &&
    match ax, ay, az with
    | .readOnly, .readOnly, .readOnly | .writable, .writable, .writable => true
    | _, _, _ => false
  | _, _, _ => false

-- Each live group has a supplier, saved arguments in writing order
-- and a separate mapping from its local names to the prepared inputs.
structure Group where
  live : LiveHere
  saved : PreparedArguments
  bound : BoundInputs
  locals : List (Link .input × Link .input)  -- body slot to signature input

-- These callers share positional entry for required record loans
-- and Boolean values. Resolve the literal at its original supply site.
def enterGroup (formals : List (Link .input × Formal)) (bodies : List (Link .hereBody × HereBody))
    (scope : Link .scope) (owners : Owners) (slot : Link .input) (live : LiveHere)
    (args : List Argument) (read : Read) : Option Group := do
  let ⟨_, .hereBody signature, none⟩ ← formals.lookup slot | none
  let body ← bodies.lookup live.site
  let .parameters locals := body.header | none
  let .supplier ret := body.returns | none
  guard (body.supplier == scope && ret == scope)
  guard (signature.inputs.length == args.length && locals.length == args.length)
  guard ((args.map Argument.slot).Nodup && locals.Nodup && signature.inputs.Nodup)
  let mut saved := []
  let mut bound := []
  for arg in args, formal in signature.inputs do
    guard (arg.label.isNone && arg.formal == formal)
    let ⟨_, .ordinary declared, none⟩ ← formals.lookup formal | none
    let .selected (.read place) passed := arg.operand | none
    let (t, prepared) ← read place
    guard (accepts owners declared passed t prepared)
    saved := (arg.slot, prepared) :: saved
    bound := (formal, ParameterSource.prepared arg.slot) :: bound
  return ⟨live, saved.reverse, bound.reverse, locals.zip signature.inputs⟩

def enter (owners : Owners) (slot : Link .input) (live : LiveHere)
    (args : List Argument) (read : Read) : Option Group :=
  enterGroup formals [(⟨1⟩, outer), (⟨2⟩, inner)] scope owners slot live args read

def Group.get (g : Group) (name : Link .input) : Option PreparedArgument := do
  let formal ← g.locals.lookup name
  let .prepared slot ← g.bound.lookup formal | none
  g.saved.lookup slot

-- The site and the result of unresolved_selection belong to the
-- selected Request in N. All requests here are non-resource requests.
abbrev Site := Nat × Nat
abbrev Requests := List (TargetRef × (Site × Bool))

def Group.requestAt (g : Group) (table : Requests) (name : Link .input) :
    Option (TargetRef × Site × Bool) := do
  let .borrow (.present (.managed _ key) .writable) ← g.get name | none
  return (key, ← table.lookup key)

structure Offer where
  entries : RecordLoan
  parent : Bool
  origin : RecordLoan

inductive Outcome where
  | available (offer : Offer)
  | failedProvider

structure Answer where
  site : Site
  outcome : Outcome

-- Observe the handoff to select_group, before it looks up a name.
-- The entries and destination have the same nominal head but different
-- owners and access. The captured Request is re-lent readonly there.
inductive Event where
  | failedProvider
  | unresolved
  | selectGroup (entries dest request : TargetRef) (parent : Bool) (origin : TargetRef)
  deriving BEq

-- The list models the suffix at pending.current. A continuation can
-- observe the updated cursor even before the nested group returns.
abbrev Visit := StateT (List Answer) Option Event

def deliver (site : Site) (invoke : Offer → Visit) : Visit := fun pending => do
  let current :: rest := pending | none
  guard (current.site == site)
  match current.outcome with
  | .failedProvider => return (.failedProvider, rest)
  | .available offer => invoke offer rest

theorem failed (site : Site) (rest : List Answer) (invoke : Offer → Visit) :
    deliver site invoke (⟨site, .failedProvider⟩ :: rest) = some (.failedProvider, rest) := by
  simp [deliver, guard]

theorem advanced (site : Site) (offer : Offer) (rest : List Answer) (invoke : Offer → Visit) :
    deliver site invoke (⟨site, .available offer⟩ :: rest) = invoke offer rest := by
  simp [deliver, guard]

def readOffer (a : Offer) : Read
  | .localValue ⟨3⟩ => some (bindings, .borrow a.entries)
  | .field (.localValue ⟨4⟩) ⟨1⟩ _ (.value (.nominal t)) => some (t, .scalar (.boolean a.parent))
  | .localValue ⟨5⟩ => some (fileOrigin, .borrow a.origin)
  | _ => none

def nested (owners : Owners) (table : Requests) (enclosing : Group) (live : LiveHere)
    (offer : Offer) : Option Event := do
  let g ← enter owners found live innerArgs (readOffer offer)
  guard (g.live.supplier == enclosing.live.supplier)
  let .input req :: .input dst :: _ := inner.captures | none
  let (key, _, unresolved) ← enclosing.requestAt table req
  if unresolved then return .unresolved
  let .borrow (.present (.managed _ target) .writable) ← enclosing.get dst | none
  let .borrow (.present (.managed _ entries) .readOnly) ← g.get ⟨33⟩ | none
  let .scalar (.boolean parent) ← g.get ⟨34⟩ | none
  let .borrow (.present (.managed _ origin) .readOnly) ← g.get ⟨35⟩ | none
  return .selectGroup entries target key parent origin

def readSelection (destination selected : RecordLoan) : Read
  | .localValue ⟨1⟩ => some (bindings, .borrow destination)
  | .localValue ⟨2⟩ => some (request, .borrow selected)
  | _ => none

def fromSelection (owners : Owners) (table : Requests) (supplier : ActivationRef)
    (destination selected : RecordLoan) : Visit := do
  let g ← liftM (enter owners fromFile ⟨supplier, ⟨1⟩⟩ outerArgs (readSelection destination selected))
  let (_, site, _) ← liftM (g.requestAt table query)
  deliver site fun offer => liftM (nested owners table g ⟨supplier, ⟨2⟩⟩ offer)

-- Supplied owner substitutions. All three target spaces are live.
def owners : Owners := [(w, ⟨7⟩), (n, ⟨8⟩), (d, ⟨9⟩)]
def writable (r t : Nat) := RecordLoan.present (.managed ⟨r⟩ ⟨t⟩) .writable
def readonly (t : Nat) := RecordLoan.present (.managed ⟨9⟩ ⟨t⟩) .readOnly
def leaf (parent : Bool) : Offer := ⟨readonly 70, parent, readonly 71⟩
def parentSite : Site := (47, 57)
def clientSite : Site := (34, 63)
def paths : Requests := [(⟨6⟩, parentSite, false), (⟨7⟩, clientSite, false)]
def atRequest (k : Nat) (table : Requests) :=
  fromSelection owners table ⟨5⟩ (writable 7 4) (writable 8 k)

-- Keep the current bit between its two loans even with a different
-- answer at the new cursor. No assumption about the remaining answers.
theorem delivered (entries destSlot origin : Nat) (parent : Bool) (rest : List Answer) :
    fromSelection owners paths ⟨5⟩ (writable 7 destSlot) (writable 8 6)
      (⟨parentSite, .available ⟨readonly entries, parent, readonly origin⟩⟩ :: rest) =
      some (.selectGroup ⟨entries⟩ ⟨destSlot⟩ ⟨6⟩ parent ⟨origin⟩, rest) := by
  rfl

-- Use the outer request even when the next answer will lead to a
-- different selection. An unresolved head suppresses only select_group.
theorem unresolved (parent : Bool) (rest : List Answer) :
    atRequest 6 [(⟨6⟩, parentSite, true), (⟨7⟩, clientSite, false)]
      (⟨parentSite, .available (leaf parent)⟩ :: rest) = some (.unresolved, rest) := by
  rfl

-- The two path sites come from separate callers in projects/graph.
-- Keep the provider fixed. Only the __modu__.cod request is a parent.
private def parentAnswer : Answer := ⟨parentSite, .available (leaf true)⟩
private def clientAnswer : Answer := ⟨clientSite, .available (leaf false)⟩
#guard (atRequest 6 paths [parentAnswer]).map Prod.fst ==
  some (.selectGroup ⟨70⟩ ⟨4⟩ ⟨6⟩ true ⟨71⟩)
#guard (atRequest 7 paths [clientAnswer]).map Prod.fst ==
  some (.selectGroup ⟨70⟩ ⟨4⟩ ⟨7⟩ false ⟨71⟩)
#guard (atRequest 6 paths [⟨(47, 58), .failedProvider⟩]).isNone

-- A supplied sequence at one consuming cursor, with a different
-- request for each delivery. The first has no callback arguments.
private def three : Option (List Event) := do
  let table : Requests := [(⟨5⟩, (1, 2), false), (⟨6⟩, parentSite, true), (⟨7⟩, clientSite, false)]
  let (a, rest) ← atRequest 5 table [⟨(1, 2), .failedProvider⟩, parentAnswer, clientAnswer]
  let (b, rest) ← atRequest 6 table rest
  let (c, []) ← atRequest 7 table rest | none
  return [a, b, c]

#guard three == some [.failedProvider, .unresolved, .selectGroup ⟨70⟩ ⟨4⟩ ⟨7⟩ false ⟨71⟩]

-- The D loans must be present and readonly. An unresolved request
-- still goes through found. A failed provider bypasses it entirely.
#guard (atRequest 6 [(⟨6⟩, parentSite, true)]
  [⟨parentSite, .available { leaf true with origin := .absent ⟨9⟩ .readOnly }⟩]).isNone
#guard (atRequest 6 paths
  [⟨parentSite, .available { leaf true with origin := writable 9 71 }⟩]).isNone
#guard (atRequest 6 paths [⟨parentSite, .available { leaf true with
  entries := .present (.managed ⟨8⟩ ⟨70⟩) .readOnly }⟩]).isNone

-- A group supplied at the same site by another parse_source cannot
-- use these outer slots. The destination also needs writable access.
#guard (do
  let g ← enter owners fromFile ⟨⟨5⟩, ⟨1⟩⟩ outerArgs (readSelection (writable 7 4) (writable 8 6))
  nested owners paths g ⟨⟨6⟩, ⟨2⟩⟩ (leaf true)).isNone
#guard (fromSelection owners paths ⟨5⟩ (.present (.managed ⟨7⟩ ⟨4⟩) .readOnly)
  (writable 8 6) [parentAnswer]).isNone

private def badLinks : Bool := Id.run do
  let [a, b, c] := innerArgs | return false
  let check := fun args => enter owners found ⟨⟨5⟩, ⟨2⟩⟩ args (readOffer (leaf true))
  return (check [a, b]).isNone && (check [a, b, { c with slot := a.slot }]).isNone &&
    (check [a, b, { c with formal := a.formal }]).isNone &&
    (check [{ a with operand := c.operand }, b, { c with operand := a.operand }]).isNone

#guard badLinks
end CoDIR.Supplies
