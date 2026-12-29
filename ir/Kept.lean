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

-- Both copy loops take the next source link, allocate a fresh byte
-- target and node in S, then link the old tail to that node.
private def copyChain {role : Role} {Row : Type} (p : Working.State)
    (source : Std.HashMap (Key role) Row) (first : Ptr role)
    (next : Row → Ptr role) (bytes : Row → Key .bytes)
    (wire : Row → Key .bytes → Ptr role → Row)
    (s : Store) (prior : Std.HashMap (Key role) Row) :
    Option (Ptr role × Std.HashMap (Key role) Row × Store) := do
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
    let result ← Payload.run Payload.copyPayload fromBytes fresh p.payloads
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
  return (head, rows, dest)

def retain (p : Working.State) (h : Working.Finding) (s : Store) :
    Option (Key .issue × Store) := do
  let (expected, items, s) ← copyChain p p.items h.heads.expected
    Expected.Item.next Expected.Item.bytes (fun row b n => ⟨row.kind, b, n⟩) s s.items
  let (custom, messages, s) ← copyChain p p.messages h.heads.custom
    Message.next Message.bytes (fun _ b n => ⟨b, n⟩) s s.messages
  let issue : Key .issue := ⟨s.owner, ⟨s.next⟩⟩
  let copy := { h with heads := ⟨custom, expected⟩ }
  return (issue, { s with next := s.next + 1, items, messages, issues := s.issues.insert issue copy })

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
  let (issue, s) ← retain r.work h s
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
private def copies : Option (Key .issue × Key .issue × Store) := do
  let p ← Working.initial (.present (.managed ⟨6⟩ ⟨9⟩) .writable) 10
  let endItem := Working.expect (Working.reset p 9 1 3) .endOfInput ""
  let tokens := Working.expect endItem .token "界"
  let (a, store) ← retain tokens tokens.toFinding empty
  let q ← Working.initial (.present (.managed ⟨7⟩ ⟨9⟩) .writable) 10
  let prior := Working.customFailure q 1 "界"
  let notes := Working.customFailure prior 1 "note"
  let .present head := notes.heads.custom | none
  let node ← notes.messages[head]?
  let merged := { notes with messages := notes.messages.insert head { node with next := prior.heads.custom } }
  let (b, store) ← retain merged merged.toFinding store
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
  let (a, store) ← retain p p.toFinding empty
  let (b, store) ← retain p p.toFinding store
  let .present i := (← store.issues[a]?).heads.expected | none
  let .present j := (← store.issues[b]?).heads.expected | none
  let x := (← store.items[i]?).bytes
  let y := (← store.items[j]?).bytes
  return x.owner == s && y.owner == s && x != y &&
    store.payloads[x]? == some #[] && store.payloads[y]? == some #[]

#guard emptyTwice == some true

#eval (ties, copies.bind fun (a,b,store) => checkSaved a b store)

end CoDIR.Core.Position.Diagnostic.Kept
