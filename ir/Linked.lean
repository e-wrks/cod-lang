import Visitor
import Location

/- Project.render_finding and the declaration's write_location.
   Two stops in one retained read. See Core.md for the intervening output. -/
namespace CoDIR.Core.Position.Diagnostic.Linked

-- Supplied Revision.source and Revision.lines member links. Resolve the
-- size and the actual starts at the two selected targets in the read.
structure Indexed where
  source : TargetRef
  lines : TargetRef
  size : Nat
  table : Array Nat

def indexed (read : Location.Read) (revision : Key .revision) : Option Indexed := do
  let .present (.managed _ src) .readOnly ← Location.follow read revision.loan ⟨42⟩ | none
  let .present (.managed _ ln) .readOnly ← Location.follow read revision.loan ⟨43⟩ | none
  return ⟨src, ln, ← read.sizes.lookup src, ← read.tables.lookup ln⟩

-- The filename and colon have been appended on entry. The note has
-- no part in choosing the excerpt, even on a denied selection.
def primary (read : Location.Read) (texts : List Kept.Text) (store : Kept.Store)
    (finding : Kept.Finding) (writer : RecordLoan) (frame : ActivationRef) :
    Option Render.Visit := do
  let client ← texts.find? (·.key == finding.client)
  let input ← indexed read client.revision
  let .present (.managed m _) .writable := writer | none
  Visitor.renderInputs store finding client writer (Visitor.rendering read.region m)
    input.source input.lines input.size input.table frame

-- The selected client alone determines both array arguments, for
-- any note and without a premise about the provider's data.
theorem clientInputs (read : Location.Read) (texts : List Kept.Text) (store : Kept.Store)
    (client : Kept.Text) (issue : Key .issue) (note : Option Kept.Note)
    (m : RegionRef) (out src ln : TargetRef) (frame : ActivationRef)
    (size : Nat) (table : Array Nat)
    (selected : texts.find? (·.key == client.key) = some client)
    (owner : client.revision.owner = read.region)
    (source : read.edges.lookup (client.revision.target, ⟨42⟩) = some src)
    (lines : read.edges.lookup (client.revision.target, ⟨43⟩) = some ln)
    (count : read.sizes.lookup src = some size)
    (starts : read.tables.lookup ln = some table) :
    let writer := RecordLoan.present (.managed m out) .writable
    primary read texts store ⟨client.key, issue, note⟩ writer frame =
      Visitor.renderInputs store ⟨client.key, issue, none⟩ client writer
        (Visitor.rendering read.region m) src ln size table frame := by
  have same : (read.region == read.region) = true := by
    change (read.region.index == read.region.index) = true
    simp
  simp [primary, indexed, Location.follow, Key.loan, guard, selected, owner,
    same, source, lines, count, starts]
  rfl

-- Separate entry after successful client rendering and the declaration
-- prefix. write_location needs the coordinates alone, with no past slot.
def declaration (read : Location.Read) (texts : List Kept.Text) (finding : Kept.Finding)
    (writer : RecordLoan) (frame : ActivationRef) (prior : Decimal.State)
    (refuse : Decimal.Refusal) : Option Decimal.Outcome := do
  let (_, some (provider, first)) ← Kept.revisions texts finding | none
  let input ← indexed read provider
  let seen ← Search.locate Search.points input.table input.size first
  let receipt ← seen.receipt
  let dst := RecordSelection.lexical frame ⟨71⟩
  let writes ← LocateSpan.writes original.completion dst receipt.deliveries
  Decimal.render Decimal.sites refuse writer (.present dst .readOnly) writes prior

-- Private.cod and a bounded prefix of bundled/pcl/Parsing.cod through
-- the LF after @active. Both revisions and all four arrays live in S.
def clientStarts := #[0, 47, 48, 109]
def providerStarts := #[0, 96, 107, 108, 164, 205, 287, 362, 416, 472, 542, 565,
  624, 759, 761, 803, 830, 915, 939, 941, 942, 957, 974, 988, 989, 1022, 1067,
  1111, 1148, 1185, 1187, 1188, 1209, 1269]

def read : Location.Read :=
  ⟨⟨5⟩, [((⟨2⟩, ⟨42⟩), ⟨60⟩), ((⟨2⟩, ⟨43⟩), ⟨61⟩),
         ((⟨4⟩, ⟨42⟩), ⟨62⟩), ((⟨4⟩, ⟨43⟩), ⟨63⟩)],
   [(⟨60⟩, 109), (⟨62⟩, 1269)], [(⟨61⟩, clientStarts), (⟨63⟩, providerStarts)]⟩

def writer := RecordLoan.present (.managed ⟨6⟩ ⟨1⟩) .writable
def allow : Decimal.Refusal := fun _ _ => false

-- Observe the actual loan reaching append_visible_bytes separately from
-- its two bounds. The writer already holds the client's filename.
def excerpt (r : Location.Read) (expected : TargetRef) (f : Kept.Finding) (s : Kept.Store) :
    Option (String × Int × Int) := do
  let v ← primary r Kept.reached s f writer ⟨10⟩
  let .excerpt state _ (.enterVisible args) ← Header.run Render.sites Header.sites allow v
    ⟨"Private.cod:", [], 20⟩ | none
  let (lo, hi) ← Render.rangeFrom v (.managed r.region expected) 115 args
  return (state.content, lo, hi)

def firstTwo (r : Location.Read) (expected : TargetRef := ⟨60⟩) := do
  let (a, b, s) ← Kept.pair
  return (← excerpt r expected a s, ← excerpt r expected b s)

#guard firstTwo read == some (("Private.cod:1:38: error\n  ", 0, 46),
                              ("Private.cod:3:43: error\n  ", 48, 108))

-- One wrong link can keep the entire first header and change the excerpt.
def redirect (revision : TargetRef) (field : Link .field) (target : TargetRef) : Location.Read :=
  { read with edges := read.edges.map fun (key, old) =>
    (key, if key == (revision, field) then target else old) }

def wrongLines := redirect ⟨2⟩ ⟨43⟩ ⟨63⟩
#guard firstTwo wrongLines == some (("Private.cod:1:38: error\n  ", 0, 95),
                                    ("Private.cod:1:91: error\n  ", 0, 95))
-- With only the source changed both numeric answers still fit. The
-- selected source argument is no longer the actual client's array.
def wrongSource := redirect ⟨2⟩ ⟨42⟩ ⟨62⟩
#guard (firstTwo wrongSource).isNone
#guard firstTwo wrongSource ⟨62⟩ == firstTwo read

def noteAt (r : Location.Read) (f : Kept.Finding) (refuse := allow) :=
  declaration r Kept.reached f writer ⟨11⟩ ⟨"bundled/pcl/Parsing.cod:", [], 30⟩ refuse

def notes (r : Location.Read) : Option (List String) := do
  let (a, b, _) ← Kept.pair
  [a, b].mapM fun f => do
    let .done state ← noteAt r f | none
    return state.content

#guard notes read == some (List.replicate 2 "bundled/pcl/Parsing.cod:33:10")
#guard notes (redirect ⟨4⟩ ⟨43⟩ ⟨61⟩) ==
  some (List.replicate 2 "bundled/pcl/Parsing.cod:4:1110")

#guard match Kept.pair with
  | some (a, _, _) =>
    match noteAt read a (fun _ digit => digit.bytes == some "0") with
    | some (.refused before attempt) =>
      before.content == "bundled/pcl/Parsing.cod:33:1" && attempt.bytes == some "0"
    | _ => false
  | _ => false

#eval firstTwo read
#eval notes read
end CoDIR.Core.Position.Diagnostic.Linked
