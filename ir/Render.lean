import ReaderLine

/- Two calls to append_visible_bytes in render_diagnostic.
   See Core.md for the supplied sites and completed builder calls. -/
namespace CoDIR.Core.Position.Render

def out : Link .input := ⟨85⟩
def issue : Link .input := ⟨86⟩
def source : Link .input := ⟨87⟩
def starts : Link .input := ⟨88⟩
def atByte : Link .field := ⟨44⟩
def unexpectedPast : Link .field := ⟨45⟩
def position : Link .localValue := ⟨17⟩
def past : Link .localValue := ⟨18⟩
def line : Link .localValue := ⟨19⟩
def selected : Link .element := ⟨8⟩

private def site (lo hi : Nat) : Span :=
  ⟨⟨⟨.samePackage, "bundled/pcl/Diagnostics.cod"⟩, 1⟩, lo, hi⟩

private def builder : Storage := .borrow ⟨.nominal ⟨3, 13⟩, .parameter ⟨43⟩, .writable, .required⟩
private def text : Storage := .borrow ⟨.nominal bytes, .parameter ⟨44⟩, .readOnly, .required⟩
private def bits := Storage.value (.nominal offset)
private def member (key : Link .field) := Source.read (.field (.input issue) key .readOnly bits)

-- Fixed callee and four ordinary formals at each site. The two offset
-- operands have the same type, including across the two calls.
structure Sites where
  start : ArrayElement
  excerpt : List Argument
  unexpected : List Argument

def sites : Sites := {
  start := ⟨.input starts, .read (.localValue line), .parameter ⟨44⟩, .readOnly⟩
  excerpt := [
    ⟨⟨115⟩, site 8942 8945, none, ⟨89⟩, .selected (.read (.input out)) builder⟩,
    ⟨⟨116⟩, site 8947 8953, none, ⟨90⟩, .selected (.read (.input source)) text⟩,
    ⟨⟨117⟩, site 8955 8966, none, ⟨91⟩, .selected (.read (.element selected)) bits⟩,
    ⟨⟨118⟩, site 8968 8972, none, ⟨92⟩, .selected (.read (.localValue past)) bits⟩]
  unexpected := [
    ⟨⟨119⟩, site 9308 9311, none, ⟨89⟩, .selected (.read (.input out)) builder⟩,
    ⟨⟨120⟩, site 9313 9319, none, ⟨90⟩, .selected (.read (.input source)) text⟩,
    ⟨⟨121⟩, site 9321 9333, none, ⟨91⟩, .selected (member atByte) bits⟩,
    ⟨⟨122⟩, site 9335 9356, none, ⟨92⟩, .selected (member unexpectedPast) bits⟩] }

-- Calls completed on the one builder. The position call borrows
-- the point readonly. Keep its two observed fields for this example.
inductive Effect where
  | filename
  | append (value : String)
  | renderPosition (point : RecordLoan) (row column : Nat)
  | visible (arguments : PreparedArguments)

structure Visit where
  output : RecordLoan
  prior : List Effect
  finding : RecordLoan
  input : RecordLoan
  index : RecordLoan
  size : Nat
  table : Array Nat
  first : Nat
  stop : Nat
  -- Request the second entry only for a supplied plain UnexpectedBytes issue.
  showUnexpected : Bool
  activation : ActivationRef

inductive Exit where
  | refused
  | raised (error : Id .type)
  | bounds (index count : Nat) (prepared : PreparedArguments)
  | enterVisible (arguments : PreparedArguments)

structure Observation where
  output : RecordLoan
  effects : List Effect
  -- none before initialization, then writes over the zeroed locals.
  writes : Option (List ScalarDelivery)
  exit : Exit

def point (v : Visit) := RecordSelection.lexical v.activation ⟨71⟩
private def pastTarget : TargetRef := ⟨73⟩
private def scalarSlot (v : Visit) : ScalarTarget .payload := .lexical v.activation pastTarget

private def readPast (v : Visit) (writes : List ScalarDelivery) : Nat :=
  (writes.findSome? fun
    | .write (.lexical a t) (.integer (.nominal ty) (.ofNat n)) =>
      if a == v.activation && t == pastTarget && ty == offset then some n else none
    | _ => none).getD 0

