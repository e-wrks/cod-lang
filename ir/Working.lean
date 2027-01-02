import Expected

/- One writable ParseRun.issue at Report.cod:15–34. The two visitors
   get readonly loans on that same target. Supply successful allocation
   and a fresh suffix of local identities in P for this bounded run. -/
namespace CoDIR.Core.Position.Diagnostic.Working

-- snapshot_failure copies these fields and leaves the payloads in P.
structure Finding where
  first : Nat
  past : Nat
  kind : Unexpected.Kind
  heads : Heads

structure State extends Finding where
  issue : Key .issue
  items : Std.HashMap (Key .expected) Expected.Item
  messages : Std.HashMap (Key .custom) Message
  payloads : Std.HashMap (Key .bytes) (Array UInt8)
  next : Nat

private def cleared (p : RegionRef) : Heads := ⟨.absent p, .absent p⟩

-- Initial fields of the successfully acquired root in Run.cod:21–24.
def initial (target : RecordLoan) (next : Nat) : Option State := do
  let .present (.managed p issue) .writable := target | none
  return ⟨⟨0, 0, .noUnexpected, cleared p⟩, ⟨p, issue⟩, {}, {}, {}, next⟩

-- WorkingDiagnostics.cod:254–282. The tag test precedes the zero
-- count test. Only reset_failure drops both links.
def unexpectedAt (s : State) (size first count : Nat) : State :=
  if size ≤ first then { s with first, past := first, kind := .atEnd }
  else { s with first, past := first + min count (size - first)
                kind := if count == 0 then .noUnexpected else .bytes }

def reset (s : State) (size first count : Nat) : State :=
  { unexpectedAt s size first count with heads := cleared s.issue.owner }

-- Each successful copy has a new target, even for identical bytes.
private def copy (s : State) (text : String) : Key .bytes × State :=
  let bytes : Key .bytes := ⟨s.issue.owner, ⟨s.next⟩⟩
  (bytes, { s with next := s.next + 1, payloads := s.payloads.insert bytes text.toUTF8.data })

def expect (s : State) (kind : Expected.Kind) (text : String) : State :=
  let (bytes, t) := copy s (if kind == .endOfInput then "" else text)
  let item : Key .expected := ⟨t.issue.owner, ⟨t.next⟩⟩
  { t with next := t.next + 1, heads.expected := .present item
           items := t.items.insert item ⟨kind, bytes, t.heads.expected⟩ }

def customFailure (s : State) (first : Nat) (text : String) : State :=
  let (bytes, t) := copy s text
  let message : Key .custom := ⟨t.issue.owner, ⟨t.next⟩⟩
  { t with next := t.next + 1, heads := ⟨.present message, .absent t.issue.owner⟩
           messages := t.messages.insert message ⟨bytes, .absent t.issue.owner⟩
           first, past := first, kind := .noUnexpected }

def fields (s : State) : Unexpected.Fields := ⟨s.heads.custom.customLoan, s.kind⟩

-- At or beyond EOF the same offset, past and tag can lead to either
-- visitor. Changing only the span preserves both links.
theorem atEnd (s : State) (size first count : Nat) (pastEnd : size ≤ first) :
    unexpectedAt s size first count = { s with first, past := first, kind := .atEnd } ∧
    reset s size first count =
      { s with first, past := first, kind := .atEnd, heads := cleared s.issue.owner } := by
  simp [reset, unexpectedAt, pastEnd]

-- The input table, size and two distinct writable builder targets are
-- supplied by the Report fixture. Read all diagnostic fields from s.
def visit (s : State) (out : RecordLoan) (frame : ActivationRef) : Render.Visit :=
  { Render.detail with output := out, finding := s.issue.loan, first := s.first
                       stop := s.past, activation := frame, showUnexpected := false }

private def allow : Decimal.Refusal := fun _ _ => false

-- The same suffix follows a working issue or a retained one. A
-- departure in the excerpt or unexpected text reaches neither list.
def deliver (input : Expected.Input) (messages : Std.HashMap (Key .custom) Message)
    (entry : Unexpected.Observation) (ops : Visible.SpanOps) (refuse : Decimal.Refusal) :
    Option Excerpt.Outcome := do
  match entry.exit with
  | .spanRefused lo hi => return .spanRefused entry.lastWalk lo hi
  | .refused attempt => return .refused entry.lastWalk attempt
  | .toExpected .. => return (← Expected.run input entry ops refuse).result
  | .toCustom .. =>
    let result ← CustomOutput.run ⟨messages, input.payloads⟩ entry ops refuse
    match result.stop with
    | .complete | .noFurtherSpelling => return .done result.lastWalk
    | .refused _ a => return .refused result.lastWalk a
    | .spanRefused _ lo hi => return .spanRefused result.lastWalk lo hi

-- Only successful visits. The last, out-of-range visit stops at lookup.
def render (s : State) (out : RecordLoan) (prior : Decimal.State) : Option Decimal.State := do
  let v := visit s out ⟨prior.next⟩
  let entry ← Unexpected.run v (fields s) { prior with next := prior.next + 1 } allow
  let input : Expected.Input := ⟨{ (s.issue, s.heads) }, s.items, s.payloads⟩
  let .done complete ← deliver input s.messages entry CustomOutput.spans allow | none
  return complete.builder

