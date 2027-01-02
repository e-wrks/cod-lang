import Excerpt

/- render_diagnostic after its first LF. Stop at render_custom (whose
   normal return leads straight to true) or render_expected. -/
namespace CoDIR.Core.Position.Unexpected

inductive Kind where
  | noUnexpected
  | bytes
  | atEnd

-- Additional fields supplied on the visit's readonly Diagnostic in P.
-- Both fields can be set. The older showUnexpected inspection request
-- on Render.Visit does not select a path here.
structure Fields where
  custom : RecordLoan
  kind : Kind

def opening : Link .call := ⟨66⟩
def closing : Link .call := ⟨67⟩
def endOfInput : Link .call := ⟨68⟩
def sites :=
  { Excerpt.sites with
    calls := Excerpt.sites.calls
      |>.insert opening Decimal.stringAppend
      |>.insert closing Decimal.stringAppend
      |>.insert endOfInput Decimal.stringAppend }

inductive Exit where
  | toCustom (out head : RecordLoan)
  | toExpected (out issue : RecordLoan)
  | refused (attempt : Decimal.Attempt)
  | spanRefused (first past : Nat)

-- The last cursor and its events are historical. Reuse the source
-- and builder loans when entering another walk.
structure Observation where
  lastWalk : Escape.State
  exit : Exit

private def quoted (g : Render.Sites) (appends : Escape.Sites) (ops : Visible.SpanOps)
    (refuse : Decimal.Refusal) (v : Render.Visit) (out : RecordSelection)
    (writes : List ScalarDelivery) (s : Escape.State) (src : Visible.Input) : Option Excerpt.Outcome := do
  let a : Decimal.Attempt := ⟨⟨v.activation, opening⟩, out, .literal "  unexpected \""⟩
  match ← Decimal.write appends.calls refuse s.builder a with
  | .refused builder attempt => return .refused { s with builder } attempt
  | .done builder =>
    let .enterVisible args ← Render.unexpected g v writes | none
    let (lo, hi) ← Visible.bounds v src 119 args
    let result ← Excerpt.start appends ops refuse out src.bytes lo hi builder
    Excerpt.afterWalk appends refuse out ⟨v.activation, closing⟩ "\"\n" result

def afterLF (g : Render.Sites) (appends : Escape.Sites) (ops : Visible.SpanOps)
    (refuse : Decimal.Refusal) (v : Render.Visit) (fields : Fields)
    (writes : List ScalarDelivery) (result : Excerpt.Outcome) (src := Visible.reportInput) :
    Option Observation := do
  match result with
  | .refused s a => return ⟨s, .refused a⟩
  | .spanRefused s lo hi => return ⟨s, .spanRefused lo hi⟩
  | .done s =>
    let .present out .writable := v.output | none
    let .present (.managed p _) .readOnly := v.finding | none
    match fields.custom with
    | .present (.managed q _) .readOnly =>
      guard (p == q)
      return ⟨s, .toCustom v.output fields.custom⟩
    | .absent q .readOnly => guard (p == q)
    | _ => none
    let printed ← match fields.kind with
      | .bytes => quoted g appends ops refuse v out writes s src
      | .atEnd =>
        Excerpt.afterWalk appends refuse out ⟨v.activation, endOfInput⟩
          "  unexpected end of input\n" (.done s)
      | .noUnexpected => pure (.done s)
    match printed with
    | .refused prior a => return ⟨prior, .refused a⟩
    | .spanRefused prior lo hi => return ⟨prior, .spanRefused lo hi⟩
    | .done complete => return ⟨complete, .toExpected v.output v.finding⟩

def run (v : Render.Visit) (fields : Fields) (initial : Decimal.State)
    (refuse : Decimal.Refusal) (appends := sites) (g := Render.sites)
    (ops := Visible.supplied.toSpanOps) (src := Visible.reportInput) : Option Observation := do
  let (result, writes) ← Excerpt.throughLF v initial refuse appends ops src
  afterLF g appends ops refuse v fields writes result src

-- A live custom head takes precedence even if unexpected_at has changed
-- the kind. Neither the bytes path nor the expected list is visited.
theorem customFirst (v : Render.Visit) (fields : Fields) (p : RegionRef)
    (out : RecordSelection) (issue message : TargetRef) (s : Escape.State)
    (g : Render.Sites) (appends : Escape.Sites) (ops : Visible.SpanOps)
    (refuse : Decimal.Refusal) (writes : List ScalarDelivery)
    (dst : v.output = .present out .writable)
    (src : v.finding = .present (.managed p issue) .readOnly)
    (head : fields.custom = .present (.managed p message) .readOnly) :
    afterLF g appends ops refuse v fields writes (.done s) =
      some ⟨s, .toCustom v.output fields.custom⟩ := by
  have self : (p == p) = true := by
    change (p.index == p.index) = true
    simp
  simp [afterLF, dst, src, head, guard, self]

private def allow : Decimal.Refusal := fun _ _ => false
private def fresh : Decimal.State := ⟨"", [], 100⟩
private def plain (kind : Kind) : Fields := ⟨.absent ⟨1⟩ .readOnly, kind⟩
private def detail (refuse := allow) (appends := sites) (g := Render.sites) :=
  run Render.detail (plain .bytes) fresh refuse appends g