private def readOffset (v : Visit) (writes : List ScalarDelivery)
    (start : ArrayElement) (operand : Operand) : Option (Except Nat Nat) := do
  let .selected rhs (.value (.nominal ty)) := operand | none
  guard (ty == offset)
  match rhs with
  | .read (.element key) =>
    let ⟨.input base, subscript, _, .readOnly⟩ := start | none
    guard (key == selected && base == starts)
    let row ← ReaderLine.readMember writes (point v) LocateSpan.row
    let i ← match subscript with
      | .read (.localValue l) => do
        guard (l == line && row > 0)
        pure (row - 1)
      | .read (.field (.localValue p) k _ _) => do
        guard (p == position && k == LocateSpan.row)
        pure row
      | _ => none
    return match v.table[i]? with | some n => .ok n | none => .error i
  | .read (.localValue l) =>
    guard (l == past)
    return .ok (readPast v writes)
  | .read (.field (.input base) k _ _) =>
    guard (base == issue)
    if k == atByte then return .ok v.first
    guard (k == unexpectedPast)
    return .ok v.stop
  | .literal (.integer (.nominal t) (.ofNat n)) =>
    guard (t == offset)
    return .ok n
  | _ => none

private def prepare (v : Visit) (writes : List ScalarDelivery)
    (start : ArrayElement) (args : List Argument) : Option Exit := do
  let [a, b, c, d] := args | none
  guard ([a.formal, b.formal, c.formal, d.formal] == [⟨89⟩, ⟨90⟩, ⟨91⟩, ⟨92⟩])
  let .selected (.read (.input dst)) (.borrow ⟨_, _, .writable, .required⟩) := a.operand | none
  let .selected (.read (.input src)) (.borrow ⟨_, _, .readOnly, .required⟩) := b.operand | none
  guard (dst == out && src == source)
  let mut saved : PreparedArguments := [(a.slot, .borrow v.output), (b.slot, .borrow v.input)]
  for arg in [c, d] do
    match ← readOffset v writes start arg.operand with
    | .error i => return .bounds i v.table.size saved
    | .ok n => saved := saved ++ [(arg.slot, .scalar (ReaderLine.offsetValue n))]
  return .enterVisible saved

-- Stop before any new builder call, or keep the actual stores for
-- render_position and the subsequent line and past reads.
inductive Lookup where
  | stop (report : Observation)
  | ready (writes : List ScalarDelivery)

private def classify (v : Visit) (found : ReaderLine.Observation) : Lookup :=
  let stop := fun exit => Lookup.stop ⟨v.output, v.prior, some found.writes, exit⟩
  match found.exit with
  | .returned false => stop .refused
  | .raised error => stop (.raised error)
  | .outOfBounds i count => stop (.bounds i count [])
  | .returned true => .ready found.writes

def lookup (v : Visit) (inner := original) : Option Lookup := do
  let .present _ .writable := v.output | none
  let .present _ .readOnly := v.finding | none
  let .present _ .readOnly := v.input | none
  let .present _ .readOnly := v.index | none
  if v.stop < v.first || v.stop > v.size then return .stop ⟨v.output, v.prior, none, .refused⟩
  let found ← ReaderLine.run ReaderLine.points v.table v.size v.first
    (.present (point v) .writable) (.scalarLoan (scalarSlot v) .writable) inner
  return classify v found

def heading := ": error\n  "

def excerpt (g : Sites) (v : Visit) (writes : List ScalarDelivery) : Option Exit :=
  prepare v writes g.start g.excerpt

def unexpected (g : Sites) (v : Visit) (writes : List ScalarDelivery) : Option Exit :=
  prepare v writes g.start g.unexpected

-- Original entry with success of render_position and the header supplied.
private def assumeHeader (g : Sites) (v : Visit) (result : Lookup) : Option Observation := do
  match result with
  | .stop report => return report
  | .ready writes =>
    let finish := fun effects exit => some (Observation.mk v.output effects (some writes) exit)
    let row ← ReaderLine.readMember writes (point v) LocateSpan.row
    let col ← ReaderLine.readMember writes (point v) LocateSpan.col
    let header := v.prior ++ [.renderPosition (.present (point v) .readOnly) row col, .append heading]
    let entry ← excerpt g v writes
    match v.showUnexpected, entry with
    | true, .enterVisible args =>
      -- On this path the excerpt and both intervening appends complete.
      let printed := header ++ [.visible args, .append "\n", .append "  unexpected \""]
      finish printed (← unexpected g v writes)
    | _, _ => finish header entry