-- Clamp to the available length before adding. Even the largest
-- requested count has the same effect as exactly the remaining bytes.
theorem clamped (s : State) (size first count : Nat)
    (inside : first < size) (enough : size - first ≤ count) :
    unexpectedAt s size first count = { s with first, past := size, kind := .bytes } := by
  have positive : count ≠ 0 := by omega
  simp [unexpectedAt, Nat.not_le.mpr inside, positive, Nat.min_eq_right enough,
    Nat.add_sub_of_le (Nat.le_of_lt inside)]

-- At Report:33–34 a new custom message exists but the upper bound
-- rules out even initializing the point. No builder call is reached.
theorem outside (s : State) (offset : Nat) (msg : String) (frame : ActivationRef)
    (prior : Decimal.State) (refuse : Decimal.Refusal) (bad : Render.detail.size < offset) :
    Header.run Render.sites Header.sites refuse
      (visit (customFailure s offset msg) Render.firstLine.output frame) prior =
        some (.stopped prior ⟨Render.firstLine.output, [], none, .refused⟩) := by
  change 22 < offset at bad
  simp [Header.run, Render.lookup, visit, customFailure, copy, Key.loan, Render.firstLine,
    Render.detail, bad]

private def root := initial (.present (.managed ⟨1⟩ ⟨9⟩) .writable) 10
private def size := Visible.report.size
private def names (s : State) := expect (expect (reset s size 0 1) .label "name") .label "name"
def reportDetail (s : State) :=
  let s := expect (reset s size 11 3) .label "value"
  expect (expect (expect s .endOfInput "") .token "z") .token "a"

-- Follow next even after a subsequent visit has replaced the head.
private def links (s : State) (head : Ptr .expected) : Option (List (Nat × Nat)) := do
  let mut cursor := head
  let mut seen := []
  let next := fun k => (s.items[k]?).map Expected.Item.next
  let count ← countLinks next s.issue.owner s.items.size head
  for _ in [:count] do
    let .present key := cursor | none
    let row ← s.items[key]?
    seen := (key.target.index, row.bytes.target.index) :: seen
    cursor := row.next
  return seen.reverse

#guard match root with
  | some s =>
    let a := names s
    let b := reportDetail a
    let c := customFailure b size "bad\nend"
    let d := reset c size size 0
    [a, b, c, d].all (fun current => current.issue == s.issue) &&
    links d a.heads.expected == some [(13,12), (11,10)] &&
    links d b.heads.expected == some [(21,20), (19,18), (17,16), (15,14)] &&
    links d c.heads.expected == some [] &&
    match c.heads.custom, d.heads.custom, d.heads.expected with
    | .present k, .absent p, .absent q =>
      k.target.index == 23 && p == s.issue.owner && q == p && d.messages.contains k
    | _, _, _ => false
  | _ => false

-- Report:15–34. Supply the successful String(detail) copy and append.
-- Only the bytes cross builders. Resume with fresh activation keys.
private def report (update : State → State := id) (retain := false) : Option String := do
  let a := names (← root)
  let out := Render.firstLine.output
  let once ← render a out ⟨"", [], 100⟩
  let twice ← render a out once
  let b := update (reportDetail a)
  let inner ← render b Render.detail.output ⟨"", [], twice.next⟩
  let copied := { twice with content := twice.content ++ inner.content, next := inner.next }
  let c := customFailure b size "bad\nend"
  let third ← render c out copied
  let d := if retain then unexpectedAt c size size 0 else reset c size size 0
  let fourth ← render d out third
  let e := customFailure d (size + 1) "outside"
  let some (.stopped last ⟨_, _, none, .refused⟩) :=
    Header.run Render.sites Header.sites allow (visit e out ⟨fourth.next⟩) fourth | none
  return last.content

-- Report:63–70. Only the last ordinary EOF visit differs in the
-- unexpected_at control. The earlier bytes on out must remain intact.
private def first := "1:1: error\n  ?\n  unexpected \"?\"\n  expected label \"name\"\n"
private def heading := "2:10: error\n  界🚀AB\\t\\x00\\xFF\\xC2\\x80\\\\\\\"\\xE2\\x82\\r\n"
private def expected := "  expected \"a\" or \"z\" or label \"value\" or end of input\n"
private def custom := "3:1: error\n  \n  bad\\nend\n"
private def ordinary := "3:1: error\n  \n  unexpected end of input\n"
private def prior :=
  first ++ first ++ heading ++ "  unexpected \"\\t\\x00\\xFF\"\n" ++ expected ++ custom

#guard report == some (prior ++ ordinary)
#guard report id true == some (prior ++ custom)

-- Change the width after the last token was added. Resetting at
-- the same offset also drops the expected line. A zero width at 11
-- suppresses the unexpected line alone when the links are retained.
private def maximum := 18446744073709551615
private def widths (change : State → Nat → Nat → Nat → State) :=
  [maximum, 11, 0].map fun count =>
    (report (fun s => change s size 11 count)).map String.utf8ByteSize

#guard widths unexpectedAt == [some 338, some 338, some 288]
#guard widths reset == [some 283, some 283, some 233]

#eval report
#eval (widths unexpectedAt, widths reset)

end CoDIR.Core.Position.Diagnostic.Working
