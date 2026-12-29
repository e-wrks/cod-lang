import Visible

/- One invocation of escape_byte in the diagnostic excerpt.
   Earlier escapes can use the whole responses in Visible.lean. -/
namespace CoDIR.Core.Position.Escape

def tab : Link .call := ⟨56⟩
def lf : Link .call := ⟨57⟩
def cr : Link .call := ⟨58⟩
def quote : Link .call := ⟨59⟩
def slash : Link .call := ⟨60⟩
def hexStart : Link .call := ⟨61⟩
def quotient : Link .call := ⟨62⟩
def remainder : Link .call := ⟨63⟩

structure Sites where
  high : Source
  low : Source
  alphabet : Source
  calls : Std.HashMap (Link .call) PreparedTarget

def sites : Sites :=
  { high := .result quotient, low := .result remainder
    alphabet := .literal (.text (.nominal string) Decimal.hexDigits)
    calls := (∅ : Std.HashMap (Link .call) PreparedTarget)
      |>.insert tab Decimal.stringAppend |>.insert lf Decimal.stringAppend
      |>.insert cr Decimal.stringAppend |>.insert quote Decimal.stringAppend
      |>.insert slash Decimal.stringAppend |>.insert hexStart Decimal.stringAppend
      |>.insert Decimal.hexAppend Decimal.stringAppend }

-- Both calls use the same append_hex_digit method. Each prepares
-- its own one-byte String from the selected input.
private def hex (g : Sites) (refuse : Decimal.Refusal) (out : RecordSelection)
    (value : Nat) (operand : Source) (s : Decimal.State) : Option Decimal.Outcome := do
  let .result op := operand | none
  guard (op == quotient || op == remainder)
  let digit := if op == quotient then value / 16 else value % 16
  let .literal (.text (.nominal ty) alphabet) := g.alphabet | none
  guard (ty == string)
  let frame : ActivationRef := ⟨s.next⟩
  let piece := Decimal.Piece.localSlice ⟨frame, Decimal.hexSlice⟩ alphabet digit (digit + 1)
  Decimal.write g.calls refuse { s with next := s.next + 1 } ⟨⟨frame, Decimal.hexAppend⟩, out, piece⟩

def render (g : Sites) (refuse : Decimal.Refusal) (out : RecordSelection) (b : UInt8)
    (s : Decimal.State) : Option Decimal.Outcome := do
  let literal := fun site text => Decimal.write g.calls refuse { s with next := s.next + 1 }
    ⟨⟨⟨s.next⟩, site⟩, out, .literal text⟩
  if b == 9 then return ← literal tab "\\t"
  if b == 10 then return ← literal lf "\\n"
  if b == 13 then return ← literal cr "\\r"
  if b == 34 then return ← literal quote "\\\""
  if b == 92 then return ← literal slash "\\\\"
  let value := b.toNat
  match ← literal hexStart "\\x" with
  | .refused prior a => return .refused prior a
  | .done started =>
    match ← hex g refuse out value g.high started with
    | .refused prior a => return .refused prior a
    | .done high => hex g refuse out value g.low high

-- One builder throughout. The event list records the validated spans
-- too. Only String appends produce Decimal.Attempt records.
structure State where
  cursor : Nat
  events : List Visible.Event
  builder : Decimal.State

def State.visible (s : State) : Visible.State := ⟨s.cursor, s.builder.content, s.events⟩

inductive Receipt where
  | returned (state : State)
  | interrupted (state : State) (attempt : Decimal.Attempt)

def resume (i : Nat) (prior : Visible.State) (b : UInt8) (result : Decimal.Outcome) :
    Option Receipt := do
  match result with
  | .refused s a => return .interrupted ⟨prior.cursor, prior.events, s⟩ a
  | .done s =>
    let .done next ← Visible.afterEscape Visible.sites i prior b s.content | none
    return .returned ⟨next.cursor, next.events, s⟩

