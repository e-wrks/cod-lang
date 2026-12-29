import Custom

/- DiagnosticStorage.copy_payload under the default builtin bounds checks.
   The caller supplies a fresh target in its live managed owner. -/
namespace CoDIR.Core.Position.Diagnostic.Payload

def bytesSlot : Link .input := ⟨124⟩
def copySlot : Link .localValue := ⟨20⟩
def index : Link .localValue := ⟨21⟩
def current := Source.read (.localValue index)
def size := Source.size (.input bytesSlot)
def traversal : Link .traversal := ⟨2⟩

-- The two sites select places. Only the assignment reads a byte.
abbrev Steps := List (Link .point × Operation)
def entry : Link .point := ⟨70⟩
def body (left right : Source) : Steps :=
  [(entry, .selectElement ⟨9⟩ ⟨.localValue copySlot, left, .parameter ⟨46⟩, .writable⟩
      ⟨[], .next ⟨71⟩⟩),
   (⟨71⟩, .selectElement ⟨10⟩ ⟨.input bytesSlot, right, .parameter ⟨45⟩, .readOnly⟩
      ⟨[], .next ⟨72⟩⟩),
   (⟨72⟩, .assign (.element ⟨9⟩) (.transferBits (.read (.element ⟨10⟩)))
      ⟨[], .resume traversal⟩)]

def copyPayload := body current current

-- In the later-failure control the only added expression is
-- if (i == 1:ByteOffset) { bytes.size } else { i }.
def onSecond := Source.result ⟨90⟩
-- Keep the four bytes of "note" intact before failing on byte 1 of 界.
def onSecondOfThree := Source.result ⟨91⟩

private def subscript (expr : Source) (i count : Nat) : Option Nat :=
  match expr with
  | .read (.localValue k) => if k == index then some i else none
  | .size (.input k) => if k == bytesSlot then some count else none
  | .result ⟨90⟩ => some (if i == 1 then count else i)
  | .result ⟨91⟩ => some (if count == 3 && i == 1 then count else i)
  | _ => none

inductive Event where
  | check (array : Key .bytes) (atIndex : Nat)
  | read (value : UInt8)
  | store (value : UInt8)
  deriving BEq

inductive Exit where
  | bounds (array : Key .bytes) (atIndex count : Nat)
  | returned (loan : RecordLoan)

structure Outcome where
  contents : Array UInt8
  events : Array Event
  exit : Exit

-- Each resume consumes one more iteration of 0 .. bytes.size.
-- An unsupported graph is none. A checked departure keeps earlier
-- stores and has no return loan.
private def walk (g : Steps) (src dst : Key .bytes) (data out : Array UInt8)
    (events : Array Event) (i : Nat) : Nat → Option Outcome
  | 0 => some ⟨out, events, .returned dst.loan⟩
  | remaining + 1 => do
    let some (.selectElement l ⟨.localValue copy, lhs, .parameter ⟨46⟩, .writable⟩
      ⟨[], .next next⟩) := g.lookup entry | none
    guard (copy == copySlot)
    let j ← subscript lhs i data.size
    let events := events.push (.check dst j)
    if valid : j < out.size then
      let some (.selectElement r ⟨.input bytes, rhs, .parameter ⟨45⟩, .readOnly⟩
        ⟨[], .next transfer⟩) := g.lookup next | none
      guard (bytes == bytesSlot && l != r)
      let k ← subscript rhs i data.size
      let events := events.push (.check src k)
      if readable : k < data.size then
        let some (.assign (.element write) (.transferBits (.read (.element read)))
          ⟨[], .resume back⟩) := g.lookup transfer | none
        guard (write == l && read == r && back == traversal)
        let value := data[k]
        let events := events.push (.read value)
        let out := out.set j value
        walk g src dst data out (events.push (.store value)) (i + 1) remaining
      else
        return ⟨out, events, .bounds src k data.size⟩
    else
      return ⟨out, events, .bounds dst j out.size⟩

def run (g : Steps) (src dst : Key .bytes)
    (inputs : Std.HashMap (Key .bytes) (Array UInt8)) : Option Outcome := do
  let data ← inputs[src]?
  walk g src dst data (Array.replicate data.size 0) #[] 0 data.size

-- No assumption about the right operand or earlier bytes.
theorem destinationFirst (src dst : Key .bytes) (data out : Array UInt8)
    (events : Array Event) (i rest : Nat) (rhs : Source) (sameSize : data.size = out.size) :
    walk (body size rhs) src dst data out events i (rest + 1) =
      some ⟨out, events.push (.check dst data.size), .bounds dst data.size out.size⟩ := by
  simp [walk, body, size, subscript, entry, copySlot, bytesSlot, guard, sameSize]

theorem sourceSecond (src dst : Key .bytes) (data out : Array UInt8)
    (events : Array Event) (i rest : Nat) (inside : i < out.size) :
    walk (body current size) src dst data out events i (rest + 1) =
      some ⟨out, (events.push (.check dst i)).push (.check src data.size),
        .bounds src data.size data.size⟩ := by
  simp [walk, body, current, index, size, subscript, entry, copySlot, bytesSlot, guard,
    inside, List.lookup, show ((⟨71⟩ : Link .point) == ⟨70⟩) = false by rfl]

-- The same local number in two owners still names different targets.
private def p : Key .bytes := ⟨⟨6⟩, ⟨10⟩⟩
private def s : Key .bytes := ⟨⟨5⟩, ⟨10⟩⟩
private def trial (left right : Source) (text := "界") :=
  run (body left right) p s ((∅ : Std.HashMap _ _).insert p text.toUTF8.data)

private def first : Array Event := #[.check s 0, .check p 0, .read 0xE7, .store 0xE7]

#guard match trial current current with
  | some ⟨out, events, .returned (.present (.managed owner target) .readOnly)⟩ =>
    owner == s.owner && target == s.target && out == #[0xE7, 0x95, 0x8C] &&
    events == first ++ #[.check s 1, .check p 1, .read 0x95, .store 0x95,
                         .check s 2, .check p 2, .read 0x8C, .store 0x8C]
  | _ => false

#guard match trial current current "" with
  | some ⟨out, events, .returned (.present (.managed owner target) .readOnly)⟩ =>
    owner == s.owner && target == s.target && out.isEmpty && events.isEmpty
  | _ => false

private def stopped (left right : Source) (fault : Key .bytes) (out : Array UInt8)
    (events : Array Event) : Bool :=
  match trial left right with
  | some ⟨actual, seen, .bounds array 3 3⟩ => array == fault && out == actual && events == seen
  | _ => false

#guard stopped size current s #[0,0,0] #[.check s 3]
#guard stopped size size s #[0,0,0] #[.check s 3]
#guard stopped current size p #[0,0,0] #[.check s 0, .check p 3]
#guard stopped onSecond current s #[0xE7,0,0] (first.push (.check s 3))
#guard stopped onSecond onSecond s #[0xE7,0,0] (first.push (.check s 3))
#guard stopped current onSecond p #[0xE7,0,0] (first ++ #[.check s 1, .check p 3])

end CoDIR.Core.Position.Diagnostic.Payload
