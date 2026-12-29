import Saved
import Payload

/- DiagnosticStorage.retain_diagnostic and Project.keep_finding.
   A callback can still read the selected run P. Only the read owner
   S supplies the finding's targets after the run retires. -/
namespace CoDIR.Core.Position.Diagnostic.Kept

structure Store where
  owner : RegionRef
  next : Nat
  issues : Std.HashMap (Key .issue) Working.Finding := {}
  items : Std.HashMap (Key .expected) Expected.Item := {}
  messages : Std.HashMap (Key .custom) Message := {}
  payloads : Std.HashMap (Key .bytes) (Array UInt8) := {}

-- Local observations at a bounds departure, before unwinding. The
-- pending bytes belong to no completed node in the destination tables.
structure Stopped (role : Role) (Row : Type) where
  head : Ptr role
  tail : Ptr role
  rows : Std.HashMap (Key role) Row
  committed : Std.HashMap (Key .bytes) (Array UInt8)
  pending : Key .bytes
  attempt : Payload.Outcome

inductive Retention where
  | inExpected (stop : Stopped .expected Expected.Item)
  | inCustom (expected : Ptr .expected) (items : Std.HashMap (Key .expected) Expected.Item)
      (stop : Stopped .custom Message)
  | returned (issue : Key .issue) (store : Store)

-- Both copy loops take the next source link, allocate a fresh byte
-- target and node in S, then link the old tail to that node.
private def copyChain {role : Role} {Row : Type} (p : Working.State)
    (source : Std.HashMap (Key role) Row) (first : Ptr role)
    (next : Row → Ptr role) (bytes : Row → Key .bytes)
    (wire : Row → Key .bytes → Ptr role → Row)
    (s : Store) (prior : Std.HashMap (Key role) Row) (steps : Payload.Steps) :
    Option (Except (Stopped role Row) (Ptr role × Std.HashMap (Key role) Row × Store)) := do
  let mut current := first
  let mut head := Ptr.absent (role := role) s.owner
  let mut tail := head
  let mut rows := prior
  let mut dest := s
  for _ in [:source.size] do
    let .present k := current | break
    guard (k.owner == p.issue.owner)
    let row ← source[k]?
    let fromBytes := bytes row
    guard (fromBytes.owner == p.issue.owner)
    let fresh : Key .bytes := ⟨s.owner, ⟨dest.next⟩⟩
    guard (!dest.payloads.contains fresh)
    let result ← Payload.run steps fromBytes fresh p.payloads
    if let .bounds .. := result.exit then
      return .error ⟨head, tail, rows, dest.payloads, fresh, result⟩
    let .returned (.present (.managed owner target) .readOnly) := result.exit | none
    let body : Key .bytes := ⟨owner, target⟩
    guard (body == fresh)
    let node : Key role := ⟨s.owner, ⟨dest.next + 1⟩⟩
    dest := { dest with next := dest.next + 2, payloads := dest.payloads.insert body result.contents }
    rows := rows.insert node (wire row body (.absent s.owner))
    match tail with
    | .absent _ => head := .present node
    | .present previous =>
      let last ← rows[previous]?
      rows := rows.insert previous (wire last (bytes last) (.present node))
    tail := .present node
    current := next row
  let .absent owner := current | none
  guard (owner == p.issue.owner)
  return .ok (head, rows, dest)

def retain (p : Working.State) (h : Working.Finding) (s : Store)
    (steps := Payload.copyPayload) : Option Retention := do
  match ← copyChain p p.items h.heads.expected
      Expected.Item.next Expected.Item.bytes (fun row b n => ⟨row.kind, b, n⟩) s s.items steps with
  | .error stop => return .inExpected stop
  | .ok (expected, items, s) =>
    match ← copyChain p p.messages h.heads.custom
        Message.next Message.bytes (fun _ b n => ⟨b, n⟩) s s.messages steps with
    | .error stop => return .inCustom expected items stop
    | .ok (custom, messages, s) =>
      let issue : Key .issue := ⟨s.owner, ⟨s.next⟩⟩
      let copy := { h with heads := ⟨custom, expected⟩ }
      let store := { s with next := s.next + 1, items, messages }
      return .returned issue { store with issues := s.issues.insert issue copy }

-- The selected history is newest first. Its oldest registration is 1.
def registeredAt (number : Nat) : List (Key .issue) → Option (Key .issue)
  | [] => none
  | k :: older => if number == older.length + 1 then some k else registeredAt number older

