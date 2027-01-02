import Escape

/- The first append_visible_bytes in render_diagnostic, followed by
   the caller's newline. Only the validation results are supplied for
   deciding what to escape. See Core.md for the append boundary. -/
namespace CoDIR.Core.Position.Excerpt

def newline : Link .call := ⟨65⟩
def sites := { Escape.sites with calls := Escape.sites.calls.insert newline Decimal.stringAppend }

open Escape (State)

inductive Outcome where
  | done (s : State)
  | refused (s : State) (attempt : Decimal.Attempt)
  | spanRefused (s : State) (first past : Nat)

-- Each escape receives the existing builder. The next activation and
-- the previous calls survive even when adjacent escapes use the same sites.
def walk (g : Escape.Sites) (ops : Visible.SpanOps) (refuse : Decimal.Refusal)
    (out : RecordSelection) (bytes : Array UInt8) (past : Nat) : List Nat → State → Option Outcome
  | [], s => some (.done s)
  | i :: rest, s => do
    match ← Visible.select Visible.sites ops bytes past i s.visible with
    | .finished (.departed _ lo hi) => return .spanRefused s lo hi
    | .finished (.done next) =>
      walk g ops refuse out bytes past rest
        ⟨next.cursor, next.events, { s.builder with content := next.content }⟩
    | .escape prior byte =>
      let result ← Escape.render g refuse out byte s.builder
      match ← Escape.resume i prior byte result with
      | .interrupted state a => return .refused state a
      | .returned state => walk g ops refuse out bytes past rest state

