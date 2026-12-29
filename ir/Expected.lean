import CustomOutput

/- Diagnostics.cod:76–151. The supplied readonly issue in P selects
   the list. Count physical nodes and deliver distinct expectations. -/
namespace CoDIR.Core.Position.Diagnostic.Expected

inductive Kind where
  | token | label | endOfInput
  deriving BEq

structure Item where
  kind : Kind
  bytes : Key .bytes
  next : Ptr .expected

structure Input where
  issues : Std.HashMap (Key .issue) Heads
  items : Std.HashMap (Key .expected) Item
  payloads : Std.HashMap (Key .bytes) (Array UInt8)

def rank : Kind → Nat
  | .token => 0
  | .label => 1
  | .endOfInput => 2

private def spelling (r : Input) (owner : RegionRef) (item : Item) : Option (Array UInt8) := do
  guard (item.bytes.owner == owner)
  r.payloads[item.bytes]?

-- A kind difference ends the comparison before reading either spelling.
def earlier (r : Input) (left right : Key .expected) : Option Bool := do
  let a ← r.items[left]?
  let b ← r.items[right]?
  if a.kind != b.kind then return rank a.kind < rank b.kind
  return before (← spelling r left.owner a).toList (← spelling r right.owner b).toList

def choose (r : Input) (head : Ptr .expected) (n : Nat) (previous : Option (Key .expected)) :
    Option (Option (Key .expected)) := do
  let mut cursor := head
  let mut best := none
  for _ in [:n] do
    let .present k := cursor | none
    let row ← r.items[k]?
    let after ← match previous with
      | none => pure true
      | some last => earlier r last k
    if after then
      match best with
      | none => best := some k
      | some selected => if ← earlier r k selected then best := some k
    cursor := row.next
  return best

def endText : Link .call := ⟨71⟩
def labelText : Link .call := ⟨72⟩
def openQuote : Link .call := ⟨73⟩
def closeQuote : Link .call := ⟨74⟩
def exhaustedLF : Link .call := ⟨75⟩
def separator : Link .call := ⟨76⟩
def finalLF : Link .call := ⟨77⟩

def sites :=
  { Escape.sites with
    calls := Escape.sites.calls
      |>.insert endText Decimal.stringAppend
      |>.insert labelText Decimal.stringAppend
      |>.insert openQuote Decimal.stringAppend
      |>.insert closeQuote Decimal.stringAppend
      |>.insert exhaustedLF Decimal.stringAppend
      |>.insert separator Decimal.stringAppend
      |>.insert finalLF Decimal.stringAppend }

-- The separator belongs to render_expected. Each render_item below
-- runs in a fresh activation, on the same builder.
def deliver (r : Input) (g : Escape.Sites) (ops : Visible.SpanOps) (refuse : Decimal.Refusal)
    (out : RecordSelection) (frame : ActivationRef) (ordinal : Nat)
    (k : Key .expected) (s : Escape.State) : Option Excerpt.Outcome := do
  let text := if ordinal == 0 then "  expected " else " or "
  let sep ← Excerpt.afterWalk g refuse out ⟨frame, separator⟩ text (.done s)
  let .done started := sep | return sep
  let row ← r.items[k]?
  let item : ActivationRef := ⟨started.builder.next⟩
  let append := fun site => Excerpt.afterWalk g refuse out ⟨item, site⟩
  let ready := Excerpt.Outcome.done { started with builder.next := started.builder.next + 1 }
  if row.kind == .endOfInput then return ← append endText "end of input" ready
  let labelled ← if row.kind == .label then append labelText "label " ready else pure ready
  let opened ← append openQuote "\"" labelled
  let .done prior := opened | return opened
  let bytes ← spelling r k.owner row
  let rendered ← Excerpt.start g ops refuse out bytes 0 bytes.size prior.builder
  Excerpt.afterWalk g refuse out ⟨item, closeQuote⟩ "\"" rendered

structure Observation where
  count : Nat
  delivered : List (Key .expected)
  result : Excerpt.Outcome

-- The last delivered key is previous. A failed item cannot select
-- the next separator or either LF. No item at all means no LF.
def scan (r : Input) (g : Escape.Sites) (ops : Visible.SpanOps) (refuse : Decimal.Refusal)
    (out : RecordSelection) (frame : ActivationRef) (head : Ptr .expected) (n : Nat) :
    Nat → List (Key .expected) → Escape.State → Option Observation
  | 0, done, s => do
    if n == 0 then return ⟨n, done, .done s⟩
    return ⟨n, done, ← Excerpt.afterWalk g refuse out ⟨frame, finalLF⟩ "\n" (.done s)⟩
  | left + 1, done, s => do
    let some k ← choose r head n done.getLast? |
      return ⟨n, done, ← Excerpt.afterWalk g refuse out ⟨frame, exhaustedLF⟩ "\n" (.done s)⟩
    let result ← deliver r g ops refuse out frame done.length k s
    let .done next := result | return ⟨n, done, result⟩
    scan r g ops refuse out frame head n left (done ++ [k]) next

