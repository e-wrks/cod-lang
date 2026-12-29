import Working

/- ParseSession.register_diagnostic and finish_diagnostics. The bounded
   visit checks a proposed permutation of the collected entries. -/
namespace CoDIR.Core.Position.Diagnostic.Saved

-- The list represents the live history, newest first. Its length
-- supplies the checkpoint count. Only the history is rolled back.
structure Run where
  work : Working.State
  saved : Std.HashMap (Key .issue) Working.Finding
  history : List (Key .issue)

-- Fresh storage in P for the header alone. Keep both links as read.
private def snapshot (r : Run) (source : Working.Finding) : Key .issue × Run :=
  let k : Key .issue := ⟨r.work.issue.owner, ⟨r.work.next⟩⟩
  (k, { r with work.next := r.work.next + 1, saved := r.saved.insert k source })

def register (r : Run) : Run :=
  let (k, t) := snapshot r r.work.toFinding
  { t with history := k :: t.history }

inductive Outcome where
  | consumedSuccess | consumedFailure | emptySuccess | emptyFailure

def collect (r : Run) : Outcome → Run × List (Key .issue)
  | .consumedSuccess | .emptySuccess => (r, r.history)
  | .consumedFailure | .emptyFailure =>
    let (k, t) := snapshot r r.work.toFinding
    (t, k :: r.history)

-- Even on failure the terminal header is outside the session history.
theorem historyUnchanged (r : Run) (exit : Outcome) :
    (collect r exit).1.history = r.history := by cases exit <;> rfl

-- Sorting is outside this example. Check every occurrence once and
-- earlier collection positions first on an offset tie.
structure Entry where
  position : Nat
  key : Key .issue
  first : Nat

def before (a b : Entry) : Bool :=
  a.first < b.first || (a.first == b.first && a.position < b.position)

def check (r : Run) (keys : List (Key .issue)) (order : List Nat) : Option (List Entry) := do
  guard (order.Perm (List.range keys.length))
  let entries ← order.mapM fun i => do
    let k ← keys[i]?
    let issue ← r.saved[k]?
    return Entry.mk i k issue.first
  guard (entries.Pairwise fun a b => before a b)
  return entries

def finish (r : Run) (exit : Outcome) (order : List Nat) : Option (Run × List (Key .issue)) := do
  let (t, keys) := collect r exit
  let entries ← check t keys order
  return (t, entries.map Entry.key)

-- A callback only borrows a saved target. Resolve it in the still live
-- run, even if the current history no longer contains the registration.
def read (r : Run) : RecordLoan → Option Working.Finding
  | .present (.managed p target) .readOnly => do
    guard (p == r.work.issue.owner)
    r.saved[(⟨p, target⟩ : Key .issue)]?
  | _ => none

def spans (r : Run) (bundle : List (Key .issue)) : Option (List (Nat × Nat)) :=
  bundle.mapM fun k => do
    let h ← read r k.loan
    return (h.first, h.past)

-- Rebinding the history and editing the working fields cannot redirect
-- an existing callback argument. The region and saved table stay live.
theorem afterRestore (r : Run) (checkpoint : List (Key .issue)) (edit : Working.Finding)
    (loan : RecordLoan) :
    read { r with history := checkpoint, work.toFinding := edit } loan = read r loan := by
  unfold read
  rfl

-- The last equality in Project.reported:234, under a common owner.
-- Comparing only the offsets or even the whole header would miss a copy.
def original (expected : Key .issue) : RecordLoan → Bool
  | .present (.managed p t) .readOnly => expected.owner == p && expected.target == t
  | _ => false

private def initial (p : RegionRef) : Option Run := do
  let work ← Working.initial (.present (.managed p ⟨9⟩) .writable) 10
  return ⟨work, {}, []⟩

private def mark (r : Run) (first past : Nat) : Run :=
  { r with work.first := first, work.past := past }

-- Review.cod:60–103. Positions count from the terminal, followed by
-- the newest registration. They are independent of target numbers.
private def order := [4, 0, 2, 3, 5, 1]