-- Report:66–67. A fresh walk starts at 11 even though the first one
-- finished at 21. All the calls write to the same detail builder.
private def prior := "2:10: error\n  界🚀AB\\t\\x00\\xFF\\xC2\\x80\\\\\\\"\\xE2\\x82\\r\n"
private def opened := prior ++ "  unexpected \""
private def quotedBytes := opened ++ "\\t\\x00\\xFF"

private def textAtExpected (result : Option Observation) : Option String := do
  let some ⟨s, .toExpected _ _⟩ := result | none
  return s.builder.content

#guard match detail with
  | some ⟨s, .toExpected (.present (.managed ⟨1⟩ ⟨8⟩) .writable)
      (.present (.managed ⟨1⟩ ⟨9⟩) .readOnly)⟩ =>
    s.cursor == 14 && s.events == [.escaped 11 9, .escaped 12 0, .escaped 13 255] &&
      s.builder.content == quotedBytes ++ "\"\n" &&
      s.builder.completed.all (fun a => match a.receiver with
        | .managed ⟨1⟩ ⟨8⟩ => true
        | _ => false)
  | _ => false

-- Read the earlier excerpt's past local instead of issue.unexpected_past.
-- Both are ByteOffset. On the first visit they coincide.
private def wrongPast :=
  { Render.sites with
    unexpected := Render.sites.unexpected.modify 3 fun a =>
      { a with operand := .selected (.read (.localValue Render.past)) (.value (.nominal offset)) } }

#guard textAtExpected (detail allow sites wrongPast) ==
  some (quotedBytes ++ "\\xC2\\x80\\\\\\\"\\xE2\\x82\\r\"\n")
#guard textAtExpected (run Render.firstLine (plain .bytes) fresh allow sites wrongPast) ==
  some "1:1: error\n  ?\n  unexpected \"?\"\n"

-- Refuse the final F, then the closing literal itself. The LF of the
-- excerpt survives both. The expected list has not been entered.
private def stopAt (n : Nat) : Decimal.Refusal := fun s _ => s.content.utf8ByteSize == n
private def noClose := { sites with calls := sites.calls.erase closing }
private def stopped (size : Nat) (appends := sites) : Option (Nat × String × String) := do
  let some ⟨s, .refused a⟩ := detail (stopAt size) appends | none
  return (s.cursor, s.builder.content, ← a.bytes)

#guard stopped 55 == some (21, prior.dropEnd 1 |>.toString, "\n")
#guard stopped 56 == some (21, prior, "  unexpected \"")
#guard stopped 79 == some (13, opened ++ "\\t\\x00\\xF", "F")
#guard stopped 79 noClose == stopped 79
#guard stopped 80 == some (14, quotedBytes, "\"\n")
#guard (detail allow noClose).isNone

-- Report:29–32. The same slot in the working issue holds different
-- values at successive visits. The outer builder is live across visits.
-- Each observation supplies its own earlier text and fresh activations.
private def atEOF (frame : Nat) : Render.Visit :=
  { Render.firstLine with first := 22, stop := 22, activation := ⟨frame⟩ }
private def withMessage (kind : Kind) : Fields :=
  ⟨.present (.managed ⟨1⟩ ⟨10⟩) .readOnly, kind⟩
def issueAtEOF (frame : Nat) (fields : Fields) (earlier : String) :=
  run (atEOF frame) fields ⟨earlier, [], 100 * frame⟩ allow
private def heading := "3:1: error\n  \n"
private def afterCustom := "prior" ++ heading ++ "  bad\\nend\n"
private def custom (kind : Kind) : Bool :=
  match issueAtEOF 9 (withMessage kind) "prior" with
  | some ⟨s, .toCustom (.present (.lexical ⟨6⟩ ⟨4⟩) .writable)
      (.present (.managed ⟨1⟩ ⟨10⟩) .readOnly)⟩ =>
    s.events.isEmpty && s.builder.content == "prior" ++ heading
  | _ => false

#guard custom .noUnexpected
-- unexpected_at(source, source.size, 0) preserves the custom link.
#guard custom .atEnd
-- A supplied custom head also bypasses the quote sites for a byte span.
#guard match run Render.detail (withMessage .bytes) fresh allow Excerpt.sites with
  | some ⟨s, .toCustom _ _⟩ => s.builder.content == prior
  | _ => false
-- unexpected_failure at the same offset clears it.
#guard textAtExpected (issueAtEOF 10 (plain .atEnd) afterCustom) ==
  some (afterCustom ++ heading ++ "  unexpected end of input\n")
#guard textAtExpected (issueAtEOF 10 (plain .noUnexpected) "prior") == some ("prior" ++ heading)
#guard (issueAtEOF 9 ⟨.present (.managed ⟨2⟩ ⟨10⟩) .readOnly, .atEnd⟩ "prior").isNone

#eval (textAtExpected detail, stopped 79, stopped 80)

end CoDIR.Core.Position.Unexpected
