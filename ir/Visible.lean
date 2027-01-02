import Header

/- append_visible_bytes on the ranges delivered by the diagnostic
   caller. See Core.md for the supplied primitive and escape results. -/
namespace CoDIR.Core.Position.Visible

-- Local call identities in Diagnostics.cod. Both cursor updates yield
-- ByteOffset. Either source still fits the destination.
def exceeds : Link .call := ⟨51⟩
def reaches : Link .call := ⟨52⟩
def plusOne : Link .call := ⟨53⟩
def plusWidth : Link .call := ⟨54⟩

structure Sites where
  tooWide : Link .call
  afterEscape : Source
  afterCopy : Source

def sites : Sites := ⟨exceeds, .result plusOne, .result plusWidth⟩

inductive Validation where
  | valid (text : String)
  | malformed

-- The validation input is the actual candidate byte slice. A malformed
-- selection contributes no bytes. A valid append can itself depart.
structure SpanOps where
  validate : Array UInt8 → Option Validation
  refuse : Nat → Nat → Bool

structure Supplied extends SpanOps where
  escape : UInt8 → Option String

inductive Event where
  | covered (index : Nat)
  | copied (first past : Nat)
  | invalid (first past : Nat)
  | escaped (index : Nat) (byte : UInt8)
  deriving BEq

structure State where
  cursor : Nat
  content : String
  events : List Event
  deriving BEq

inductive Outcome where
  | done (state : State)
  | departed (state : State) (first past : Nat)
  deriving BEq

private def width (b : UInt8) : Nat :=
  if b < 128 then 1
  else if b < 194 || b >= 245 then 0
  else if b < 224 then 2
  else if b < 240 then 3
  else 4

private def control (bytes : Array UInt8) (i remaining : Nat) (b : UInt8) : Option Bool := do
  if b < 32 || b == 127 then return true
  if b != 194 || remaining < 2 then return false
  let second ← bytes[i + 1]?
  return second >= 128 && second < 160

private def advance (rhs : Source) (s : State) (i n : Nat) (content : String)
    (event : Event) : Option Outcome := do
  let .result k := rhs | none
  guard (k == plusOne || k == plusWidth)
  let cursor := if k == plusOne then i + 1 else i + n
  return .done ⟨cursor, content, s.events ++ [event]⟩

-- Stop at the call to escape_byte, before the corresponding cursor update.
inductive Action where
  | finished (result : Outcome)
  | escape (prior : State) (byte : UInt8)

def select (g : Sites) (ops : SpanOps) (bytes : Array UInt8) (past i : Nat)
    (s : State) : Option Action := do
  if i < s.cursor then return .finished (.done { s with events := s.events ++ [.covered i] })
  let b ← bytes[i]?
  let n := width b
  let remaining := past - i
  if (← control bytes i remaining b) || b == 34 || b == 92 || n == 0 then
    return .escape s b
  guard (g.tooWide == exceeds || g.tooWide == reaches)
  if (if g.tooWide == exceeds then n > remaining else n ≥ remaining) then
    return .escape s b
  let stop := i + n
  match ← ops.validate (bytes.extract i stop) with
  | .malformed => return .escape { s with events := s.events ++ [.invalid i stop] } b
  | .valid text =>
    if ops.refuse i stop then return .finished (.departed s i stop)
    return .finished (← advance g.afterCopy s i n (s.content ++ text) (.copied i stop))

def afterEscape (g : Sites) (i : Nat) (s : State) (b : UInt8) (content : String) : Option Outcome :=
  advance g.afterEscape s i (width b) content (.escaped i b)

def visit (g : Sites) (ops : Supplied) (bytes : Array UInt8) (past i : Nat)
    (s : State) : Option Outcome := do
  match ← select g ops.toSpanOps bytes past i s with
  | .finished result => return result
  | .escape prior b => afterEscape g i prior b (prior.content ++ (← ops.escape b))

-- The for loop still visits each index of the original range.
def walk (g : Sites) (ops : Supplied) (bytes : Array UInt8) (past : Nat) :
    List Nat → State → Option Outcome
  | [], s => some (.done s)
  | i :: rest, s => do
    match ← visit g ops bytes past i s with
    | .done next => walk g ops bytes past rest next
    | .departed prior lo hi => return .departed prior lo hi

-- Report.cod:57–60, the bytes of the particular readonly source
-- checked by Render.rangeFrom. The prior content belongs to v.output.
def report : Array UInt8 :=
  #[63,10,231,149,140,240,159,154,128,65,66,9,0,255,194,128,92,34,226,130,13,10]

-- Both calls use the same selected source. Check the prepared loans
-- and the two ByteOffsets before letting a walk consume its bytes.
structure Input where
  target : RecordSelection
  bytes : Array UInt8

def reportInput : Input := ⟨.lexical ⟨7⟩ ⟨1⟩, report⟩

def bounds (v : Render.Visit) (src : Input) (base : Nat) (args : PreparedArguments) :
    Option (Nat × Nat) := do
  let (.ofNat lo, .ofNat hi) ← Render.rangeFrom v src.target base args | none
  guard (v.size == src.bytes.size && lo ≤ hi && hi ≤ src.bytes.size)
  return (lo, hi)

def entry (v : Render.Visit) (initial : Decimal.State) (src := reportInput) :
    Option (Nat × Nat × Decimal.State × List ScalarDelivery) := do
  let some (.excerpt s writes (.enterVisible args)) :=
    Header.run Render.sites Header.sites (fun _ _ => false) v initial | none
  let (lo, hi) ← bounds v src 115 args
  return (lo, hi, s, writes)