private def review : Option (List (Nat × Nat) × List (Nat × Nat)) := do
  let start ← initial ⟨1⟩
  let r := { start with work.kind := .bytes, work.past := 1 }
  let (r, empty) ← finish r .emptySuccess []
  guard empty.isEmpty
  let r := register (mark r 4 5)
  let checkpoint := r.history
  let r := register (mark r 1 2)
  let r := register (mark r 4 6)
  let older ← r.history.head?
  let r := register r
  let newer ← r.history.head?
  let r := mark (register (mark r 7 8)) 4 7
  guard (finish r .consumedFailure [4,0,3,2,5,1]).isNone
  guard (finish r .consumedFailure [4,0,2,2,5,1]).isNone
  guard (finish r .consumedFailure [4,0,2,5,1]).isNone
  let (t, bundle) ← finish r .consumedFailure order
  let [_, terminal, third, fourth, _, _] := bundle | none
  guard (t.history.length == 5 && !t.history.contains terminal && terminal != t.work.issue)
  let restored := mark { t with history := checkpoint } 0 1
  let ranges ← spans restored bundle
  guard (original newer third.loan && !original older third.loan)
  guard (original older fourth.loan && !original newer fourth.loan)
  -- Two bad deliveries preserve every printed endpoint. One exchanges
  -- the loans, the other gives the callback a fresh copy of the third.
  let swapped := (bundle.set 2 fourth).set 3 third
  guard (spans restored swapped == some ranges && !original newer (← swapped[2]?).loan)
  let header ← read restored third.loan
  let (copy, copied) := snapshot restored header
  let replaced := bundle.set 2 copy
  guard (spans copied replaced == some ranges && !original newer (← replaced[2]?).loan)
  let (again, remaining) ← finish restored .emptySuccess [0]
  guard (remaining == checkpoint)
  return (ranges, ← spans again remaining)

#guard review == some ([(1,2),(4,7),(4,6),(4,6),(4,5),(7,8)], [(4,5)])

#eval review

-- Two Private.cod failures. Supply the text and spans produced by
-- Formation.report_member and missing_member. Both set the span
-- after installing a custom message, then register the working issue.
private def inaccessible (r : Run) (first : Nat) (message : String) : Run :=
  let work := Working.customFailure r.work first message
  register { r with work := Working.unexpectedAt work 109 first 7 }

private def firstMessage := "expected a public symbol of Grammar from bundled/pcl/Parsing.cod Parsing"
private def secondMessage := "no visible member P::@active from bundled/pcl/Parsing.cod Parsing"

-- Read through the saved link in the current run's payload tables.
private def message (r : Run) (loan : RecordLoan) : Option (Key .custom × Key .bytes × Array UInt8) := do
  let h ← read r loan
  let .bytes := h.kind | none
  let .absent p := h.heads.expected | none
  let .present k := h.heads.custom | none
  let input : Read := ⟨r.work.messages, r.work.payloads⟩
  let n ← Custom.count input p input.messages.size h.heads.custom
  guard (n == 1)
  let some selected ← Custom.choose input k n none | none
  return (selected.item, selected.payload, selected.bytes)

private def privatePair : Option Bool := do
  let r := inaccessible (← initial ⟨2⟩) 37 firstMessage
  let .present first := r.work.heads.custom | none
  let firstBody ← r.work.messages[first]?
  let r := inaccessible r 90 secondMessage
  let .present second := r.work.heads.custom | none
  let secondBody ← r.work.messages[second]?
  let (t, bundle) ← finish r .consumedSuccess [1,0]
  let [a,b] := bundle | none
  let later := { t with work := Working.reset t.work 109 109 0 }
  let (ka, pa, xa) ← message later a.loan
  let (kb, pb, xb) ← message later b.loan
  return spans later bundle == some [(37,44),(90,97)] &&
    a != b && ka == first && kb == second && ka != kb && pa != pb &&
    pa == firstBody.bytes && pb == secondBody.bytes &&
    xa == firstMessage.toUTF8.data && xb == secondMessage.toUTF8.data

-- Discovery.deliver on the missing relative path. A later custom
-- failure clears the working expected head before the saved read.
private def relative : Option Bool := do
  let r ← initial ⟨3⟩
  let work := Working.expect (Working.reset r.work 54 33 15) .label "module path"
  let .present originalHead := work.heads.expected | none
  let expected ← work.items[originalHead]?
  let (t, [k]) ← finish (register { r with work }) .consumedSuccess [0] | none
  let later := { t with work := Working.customFailure t.work 0 "later" }
  guard (read later (.present (.managed ⟨2⟩ k.target) .readOnly)).isNone
  let h ← read later k.loan
  let .bytes := h.kind | none
  let .absent p := h.heads.custom | none
  let input : Expected.Input := ⟨{ (k, h.heads) }, later.work.items, later.work.payloads⟩
  let n ← countLinks (fun key => (input.items[key]?).map Expected.Item.next) p
    input.items.size h.heads.expected
  let some selected ← Expected.choose input h.heads.expected n none | none
  let item ← input.items[selected]?
  return n == 1 && selected == originalHead && item.kind == .label &&
    h.first == 33 && h.past == 48 && item.bytes == expected.bytes && item.bytes.owner == k.owner &&
    input.payloads[item.bytes]? == some "module path".toUTF8.data

#guard privatePair == some true
#guard relative == some true

end CoDIR.Core.Position.Diagnostic.Saved
