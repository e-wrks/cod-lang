import LocateSpan

/- The two readonly heads in lookup/Location.cod. See Core.md for
   the supplied family, ordinary call shape and live input facts. -/
namespace CoDIR.Core.Position.Location

open LocateSpan (lineTable pointType)

def provider : Id .type := ⟨3, 11⟩  -- ReachedText
def revision : Id .type := ⟨3, 12⟩

private def siteAt (i j : Nat) (version := 1) : Span :=
  ⟨⟨⟨.samePackage, "workloads/booter/lookup/Location.cod"⟩, version⟩, i, j⟩

def shared (ty : Id .type) (owner : Owner) : Storage :=
  .borrow ⟨.nominal ty, owner, .readOnly, .required⟩

def writable (r : Link .owner) : Storage :=
  .borrow ⟨.nominal pointType, .parameter r, .writable, .required⟩

def bits : Storage := .value (.nominal offset)

-- S and R are const owner parameters of each signature. The two
-- SourcePosition loans are writable independently of allocator access.
def bodyHead : Signature := ⟨{}, ⟨[
  .owner ⟨36⟩ ⟨"S", siteAt 398 399⟩ .readOnly, .owner ⟨37⟩ ⟨"R", siteAt 413 414⟩ .readOnly],
  []⟩, [⟨70⟩, ⟨71⟩, ⟨72⟩, ⟨73⟩, ⟨74⟩], .void, ⟨[], []⟩⟩
def providerHead : Signature := ⟨{}, ⟨[
  .owner ⟨38⟩ ⟨"S", siteAt 664 665⟩ .readOnly, .owner ⟨39⟩ ⟨"R", siteAt 679 680⟩ .readOnly],
  []⟩, [⟨75⟩, ⟨76⟩, ⟨77⟩, ⟨78⟩, ⟨79⟩], .void, ⟨[], []⟩⟩

private def ordinary (label : String) (i : Nat) (storage : Storage) : Formal :=
  ⟨.named ⟨label, siteAt i (i + label.utf8ByteSize)⟩, .ordinary storage, none⟩

def declarations : Formals := {
  (⟨70⟩, ordinary "body" 250 (shared revision (.parameter ⟨36⟩))),
  (⟨71⟩, ordinary "first" 276 bits), (⟨72⟩, ordinary "past" 294 bits),
  (⟨73⟩, ordinary "start" 315 (writable ⟨37⟩)), (⟨74⟩, ordinary "finish" 342 (writable ⟨37⟩)),
  (⟨75⟩, ordinary "provider" 509 (shared provider (.parameter ⟨38⟩))),
  (⟨76⟩, ordinary "first" 542 bits), (⟨77⟩, ordinary "past" 560 bits),
  (⟨78⟩, ordinary "start" 581 (writable ⟨39⟩)), (⟨79⟩, ordinary "finish" 608 (writable ⟨39⟩))}

abbrev Heads := List (Id .method × Signature)
def both : Heads := [(⟨2, 20⟩, bodyHead), (⟨2, 21⟩, providerHead)]

-- The caller supplies a readonly required record, two ByteOffsets and
-- two writable points. No candidate can inspect a prepared field value
-- or use the argument's purported formal link to decide applicability.
def matchesHead (table : Formals) (ty : Id .type) (sig : Signature) : Bool := Id.run do
  let [.owner s _ .readOnly, .owner r _ .readOnly] := sig.parameters.binders | return false
  let some [
      .borrow ⟨.nominal t, .parameter a, .readOnly, .required⟩,
      .value (.nominal f), .value (.nominal p),
      .borrow ⟨.nominal u, .parameter b, .writable, .required⟩,
      .borrow ⟨.nominal v, .parameter c, .writable, .required⟩] :=
    sig.inputs.mapM fun key => do
      let some ⟨_, .ordinary storage, none⟩ := table[key]? | none
      return storage
    | return false
  return ty == t && a == s && f == offset && p == offset &&
    u == pointType && v == pointType && b == r && c == r