def run (g : Sites) (ops : Supplied) (v : Render.Visit) (initial : Decimal.State) :
    Option Outcome := do
  let (lo, hi, s, _) ← entry v initial
  walk g ops report hi (List.range' lo (hi - lo)) ⟨lo, s.content, []⟩

-- Whole-call responses for this fixture. None means an unsupported
-- request. C2 80 would be valid if the caller allowed that call.
def supplied : Supplied where
  validate data := match data.toList with
    | [63] => some (.valid "?")
    | [231,149,140] => some (.valid "界")
    | [240,159,154,128] => some (.valid "🚀")
    | [65] => some (.valid "A")
    | [66] => some (.valid "B")
    | [194,128] => some (.valid (String.singleton (Char.ofNat 128)))
    | [226,130,13] => some .malformed
    | _ => none
  escape b := match b with
    | 0 => some "\\x00"
    | 9 => some "\\t"
    | 13 => some "\\r"
    | 34 => some "\\\""
    | 63 => some "\\x3F"
    | 92 => some "\\\\"
    | 128 => some "\\x80"
    | 130 => some "\\x82"
    | 194 => some "\\xC2"
    | 226 => some "\\xE2"
    | 255 => some "\\xFF"
    | _ => none
  refuse _ _ := false

-- The valid C2 80 pair still has to take the control path. Neither
-- byte depends on a response from the UTF-8 primitive.
theorem controlPair (ops : Supplied) (content : String) (prior : List Event) :
    walk sites { ops with escape := supplied.escape } report 21 [14, 15] ⟨14, content, prior⟩ =
      some (.done ⟨16, content ++ "\\xC2" ++ "\\x80",
        prior ++ [.escaped 14 194] ++ [.escaped 15 128]⟩) := by
  rfl

-- Exactly three bytes remain. Invalid UTF-8 falls back one byte,
-- leaving the continuation byte and CR for their own visits.
theorem malformedTail (refuse : Nat → Nat → Bool) (content : String) (prior : List Event) :
    walk sites { supplied with refuse } report 21 [18, 19, 20] ⟨18, content, prior⟩ =
      some (.done ⟨21, content ++ "\\xE2" ++ "\\x82" ++ "\\r",
        prior ++ [.invalid 18 21] ++ [.escaped 18 226] ++ [.escaped 19 130] ++ [.escaped 20 13]⟩) := by
  rfl

def stopAtRocket := { supplied with refuse := fun i _ => i == 5 }

-- A refusal after successful validation leaves the earlier builder
-- effects intact, skips escape_byte and never visits the suffix.
theorem noFallback (content : String) (prior : List Event) (rest : List Nat) :
    let s := State.mk 5 content prior
    walk sites stopAtRocket report 21 (5 :: rest) s = some (.departed s 5 9) := by
  rfl

private def fresh : Decimal.State := ⟨"", [], 100⟩
private def render (v : Render.Visit) (g := sites) (ops := supplied) := run g ops v fresh
private def skipWidth := { sites with afterEscape := sites.afterCopy }
private def exactTooWide := { sites with tooWide := reaches }

private def completed (result : Option Outcome) : Option String := do
  let some (.done s) := result | none
  return s.content

-- The first two copies suppress the continuation-byte reads. C2 80
-- reaches the control branch, without a validation attempt.
#guard render Render.detail == some (.done
  ⟨21, "2:10: error\n  界🚀AB\\t\\x00\\xFF\\xC2\\x80\\\\\\\"\\xE2\\x82\\r",
    [.copied 2 5, .covered 3, .covered 4, .copied 5 9, .covered 6, .covered 7, .covered 8,
     .copied 9 10, .copied 10 11, .escaped 11 9, .escaped 12 0, .escaped 13 255,
     .escaped 14 194, .escaped 15 128, .escaped 16 92, .escaped 17 34,
     .invalid 18 21, .escaped 18 226, .escaped 19 130, .escaped 20 13]⟩)
#guard render Render.detail sites stopAtRocket == some (.departed
  ⟨5, "2:10: error\n  界", [.copied 2 5, .covered 3, .covered 4]⟩ 5 9)

-- A width-sized advance after an escape loses 80, then 82 and CR.
#guard completed (render Render.detail skipWidth) ==
  some "2:10: error\n  界🚀AB\\t\\x00\\xFF\\xC2\\\\\\\"\\xE2"

-- The malformed suffix hides an overly strict guard in the printed
-- text. The one-byte question mark at the end of the first line does not.
#guard completed (render Render.detail exactTooWide) == completed (render Render.detail)
#guard match render Render.detail exactTooWide with
  | some (.done s) => !s.events.contains (.invalid 18 21)
  | _ => false
#guard render Render.firstLine == some (.done ⟨1, "1:1: error\n  ?", [.copied 0 1]⟩)
#guard render Render.firstLine exactTooWide == some (.done ⟨1, "1:1: error\n  \\x3F", [.escaped 0 63]⟩)
#guard run sites supplied Render.eof ⟨"界:", [], 100⟩ ==
  some (.done ⟨22, "界:3:1: error\n  ", []⟩)

#eval [completed (render Render.detail), completed (render Render.detail skipWidth)]

end CoDIR.Core.Position.Visible