def run (r : Input) (entry : Unexpected.Observation) (ops : Visible.SpanOps)
    (refuse : Decimal.Refusal) (g := sites) : Option Observation := do
  let .toExpected (.present out .writable) (.present (.managed p issue) .readOnly) :=
    entry.exit | none
  let heads ← r.issues[(⟨p, issue⟩ : Key .issue)]?
  let n ← countLinks (fun k => (r.items[k]?).map Item.next) p r.items.size heads.expected
  let s := entry.lastWalk
  scan r g ops refuse out ⟨s.builder.next⟩ heads.expected n n []
    { s with builder.next := s.builder.next + 1 }

-- Kind priority does not require a spelling or even its length.
theorem rankFirst (r : Input) (left right : Key .expected) (a b : Item)
    (l : r.items[left]? = some a) (h : r.items[right]? = some b)
    (different : a.kind != b.kind) :
    earlier r left right = some (decide (rank a.kind < rank b.kind)) := by
  simp [earlier, l, h, different]

-- The same early stop applies to a separator, a quoted escape or the
-- EndOfInput literal. Preserve the prefix and leave previous unchanged.
theorem stopAtItem (r : Input) (g : Escape.Sites) (ops : Visible.SpanOps)
    (refuse : Decimal.Refusal) (out : RecordSelection) (frame : ActivationRef)
    (head : Ptr .expected) (n rest : Nat) (done : List (Key .expected))
    (s prior : Escape.State) (k : Key .expected) (a : Decimal.Attempt)
    (selected : choose r head n done.getLast? = some (some k))
    (failed : deliver r g ops refuse out frame done.length k s = some (.refused prior a)) :
    scan r g ops refuse out frame head n (rest + 1) done s =
      some ⟨n, done, .refused prior a⟩ := by
  simp [scan, selected, failed]

private def p : RegionRef := ⟨1⟩
private def issue : Key .issue := ⟨p, ⟨9⟩⟩

