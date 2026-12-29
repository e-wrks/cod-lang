import ReaderLine

/- render_position and append_decimal in bundled/pcl/Diagnostics.cod.
   The caller supplies the live point and builder. Each String append
   can complete or be refused. See Core.md for this boundary. -/
namespace CoDIR.Core.Position.Decimal

def position : Link .input := ⟨93⟩
def slice : Link .call := ⟨45⟩
def appendDigit : Link .call := ⟨46⟩
def separator : Link .call := ⟨47⟩
def atLeast : Link .call := ⟨48⟩
def greater : Link .call := ⟨49⟩
-- Digit lookup uses two different static inputs at two different sites.
def hexSlice : Link .call := ⟨55⟩
def hexAppend : Link .call := ⟨64⟩
def decimalDigits := "0123456789"
def hexDigits := "0123456789ABCDEF"
def append : Id .family := ⟨1, 13⟩
def fromString : Id .method := ⟨2, 13⟩
def fromBuilder : Id .method := ⟨2, 14⟩

private def projection (key : Link .field) := Source.read
  (.field (.input position) key .readOnly (.value (.nominal wordType)))

-- The two ordinary calls have already selected the String sibling.
-- The digit operand comes from utf8_slice. The separator uses a literal.
structure Sites where
  row : Source
  column : Source
  compare : Link .call
  digit : Source
  colon : Source
  calls : Std.HashMap (Link .call) PreparedTarget

def stringAppend := PreparedTarget.family ⟨context, append⟩ (.selected (.ordinary fromString))

def sites : Sites :=
  { row := projection LocateSpan.row, column := projection LocateSpan.col
    compare := atLeast, digit := .result slice, colon := .literal (.text (.nominal string) ":")
    calls := { (appendDigit, stringAppend), (separator, stringAppend) } }

-- Historical evidence of a synchronous use. Only copied bytes are
-- available to the builder after an append returns.
inductive Piece where
  | literal (text : String)
  | localSlice (producer : Caller) (alphabet : String) (first past : Nat)

structure Attempt where
  caller : Caller
  receiver : RecordSelection
  piece : Piece

-- Read the one-byte result in its own digit activation. The static
-- colon has no such producer. Keep a bad edge distinct from refusal.
def Attempt.bytes (a : Attempt) : Option String := do
  match a.piece with
  | .literal text => return text
  | .localSlice producer alphabet lo hi =>
    guard (producer.activation == a.caller.activation && hi == lo + 1)
    guard ((a.caller.site == appendDigit && producer.site == slice && alphabet == decimalDigits) ||
      (a.caller.site == hexAppend && producer.site == hexSlice && alphabet == hexDigits))
    let some ch := alphabet.toList[lo]? | none
    return String.singleton ch

structure State where
  content : String
  completed : List Attempt
  next : Nat  -- fresh activation keys for this call tree

inductive Outcome where
  | done (state : State)
  | refused (state : State) (attempt : Attempt)

-- The refusal input specifies which whole append, if any, cannot
-- complete. There is no storage capacity or allocator in this example.
abbrev Refusal := State → Attempt → Bool

def write (calls : Std.HashMap (Link .call) PreparedTarget) (refuse : Refusal)
    (s : State) (a : Attempt) : Option Outcome := do
  let some (.family use (.selected (.ordinary method))) := calls[a.caller.site]? | none
  guard (use.interpretation == context && use.family == append && method == fromString)
  let piece ← a.bytes
  if refuse s a then return .refused s a
  return .done { s with content := s.content ++ piece, completed := s.completed ++ [a] }

private def lowDigit (g : Sites) (refuse : Refusal) (out : RecordSelection)
    (frame : ActivationRef) (value : Nat) (s : State) : Option Outcome := do
  let .result op := g.digit | none
  let digit := value % 10
  write g.calls refuse s ⟨⟨frame, appendDigit⟩, out,
    .localSlice ⟨frame, op⟩ decimalDigits digit (digit + 1)⟩