def afterLookup (g : Sites) (v : Visit) (found : ReaderLine.Observation) : Option Observation :=
  assumeHeader g v (classify v found)

def run (g : Sites) (v : Visit) (inner := original) : Option Observation :=
  (lookup v inner).bind (assumeHeader g v)

theorem invalid (g : Sites) (dst finding src table : RecordSelection)
    (prior : List Effect) (size first stop : Nat) (a : Array Nat) (showBytes : Bool)
    (frame : ActivationRef) (bad : stop < first ∨ size < stop) :
    let output := RecordLoan.present dst .writable
    run g ⟨output, prior, .present finding .readOnly, .present src .readOnly,
      .present table .readOnly, size, a, first, stop, showBytes, frame⟩ =
        some ⟨output, prior, none, .refused⟩ := by
  rcases bad with h | h <;> simp [run, lookup, assumeHeader, h]

theorem miss (g : Sites) (v : Visit) (writes : List ScalarDelivery) :
    afterLookup g v ⟨writes, .returned false⟩ =
      some ⟨v.output, v.prior, some writes, .refused⟩ := rfl

-- Regardless of the issue's own endpoints, use the selected line start
-- and the value stored through the loan in this activation.
theorem excerptRange (v : Visit) (i col n : Nat) (stopHere : v.showUnexpected = false) :
    let p := point v
    let written := [ScalarDelivery.write (.field p LocateSpan.row) (Distance.word (.ofNat (i + 1))),
      .write (.field p LocateSpan.col) (Distance.word (.ofNat col)),
      .write (scalarSlot v) (ReaderLine.offsetValue n)]
    let loans : PreparedArguments := [(⟨115⟩, .borrow v.output), (⟨116⟩, .borrow v.input)]
    let effects := v.prior ++ [.renderPosition (.present p .readOnly) (i + 1) col, .append ": error\n  "]
    afterLookup sites v ⟨written, .returned true⟩ = some ⟨v.output, effects, some written,
      if h : i < v.table.size then .enterVisible (loans ++
        [(⟨117⟩, .scalar (ReaderLine.offsetValue v.table[i])),
         (⟨118⟩, .scalar (ReaderLine.offsetValue n))])
      else .bounds i v.table.size loans⟩ := by
  have self : (v.activation == v.activation) = true := by
    change (v.activation.index == v.activation.index) = true
    simp
  have obj : ((⟨71⟩ : TargetRef) == ⟨71⟩) = true := rfl
  have slot : (pastTarget == pastTarget) = true := rfl
  have diff : LocateSpan.row ≠ LocateSpan.col := by decide
  have value (k : Nat) : ReaderLine.offsetValue k = .integer (.nominal offset) (.ofNat k) := rfl
  dsimp only
  by_cases h : i < v.table.size <;>
    simp [obj, slot, diff, -Int.ofNat_eq_natCast, -Int.natCast_add, List.findSome?, afterLookup,
      assumeHeader, classify, heading, excerpt, stopHere, ReaderLine.readMember, Distance.word, point, self,
      prepare, sites, builder, text, bits, readOffset, guard, h,
      readPast, value, scalarSlot]

-- Report.cod supplies a 22-byte input. At byte 11 the detail builder
-- shares the issue's region, while selecting another record.
def detail : Visit :=
  ⟨.present (.managed ⟨1⟩ ⟨8⟩) .writable, [], .present (.managed ⟨1⟩ ⟨9⟩) .readOnly,
    .present (.lexical ⟨7⟩ ⟨1⟩) .readOnly, .present (.lexical ⟨7⟩ ⟨2⟩) .readOnly,
    22, #[0, 2, 22], 11, 14, true, ⟨8⟩⟩

-- Separately supply the prefix from Project.render_finding.
def client : Visit :=
  { detail with output := .present (.managed ⟨2⟩ ⟨10⟩) .writable, prior := [.filename, .append ":"] }

private def wrongEnd (rhs : Source) : Sites :=
  { sites with excerpt := sites.excerpt.modify 3 fun arg =>
    { arg with operand := .selected rhs bits } }

def wrongLine : Sites :=
  let rhs := Source.read (.field (.localValue position) LocateSpan.row .writable
    (.value (.nominal wordType)))
  { sites with start := { sites.start with index := rhs } }

