import Linked

/- The client portion of Project.render_finding after retention. The
   successful header and the primitive span outcomes are supplied as
   in Visible. The source and the copied payloads now live in S. -/
namespace CoDIR.Core.Position.Diagnostic.Details

-- Use the revision's selected array at both call sites. The output
-- already holds the filename and colon. No parse run is available.
def render (read : Location.Read) (texts : List Kept.Text) (store : Kept.Store)
    (f : Kept.Finding) (prior : Decimal.State) (ops := CustomOutput.spans) :
    Option Excerpt.Outcome := do
  let v ← Linked.primary read texts store f Linked.writer ⟨prior.next⟩
  let .present (.managed s t) .readOnly := v.input | none
  let bytes ← store.payloads[(⟨s, t⟩ : Key .bytes)]?
  let h ← store.issues[f.issue]?
  let fields : Unexpected.Fields := ⟨h.heads.custom.customLoan, h.kind⟩
  let entry ← Unexpected.run v fields { prior with next := prior.next + 1 } Linked.allow
    (ops := ops) (src := ⟨.managed s t, bytes⟩)
  let input : Expected.Input := ⟨{ (f.issue, h.heads) }, store.items, store.payloads⟩
  Working.deliver input store.messages entry ops Linked.allow

-- From the actual first walk to the end of the client detail. No
-- assumption on either list, the tag or even the next append site.
theorem beforeLists (v : Render.Visit) (initial heading : Decimal.State)
    (src : Visible.Input) (out : RecordSelection) (lo hi first past : Nat)
    (writes : List ScalarDelivery) (s : Escape.State) (fields : Unexpected.Fields)
    (items : Expected.Input) (messages : Std.HashMap (Key .custom) Message)
    (ops : Visible.SpanOps) (refuse : Decimal.Refusal) (calls : Escape.Sites)
    (ready : Visible.entry v initial src = some (lo, hi, heading, writes))
    (writer : v.output = .present out .writable)
    (stop : Excerpt.start calls ops refuse out src.bytes lo hi heading =
      some (.spanRefused s first past)) :
    (do
      let entry ← Unexpected.run v fields initial refuse calls (ops := ops) (src := src)
      Working.deliver items messages entry ops refuse) =
      some (.spanRefused s first past) := by
  simp [Unexpected.run, Excerpt.throughLF, ready, writer, stop, Excerpt.finish,
    Excerpt.afterWalk, Unexpected.afterLF, Working.deliver]

private def client :=
  "using \"./Grammar.cod\" Grammar as P { @active }\n\n" ++
  "export proc bad() -> UInt64 { return P :: @active.run.cuts }\n"

-- Both source targets are present. Redirect only the revision edge,
-- preserving the 109-byte length, all starts and both issue sites.
private def source (n : Nat) : Key .bytes := ⟨Linked.read.region, ⟨n⟩⟩
private def other := client.replace "Grammar.cod" "界xxxx.cod"
private def both := { Linked.read with sizes := (⟨64⟩, 109) :: Linked.read.sizes }
private def changed := { both with edges := (Linked.redirect ⟨2⟩ ⟨42⟩ ⟨64⟩).edges }

private def visit (read : Location.Read) (second := false) (ops := CustomOutput.spans) := do
  let (a, b, store) ← Kept.pair
  let arrays := store.payloads.insert (source 60) client.toUTF8.data
  let s := { store with payloads := arrays.insert (source 64) other.toUTF8.data }
  render read Kept.reached s (if second then b else a) ⟨"Private.cod:", [], 20⟩ ops

private def completed (result : Option Excerpt.Outcome) : Option String := do
  let .done s ← result | none
  return s.builder.content

private def beforeName := "Private.cod:1:38: error\n  using \\\"./"
private def suffix := ".cod\\\" Grammar as P { @active }\n  " ++ Saved.firstMessage ++ "\n"
#guard completed (visit both) == some (beforeName ++ "Grammar" ++ suffix)
#guard completed (visit changed) == some (beforeName ++ "界xxxx" ++ suffix)
#guard completed (visit both true) == some ("Private.cod:3:43: error\n  " ++
  "export proc bad() -> UInt64 { return P :: @active.run.cuts }\n  " ++ Saved.secondMessage ++ "\n")

-- An identical array at the right target number in another region
-- cannot supply the missing client bytes.
#guard (do
  let (a, _, store) ← Kept.pair
  let foreign : Key .bytes := ⟨⟨8⟩, ⟨60⟩⟩
  let arrays := store.payloads.insert foreign client.toUTF8.data
  render both Kept.reached { store with payloads := arrays } a ⟨"Private.cod:", [], 20⟩).isNone

-- A refused three-byte append stops before the LF and the custom line.
#guard match visit changed false { CustomOutput.spans with refuse := fun i j => i == 9 && j == 12 } with
  | some (.spanRefused s 9 12) => s.cursor == 9 && s.builder.content == beforeName
  | _ => false

-- Relative.cod has no custom message. Only the path inside the
-- quotes is unexpected. Its label comes from the retained list.
private def relative : Option Excerpt.Outcome := do
  let r ← Saved.initial ⟨3⟩
  let work := Working.expect (Working.reset r.work 54 33 15) .label "module path"
  let (run, [k]) ← Saved.finish (Saved.register { r with work }) .consumedSuccess [0] | none
  let s := Linked.read.region
  let text : Kept.Text := ⟨⟨s, ⟨1⟩⟩, ⟨s, ⟨2⟩⟩, .project, "Relative.cod", []⟩
  let (f, store) ← Kept.keep { owner := s, next := 10 } [text] text run k.loan
  let read : Location.Read := ⟨s, [((⟨2⟩, ⟨42⟩), ⟨60⟩), ((⟨2⟩, ⟨43⟩), ⟨61⟩)],
    [(⟨60⟩, 54)], [(⟨61⟩, #[0,26,54])]⟩
  let code := "using \"cod/operators\" (+)\nusing \"./cod/operators\" (+)\n"
  let arrays := store.payloads.insert (source 60) code.toUTF8.data
  render read [text] { store with payloads := arrays } f ⟨"Relative.cod:", [], 20⟩

#guard completed relative == some ("Relative.cod:2:8: error\n  using \\\"./cod/operators\\\" (+)\n" ++
  "  unexpected \"./cod/operators\"\n  expected label \"module path\"\n")

#eval completed (visit both)
#eval completed relative
end CoDIR.Core.Position.Diagnostic.Details