def choose (table : Formals) (heads : Heads) (ty : Id .type) : Option (Id .method × Signature) :=
  match heads.filter (fun h => matchesHead table ty h.2) with
  | [winner] => some winner
  | _ => none

theorem otherOrder (table : Formals) (heads : Heads) (ty : Id .type) :
    choose table heads.reverse ty = choose table heads ty := by
  unfold choose
  rw [List.filter_reverse]
  generalize List.filter _ heads = hits
  match hits with
  | [] | [_] => rfl
  | _ :: _ :: _ =>
    split
    · rename_i eq
      have := congrArg List.length eq
      simp at this
    · rfl

-- Only the relevant required reference fields of the two products.
private def member (key : Nat) (spelling : String) (i : Nat) (ty : Id .type) : Field :=
  let span := Span.mk ⟨⟨.samePackage, "compiler/Revision.cod"⟩, 1⟩ i (i + spelling.utf8ByteSize)
  ⟨⟨key⟩, ⟨spelling, span⟩, .readOnly, shared ty .container⟩

def fields : List (Id .type × List Field) :=
  [(provider, [member 40 "path" 1495 bytes, member 41 "revision" 1533 revision]),
   (revision, [member 42 "source" 1113 bytes, member 43 "lines" 1149 lineTable])]

def projection (base : Link .input) (key : Link .field) (owner : Link .owner)
    (ty : Id .type) : Place :=
  .field (.input base) key .readOnly (shared ty (.parameter owner))

-- Follow the declaration from the base. Check the effective projection
-- separately, including the substitution for the containing owner.
def project (base : Link .input) (place : Place) : Option (Link .field × Id .type) := do
  let .field (.input slot) key .readOnly
      (.borrow ⟨.nominal effective, .parameter owner, .readOnly, .required⟩) := place | none
  guard (slot == base)
  let some ⟨_, .ordinary (.borrow ⟨.nominal ty, .parameter s, .readOnly, .required⟩), _⟩ :=
    declarations[slot]? | none
  let members ← fields.lookup ty
  let some ⟨_, _, .readOnly, .borrow ⟨.nominal target, .container, .readOnly, .required⟩⟩ :=
    members.find? (·.slot == key) | none
  guard (owner == s && effective == target)
  return (key, target)

-- The two lists are the explicit arguments in Location.cod. The local
-- variant adds one fresh binding before the first call.
structure Route where
  binding : Option (LocalValue × Operation)
  endpoints : List Argument
  span : List Argument

private def forward (arg i fromSlot : Nat) (toSlot : Link .input) (storage : Storage)
    (len version : Nat) : Argument :=
  ⟨⟨arg⟩, siteAt i (i + len) version, none, toSlot,
    .selected (.read (.input ⟨fromSlot⟩)) storage⟩

def direct : Route := {
  binding := none
  endpoints := [
    ⟨⟨100⟩, siteAt 698 715, none, ⟨70⟩,
      .selected (.read (projection ⟨75⟩ ⟨41⟩ ⟨38⟩ revision)) (shared revision (.parameter ⟨38⟩))⟩,
    forward 101 717 76 ⟨71⟩ bits 5 1, forward 102 724 77 ⟨72⟩ bits 4 1,
    forward 103 730 78 ⟨73⟩ (writable ⟨39⟩) 5 1, forward 104 737 79 ⟨74⟩ (writable ⟨39⟩) 6 1]
  span := [
    ⟨⟨105⟩, siteAt 434 445, none, LocateSpan.source,
      .selected (.read (projection ⟨70⟩ ⟨42⟩ ⟨36⟩ bytes)) (shared bytes (.parameter ⟨36⟩))⟩,
    ⟨⟨106⟩, siteAt 447 457, none, LocateSpan.starts,
      .selected (.read (projection ⟨70⟩ ⟨43⟩ ⟨36⟩ lineTable)) (shared lineTable (.parameter ⟨36⟩))⟩,
    forward 107 459 71 LocateSpan.left bits 5 1,
    forward 108 466 72 LocateSpan.right bits 4 1,
    forward 109 472 73 LocateSpan.start (writable ⟨37⟩) 5 1,
    forward 110 479 74 LocateSpan.finish (writable ⟨37⟩) 6 1] }