-- Check the argument keys and both actual loans before displaying the offsets.
def rangeFrom (v : Visit) (source : RecordSelection) (base : Nat)
    (args : PreparedArguments) : Option (Int × Int) := do
  let [(a, .borrow output), (b, .borrow input), (c, .scalar (.integer (.nominal x) lo)),
      (d, .scalar (.integer (.nominal y) hi))] := args | none
  guard ([a.index, b.index, c.index, d.index] == [base, base + 1, base + 2, base + 3])
  guard (x == offset && y == offset)
  match input, source with
  | .present (.managed r x) .readOnly, .managed s y => guard (r == s && x == y)
  | .present (.lexical a x) .readOnly, .lexical b y => guard (a == b && x == y)
  | _, _ => none
  match output, v.output with
  | .present (.managed r x) .writable, .present (.managed s y) .writable =>
    guard (r == s && x == y)
  | .present (.lexical a x) .writable, .present (.lexical b y) .writable =>
    guard (a == b && x == y)
  | _, _ => none
  return (lo, hi)

-- Report.cod has one fixed lexical byte array for both visible ranges.
def rangeOf (v : Visit) (base : Nat) (args : PreparedArguments) : Option (Int × Int) :=
  rangeFrom v (.lexical ⟨7⟩ ⟨1⟩) base args

private def ranges (v : Visit) (g := sites) : Option (Nat × Nat × (Int × Int) × (Int × Int)) := do
  let some ⟨_, [.renderPosition (.present (.lexical ⟨8⟩ ⟨71⟩) .readOnly) row col,
      .append ": error\n  ", .visible args, .append "\n", .append "  unexpected \""],
      _, .enterVisible more⟩ := run g v | none
  return (row, col, ← rangeOf v 115 args, ← rangeOf v 119 more)

def firstLine :=
  { detail with output := .present (.lexical ⟨6⟩ ⟨4⟩) .writable, first := 0, stop := 1 }
private def issueEnd := wrongEnd (member unexpectedPast)
#guard (run sites { detail with output := detail.finding }).isNone
#guard ranges detail == some (2, 10, (2, 21), (11, 14))
#guard ranges detail issueEnd == some (2, 10, (2, 14), (11, 14))
#guard ranges firstLine == some (1, 1, (0, 1), (0, 1))
#guard ranges firstLine issueEnd == ranges firstLine
-- Stop at the first entry to inspect a stale zero, before consuming that range.
#guard match run (wrongEnd (.literal (.integer (.nominal offset) 0)))
    { detail with showUnexpected := false } with
  | some ⟨_, _, _, .enterVisible args⟩ => rangeOf detail 115 args == some (2, 0)
  | _ => false

def eof := { client with first := 22, stop := 22, showUnexpected := false }
#guard match run sites eof with
  | some ⟨_, [.filename, .append ":", .renderPosition _ 3 1, .append ": error\n  "],
      _, .enterVisible args⟩ => rangeOf eof 115 args == some (22, 22)
  | _ => false

-- An indexed departure retains the prefix and completed header.
-- Only the first two arguments have been prepared.
#guard match run wrongLine eof with
  | some ⟨.present (.managed ⟨2⟩ ⟨10⟩) .writable,
      [.filename, .append ":", .renderPosition _ 3 1, .append ": error\n  "], _,
      .bounds 3 3 [(⟨115⟩, .borrow (.present (.managed ⟨2⟩ ⟨10⟩) .writable)),
                   (⟨116⟩, .borrow (.present (.lexical ⟨7⟩ ⟨1⟩) .readOnly))]⟩ => true
  | _ => false

#guard match run sites { client with first := 23, stop := 23 } with
  | some ⟨_, [.filename, .append ":"], none, .refused⟩ => true
  | _ => false
#guard match run sites { client with table := #[] } with
  | some ⟨_, [.filename, .append ":"], some [], .refused⟩ => true
  | _ => false
#guard match run sites { client with table := #[0, 2, 23] } with
  | some ⟨_, [.filename, .append ":"], some [x, y], .refused⟩ =>
    ReaderLine.readMember [x] (point client) LocateSpan.row == some 2 &&
    ReaderLine.readMember [y] (point client) LocateSpan.col == some 10
  | _ => false
#guard match run sites client swapSources with
  | some ⟨_, [.filename, .append ":"], some [], .raised err⟩ => err == Distance.assertionFailed
  | _ => false

#eval [ranges detail, ranges detail issueEnd]

end CoDIR.Core.Position.Render
