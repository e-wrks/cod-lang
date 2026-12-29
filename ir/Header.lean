import Render
import Decimal

/- The caller at Diagnostics.cod:215–222. Here the two calls before
   the excerpt can depart. Render.run still supplies their success. -/
namespace CoDIR.Core.Position.Header

def headingSite : Link .call := ⟨50⟩

def sites : Decimal.Sites :=
  { Decimal.sites with calls := Decimal.sites.calls.insert headingSite Decimal.stringAppend }

-- A lookup can stop before output. A refused append leaves an attempted
-- call and no excerpt arguments. Only the last path reaches preparation.
inductive Outcome where
  | stopped (state : Decimal.State) (report : Render.Observation)
  | interrupted (state : Decimal.State) (writes : List ScalarDelivery) (attempt : Decimal.Attempt)
  | excerpt (state : Decimal.State) (writes : List ScalarDelivery) (entry : Render.Exit)

private def request (v : Render.Visit) (out : RecordSelection) : Decimal.Attempt :=
  ⟨⟨v.activation, headingSite⟩, out, .literal Render.heading⟩

def afterPosition (g : Render.Sites) (decimalSites : Decimal.Sites) (refuse : Decimal.Refusal)
    (v : Render.Visit) (writes : List ScalarDelivery) (result : Decimal.Outcome) :
    Option Outcome := do
  match result with
  | .refused s a => return .interrupted s writes a
  | .done s =>
    let .present out .writable := v.output | none
    match ← Decimal.write decimalSites.calls refuse s (request v out) with
    | .refused prior a => return .interrupted prior writes a
    | .done printed => return .excerpt printed writes (← Render.excerpt g v writes)

def run (g : Render.Sites) (calls : Decimal.Sites) (refuse : Decimal.Refusal)
    (v : Render.Visit) (initial : Decimal.State) (inner := original) : Option Outcome := do
  match ← Render.lookup v inner with
  | .stop report => return .stopped initial report
  | .ready writes =>
    let position ← Decimal.render calls refuse v.output (.present (Render.point v) .readOnly)
      writes initial
    afterPosition g calls refuse v writes position

-- Starting at the actual lookup handoff, a departure inside a decimal
-- call skips even the header. Its own completed digits stay visible.
theorem interruptedPosition (g : Render.Sites) (calls : Decimal.Sites) (refuse : Decimal.Refusal)
    (v : Render.Visit) (initial s : Decimal.State) (writes : List ScalarDelivery) (a : Decimal.Attempt)
    (ready : Render.lookup v = some (.ready writes))
    (failed : Decimal.render calls refuse v.output (.present (Render.point v) .readOnly)
      writes initial = some (.refused s a)) :
    run g calls refuse v initial = some (.interrupted s writes a) := by
  simp [run, ready, failed, afterPosition]

-- The only path to argument preparation crosses a successful whole
-- header append on the caller's builder, even if the index will fail.
theorem headerDecision (g : Render.Sites) (refuse : Decimal.Refusal)
    (v : Render.Visit) (writes : List ScalarDelivery) (s : Decimal.State)
    (out : RecordSelection) (target : v.output = .present out .writable) :
    let a := request v out
    afterPosition g sites refuse v writes (.done s) =
      if refuse s a then some (.interrupted s writes a)
      else (Render.excerpt g v writes).map fun entry =>
        .excerpt { s with content := s.content ++ ": error\n  ", completed := s.completed ++ [a] }
          writes entry := by
  have same : (context == context) = true := rfl
  cases h : refuse s (request v out) <;>
    simp [request, Render.heading] at h <;>
    simp [afterPosition, target, Decimal.write, sites, request, Decimal.Attempt.bytes,
      Decimal.stringAppend, same, guard, Render.heading, h]
  cases Render.excerpt g v writes <;> rfl

-- The detail builder starts empty. For the separate project controls,
-- supply the completed filename and colon as the builder's initial bytes.
private def fresh : Decimal.State := ⟨"", [], 100⟩
private def existing : Decimal.State := ⟨"界:", [], 100⟩
private def allow : Decimal.Refusal := fun _ _ => false
private def noHeader : Decimal.Refusal := fun _ a => a.caller.site == headingSite

private def onBuilder (v : Render.Visit) (a : Decimal.Attempt) : Bool :=
  match v.output, a.receiver with
  | .present (.managed r x) .writable, .managed s y => r == s && x == y
  | _, _ => false

private def ready (v : Render.Visit) (initial : Decimal.State) : Option (String × Int × Int) := do
  let some (.excerpt s _ (.enterVisible args)) := run Render.sites sites allow v initial | none
  guard (s.completed.all (onBuilder v))
  let (lo, hi) ← Render.rangeOf v 115 args
  return (s.content, lo, hi)

#guard ready Render.detail fresh == some ("2:10: error\n  ", 2, 21)
#guard ready Render.eof existing == some ("界:3:1: error\n  ", 22, 22)

-- Refuse the final zero. Even a missing header target cannot interfere.
private def noZero : Decimal.Refusal := fun s _ => s.content == "2:1"
private def missing := { sites with calls := sites.calls.erase headingSite }
private def stoppedAtZero (calls : Decimal.Sites) : Bool :=
  match run Render.sites calls noZero Render.detail fresh with
  | some (.interrupted s [_, _, .write (.lexical ⟨8⟩ ⟨73⟩) (.integer (.nominal t) 21)] a) =>
    s.content == "2:1" && s.completed.all (onBuilder Render.detail) &&
    onBuilder Render.detail a && a.caller.site == Decimal.appendDigit &&
    a.bytes == some "0" && t == offset
  | _ => false
#guard stoppedAtZero sites
#guard stoppedAtZero missing
#guard (run Render.sites missing allow Render.detail fresh).isNone

-- One edit uses the one-based line number as the subscript. The same
-- bad edge is skipped on refusal and reached on ordinary completion.
#guard match run Render.wrongLine sites noHeader Render.eof existing with
  | some (.interrupted s _ a) =>
    s.content == "界:3:1" && s.completed.all (onBuilder Render.eof) &&
    onBuilder Render.eof a && a.caller.activation == Render.eof.activation &&
    a.caller.site == headingSite && a.bytes == some ": error\n  "
  | _ => false
#guard match run Render.wrongLine sites allow Render.eof existing with
  | some (.excerpt s _ (.bounds 3 3
      [(⟨115⟩, .borrow (.present (.managed ⟨2⟩ ⟨10⟩) .writable)),
       (⟨116⟩, .borrow (.present (.lexical ⟨7⟩ ⟨1⟩) .readOnly))])) =>
    s.content == "界:3:1: error\n  " && s.completed.all (onBuilder Render.eof)
  | _ => false

-- Last lookup check fails after the two point writes. No append,
-- including the first decimal digit, should be attempted.
#guard match run Render.sites sites (fun _ _ => true)
    { Render.client with table := #[0, 2, 23] } existing with
  | some (.stopped s ⟨_, _, some [_, _], .refused⟩) =>
    s.content == "界:" && s.completed.isEmpty
  | _ => false

#eval (ready Render.detail fresh, ready Render.eof existing)

end CoDIR.Core.Position.Header
