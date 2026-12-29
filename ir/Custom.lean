import Unexpected

/- The linked input to message_count and render_custom on a supplied
   Report visit. Delivery of one whole line remains a separate operation. -/
namespace CoDIR.Core.Position.Diagnostic

inductive Role where
  | custom | expected | bytes | issue | text | revision | denial

-- A required readonly target in the diagnostic's region. A link's role
-- distinguishes the two lists even when both head slots are null.
structure Key (role : Role) where
  owner : RegionRef
  target : TargetRef
  deriving BEq, Hashable

def Key.loan (k : Key role) := RecordLoan.present (.managed k.owner k.target) .readOnly

inductive Ptr (role : Role) where
  | absent (owner : RegionRef)
  | present (key : Key role)

def Ptr.customLoan : Ptr .custom → RecordLoan
  | .absent p => .absent p .readOnly
  | .present k => k.loan

structure Heads where
  custom : Ptr .custom
  expected : Ptr .expected

structure Message where
  bytes : Key .bytes
  next : Ptr .custom

structure Read where
  messages : Std.HashMap (Key .custom) Message
  payloads : Std.HashMap (Key .bytes) (Array UInt8)

-- The table size bounds a traversal of a finite acyclic chain. Reaching
-- the bound with another item still pending cannot supply a count.
def countLinks (next : Key role → Option (Ptr role)) (p : RegionRef) : Nat → Ptr role → Option Nat
  | _, .absent q => do
    guard (p == q)
    return 0
  | 0, .present _ => none
  | fuel + 1, .present k => do
    guard (k.owner == p)
    return (← countLinks next p fuel (← next k)) + 1

-- The first different unsigned byte decides. Only equal shared prefixes
-- reach the length comparison in DiagnosticByteOrder.compare_bytes.
def before : List UInt8 → List UInt8 → Bool
  | [], _ :: _ => true
  | _, [] => false
  | a :: xs, b :: ys => if a == b then before xs ys else a < b

namespace Custom

def count (r : Read) := countLinks (fun k => (r.messages[k]?).map Message.next)

structure Selection where
  item : Key .custom
  payload : Key .bytes
  bytes : Array UInt8

private def read (r : Read) (item : Key .custom) (row : Message) : Option Selection := do
  guard (row.bytes.owner == item.owner)
  return ⟨item, row.bytes, ← r.payloads[row.bytes]?⟩

def consider (previous best : Option Selection) (item : Selection) : Option Selection := Id.run do
  if let some last := previous then
    unless before last.bytes.toList item.bytes.toList do return best
  if let some selected := best then
    unless before item.bytes.toList selected.bytes.toList do return best
  return some item

-- An equal spelling cannot follow the previous one, even at a different
-- message and payload. It cannot replace the first best spelling either.
theorem equalSpelling (a b : Selection) (same : a.bytes = b.bytes) :
    consider (some a) none b = none ∧ consider none (some a) b = some a := by
  have self (xs : List UInt8) : before xs xs = false := by
    induction xs with
    | nil => rfl
    | cons x xs ih => simp [before, ih]
  simp [consider, same, self]

-- Each scan restarts at head with no best item yet. The count came from
-- this same readonly chain, so all its nodes are available to every scan.
def choose (r : Read) (head : Key .custom) (n : Nat) (previous : Option Selection) :
    Option (Option Selection) := do
  let mut cursor := Ptr.present head
  let mut best := none
  for _ in [:n] do
    let .present k := cursor | none
    let row ← r.messages[k]?
    best := consider previous best (← read r k row)
    cursor := row.next
  return best

structure History where
  previous : Option Selection
  delivered : List Selection

inductive Stop where
  | complete
  | noFurtherSpelling
  | refused (pending : Selection) (attempt : Decimal.Attempt)
  | spanRefused (pending : Selection) (first past : Nat)

structure Observation where
  count : Nat
  history : History
  stop : Stop
  lastWalk : Escape.State

-- Only normal completion of the whole line advances previous. The
-- builder and its fresh activation keys carry over between lines.
abbrev Delivery := Selection → Escape.State → Option Excerpt.Outcome

def scan (r : Read) (head : Key .custom) (deliver : Delivery)
    (n : Nat) : Nat → History → Escape.State → Option Observation
  | 0, h, s => some ⟨n, h, .complete, s⟩
  | remaining + 1, h, s => do
    let some selected ← choose r head n h.previous | return ⟨n, h, .noFurtherSpelling, s⟩
    match ← deliver selected s with
    | .refused prior a => return ⟨n, h, .refused selected a, prior⟩
    | .spanRefused prior lo hi => return ⟨n, h, .spanRefused selected lo hi, prior⟩
    | .done next =>
      scan r head deliver n remaining ⟨some selected, h.delivered ++ [selected]⟩ next

def run (r : Read) (entry : Unexpected.Observation)
    (deliver : ActivationRef → RecordSelection → Delivery) : Option Observation := do
  let .toCustom (.present out .writable) (.present (.managed p t) .readOnly) := entry.exit | none
  let head : Key .custom := ⟨p, t⟩
  let n ← count r p r.messages.size (.present head)
  let builder := entry.lastWalk.builder
  let frame : ActivationRef := ⟨builder.next⟩
  scan r head (deliver frame out) n n ⟨none, []⟩
    { entry.lastWalk with builder.next := builder.next + 1 }

