import Supplies

/- Named ordinary using selections for identify. The independent
   reference starts with resolved files and the offered family tables. -/
namespace CoDIR.Supplies.Offered

-- A bounded receiving read. Each lookup uses its own delivered key.
abbrev Names := List (String × Id .family)
structure Entries where
  published : Names
  hidden : Names

structure Request where
  path : Site
  written : String
  original : String
  localName : String
  nameSite : Site
  unresolved : Bool := false

structure Read where
  client : ModulePath
  requests : List (TargetRef × Request)
  entries : List (TargetRef × Entries)
  origins : List (TargetRef × ModulePath)

private def samePackage : PackageRef → PackageRef → Bool
  | .samePackage, .samePackage => true
  | .namedPackage a, .namedPackage b => a == b
  | _, _ => false

-- Directory including the final slash. Paths here are normalized,
-- project-relative and ASCII. Resolution itself is supplied.
def parent (client : ModulePath) (written : String) (provider : ModulePath) : Bool :=
  let path := client.path.toList.reverse
  let dir := (path.dropWhile (· != '/')).reverse
  let entry := (path.takeWhile (· != '/')).reverse
  "./".toList.isPrefixOf written.toList && samePackage client.packageRef provider.packageRef &&
    entry == "__modu__.cod".toList && dir.isPrefixOf provider.path.toList

def available (r : Read) (key entries origin : TargetRef) : Option Answer := do
  let req ← r.requests.lookup key
  let provider ← r.origins.lookup origin
  let bit := parent r.client req.written provider
  return ⟨req.path, .available ⟨readonly entries.index, bit, readonly origin.index⟩⟩

-- Only explicit ordinary using items are in scope. A public spelling
-- wins even for the parent. The receiving scope is never an offer.
def offered (table : Entries) (name : String) (fromParent : Bool) : Option (Id .family) :=
  match table.published.lookup name with
  | some key => some key
  | none => if fromParent then table.hidden.lookup name else none

inductive Result where
  | selected (key : Id .family) (localName : String)
  | missing (site : Site)

def receive (table : Entries) (req : Request) (fromParent : Bool) (prior : Names) :
    Result × Names :=
  match offered table req.original fromParent with
  | some key => (.selected key req.localName, (req.localName, key) :: prior)
  | none => (.missing req.nameSite, prior)

theorem privateMiss (table : Entries) (req : Request) (prior : Names)
    (absent : table.published.lookup req.original = none) :
    receive table req false prior = (.missing req.nameSite, prior) := by
  simp [receive, offered, absent]

theorem privateHit (table : Entries) (req : Request) (prior : Names) (key : Id .family)
    (absent : table.published.lookup req.original = none)
    (found : table.hidden.lookup req.original = some key) :
    receive table req true prior =
      (.selected key req.localName, (req.localName, key) :: prior) := by
  simp [receive, offered, absent, found]

-- Normal group fallthrough continues in the invoker. There is no
-- group cleanup and no return to the supplier on this edge.
def fallthrough (c : Completion) (next : Link .point) : Bool :=
  match c with
  | .void ⟨[], .next pc⟩ => pc == next
  | _ => false

def afterFound : Link .point := ⟨433⟩   -- return from deliver
def afterFromFile : Link .point := ⟨8445⟩  -- request = select.next

structure Sites where
  found : Completion := .void ⟨[], .next afterFound⟩
  fromFile : Completion := .void ⟨[], .next afterFromFile⟩

-- Supply the three live regions of Supplies.owners. W and N must
-- both permit allocation. deliver only borrows the answers in D.
structure Context where
  supplier : ActivationRef
  destination : TargetRef
  world : RegionRef × Access
  nodes : RegionRef × Access

structure VisitResult where
  current : List Answer
  names : Names
  selection : Option (PackageRef × String × Result)

def step (ctx : Context) (r : Read) (key : TargetRef) (current : List Answer)
    (prior : Names) (sites : Sites := {}) : Option VisitResult := do
  let (world, .writable) := ctx.world | none
  let (nodes, .writable) := ctx.nodes | none
  let roles := [(w, world), (n, nodes), (d, (⟨9⟩ : RegionRef))]
  let table := r.requests.map fun (k, req) => (k, req.path, req.unresolved)
  let (event, rest) ← fromSelection roles table ctx.supplier
    (writable world.index ctx.destination.index) (writable nodes.index key.index) current
  let mut names := prior
  let mut selection := none
  match event with
  | .failedProvider => pure ()
  | .unresolved => guard (fallthrough sites.found afterFound)
  | .selectGroup entries dest request bit origin =>
    guard (dest == ctx.destination)
    let req ← r.requests.lookup request
    let offer ← r.entries.lookup entries
    let provider ← r.origins.lookup origin
    let (result, updated) := receive offer req bit names
    selection := some (provider.packageRef, provider.path, result)
    names := updated
    guard (fallthrough sites.found afterFound)
  guard (fallthrough sites.fromFile afterFromFile)
  return ⟨rest, names, selection⟩

-- Only the selected identify item is in scope for each named group.
def identify : Id .family := ⟨1, 8⟩
def leafFile := "grammar/signatures/Leaf.cod"
def grammarFile := "grammar/__modu__.cod"
def project (file : String) : ModulePath := ⟨.samePackage, file⟩
def inputs : Read := {
  client := project "grammar/signatures/__modu__.cod"
  requests := [(⟨6⟩, ⟨parentSite, "./Leaf.cod", "identify", "signature_id", (61, 69), false⟩)]
  entries := [(⟨70⟩, ⟨[], [("identify", identify)]⟩),
              (⟨72⟩, ⟨[("identify", identify)], []⟩)]
  origins := [(⟨71⟩, project leafFile), (⟨73⟩, project grammarFile)] }

