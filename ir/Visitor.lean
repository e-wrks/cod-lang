import Kept

/- A bounded report_findings callback. See Coverage.md for the supplied
   bundle, owner grants, render suffix and the point of observation. -/
namespace CoDIR.Core.Position.Diagnostic.Visitor

def bundles (lo hi : Nat) : Span :=
  ⟨⟨⟨.samePackage, "bundled/pcl/DiagnosticBundles.cod"⟩, 1⟩, lo, hi⟩
def issueType : Id .type := ⟨6, 1⟩
def collectP : Link .owner := ⟨51⟩
def visitP : Link .owner := ⟨52⟩
def observe : Link .input := ⟨103⟩
def observed : Link .input := ⟨104⟩
def errorSlot : Link .input := ⟨105⟩

def collect : Signature :=
  ⟨{}, ⟨[.owner collectP ⟨"P", bundles 826 827⟩ .writable], []⟩,
   [⟨101⟩, ⟨102⟩], .void, ⟨[], []⟩⟩

-- The receiver is implicit. The nested signature uses the enclosing P.
def visit : Signature :=
  ⟨{}, ⟨[.owner visitP ⟨"P", bundles 4906 4907⟩ .readOnly], []⟩,
   [observe], .void, ⟨[], []⟩⟩

def issue (p : Link .owner) : Input :=
  .ordinary (.borrow ⟨.nominal issueType, .parameter p, .readOnly, .required⟩)

def formals : Std.HashMap (Link .input) Formal := {
  (⟨101⟩, ⟨.named ⟨"draft", bundles 749 754⟩,
    .ordinary (.borrow ⟨.nominal ⟨6, 2⟩, .parameter collectP, .writable, .required⟩), none⟩),
  (⟨102⟩, ⟨.named ⟨"issue", bundles 775 780⟩, issue collectP, none⟩),
  (observe, ⟨.named ⟨"observe", bundles 4828 4835⟩,
    .hereBody ⟨{}, ⟨[], []⟩, [observed], .void, ⟨[], []⟩⟩, none⟩),
  (observed, ⟨.named ⟨"issue", bundles 4840 4845⟩, issue visitP, none⟩)}

-- Approval to allocate in P is separate from access to the issue.
structure Grant where
  region : RegionRef
  access : Access

def bindOwner (outer : Signature) (actual : Grant) : Option (Link .owner × Grant) := do
  let [.owner p _ access] := outer.parameters.binders | none
  if let .writable := access then
    let .writable := actual.access | none
  return (p, ⟨actual.region, access⟩)

def lend (owner : Link .owner × Grant) (slot : Link .input) (selected : RecordLoan) :
    Option PreparedArgument := do
  let some ⟨_, .ordinary (.borrow ⟨.nominal t, .parameter p, .readOnly, .required⟩), none⟩ :=
    formals[slot]? | none
  let .present (.managed actual _) .readOnly := selected | none
  guard (t == issueType && p == owner.1 && actual == owner.2.region)
  return .borrow selected

def collected (g : Grant) (selected : RecordLoan) : Option PreparedArgument := do
  let [_, slot] := collect.inputs | none
  lend (← bindOwner collect g) slot selected

def delivered (g : Grant) (selected : RecordLoan) : Option PreparedArgument := do
  let [hereInput] := visit.inputs | none
  let some ⟨_, .hereBody s, none⟩ := formals[hereInput]? | none
  let [slot] := s.inputs | none
  lend (← bindOwner visit g) slot selected

-- Both take the identical readonly target. Only collect needs authority
-- to allocate the surrounding ViewEntry.
theorem sameIssue (k : Key .issue) :
    collected ⟨k.owner, .writable⟩ k.loan = some (.borrow k.loan) ∧
    collected ⟨k.owner, .readOnly⟩ k.loan = none ∧
    delivered ⟨k.owner, .readOnly⟩ k.loan = some (.borrow k.loan) := by
  simp [collected, delivered, collect, visit, formals, bindOwner, lend, issue, Key.loan,
    collectP, visitP, observe, observed, guard, Std.HashMap.getElem_insert]
  have h : (k.owner == k.owner) = true := by
    change (k.owner.index == k.owner.index) = true
    simp
  simp [h]

-- A stronger actual grant cannot change visit's declaration. An
-- absent link or a selection in another region cannot fill the slot.
#guard match bindOwner visit ⟨⟨1⟩, .writable⟩ with
  | some (key, ⟨⟨1⟩, .readOnly⟩) => key == visitP
  | _ => false