inductive Package where
  | project | bundled
  deriving BEq

structure Denial where
  key : Key .denial
  registration : Nat
  first : Nat
  package : Package
  path : String
  declaration : Nat

def reported (r : Saved.Run) (error : RecordLoan) (d : Denial) : Option Bool := do
  let h ← Saved.read r error
  if d.first != h.first then return false
  let some registered := registeredAt d.registration r.history | return false
  return Saved.original registered error

-- Prepending a newer registration cannot retarget an older number.
-- Restoration to a different selected history is a separate decision.
theorem olderPosition (history : List (Key .issue)) (newer : Key .issue) (number : Nat)
    (bounded : number ≤ history.length) :
    registeredAt number (newer :: history) = registeredAt number history := by
  have different : number ≠ history.length + 1 := by omega
  simp [registeredAt, different]

-- A loan from a completed bundle can still be readable after
-- rollback. A registration beyond the restored count cannot match.
theorem pastCheckpoint (r : Saved.Run) (error : RecordLoan) (h : Working.Finding)
    (d : Denial) (live : Saved.read r error = some h)
    (past : r.history.length < d.registration) : reported r error d = some false := by
  have absent (xs : List (Key .issue)) (short : xs.length < d.registration) :
      registeredAt d.registration xs = none := by
    induction xs with
    | nil => rfl
    | cons k rest ih =>
      simp only [List.length_cons] at short
      rw [registeredAt, ite_eq_right (by simp; omega)]
      exact ih (by omega)
  simp [reported, live, absent r.history past]

-- Supply reached texts with file_package already applied. Each text
-- selects one revision in the read. Denials are in prior-link order.
structure Text where
  key : Key .text
  revision : Key .revision
  package : Package
  path : String
  denied : List Denial := []

structure Note where
  provider : Key .text
  access : Key .denial

structure Finding where
  client : Key .text
  issue : Key .issue
  note : Option Note

def link (texts : List Text) (client : Text) (r : Saved.Run) (error : RecordLoan) :
    Option (Option Note) := do
  for d in client.denied do
    if ← reported r error d then
      let provider ← texts.find? fun t =>
        t.key.owner == client.key.owner && t.package == d.package && t.path == d.path
      return some ⟨provider.key, d.key⟩
  return none

def keep (s : Store) (texts : List Text) (client : Text) (r : Saved.Run) (error : RecordLoan) :
    Option (Finding × Store) := do
  guard (client.key.owner == s.owner)
  let h ← Saved.read r error
  let .returned issue s ← retain r.work h s | none
  let note ← link texts client r error
  return (⟨client.key, issue, note⟩, s)

-- Project.render_finding first uses the client revision. Only a
-- declaration note needs the revision of a second reached text.
def revisions (texts : List Text) (f : Finding) :
    Option (Key .revision × Option (Key .revision × Nat)) := do
  let client ← texts.find? (·.key == f.client)
  let some note := f.note | return (client.revision, none)
  let provider ← texts.find? (·.key == note.provider)
  let access ← client.denied.find? (·.key == note.access)
  return (client.revision, some (provider.revision, access.declaration))

private def s : RegionRef := ⟨5⟩
private def empty : Store := { owner := s, next := 10 }
private def parsing := "pcl/Parsing.cod"
private def selection : Denial := ⟨⟨s, ⟨8⟩⟩, 1, 37, .bundled, parsing, 1218⟩
private def useSite : Denial := ⟨⟨s, ⟨7⟩⟩, 2, 90, .bundled, parsing, 1218⟩
private def client : Text :=
  ⟨⟨s, ⟨1⟩⟩, ⟨s, ⟨2⟩⟩, .project, "Private.cod", [useSite, selection]⟩
private def provider : Text := ⟨⟨s, ⟨3⟩⟩, ⟨s, ⟨4⟩⟩, .bundled, parsing, []⟩
private def homonym : Text := ⟨⟨s, ⟨5⟩⟩, ⟨s, ⟨6⟩⟩, .project, parsing, []⟩
private def reached := [client, homonym, provider]

-- Keep both callbacks of writers/Private.cod in one read. Only S is
-- returned. The homonym is an added project text at the same path.
private def pair : Option (Finding × Finding × Store) := do
  let r := Saved.inaccessible (← Saved.initial ⟨2⟩) 37 Saved.firstMessage
  let r := Saved.inaccessible r 90 Saved.secondMessage
  let (r, [a,b]) ← Saved.finish r .consumedSuccess [1,0] | none
  let (one, store) ← keep empty reached client r a.loan
  let (two, store) ← keep store reached client r b.loan
  return (one, two, store)