def fixed : Route :=
  let loan := shared revision (.parameter ⟨38⟩)
  { binding := some (⟨⟨"body", siteAt 698 702 2⟩, ⟨14⟩, .readOnly, loan⟩,
      .initialize (.localValue ⟨15⟩) (.bind (.read (projection ⟨75⟩ ⟨41⟩ ⟨38⟩ revision)))
        ⟨[], .nextCall ⟨35⟩⟩)
    endpoints := [
      ⟨⟨100⟩, siteAt 737 741 2, none, ⟨70⟩, .selected (.read (.localValue ⟨15⟩)) loan⟩,
      forward 101 743 76 ⟨71⟩ bits 5 2, forward 102 750 77 ⟨72⟩ bits 4 2,
      forward 103 756 78 ⟨73⟩ (writable ⟨39⟩) 5 2, forward 104 763 79 ⟨74⟩ (writable ⟨39⟩) 6 2]
    span := direct.span }

-- Resolve a fixed local to its initializer. Only the local read can
-- use its slot, and it must carry the same readonly loan.
def revisionSource (route : Route) (actual : Place) : Option (Link .field × Id .type) := do
  match route.binding with
  | none => project ⟨75⟩ actual
  | some (localDecl, op) =>
    let .initialize (.localValue slot) (.bind (.read source)) ⟨[], .nextCall ⟨35⟩⟩ := op | none
    let .localValue use := actual | none
    let ⟨_, _, .readOnly, .borrow ⟨.nominal ty, .parameter ⟨38⟩, .readOnly, .required⟩⟩ :=
      localDecl | none
    let (key, target) ← project ⟨75⟩ source
    guard (slot == use && target == ty)
    return (key, target)

private def operand (a : Argument) (s : Link .owner) : Option (Place × Id .type) := do
  let .selected (.read place) (.borrow ⟨.nominal ty, .parameter t, .readOnly, .required⟩) :=
    a.operand | none
  guard (s == t)
  return (place, ty)

-- These four operands are forwarded without permutation in both calls.
private def tailSlots (args : List Argument) (r : Link .owner) : Option (List (Link .input)) := do
  let [a, b, c, d] := args | none
  let .selected (.read (.input f)) (.value (.nominal t)) := a.operand | none
  let .selected (.read (.input p)) (.value (.nominal u)) := b.operand | none
  let .selected (.read (.input x)) (.borrow ⟨.nominal v, .parameter i, .writable, .required⟩) :=
    c.operand | none
  let .selected (.read (.input y)) (.borrow ⟨.nominal w, .parameter j, .writable, .required⟩) :=
    d.operand | none
  guard (t == offset && u == offset && v == pointType && w == pointType && i == r && j == r)
  return [f, p, x, y]

structure Path where
  outer : Id .method
  inner : Id .method
  bodyField : Link .field
  sourceField : Link .field
  linesField : Link .field