#guard (delivered ⟨⟨1⟩, .readOnly⟩ (.absent ⟨1⟩ .readOnly)).isNone
#guard (delivered ⟨⟨1⟩, .readOnly⟩ (.present (.managed ⟨2⟩ ⟨1⟩) .readOnly)).isNone

-- The supplier's inputs, the observer's parameter and the full body's
-- own header have separate local links.
def session : Link .input := ⟨110⟩
def reached : Link .input := ⟨111⟩
def client : Link .input := ⟨112⟩
def messages : Link .input := ⟨113⟩
def body : HereBody :=
  ⟨⟨7⟩, ⟨35⟩, .parameters [errorSlot],
   [.input reached, .input client, .input session, .input messages], .ownInvocation⟩

def supply (supplier : ActivationRef) : LiveHere := ⟨supplier, ⟨9⟩⟩

def visitor (supplier : ActivationRef) : Activation :=
  .invoked (some ⟨supplier, ⟨71⟩⟩) (.direct (.lexical ⟨⟨3⟩, ⟨5, 7⟩⟩ (.ordinary ⟨6, 7⟩)))
    {(observe, .hereBody (supply supplier))}

def invoke (frame : Activation) (target : CallTarget) : Option Invocation := do
  let .hereBody key := target | none
  let .invoked _ _ holders := frame | none
  let some (.hereBody callback) := holders[key]? | none
  return .direct (.hereBody callback)

theorem supplierKept (supplier : ActivationRef) :
    invoke (visitor supplier) (.hereBody observe) = some (.direct (.hereBody ⟨supplier, ⟨9⟩⟩)) := by
  simp [invoke, visitor, supply]

-- The four captured slots come from a live report_findings. Supply a
-- client with one denied access, the provider and the indexed client revision.
structure Context where
  activation : ActivationRef
  run : Saved.Run
  project : Grant
  text : Kept.Text
  provider : Kept.Text
  output : RecordLoan
  size : Nat
  starts : Array Nat

def capture (c : Context) (invocation : Invocation) (argument : PreparedArgument) :
    Option (Context × RecordLoan) := do
  let .direct (.hereBody live) := invocation | none
  guard (live.supplier == c.activation && live.site == ⟨9⟩)
  let .parameters [slot] := body.header | none
  let .ownInvocation := body.returns | none
  let [.input r, .input t, .input p, .input m] := body.captures | none
  guard (slot == errorSlot && r == reached && t == client && p == session && m == messages)
  let .borrow loan := argument | none
  return (c, loan)

-- Owner arguments are resolved at each declaration. The two P links
-- below are local to retain_diagnostic and render_diagnostic respectively.
abbrev Actuals := List (Link .owner × Grant)
def retainP : Link .owner := ⟨53⟩
def retainN : Link .owner := ⟨54⟩
-- O and S follow the builder and source roles in Render.sites.
def renderO : Link .owner := ⟨43⟩
def renderP : Link .owner := ⟨56⟩
def renderS : Link .owner := ⟨44⟩

#guard [collectP, visitP, retainP, retainN, renderO, renderP, renderS].eraseDups.length == 7

def retaining (c : Context) : Actuals :=
  [(retainP, ⟨c.run.work.issue.owner, .readOnly⟩), (retainN, c.project)]

def rendering (project messages : RegionRef) : Actuals :=
  [(renderO, ⟨messages, .writable⟩), (renderP, ⟨project, .readOnly⟩),
   (renderS, ⟨project, .readOnly⟩)]

structure Project where
  store : Kept.Store
  findings : List Kept.Finding
  completed : List (Key .issue)  -- receipts for successful rendering, in order

def keep (c : Context) (args : Actuals) (prior : Project) (error : RecordLoan) :
    Option (Kept.Finding × Kept.Store) := do
  let some ⟨p, .readOnly⟩ := args.lookup retainP | none
  let some ⟨n, .writable⟩ := args.lookup retainN | none
  guard (p == c.run.work.issue.owner && n == prior.store.owner && p != n)
  Kept.keep prior.store [c.text, c.provider] c.text c.run error

-- The issue fields are read only through the project store.
def renderInputs (store : Kept.Store) (f : Kept.Finding) (text : Kept.Text) (output : RecordLoan)
    (args : Actuals) (source index : TargetRef) (size : Nat) (starts : Array Nat)
    (frame : ActivationRef) : Option Render.Visit := do
  let some ⟨o, .writable⟩ := args.lookup renderO | none
  let some ⟨p, .readOnly⟩ := args.lookup renderP | none
  let some ⟨s, .readOnly⟩ := args.lookup renderS | none
  let .present (.managed m _) .writable := output | none
  guard (m == o && f.client == text.key)
  guard (p == f.issue.owner && p == store.owner && s == text.revision.owner)
  let h ← store.issues[f.issue]?
  return {
    output, prior := [.filename, .append ":"], finding := f.issue.loan
    input := .present (.managed s source) .readOnly
    index := .present (.managed s index) .readOnly
    size, table := starts, first := h.first, stop := h.past
    showUnexpected := false, activation := frame }