-- Save this invocation's frame across recursion. The nested invocation
-- finishes before we prepare our own slice, even for the same digit.
def decimal (g : Sites) (refuse : Refusal) (out : RecordSelection) (value : Nat)
    (s : State) : Option Outcome := do
  let frame : ActivationRef := ⟨s.next⟩
  let entered := { s with next := s.next + 1 }
  guard (g.compare == atLeast || g.compare == greater)
  if _h : (if g.compare = atLeast then value ≥ 10 else value > 10) then
    match ← decimal g refuse out (value / 10) entered with
    | .refused prior a => return .refused prior a
    | .done prior => lowDigit g refuse out frame value prior
  else lowDigit g refuse out frame value entered
termination_by value
decreasing_by split at _h <;> omega

private def field (writes : List ScalarDelivery) (p : RecordSelection)
    (operand : Source) : Option Nat := do
  let .read (.field (.input base) key .readOnly (.value (.nominal ty))) := operand | none
  guard (base == position && ty == wordType)
  ReaderLine.readMember writes p key

def render (g : Sites) (refuse : Refusal) (builder point : RecordLoan)
    (writes : List ScalarDelivery) (s : State) : Option Outcome := do
  let .present out .writable := builder | none
  let .present p .readOnly := point | none
  let frame : ActivationRef := ⟨s.next⟩
  let row ← field writes p g.row
  match ← decimal g refuse out row { s with next := s.next + 1 } with
  | .refused before a => return .refused before a
  | .done before =>
    let .literal (.text (.nominal ty) sep) := g.colon | none
    guard (ty == string)
    match ← write g.calls refuse before ⟨⟨frame, separator⟩, out, .literal sep⟩ with
    | .refused prior a => return .refused prior a
    | .done prior => decimal g refuse out (← field writes p g.column) prior

-- No low digit or fresh slice after refusal in a recursive invocation.
theorem recursiveRefusal (refuse : Refusal) (out : RecordSelection)
    (value : Nat) (large : value ≥ 10) (s prior : State) (a : Attempt)
    (failed : decimal sites refuse out (value / 10) { s with next := s.next + 1 } =
      some (.refused prior a)) :
    decimal sites refuse out value s = some (.refused prior a) := by
  rw [decimal]
  have test : sites.compare = atLeast := rfl
  simp [test, large, failed, guard]

-- A successful recursive call still owes the low zero in the suspended
-- frame. The request can itself be refused with the earlier digits intact.
theorem trailingZero (refuse : Refusal) (out : RecordSelection)
    (n : Nat) (pos : n > 0) (s prior : State)
    (high : decimal sites refuse out n { s with next := s.next + 1 } = some (.done prior)) :
    let a : Attempt := ⟨⟨⟨s.next⟩, appendDigit⟩, out,
      .localSlice ⟨⟨s.next⟩, slice⟩ decimalDigits 0 1⟩
    decimal sites refuse out (n * 10) s = some (
      if refuse prior a then .refused prior a
      else .done { prior with content := prior.content ++ "0", completed := prior.completed ++ [a] }) := by
  dsimp only
  rw [decimal]
  have test : sites.compare = atLeast := rfl
  have large : n * 10 ≥ 10 := by omega
  simp [test, large, high, guard]
  have self : ((⟨s.next⟩ : ActivationRef) == ⟨s.next⟩) = true := by
    change (s.next == s.next) = true
    simp
  have same : (context == context) = true := rfl
  simp [lowDigit, write, sites, stringAppend, Attempt.bytes, decimalDigits,
    self, guard, same, appendDigit, separator]
  split <;> simp_all

-- The row call receives the builder and the projected value. An early
-- refusal needs neither a selected colon method nor a readable column.
theorem rowRefusal (g : Sites) (refuse : Refusal) (out p : RecordSelection)
    (writes : List ScalarDelivery) (row : Nat) (s prior : State) (a : Attempt)
    (read : field writes p g.row = some row)
    (failed : decimal g refuse out row { s with next := s.next + 1 } =
      some (.refused prior a)) :
    render g refuse (.present out .writable) (.present p .readOnly) writes s =
      some (.refused prior a) := by
  simp [render, read, failed]

