import Custom

/- render_custom, Diagnostics.cod:192–199. Each invocation uses a fresh
   cursor over the selected payload. Only a delivered LF completes a line. -/
namespace CoDIR.Core.Position.Diagnostic.CustomOutput

def indent : Link .call := ⟨69⟩
def terminator : Link .call := ⟨70⟩
def sites :=
  { Escape.sites with
    calls := Escape.sites.calls
      |>.insert indent Decimal.stringAppend
      |>.insert terminator Decimal.stringAppend }

def line (g : Escape.Sites) (ops : Visible.SpanOps) (refuse : Decimal.Refusal)
    (frame : ActivationRef) (out : RecordSelection) : Custom.Delivery := fun item s => do
  let a : Decimal.Attempt := ⟨⟨frame, indent⟩, out, .literal "  "⟩
  match ← Decimal.write g.calls refuse s.builder a with
  | .refused builder attempt => return .refused { s with builder } attempt
  | .done builder =>
    -- Custom.choose followed the selected message's required bytes
    -- link in P. Both the input and size come from that same read.
    let bytes := item.bytes
    let result ← Excerpt.start g ops refuse out bytes 0 bytes.size builder
    Excerpt.afterWalk g refuse out ⟨frame, terminator⟩ "\n" result

def run (r : Read) (entry : Unexpected.Observation) (ops : Visible.SpanOps)
    (refuse : Decimal.Refusal) (g := sites) : Option Custom.Observation :=
  Custom.run r entry (line g ops refuse)

-- From a completed walk to the next selection decision. A refused
-- terminator leaves the full payload on the builder and the previous
-- selection unchanged, for any number of scans left.
theorem refusedTerminator (r : Read) (head : Key .custom) (n rest : Nat)
    (h : Custom.History) (item : Custom.Selection) (s complete : Escape.State)
    (ops : Visible.SpanOps) (refuse : Decimal.Refusal) (frame : ActivationRef)
    (out : RecordSelection) (indented : Decimal.State)
    (picked : Custom.choose r head n h.previous = some (some item))
    (spaces : Decimal.write sites.calls refuse s.builder
      ⟨⟨frame, indent⟩, out, .literal "  "⟩ = some (.done indented))
    (walked : Excerpt.start sites ops refuse out item.bytes 0 item.bytes.size indented =
      some (.done complete))
    (failed : refuse complete.builder ⟨⟨frame, terminator⟩, out, .literal "\n"⟩ = true) :
    Custom.scan r head (line sites ops refuse frame out) n (rest + 1) h s =
      some ⟨n, h, .refused item ⟨⟨frame, terminator⟩, out, .literal "\n"⟩, complete⟩ := by
  apply Custom.interrupted
  · exact picked
  have same : (context == context) = true := rfl
  simp only [line, spaces, Option.bind_eq_bind, Option.bind_some, walked]
  simp [Excerpt.afterWalk, Decimal.write, sites, Decimal.stringAppend,
    Decimal.Attempt.bytes, same, guard, failed]

-- Supply validation for printable ASCII and the two multibyte
-- characters in the comparison chain. Control bytes take the escape path.
private def spans : Visible.SpanOps where
  validate bytes := match bytes.toList with
    | [b] => if 32 ≤ b && b < 127 then some (.valid (String.singleton (Char.ofNat b.toNat))) else none
    | _ => Visible.supplied.validate bytes
  refuse _ _ := false

private def allow : Decimal.Refusal := fun _ _ => false
private def visit (r : Read) (refuse := allow) (ops := spans) (g := sites) :
    Option Custom.Observation := do
  let entry ← Unexpected.issueAtEOF 9 ⟨Custom.report.custom.customLoan, .noUnexpected⟩ "prior"
  run r entry ops refuse g

private def heading := "prior3:1: error\n  \n"
private def body := heading ++ "  bad\\nend"
private def atSite (site : Link .call) : Decimal.Refusal := fun _ a => a.caller.site == site