-- Supply the two distinct targets of the synthetic client's revision in S.
def lookup (store : Kept.Store) (f : Kept.Finding) (text : Kept.Text) (output : RecordLoan)
    (args : Actuals) (size : Nat) (starts : Array Nat) (frame : ActivationRef)
    (inner : Call) : Option Render.Lookup := do
  Render.lookup (← renderInputs store f text output args ⟨3⟩ ⟨4⟩ size starts frame) inner

-- The suffix after successful lookup is assumed to finish. A normal
-- false reaches assert rendered. A lookup departure bypasses that test.
inductive Exit where
  | complete
  | assertion (refusal : Render.Observation)
  | departure (failure : Render.Observation)

structure Result where
  project : Project
  exit : Exit
  cleanup : List (Cleanup (Link .registration))

-- The enclosing analyze owns run. Record the obligation on leaving
-- that scope, once, outside every individual callback.
def leave (project : Project) (exit : Exit) : Result :=
  ⟨project, exit, [.releaseRegion (.localValue ⟨36⟩)]⟩

-- Append the very finding returned from keep before rendering it.
-- Only the successful continuation can advance the visit.
def report (prior : Project) (kept : Kept.Finding × Kept.Store)
    (render : Kept.Store → Kept.Finding → Option Render.Lookup)
    (more : Project → Option Result) : Option Result := do
  let linked := { prior with store := kept.2, findings := prior.findings ++ [kept.1] }
  match ← render linked.store kept.1 with
  | .ready _ => more { linked with completed := prior.completed ++ [kept.1.issue] }
  | .stop failure =>
    match failure.exit with
    | .refused => return leave linked (.assertion failure)
    | .raised _ | .bounds .. => return leave linked (.departure failure)
    | .enterVisible _ => none

theorem refused (prior : Project) (f : Kept.Finding) (s : Kept.Store)
    (dst : RecordLoan) (written : List Render.Effect) (point : Option (List ScalarDelivery))
    (render : Kept.Store → Kept.Finding → Option Render.Lookup) (more : Project → Option Result)
    (miss : render s f = some (.stop ⟨dst, written, point, .refused⟩)) :
    report prior (f, s) render more =
      some ⟨⟨s, prior.findings ++ [f], prior.completed⟩, .assertion ⟨dst, written, point, .refused⟩,
            [.releaseRegion (.localValue ⟨36⟩)]⟩ := by
  simp [report, miss, leave]

def walk (c : Context) (frame : Activation) (inner : Call) (project : Project) :
    List (Key .issue) → Option Result
  | [] => some (leave project .complete)
  | selected :: rest => do
    let target ← invoke frame (.hereBody observe)
    let sent ← delivered ⟨c.run.work.issue.owner, .readOnly⟩ selected.loan
    let (env, error) ← capture c target sent
    let kept ← keep env (retaining env) project error
    let .present (.managed m _) .writable := env.output | none
    let render := fun store f => lookup store f env.text env.output (rendering env.project.region m)
      env.size env.starts ⟨100 + project.findings.length⟩ inner
    report project kept render fun linked => walk c frame inner linked rest

-- Two equal registrations at byte 9. Only registration 2 has a denial.
-- The failed parse supplies a terminal issue at the same byte.
def projectOwner : RegionRef := ⟨2⟩
def provider : Kept.Text :=
  ⟨⟨projectOwner, ⟨5⟩⟩, ⟨projectOwner, ⟨6⟩⟩, .bundled, "provider.cod", []⟩
def text : Kept.Text :=
  ⟨⟨projectOwner, ⟨1⟩⟩, ⟨projectOwner, ⟨2⟩⟩, .project, "sample.cod",
    [⟨⟨projectOwner, ⟨7⟩⟩, 2, 9, .bundled, provider.path, 1⟩]⟩