def client : Read := { inputs with
  client := project "Private.cod"
  requests := [(⟨5⟩, ⟨(7, 16), "./grammar", "identify", "identify", (18, 26), false⟩),
               (⟨7⟩, ⟨clientSite, "./grammar/signatures/Leaf.cod", "identify", "identify", (65, 73), false⟩)] }

def ctx : Context := ⟨⟨5⟩, ⟨4⟩, (⟨7⟩, .writable), (⟨8⟩, .writable)⟩

def viaParent (c := ctx) (sites : Sites := {}) (rest : List Answer := []) : Option VisitResult := do
  let answer ← available inputs ⟨6⟩ ⟨70⟩ ⟨71⟩
  step c inputs ⟨6⟩ (answer :: rest) [] sites

theorem parentHit (rest : List Answer) :
    viaParent ctx {} rest =
      some ⟨rest, [("signature_id", identify)],
        some (.samePackage, leafFile, .selected identify "signature_id")⟩ := by
  rfl

-- The first request succeeds through the interface. Its spelling
-- remains in scope when the second request fails at the leaf.
def direct (rest : List Answer) : Option VisitResult := do
  let one ← available client ⟨5⟩ ⟨72⟩ ⟨73⟩
  let two ← available client ⟨7⟩ ⟨70⟩ ⟨71⟩
  let ⟨remaining, prior, some (.samePackage, via, .selected key _)⟩ ←
    step ctx client ⟨5⟩ (one :: two :: rest) [] | none
  guard (via == grammarFile && key == identify)
  step ctx client ⟨7⟩ remaining prior

theorem directMiss (rest : List Answer) :
    direct rest =
      some ⟨rest, [("identify", identify)], some (.samePackage, leafFile, .missing (65, 73))⟩ := by
  rfl

#guard (viaParent { ctx with nodes := (⟨8⟩, .readOnly) }).isNone
#guard (viaParent { ctx with world := (⟨7⟩, .readOnly) }).isNone
#guard (viaParent ctx { fromFile := .void ⟨[.deferred ⟨1⟩], .next afterFromFile⟩ }).isNone
-- A failed provider falls through from_file without ever reaching
-- found. The same missing continuation matters for an unresolved item.
private def wrongFound : Sites := { found := .void ⟨[], .returnTo scope⟩ }
#guard (viaParent ctx wrongFound).isNone
#guard match step ctx inputs ⟨6⟩ [⟨parentSite, .failedProvider⟩] [] wrongFound with
  | some ⟨[], [], none⟩ => true
  | _ => false

private def unresolved (sites : Sites) : Option VisitResult := do
  let req ← inputs.requests.lookup ⟨6⟩
  let r := { inputs with requests := [(⟨6⟩, { req with unresolved := true })], entries := [] }
  step ctx r ⟨6⟩ [← available r ⟨6⟩ ⟨70⟩ ⟨71⟩] [] sites

#guard match unresolved {} with
  | some ⟨[], [], none⟩ => true
  | _ => false
#guard (unresolved wrongFound).isNone

-- Two synthetic lines in the parent entry. The sibling shares a
-- directory prefix up to (but excluding) the slash. Only the local
-- leaf can supply its private name, even when it is second.
private def line (start : Nat) (path label : String) : Request :=
  let first := start + "using \"".utf8ByteSize
  let past := first + path.utf8ByteSize
  ⟨(first, past), path, "identify", label, (past + 2, past + 10), false⟩

def siblingFile := "grammar/signatures2/Leaf.cod"
def successive (siblingFirst : Bool) : Option (List (String × Result) × Names) := do
  let localLine := "using \"./Leaf.cod\" identify as signature_id\n"
  let siblingLine := "using \"./../signatures2/Leaf.cod\" identify\n"
  let localReq := line (if siblingFirst then siblingLine.utf8ByteSize else 0)
    "./Leaf.cod" "signature_id"
  let sibling := line (if siblingFirst then 0 else localLine.utf8ByteSize)
    "./../signatures2/Leaf.cod" "identify"
  let r := { inputs with
    requests := [(⟨6⟩, localReq), (⟨8⟩, sibling)]
    entries := (⟨74⟩, ⟨[], [("identify", ⟨2, 8⟩)]⟩) :: inputs.entries
    origins := (⟨75⟩, project siblingFile) :: inputs.origins }
  let a ← available r ⟨6⟩ ⟨70⟩ ⟨71⟩
  let b ← available r ⟨8⟩ ⟨74⟩ ⟨75⟩
  let (first, second, answers) := if siblingFirst then (8, 6, [b, a]) else (6, 8, [a, b])
  let ⟨rest, prior, some (.samePackage, p, x)⟩ ← step ctx r ⟨first⟩ answers [] | none
  let ⟨[], names, some (.samePackage, q, y)⟩ ← step ctx r ⟨second⟩ rest prior | none
  return ([(p, x), (q, y)], names)

theorem bothOrders (siblingFirst : Bool) :
    successive siblingFirst =
      let hit := (leafFile, Result.selected identify "signature_id")
      let miss := (siblingFile, Result.missing (if siblingFirst then (34, 42) else (78, 86)))
      some ((if siblingFirst then [miss, hit] else [hit, miss]), [("signature_id", identify)]) := by
  cases siblingFirst <;> rfl

#guard !parent inputs.client "grammar/signatures/Leaf.cod" (project leafFile)
#guard !parent inputs.client "./Leaf.cod" ⟨.namedPackage ⟨5, 6⟩, leafFile⟩

end CoDIR.Supplies.Offered