-- The initial call has the established type of Direct.check's file.
-- Neither selection takes the stored reference targets as inputs.
def check (entry nested : Heads) (route : Route) : Option Path := do
  let (outer, o) ← choose declarations entry provider
  let a :: tail := route.endpoints | none
  let (place, passed) ← operand a ⟨38⟩
  let (key, actual) ← revisionSource route place
  let (inner, i) ← choose declarations nested actual
  guard (passed == actual && o.inputs == ⟨75⟩ :: (← tailSlots tail ⟨39⟩) &&
    route.endpoints.map (·.formal) == i.inputs)
  let x :: y :: rest := route.span | none
  let (src, t) ← operand x ⟨36⟩
  let (ln, u) ← operand y ⟨36⟩
  let (sf, v) ← project ⟨70⟩ src
  let (lf, w) ← project ⟨70⟩ ln
  guard (t == v && v == bytes && u == w && w == lineTable &&
    i.inputs == ⟨70⟩ :: (← tailSlots rest ⟨37⟩) &&
    route.span.map (·.formal) == [LocateSpan.source, LocateSpan.starts, LocateSpan.left,
      LocateSpan.right, LocateSpan.start, LocateSpan.finish])
  return ⟨outer, inner, key, sf, lf⟩

-- Supplied observations in one live region. Required reference edges
-- stay within it. A target denotes one object even if its size agrees
-- with another's. The array observations supply just what the call needs.
structure Read where
  region : RegionRef
  edges : List ((TargetRef × Link .field) × TargetRef)
  sizes : List (TargetRef × Nat)
  tables : List (TargetRef × Array Nat)

def follow (read : Read) (fromLoan : RecordLoan) (key : Link .field) : Option RecordLoan := do
  let .present (.managed owner obj) .readOnly := fromLoan | none
  guard (owner == read.region)
  let target ← read.edges.lookup (obj, key)
  return .present (.managed owner target) .readOnly

-- Through the fixed local the saved loan itself becomes the argument.
-- No second read of provider.revision is needed.
def loans (path : Path) (read : Read) (file : RecordLoan) :
    Option (RecordLoan × RecordLoan) := do
  let body ← follow read file path.bodyField
  let src ← follow read body path.sourceField
  let ln ← follow read body path.linesField
  return (src, ln)

def supply (path : Path) (read : Read) (file : RecordLoan) (f p : Nat)
    (a b : RecordLoan) : Option (TargetRef × TargetRef × LocateSpan.Inputs) := do
  let (.present (.managed _ source) .readOnly, .present (.managed _ starts) .readOnly) ←
    loans path read file | none
  let size ← read.sizes.lookup source
  let table ← read.tables.lookup starts
  return (source, starts, ⟨table, size, f, p, a, b⟩)

theorem reversedHeads (entry nested : Heads) (route : Route) :
    check entry.reverse nested.reverse route = check entry nested route := by
  simp only [check, otherOrder]

theorem sameLocal (entry nested : Heads) :
    check entry nested fixed = check entry nested direct := by
  have ok : project ⟨75⟩ (projection ⟨75⟩ ⟨41⟩ ⟨38⟩ revision) = some (⟨41⟩, revision) := by
    simp only [project, projection, shared, declarations, Std.HashMap.getElem?_insert, insert, singleton]
    rfl
  simp [check, fixed, direct, operand, revisionSource, ok, shared, guard]
  rfl

theorem picked : check both both direct = some ⟨⟨2, 21⟩, ⟨2, 20⟩, ⟨41⟩, ⟨42⟩, ⟨43⟩⟩ := by
  simp only [check, choose, matchesHead, revisionSource, project, shared, declarations,
    Std.HashMap.getElem?_insert, insert, singleton]
  rfl

-- The same selected base supplies both edges. No assumption that
-- a size, an offset or even a table uniquely identifies its source.
theorem fromRevision (read : Read) (file body src ln : TargetRef)
    (size f p : Nat) (table : Array Nat) (a b : RecordLoan)
    (reached : read.edges.lookup (file, ⟨41⟩) = some body)
    (source : read.edges.lookup (body, ⟨42⟩) = some src)
    (lines : read.edges.lookup (body, ⟨43⟩) = some ln)
    (count : read.sizes.lookup src = some size)
    (starts : read.tables.lookup ln = some table) :
    (check both.reverse both.reverse fixed).bind (fun path =>
      supply path read (.present (.managed read.region file) .readOnly) f p a b) =
      some (src, ln, ⟨table, size, f, p, a, b⟩) := by
  rw [reversedHeads, sameLocal, picked]
  have same : (read.region == read.region) = true := by
    change (read.region.index == read.region.index) = true
    simp
  simp [supply, loans, follow, guard, same, reached, source, lines, count, starts]