-- A refused String append retains earlier effects of this line without
-- moving previous to the item whose delivery failed.
theorem interrupted (r : Read) (head : Key .custom) (deliver : Delivery)
    (n rest : Nat) (h : History) (item : Selection) (s prior : Escape.State) (a : Decimal.Attempt)
    (picked : choose r head n h.previous = some (some item))
    (failed : deliver item s = some (.refused prior a)) :
    scan r head deliver n (rest + 1) h s = some ⟨n, h, .refused item a, prior⟩ := by
  simp [scan, picked, failed]

-- Report:29–30. The bytes are in P, separate from both the issue and
-- the original source. The earlier text on the outer builder is supplied.
private def p : RegionRef := ⟨1⟩
def report : Heads := ⟨.present ⟨p, ⟨10⟩⟩, .absent p⟩
def single : Read := {
  messages := { (⟨p, ⟨10⟩⟩, ⟨⟨p, ⟨20⟩⟩, .absent p⟩) }
  payloads := { (⟨p, ⟨20⟩⟩, #[98,97,100,10,101,110,100]) } }

-- The selection checks supply delivery and make no observation of
-- its builder effects. CustomOutput.lean follows the actual appends.
private def visit (r : Read) (heads := report) : Option Observation := do
  let entry ← Unexpected.issueAtEOF 9 ⟨heads.custom.customLoan, .noUnexpected⟩ "prior"
  run r entry fun _ out _ s => do
    let .lexical ⟨6⟩ ⟨4⟩ := out | none
    return .done s

#guard match visit single with
  | some ⟨1, ⟨_, [one]⟩, .complete, _⟩ =>
    match one.item.loan, one.payload.loan with
    | .present (.managed ⟨1⟩ ⟨10⟩) .readOnly, .present (.managed ⟨1⟩ ⟨20⟩) .readOnly =>
      one.bytes == "bad\nend".toUTF8.data
    | _, _ => false
  | _ => false

-- A supplied chain in encounter order. The unreachable empty spelling
-- would sort first. Two equal "note" spellings have separate payloads.
def mixed : Read := {
  messages := {
    (⟨p, ⟨10⟩⟩, ⟨⟨p, ⟨20⟩⟩, .present ⟨p, ⟨11⟩⟩⟩),
    (⟨p, ⟨11⟩⟩, ⟨⟨p, ⟨21⟩⟩, .present ⟨p, ⟨12⟩⟩⟩),
    (⟨p, ⟨12⟩⟩, ⟨⟨p, ⟨22⟩⟩, .present ⟨p, ⟨13⟩⟩⟩),
    (⟨p, ⟨13⟩⟩, ⟨⟨p, ⟨23⟩⟩, .present ⟨p, ⟨14⟩⟩⟩),
    (⟨p, ⟨14⟩⟩, ⟨⟨p, ⟨24⟩⟩, .absent p⟩),
    (⟨p, ⟨15⟩⟩, ⟨⟨p, ⟨25⟩⟩, .absent p⟩) }
  payloads := {
    (⟨p, ⟨20⟩⟩, "🚀".toUTF8.data), (⟨p, ⟨21⟩⟩, "note!".toUTF8.data),
    (⟨p, ⟨22⟩⟩, "note".toUTF8.data), (⟨p, ⟨23⟩⟩, "note".toUTF8.data),
    (⟨p, ⟨24⟩⟩, "界".toUTF8.data), (⟨p, ⟨25⟩⟩, #[]) } }

def links (h : History) :=
  h.delivered.map fun x => (x.item.target.index, x.payload.target.index)

#guard match visit mixed with
  | some ⟨5, h, .noFurtherSpelling, _⟩ => links h == [(12,22),(11,21),(14,24),(10,20)]
  | _ => false

#guard (visit mixed ⟨.absent p, .present ⟨p, ⟨30⟩⟩⟩).isNone
#guard count mixed p 4 report.custom == none
#guard count mixed p 5 report.custom == some 5

private def change (row : Message) : Read :=
  { single with messages := single.messages.insert ⟨p, ⟨10⟩⟩ row }

#guard (visit (change ⟨⟨p, ⟨20⟩⟩, report.custom⟩)).isNone
#guard (visit (change ⟨⟨p, ⟨20⟩⟩, .absent ⟨2⟩⟩)).isNone
-- A foreign payload exists at the same local index and has the same
-- bytes. Finding that row cannot authorize a link from P to it.
private def foreign : Read :=
  { (change ⟨⟨⟨2⟩, ⟨20⟩⟩, .absent p⟩) with
    payloads := single.payloads.insert ⟨⟨2⟩, ⟨20⟩⟩ "bad\nend".toUTF8.data }
#guard (visit foreign).isNone

#eval (visit mixed).map fun result => (result.count, links result.history)

end Custom
end CoDIR.Core.Position.Diagnostic