private def privateMessage (store : Store) (f : Finding) (denial : Denial) (text : String) :
    Option Bool := do
  let some note := f.note | none
  let h ← store.issues[f.issue]?
  let .bytes := h.kind | none
  let .present k := h.heads.custom | none
  let message ← store.messages[k]?
  return (← revisions reached f) == (client.revision, some (provider.revision, 1218)) &&
    note.access == denial.key &&
    h.first == denial.first && h.past == denial.first + 7 && store.payloads[message.bytes]? == some text.toUTF8.data

#guard match pair with
  | some (one, two, store) =>
    one.issue != two.issue &&
    privateMessage store one selection Saved.firstMessage == some true &&
    privateMessage store two useSite Saved.secondMessage == some true
  | none => false

-- One registration number under two different histories. Even equally
-- located, byte-identical errors cannot substitute for the selected one.
private def ties : Option Bool := do
  let r := Saved.inaccessible (← Saved.initial ⟨2⟩) 37 Saved.firstMessage
  let checkpoint := r.history
  let (r, [terminal, newer, older]) ← Saved.finish (Saved.register r) .emptyFailure [0,1,2] | none
  let access := selection
  let second := { useSite with first := 37 }
  let (copy, _) ← keep empty reached client r older.loan
  let (other, _) ← keep empty reached client r terminal.loan
  return (← revisions reached other) == (client.revision, none) &&
    reported r older.loan access == some true &&
    reported r newer.loan access == some false && reported r terminal.loan access == some false &&
    reported r older.loan { access with first := 90 } == some false &&
    reported r newer.loan second == some true &&
    reported { r with history := checkpoint } newer.loan second == some false &&
    copy.issue.target == older.target && copy.issue.owner != older.owner &&
    reported r copy.issue.loan access == none

#guard ties == some true

-- Use the payloads from Choose.cod:91–138 in Project’s managed S.
-- Choose itself supplies here. The merged message chain is given.
private def mergedNotes : Option Working.State := do
  let q ← Working.initial (.present (.managed ⟨7⟩ ⟨9⟩) .writable) 10
  let prior := Working.customFailure q 1 "界"
  let notes := Working.customFailure prior 1 "note"
  let .present head := notes.heads.custom | none
  let node ← notes.messages[head]?
  return { notes with messages := notes.messages.insert head { node with next := prior.heads.custom } }

private def copies : Option (Key .issue × Key .issue × Store) := do
  let p ← Working.initial (.present (.managed ⟨6⟩ ⟨9⟩) .writable) 10
  let endItem := Working.expect (Working.reset p 9 1 3) .endOfInput ""
  let tokens := Working.expect endItem .token "界"
  let .returned a store ← retain tokens tokens.toFinding empty | none
  let merged ← mergedNotes
  let .returned b store ← retain merged merged.toFinding store | none
  return (a, b, store)