def sample (starts : Array Nat) (middlePast := 9) (inner := original) : Option Result := do
  let r ← Saved.initial ⟨1⟩
  let r := Saved.register { r with work := Working.customFailure r.work 9 "same" }
  let r := Saved.register { r with work.past := middlePast }
  let last := Working.expect (Working.reset r.work 18 9 1) .token "!"
  let (run, entries) ← Saved.finish { r with work := last } .emptyFailure [0,1,2]
  let c : Context := ⟨⟨5⟩, run, ⟨projectOwner, .writable⟩, text, provider,
    .present (.managed ⟨3⟩ ⟨1⟩) .writable, 18, starts⟩
  walk c (visitor c.activation) inner ⟨{ owner := projectOwner, next := 10 }, [], []⟩ entries

-- After the release, read both kinds of singleton chains from S alone.
-- Observe the write history on a failed visit before unwind, without
-- inferring publication of a document.
def saved (p : Project) : Option (List (String × Bool)) :=
  p.findings.mapM fun f => do
    let s := p.store
    guard (f.issue.owner == s.owner)
    let h ← s.issues[f.issue]?
    guard (h.first == 9)
    let (clientRevision, note) ← Kept.revisions [text, provider] f
    guard (clientRevision == text.revision)
    if let some detail := note then guard (detail == (provider.revision, 1))
    let bytes ← match h.heads.custom, h.heads.expected with
      | .present k, .absent u => do
        let msg ← s.messages[k]?
        let .absent v := msg.next | none
        guard (k.owner == s.owner && u == s.owner && v == s.owner)
        pure msg.bytes
      | .absent u, .present k => do
        let item ← s.items[k]?
        let .absent v := item.next | none
        guard (item.kind == .token && k.owner == s.owner && u == s.owner && v == s.owner)
        pure item.bytes
      | _, _ => none
    guard (bytes.owner == s.owner)
    return (← String.fromUTF8? ⟨← s.payloads[bytes]?⟩, note.isSome)

def valid := #[0, 7, 18]

-- Repeat the successful lookup from the document with a fresh writer.
-- There is no session, bundle or parse store among the inputs.
def revisit (p : Project) : Option Unit := do
  for f in p.findings, i in [:p.findings.length] do
    let frame : ActivationRef := ⟨200 + i⟩
    let writer := RecordLoan.present (.managed ⟨4⟩ ⟨1⟩) .writable
    let .ready writes ← lookup p.store f text writer (rendering p.store.owner ⟨4⟩)
      18 valid frame original | none
    let point := RecordSelection.lexical frame ⟨71⟩
    guard (ReaderLine.readMember writes point LocateSpan.row == some 2 &&
      ReaderLine.readMember writes point LocateSpan.col == some 3)
    let [_, _, .write (.lexical a ⟨73⟩) (.integer (.nominal ty) 17)] := writes | none
    guard (a == frame && ty == offset)

#guard match sample valid with
  | some ⟨p, .complete, [.releaseRegion (.localValue ⟨36⟩)]⟩ =>
    p.completed == p.findings.map (·.issue) && p.completed.eraseDups.length == 3 &&
    saved p == some [("!",false),("same",true),("same",false)] && (revisit p).isSome
  | _ => false

-- Wrong past on registration 2. Keep the first rendering and the
-- current filename and colon. Stop even before point initialization.
#guard match sample valid 19 with
  | some ⟨p, .assertion ⟨_, [.filename, .append ":"], none, .refused⟩,
          [.releaseRegion (.localValue ⟨36⟩)]⟩ =>
    p.completed == (p.findings.take 1).map (·.issue) &&
    saved p == some [("!",false),("same",true)]
  | _ => false

#guard match sample #[] with
  | some ⟨p, .assertion ⟨_, [.filename, .append ":"], some [], .refused⟩, _⟩ =>
    saved p == some [("!",false)] && p.completed.isEmpty
  | _ => false

#guard match sample #[0,7,19] with
  | some ⟨p, .assertion ⟨_, [.filename, .append ":"], some writes, .refused⟩,
          [.releaseRegion (.localValue ⟨36⟩)]⟩ =>
    let point := RecordSelection.lexical ⟨100⟩ ⟨71⟩
    writes.length == 2 && ReaderLine.readMember writes point LocateSpan.row == some 2 &&
    ReaderLine.readMember writes point LocateSpan.col == some 3 && saved p == some [("!",false)]
  | _ => false

#guard match sample valid 9 swapSources with
  | some ⟨p, .departure ⟨_, [.filename, .append ":"], some [], .raised e⟩,
          [.releaseRegion (.localValue ⟨36⟩)]⟩ =>
    e == Distance.assertionFailed && saved p == some [("!",false)]
  | _ => false

#eval (sample valid).bind fun r => saved r.project
#eval (sample valid 19).bind fun r => saved r.project

end CoDIR.Core.Position.Diagnostic.Visitor