-- Use the actual excerpt range to reach one pending escape. Keep the
-- earlier bytes and events. Count only calls inside this escape.
def atByte (i : Nat) (g := sites) (refuse : Decimal.Refusal := fun _ _ => false) :
    Option Receipt := do
  let v := Render.detail
  let (lo, hi, builder, _) ← Visible.entry v ⟨"", [], 100⟩
  guard (lo ≤ i && i < hi)
  let .present out .writable := v.output | none
  let .done before ← Visible.walk Visible.sites Visible.supplied Visible.report hi
    (List.range' lo (i - lo)) ⟨lo, builder.content, []⟩ | none
  let .escape prior b ←
    Visible.select Visible.sites Visible.supplied.toSpanOps Visible.report hi i before | none
  let result ← render g refuse out b ⟨prior.content, [], builder.next⟩
  resume i prior b result

-- No successful escape event or cursor change on a refused append,
-- even when the builder already contains part of this escape.
theorem pending (i : Nat) (prior : Visible.State) (b : UInt8)
    (s : Decimal.State) (a : Decimal.Attempt) :
    resume i prior b (.refused s a) =
      some (.interrupted ⟨prior.cursor, prior.events, s⟩ a) := rfl

-- A tab returns directly from the literal call. No assumption on the
-- hex operands or the availability of any other append site.
theorem shortTab (g : Sites) (refuse : Decimal.Refusal) (out : RecordSelection)
    (s : Decimal.State) :
    render g refuse out 9 s = Decimal.write g.calls refuse { s with next := s.next + 1 }
      ⟨⟨⟨s.next⟩, tab⟩, out, .literal "\\t"⟩ := by
  simp [render]

-- The two failure points are counted from the start of this escape.
private def stopAfter (n : Nat) : Decimal.Refusal := fun s _ => s.completed.length == n

private def swapped := { sites with high := sites.low, low := sites.high }
private def decimalTable :=
  { sites with alphabet := .literal (.text (.nominal string) Decimal.decimalDigits) }

private def finished (i : Nat) (g := sites) : Option (Nat × String) := do
  let some (.returned s) := atByte i g | none
  guard (s.builder.completed.all fun a => match a.receiver with
    | .managed ⟨1⟩ ⟨8⟩ => true
    | _ => false)
  return (s.cursor, s.builder.content)

-- Project only the bytes committed before refusal and the piece that
-- was refused. Keep the caller's earlier content arbitrary.
private def refused (result : Option Decimal.Outcome) : Option (String × String) := do
  let some (.refused s a) := result | none
  return (s.content, ← a.bytes)

theorem partialHex (out : RecordSelection) (earlier : String) (fresh : Nat) :
    let initial : Decimal.State := ⟨earlier, [], fresh⟩
    refused (render sites (stopAfter 1) out 226 initial) = some (earlier ++ "\\x", "E") ∧
    refused (render sites (stopAfter 2) out 226 initial) = some (earlier ++ "\\x" ++ "E", "2") := by
  have same : (context == context) = true := rfl
  have self (a : ActivationRef) : (a == a) = true := by
    change (a.index == a.index) = true
    simp
  simp only [refused, render, hex, Decimal.write, sites, Std.HashMap.getElem?_insert]
  simp [Decimal.Attempt.bytes, stopAfter, self,
    Decimal.stringAppend, Decimal.hexDigits, guard, same, quotient, remainder, hexStart, Decimal.hexAppend,
    Decimal.slice, Decimal.hexSlice]

private def throughFF := "2:10: error\n  界🚀AB\\t\\x00\\xFF"
private def throughQuote := throughFF ++ "\\xC2\\x80\\\\\\\""

-- Each check focuses on one byte with the same earlier successful calls.
#guard finished 11 == some (12, "2:10: error\n  界🚀AB\\t")
#guard finished 12 == some (13, "2:10: error\n  界🚀AB\\t\\x00")
#guard finished 13 == some (14, throughFF)
#guard finished 14 == some (15, throughFF ++ "\\xC2")
#guard finished 16 == some (17, throughFF ++ "\\xC2\\x80\\\\")
#guard finished 17 == some (18, throughQuote)
#guard finished 18 == some (19, throughQuote ++ "\\xE2")
#guard finished 20 == some (21, throughQuote ++ "\\xE2\\x82\\r")

#guard finished 12 swapped == finished 12
#guard finished 13 swapped == finished 13
#guard finished 14 swapped == some (15, throughFF ++ "\\x2C")
#guard finished 18 swapped == some (19, throughQuote ++ "\\x2E")
#guard (atByte 12 decimalTable).isNone
#guard (Decimal.Attempt.bytes ⟨⟨⟨100⟩, Decimal.hexAppend⟩, .managed ⟨1⟩ ⟨8⟩,
  .localSlice ⟨⟨100⟩, Decimal.slice⟩ Decimal.decimalDigits 0 1⟩).isNone

-- Even equal digits come from two fresh invocations of the same site.
#guard match atByte 13 with
  | some (.returned ⟨_, _, ⟨_, [_, high, low], _⟩⟩) =>
    match high.piece, low.piece with
    | .localSlice a _ 15 16, .localSlice b _ 15 16 =>
      a.activation != b.activation && a.site == b.site
    | _, _ => false
  | _ => false

-- The malformed proposal is already in the trace. Neither refusal
-- consumes E2 or visits the following 82.
private def refusedDigit (n : Nat) : Option (Nat × String × String) := do
  let some (.interrupted state a) := atByte 18 sites (stopAfter n) | none
  guard (state.events.getLast? == some (.invalid 18 21) && state.builder.completed.length == n)
  return (state.cursor, state.builder.content, ← a.bytes)

#guard refusedDigit 1 == some (18, throughQuote ++ "\\x", "E")
#guard refusedDigit 2 == some (18, throughQuote ++ "\\xE", "2")
#guard match atByte 11 sites (stopAfter 0) with
  | some (.interrupted state a) =>
    state.builder.completed.isEmpty && state.cursor == 11 &&
    state.builder.content == "2:10: error\n  界🚀AB" &&
    a.caller.site == tab && a.bytes == some "\\t"
  | _ => false

-- LF terminates the excerpt, so exercise this literal directly.
#guard match render sites (fun _ _ => false) (.managed ⟨1⟩ ⟨8⟩) 10 ⟨"", [], 100⟩ with
  | some (.done ⟨"\\n", [a], _⟩) => a.caller.site == lf
  | _ => false

#eval (refusedDigit 1, refusedDigit 2)

end CoDIR.Core.Position.Escape