-- Follow both lists in stored order, including the zero-length
-- allocation. No P table or rendering sort is available here.
private def checkSaved (a b : Key .issue) (store : Store) : Option Bool := do
  let tokens ← store.issues[a]?
  let notes ← store.issues[b]?
  let .bytes := tokens.kind | none
  let .noUnexpected := notes.kind | none
  let .absent u := tokens.heads.custom | none
  let .absent v := notes.heads.expected | none
  let .present first := tokens.heads.expected | none
  let token ← store.items[first]?
  let .present last := token.next | none
  let eoi ← store.items[last]?
  let .absent w := eoi.next | none
  let .present head := notes.heads.custom | none
  let note ← store.messages[head]?
  let .present tail := note.next | none
  let final ← store.messages[tail]?
  let .absent x := final.next | none
  let bodies := [token.bytes, eoi.bytes, note.bytes, final.bytes]
  let values ← bodies.mapM fun k => store.payloads[k]?
  return [u,v,w,x,a.owner,b.owner,first.owner,last.owner,head.owner,tail.owner].all (· == store.owner) &&
    bodies.all (·.owner == store.owner) && bodies.eraseDups.length == 4 &&
    tokens.first == 1 && tokens.past == 4 && notes.first == 1 && notes.past == 1 &&
    token.kind == .token && eoi.kind == .endOfInput &&
    values == ["界".toUTF8.data, #[], "note".toUTF8.data, "界".toUTF8.data]

#guard match copies with
  | some (a,b,store) => checkSaved a b store == some true
  | none => false

-- Retaining the same empty spelling twice still needs two live targets.
private def emptyTwice : Option Bool := do
  let p ← Working.initial (.present (.managed ⟨6⟩ ⟨9⟩) .writable) 10
  let p := Working.expect p .endOfInput ""
  let .returned a store ← retain p p.toFinding empty | none
  let .returned b store ← retain p p.toFinding store | none
  let .present i := (← store.issues[a]?).heads.expected | none
  let .present j := (← store.issues[b]?).heads.expected | none
  let x := (← store.items[i]?).bytes
  let y := (← store.items[j]?).bytes
  return x.owner == s && y.owner == s && x != y &&
    store.payloads[x]? == some #[] && store.payloads[y]? == some #[]

#guard emptyTwice == some true

-- Inspect actual next links, including the null after the last item.
-- Reading a sorted rendering would hide a reversal.
private def inspectItems (head : Ptr .expected) (rows : Std.HashMap (Key .expected) Expected.Item)
    (payloads : Std.HashMap (Key .bytes) (Array UInt8)) (want : List (Expected.Kind × String)) :
    Option (Key .expected) := do
  let mut cursor := head
  let mut last := none
  guard (rows.size == want.length)
  for (kind, text) in want do
    let .present k := cursor | none
    let row ← rows[k]?
    guard (k.owner == s && row.kind == kind && row.bytes.owner == s)
    guard (payloads[row.bytes]? == some text.toUTF8.data)
    last := some k
    cursor := row.next
  let .absent owner := cursor | none
  guard (owner == s)
  last

private def detailPrefix : List (Expected.Kind × String) :=
  [(.token, "a"), (.token, "z"), (.endOfInput, "")]

private def detail : Option Working.State := do
  return Working.reportDetail (← Working.initial (.present (.managed ⟨6⟩ ⟨9⟩) .writable) 10)

private def four : Option Bool := do
  let p ← detail
  let .returned issue store ← retain p p.toFinding empty | none
  let h ← store.issues[issue]?
  let want := detailPrefix ++ [(.label, "value")]
  let _ ← inspectItems h.heads.expected store.items store.payloads want
  return store.payloads.size == 4

#guard four == some true

-- Destination departure on the second iteration. The unfinished array
-- is still observable locally, separate from all completed payloads.
private def pendingBytes (stop : Stopped role Row) (want : Array UInt8) : Bool :=
  match stop.attempt.exit with
  | .bounds dst index count =>
    dst == stop.pending && dst.owner == s && !stop.committed.contains dst &&
    index == want.size && count == want.size && stop.attempt.contents == want
  | _ => false

-- Only "value" reaches iteration 1. The empty item is still the tail.
private def stopInValue : Option Bool := do
  let p ← detail
  let .inExpected stop ← retain p p.toFinding empty (Payload.body Payload.onSecond Payload.current)
    | none
  let last ← inspectItems stop.head stop.rows stop.committed detailPrefix
  let .present tail := stop.tail | none
  return tail == last && stop.committed.size == 3 && pendingBytes stop #[0x76,0,0,0,0]

#guard stopInValue == some true

-- Add an expectation without clearing custom. The first list completed
-- inside retain_diagnostic. Only the three-byte source gets a bad index
-- at i = 1, so all four bytes of "note" precede the departure in 界.
private def stopInMessage : Option Bool := do
  let p := Working.expect (← mergedNotes) .token "a"
  let .inCustom expected items stop ← retain p p.toFinding empty
    (Payload.body Payload.onSecondOfThree Payload.current) | none
  let _ ← inspectItems expected items stop.committed [(.token, "a")]
  let .present first := stop.head | none
  let .present tail := stop.tail | none
  let note ← stop.rows[first]?
  let .absent owner := note.next | none
  return first == tail && first.owner == s && owner == s && note.bytes.owner == s &&
    stop.rows.size == 1 && stop.committed.size == 2 &&
    stop.committed[note.bytes]? == some "note".toUTF8.data && pendingBytes stop #[0xE7,0,0]

#guard stopInMessage == some true

#eval (ties, copies.bind fun (a,b,store) => checkSaved a b store)

end CoDIR.Core.Position.Diagnostic.Kept