private def detail := RecordSelection.managed ⟨1⟩ ⟨8⟩
private def point := RecordSelection.lexical ⟨8⟩ ⟨71⟩
private def allow : Refusal := fun _ _ => false

-- The supplied point has two independent fields. For 2:10 also use
-- the writes from the actual line lookup with Report.cod's starts.
private def sample (row col : Nat) (g := sites) (initial := "") (refuse := allow) :=
  render g refuse (.present detail .writable) (.present point .readOnly)
    [.write (.field point LocateSpan.row) (Distance.word row),
     .write (.field point LocateSpan.col) (Distance.word col)] ⟨initial, [], 100⟩

private def report : Option Outcome := do
  let found ← ReaderLine.run ReaderLine.points #[0, 2, 22] 22 11
    (.present point .writable) (.scalarLoan (.lexical ⟨8⟩ ⟨73⟩) .writable)
  guard (found.exit == .returned true)
  render sites allow (.present detail .writable) (.present point .readOnly)
    found.writes ⟨"", [], 100⟩

private def sameBuilder (a : Attempt) : Bool :=
  match a.receiver with
  | .managed ⟨1⟩ ⟨8⟩ => true
  | _ => false

private def complete (result : Option Outcome) : Option String := do
  let some (.done s) := result | none
  guard (s.completed.all sameBuilder)
  return s.content

private def strict := { sites with compare := greater }
#guard complete report == some "2:10"
#guard complete (sample 0 0) == some "0:0"
#guard complete (sample 10 100) == some "10:100"
#guard complete (sample 10 100 strict) == some "0:00"
#guard complete (sample 37 97 strict) == some "37:97"
#guard complete (sample 37 97) == some "37:97"
#guard complete (sample 37 97 { sites with column := sites.row }) == some "37:37"

-- Row and column reach the same slice site and same byte, in separate
-- activations. The two higher digits came from their recursive calls.
#guard match sample 37 97 with
  | some (.done s) =>
    match s.completed.map Attempt.piece with
    | [.localSlice a _ 3 4, .localSlice b _ 7 8, .literal ":",
       .localSlice c _ 9 10, .localSlice d _ 7 8] =>
      b.site == d.site && [a.activation, b.activation, c.activation, d.activation].eraseDups.length == 4
    | _ => false
  | _ => false

-- Supplying a piece from the earlier activation or selecting the
-- StringBuilder overload cannot serve this String append.
#guard (Attempt.bytes ⟨⟨⟨103⟩, appendDigit⟩, detail,
    .localSlice ⟨⟨101⟩, slice⟩ decimalDigits 7 8⟩).isNone
private def other (site : Link .call) : Sites :=
  let target := PreparedTarget.family ⟨context, append⟩ (.selected (.ordinary fromBuilder))
  { sites with calls := sites.calls.insert site target }
#guard (sample 37 97 (other appendDigit)).isNone
#guard (sample 37 97 (other separator)).isNone

private def largest : Nat := 2 ^ 64 - 1
private def cut : Refusal := fun s _ => s.content.utf8ByteSize == 18
private def stopped (g : Sites) := sample largest largest g "file.cod:" cut

private def refusedAt (result : Option Outcome) : Option (String × String) := do
  let some (.refused s a) := result | none
  guard (s.completed.all sameBuilder && sameBuilder a)
  return (s.content, ← a.bytes)

#guard complete (sample largest largest sites "file.cod:") ==
  some "file.cod:18446744073709551615:18446744073709551615"
#guard refusedAt (stopped sites) == some ("file.cod:184467440", "7")
-- Even unusable later sites do not interfere with the earlier departure.
#guard refusedAt (stopped { other separator with column := .read (.input position) }) ==
  some ("file.cod:184467440", "7")
#guard refusedAt (sample 37 97 sites "" (fun s _ => s.content == "37:9")) == some ("37:9", "7")

#eval (complete report, complete (sample 10 100 strict), refusedAt (stopped sites))

end CoDIR.Core.Position.Decimal