-- The last expectation recorded is the first link. In Report:20–25
-- EndOfInput precedes the label in the chain.
private def detail : Input := {
  issues := { (issue, ⟨.absent p, .present ⟨p, ⟨10⟩⟩⟩) }
  items := {
    (⟨p, ⟨10⟩⟩, ⟨.token, ⟨p, ⟨20⟩⟩, .present ⟨p, ⟨11⟩⟩⟩),
    (⟨p, ⟨11⟩⟩, ⟨.token, ⟨p, ⟨21⟩⟩, .present ⟨p, ⟨12⟩⟩⟩),
    (⟨p, ⟨12⟩⟩, ⟨.endOfInput, ⟨p, ⟨22⟩⟩, .present ⟨p, ⟨13⟩⟩⟩),
    (⟨p, ⟨13⟩⟩, ⟨.label, ⟨p, ⟨23⟩⟩, .absent p⟩) }
  payloads := {
    (⟨p, ⟨20⟩⟩, "a".toUTF8.data), (⟨p, ⟨21⟩⟩, "z".toUTF8.data),
    (⟨p, ⟨22⟩⟩, #[]), (⟨p, ⟨23⟩⟩, "value".toUTF8.data) } }

private def reversed : Input := {
  detail with
  issues := { (issue, ⟨.absent p, .present ⟨p, ⟨11⟩⟩⟩) }
  items := detail.items
    |>.insert ⟨p, ⟨11⟩⟩ ⟨.token, ⟨p, ⟨21⟩⟩, .present ⟨p, ⟨10⟩⟩⟩
    |>.insert ⟨p, ⟨10⟩⟩ ⟨.token, ⟨p, ⟨20⟩⟩, .present ⟨p, ⟨12⟩⟩⟩ }

-- Report:15–18. Different nodes and different bytes targets, same label.
private def repeated : Input := {
  issues := { (issue, ⟨.absent p, .present ⟨p, ⟨14⟩⟩⟩) }
  items := {
    (⟨p, ⟨14⟩⟩, ⟨.label, ⟨p, ⟨24⟩⟩, .present ⟨p, ⟨15⟩⟩⟩),
    (⟨p, ⟨15⟩⟩, ⟨.label, ⟨p, ⟨25⟩⟩, .absent p⟩) }
  payloads := { (⟨p, ⟨24⟩⟩, "name".toUTF8.data), (⟨p, ⟨25⟩⟩, "name".toUTF8.data) } }

private def twoKinds : Input :=
  { repeated with items := repeated.items.insert ⟨p, ⟨15⟩⟩ ⟨.token, ⟨p, ⟨25⟩⟩, .absent p⟩ }

private def allow : Decimal.Refusal := fun _ _ => false
private def visit (r : Input) (v := Render.detail) (kind := Unexpected.Kind.bytes)
    (refuse := allow) (g := sites) (ops := CustomOutput.spans) : Option Observation := do
  let .present (.managed region key) .readOnly := v.finding | none
  let heads ← r.issues[(⟨region, key⟩ : Key .issue)]?
  let entry ← Unexpected.run v ⟨heads.custom.customLoan, kind⟩ ⟨"", [], 100⟩ allow
  run r entry ops refuse g

private def delivered (result : Option Observation) :
    Option (Nat × List Nat × String × Link .call) := do
  let some ⟨n, items, .done s⟩ := result | none
  return (n, items.map (·.target.index), s.builder.content, (← s.builder.completed.getLast?).caller.site)

private def beforeItems :=
  "2:10: error\n  界🚀AB\\t\\x00\\xFF\\xC2\\x80\\\\\\\"\\xE2\\x82\\r\n  unexpected \"\\t\\x00\\xFF\"\n"
private def complete := beforeItems ++ "  expected \"a\" or \"z\" or label \"value\" or end of input\n"
private def first := "1:1: error\n  ?\n  unexpected \"?\"\n"

#guard delivered (visit detail) == some (4, [10,11,13,12], complete, finalLF)
#guard delivered (visit reversed) == delivered (visit detail)
#guard delivered (visit repeated Render.firstLine) ==
  some (2, [14], first ++ "  expected label \"name\"\n", exhaustedLF)
#guard delivered (visit twoKinds Render.firstLine) ==
  some (2, [15,14], first ++ "  expected \"name\" or label \"name\"\n", finalLF)

-- A cleared head suppresses the entire line even when old rows remain.
private def cleared : Input := { detail with issues := { (issue, ⟨.absent p, .absent p⟩) } }
private def eof := { Render.firstLine with first := 22, stop := 22, activation := ⟨10⟩ }
#guard delivered (visit cleared eof .atEnd allow Escape.sites) ==
  some (0, [], "3:1: error\n  \n  unexpected end of input\n", Unexpected.endOfInput)

-- Both exits append the same byte, but exactly one site is reached.
private def noLF :=
  { sites with calls := (sites.calls.erase exhaustedLF).erase finalLF }
private def deny (site : Link .call) : Decimal.Refusal := fun _ a => a.caller.site == site

private def stopped (result : Option Observation) :
    Option (List Nat × String × Link .call × String) := do
  let some ⟨_, items, .refused s a⟩ := result | none
  return (items.map (·.target.index), s.builder.content, a.caller.site, ← a.bytes)

#guard stopped (visit repeated Render.firstLine .bytes (deny exhaustedLF)) ==
  some ([14], first ++ "  expected label \"name\"", exhaustedLF, "\n")
#guard stopped (visit detail Render.detail .bytes (deny finalLF)) ==
  some ([10,11,13,12], (complete.dropEnd 1).toString, finalLF, "\n")

-- The first separator succeeded. Refusing the first closing quote
-- cannot record that token or reach the next separator.
#guard stopped (visit detail Render.detail .bytes (deny closeQuote) noLF) ==
  some ([], beforeItems ++ "  expected \"a", closeQuote, "\"")

-- The third selected item is interrupted while copying the l of value.
-- Keep the first two items, the separator, label and earlier bytes.
private def stopInLabel := { CustomOutput.spans with refuse := fun lo _ => lo == 2 }
#guard match visit detail Render.detail .bytes allow noLF stopInLabel with
  | some ⟨4, done, .spanRefused s 2 3⟩ =>
    done.map (·.target.index) == [10,11] && s.cursor == 2 &&
      s.builder.content == beforeItems ++ "  expected \"a\" or \"z\" or label \"va"
  | _ => false

#eval [visit detail, visit repeated Render.firstLine, visit cleared eof .atEnd].map
  fun result => (delivered result).map fun (n, keys, bytes, site) => (n, keys, bytes, site.index)

end CoDIR.Core.Position.Diagnostic.Expected