-- A fresh cursor for each invocation, even on the same builder and source.
def start (g : Escape.Sites) (ops : Visible.SpanOps) (refuse : Decimal.Refusal)
    (out : RecordSelection) (bytes : Array UInt8) (lo hi : Nat) (builder : Decimal.State) : Option Outcome :=
  walk g ops refuse out bytes hi (List.range' lo (hi - lo)) ⟨lo, [], builder⟩

-- Both visible ranges have a separate literal append on normal return.
def afterWalk (g : Escape.Sites) (refuse : Decimal.Refusal) (out : RecordSelection)
    (caller : Caller) (text : String) (result : Outcome) : Option Outcome := do
  let .done s := result | return result
  let a : Decimal.Attempt := ⟨caller, out, .literal text⟩
  match ← Decimal.write g.calls refuse s.builder a with
  | .refused prior attempt => return .refused { s with builder := prior } attempt
  | .done built => return .done { s with builder := built }

def finish (g : Escape.Sites) (refuse : Decimal.Refusal) (out : RecordSelection)
    (caller : ActivationRef) := afterWalk g refuse out ⟨caller, newline⟩ "\n"

def throughLF (v : Render.Visit) (initial : Decimal.State) (refuse : Decimal.Refusal)
    (g : Escape.Sites) (ops : Visible.SpanOps) (src := Visible.reportInput) :
    Option (Outcome × List ScalarDelivery) := do
  let (lo, hi, builder, writes) ← Visible.entry v initial src
  let .present out .writable := v.output | none
  let result ← start g ops refuse out src.bytes lo hi builder
  return (← finish g refuse out v.activation result, writes)

def run (v : Render.Visit) (initial : Decimal.State) (refuse : Decimal.Refusal)
    (g := sites) (ops := Visible.supplied.toSpanOps) : Option Outcome :=
  (throughLF v initial refuse g ops).map Prod.fst

-- A failed escape rules out both later visits and the caller's closing
-- literal, regardless of the suffix or the target at the append site.
theorem stopAtEscape (g : Escape.Sites) (ops : Visible.SpanOps) (refuse : Decimal.Refusal)
    (out : RecordSelection) (caller : Caller) (text : String)
    (bytes : Array UInt8) (past i : Nat) (rest : List Nat)
    (s : State) (prior : Visible.State) (byte : UInt8) (builder : Decimal.State)
    (a : Decimal.Attempt)
    (selected : Visible.select Visible.sites ops bytes past i s.visible =
      some (.escape prior byte))
    (failed : Escape.render g refuse out byte s.builder = some (.refused builder a)) :
    (walk g ops refuse out bytes past (i :: rest) s).bind (afterWalk g refuse out caller text) =
      some (.refused ⟨prior.cursor, prior.events, builder⟩ a) := by
  simp [walk, selected, failed, Escape.pending, afterWalk]

theorem newlineDecision (refuse : Decimal.Refusal) (out : RecordSelection)
    (caller : ActivationRef) (s : State) :
    let a : Decimal.Attempt := ⟨⟨caller, newline⟩, out, .literal "\n"⟩
    finish sites refuse out caller (.done s) =
      if refuse s.builder a then some (.refused s a)
      else some (.done { s with builder := { s.builder with
        content := s.builder.content ++ "\n", completed := s.builder.completed ++ [a] } }) := by
  have same : (context == context) = true := rfl
  simp [finish, afterWalk, Decimal.write, sites, Decimal.stringAppend, Decimal.Attempt.bytes, same, guard]
  split <;> rfl

private def fresh : Decimal.State := ⟨"", [], 100⟩
private def allow : Decimal.Refusal := fun _ _ => false
private def stopAt (n : Nat) : Decimal.Refusal := fun s _ => s.content.utf8ByteSize == n

-- Report.cod:66, before and after the final LF. Count bytes in this
-- diagnostic, starting with an empty builder.
private def beforeE2 := "2:10: error\n  界🚀AB\\t\\x00\\xFF\\xC2\\x80\\\\\\\""
private def beforeLF := beforeE2 ++ "\\xE2\\x82\\r"

private def sameBuilder (a : Decimal.Attempt) : Bool :=
  match a.receiver with
  | .managed ⟨1⟩ ⟨8⟩ => true
  | _ => false

-- Six hex escapes use twelve separate one-byte slices. The final
-- append belongs to render_diagnostic, outside the loop.
#guard match run Render.detail fresh allow with
  | some (.done s) =>
    let calls := s.builder.completed
    let digits := (calls.filter fun a => a.caller.site == Decimal.hexAppend).map
      (fun a => a.caller.activation)
    s.cursor == 21 && s.builder.content == beforeLF ++ "\n" &&
      calls.all sameBuilder && digits.length == 12 && digits.eraseDups.length == 12 &&
      calls.getLast?.any (fun a => a.caller.site == newline &&
        a.caller.activation == Render.detail.activation && a.bytes == some "\n")
  | _ => false

-- A missing LF site matters after success, even for the empty range.
#guard (run Render.detail fresh allow Escape.sites).isNone
#guard (run Render.eof fresh allow Escape.sites).isNone
#guard match run Render.eof { fresh with content := "界:" } allow with
  | some (.done s) => s.events.isEmpty && s.cursor == 22 && s.builder.content == "界:3:1: error\n  \n"
  | _ => false

private def refusedAt (n : Nat) (g := sites) : Option (Nat × String × String) := do
  let some (.refused s a) := run Render.detail fresh (stopAt n) g | none
  guard (sameBuilder a && s.builder.completed.all sameBuilder)
  guard (s.builder.completed.all fun prior => prior.caller.site != newline)
  if a.caller.site == newline then
    guard (s.events.getLast? == some (.escaped 20 13))
  else
    guard (a.caller.site == Decimal.hexAppend && s.events.getLast? == some (.invalid 18 21))
  return (s.cursor, s.builder.content, ← a.bytes)

#guard refusedAt 55 == some (21, beforeLF, "\n")
#guard refusedAt 47 == some (18, beforeE2 ++ "\\x", "E")
#guard refusedAt 48 == some (18, beforeE2 ++ "\\xE", "2")
#guard refusedAt 48 Escape.sites == refusedAt 48

-- A validated span can depart before any escape or LF is attempted.
#guard match run Render.detail fresh allow Escape.sites Visible.stopAtRocket.toSpanOps with
  | some (.spanRefused s 5 9) => s.cursor == 5 && s.builder.content == "2:10: error\n  界"
  | _ => false

#eval (refusedAt 48, refusedAt 55)

end CoDIR.Core.Position.Excerpt