private def sample : Read := {
  region := ⟨7⟩
  edges := [((⟨1⟩, ⟨41⟩), ⟨3⟩), ((⟨2⟩, ⟨41⟩), ⟨4⟩),
    ((⟨3⟩, ⟨42⟩), ⟨5⟩), ((⟨3⟩, ⟨43⟩), ⟨6⟩),
    ((⟨4⟩, ⟨42⟩), ⟨7⟩), ((⟨4⟩, ⟨43⟩), ⟨8⟩)]
  sizes := [(⟨5⟩, 18), (⟨7⟩, 18)]
  tables := [(⟨6⟩, #[0, 7, 18]), (⟨8⟩, #[0, 5, 18])] }

private def fileAt (id : Nat) : RecordLoan := .present (.managed ⟨7⟩ ⟨id⟩) .readOnly

private def observe (entry nested : Heads) (route : Route) (id : Nat) := do
  let path ← check entry nested route
  let file := fileAt id
  let (src, ln, args) ← supply path sample file 7 8
    (.present (.lexical ⟨8⟩ ⟨71⟩) .writable) (.present (.lexical ⟨8⟩ ⟨72⟩) .writable)
  let result ← LocateSpan.observe LocateSpan.caller args
  return (path.outer.low, path.inner.low, src.index, ln.index, result)

private abbrev Expected := Option (UInt64 × UInt64 × Nat × Nat × List (Nat × Nat × Int) × Option Nat)

private def one : Expected := some (21, 20, 5, 6,
  ([(71, 33, 2), (71, 34, 1), (72, 33, 2), (72, 34, 2)], none))
private def two : Expected := some (21, 20, 7, 8,
  ([(71, 33, 2), (71, 34, 3), (72, 33, 2), (72, 34, 4)], none))

#guard observe both.tail (both.take 1) direct 1 == one
#guard observe both both direct 1 == one
#guard observe both both fixed 1 == one
#guard observe both.reverse both.reverse fixed 2 == two
#guard observe both both direct 2 == two
#guard (choose declarations ((⟨2, 22⟩, bodyHead) :: both) revision).isNone

-- A different declaration's formal at the same position and type.
private def badLink : Route :=
  { direct with endpoints := direct.endpoints.modify 1 fun a => { a with formal := ⟨76⟩ } }
#guard (check both both badLink).isNone

-- With provider.path even the local and its use can agree on SourceBytes.
-- Neither of these two methods takes that first input.
private def badField : Route :=
  let loan := shared bytes (.parameter ⟨38⟩)
  { fixed with
    binding := fixed.binding.map fun (l, _) =>
      ({ l with storage := loan }, .initialize (.localValue ⟨15⟩)
        (.bind (.read (projection ⟨75⟩ ⟨40⟩ ⟨38⟩ bytes))) ⟨[], .nextCall ⟨35⟩⟩)
    endpoints := fixed.endpoints.modify 0 fun a =>
      { a with operand := .selected (.read (.localValue ⟨15⟩)) loan } }
#guard (revisionSource badField (.localValue ⟨15⟩)) == some (⟨40⟩, bytes)
#guard (choose declarations both bytes).isNone
#guard (check both both badField).isNone

private def badPoint : Route :=
  { direct with endpoints := direct.endpoints.modify 1 fun a =>
    { a with operand := .selected (.read (.input ⟨78⟩)) (writable ⟨39⟩) } }
#guard (check both both badPoint).isNone

#eval observe both both direct 1
#eval observe both.reverse both.reverse fixed 2
end CoDIR.Core.Position.Location