-- One literal backslash-n from the escape activation, followed by
-- one actual LF in the same activation as the indentation.
#guard match visit Custom.single with
  | some ⟨1, h, .complete, s⟩ =>
    match s.builder.completed.reverse with
    | finalCall :: escaped :: spaces :: _ =>
      Custom.links h == [(10,20)] && s.cursor == 7 && s.builder.content == body ++ "\n" &&
        s.events == [.copied 0 1, .copied 1 2, .copied 2 3, .escaped 3 10,
          .copied 4 5, .copied 5 6, .copied 6 7] &&
        spaces.caller.site == indent && finalCall.caller.site == terminator &&
        spaces.caller.activation == finalCall.caller.activation &&
        escaped.caller.activation != finalCall.caller.activation &&
        escaped.caller.site == Escape.lf && escaped.bytes == some "\\n" &&
        finalCall.bytes == some "\n" && s.builder.completed.all (fun a => match a.receiver with
          | .lexical ⟨6⟩ ⟨4⟩ => true
          | _ => false)
    | _ => false
  | _ => false

private def stopped (site : Link .call) (g := sites) : Option (Nat × String × String) := do
  let some ⟨1, ⟨none, []⟩, .refused pending a, s⟩ := visit Custom.single (atSite site) spans g | none
  guard (a.caller.site == site && pending.payload.target.index == 20)
  return (s.cursor, s.builder.content, ← a.bytes)

-- The previous excerpt's cursor survives if no payload walk starts.
private def missingLF := { sites with calls := sites.calls.erase terminator }
#guard stopped indent == some (22, heading, "  ")
#guard stopped Escape.lf == some (3, heading ++ "  bad", "\\n")
#guard stopped Escape.lf missingLF == stopped Escape.lf
#guard stopped terminator == some (7, body, "\n")
#guard (visit Custom.single allow spans missingLF).isNone

-- Keep both payloads available. Change just the bytes link on node 10
-- from the LF spelling to a different seven-byte spelling in P.
private def alternatives : Read :=
  { Custom.single with
    payloads := Custom.single.payloads.insert ⟨⟨1⟩, ⟨21⟩⟩ "bad\tend".toUTF8.data }
private def redirected : Read :=
  { alternatives with
    messages := alternatives.messages.insert ⟨⟨1⟩, ⟨10⟩⟩ ⟨⟨⟨1⟩, ⟨21⟩⟩, .absent ⟨1⟩⟩ }

#guard match visit alternatives, visit redirected with
  | some ⟨1, h, .complete, a⟩, some ⟨1, k, .complete, b⟩ =>
    Custom.links h == [(10,20)] && Custom.links k == [(10,21)] &&
      a.builder.content == body ++ "\n" && b.builder.content == heading ++ "  bad\\tend\n"
  | _, _ => false

private def refuseD := { spans with refuse := fun lo _ => lo == 2 }
#guard match visit Custom.single allow refuseD missingLF with
  | some ⟨1, ⟨none, []⟩, .spanRefused _ 2 3, s⟩ =>
    s.cursor == 2 && s.builder.content == heading ++ "  ba"
  | _ => false

-- The five-node chain supplies only four distinct payloads. Refusing
-- the third LF keeps its bytes while previous still names the second.
private def firstTwo := heading ++ "  note\n  note!\n"
private def third := firstTwo ++ "  界"
private def refuseThird : Decimal.Refusal :=
  fun s a => a.caller.site == terminator && s.content == third

#guard match visit Custom.mixed refuseThird with
  | some ⟨5, h, .refused pending a, s⟩ =>
    Custom.links h == [(12,22),(11,21)] && h.previous.any (·.item.target.index == 11) &&
      pending.item.target.index == 14 && a.bytes == some "\n" &&
      s.cursor == 3 && s.builder.content == third
  | _ => false
#guard match visit Custom.mixed with
  | some ⟨5, h, .noFurtherSpelling, s⟩ =>
    Custom.links h == [(12,22),(11,21),(14,24),(10,20)] &&
      s.builder.content == third ++ "\n  🚀\n" && s.cursor == 4
  | _ => false

#eval (stopped Escape.lf, stopped terminator)

end CoDIR.Core.Position.Diagnostic.CustomOutput
