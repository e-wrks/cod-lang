# Idiomatic CoD

CoD lets an operation state which storage it reads or changes, which owner keeps that storage alive,
and whether its behavior depends on explicit inputs or installed dynamic context. Idiomatic code
makes those choices visible at the interface and uses local structure to make their consequences
easy to follow.

This guide is for programmers learning how to make those choices in CoD. Its small shipment, stock
and billing examples are independent unless a section explicitly reuses a definition. Statements
shown outside a named callable run in a full lexical scope; procedural contexts and application
dependencies are identified where needed. The [syntax showcase](../examples/syntax/showcase.cod)
collects short examples of the source forms used here. When changing a source form shown in both,
update the guide and the showcase together. Look up language terms in the
[shared CoD glossary](Glossary.md#general-context).


## Contents

- [Model the states your program can observe](#model-the-states-your-program-can-observe), including [domain-specific row numbers](#give-row-numbers-a-domain)
- [Make storage and access visible](#make-storage-and-access-visible)
  - [Give a region named entry points](#give-a-region-named-entry-points) · [Borrowing and ownership handoff](#keep-borrowing-separate-from-responsibility-for-a-region)
  - [Regional counter fields](#share-a-regional-counter-or-take-a-snapshot), [arrays and axes](#choose-an-array-by-its-index-domain), [reuse](#decide-when-a-spare-slot-can-change-occupants), [swarm handoffs and packets](#hand-work-to-a-child-or-send-a-packet)
- [Choose a storage parent and a receiver interface](#choose-a-storage-parent-and-a-receiver-interface)
- [Use knowhow to compare independently authored types](#use-knowhow-to-compare-independently-authored-types)
- [Choose a callable by its dependencies](#choose-a-callable-by-its-dependencies)
- [Effects Composition](#effects-composition), including [action handoff](#pass-a-fresh-result-to-a-continuation), [parser state](#borrow-the-current-cursor) and [reader bounds](#borrow-a-cached-or-fresh-tree)
- [Treat absence as part of the interface](#treat-absence-as-part-of-the-interface), including [map lookup and deque pop](#decide-what-to-retain-from-a-lookup-or-pop) and [bin codes](#keep-the-first-spelling-of-a-bin-code)
- [Choose control and cleanup boundaries](#choose-control-and-cleanup-boundaries), including [cleanup before a call](#choose-whether-cleanup-precedes-the-next-call) and [exits from nested event loops](#let-a-nested-input-handler-finish-the-right-loop)
- [Traverse and compose through declared protocols](#traverse-and-compose-through-declared-protocols), including [the iterator protocol](#use-the-iterator-protocol-to-compare-two-inputs)
- [Make module boundaries express intent](#make-module-boundaries-express-intent), including [single-file and multi-file namespaces](#choose-the-public-interface-for-the-workflow)
- [Give domain values a display vocabulary](#give-domain-values-a-display-vocabulary)
- [Use canonical source form](#use-canonical-source-form), including [Unicode names](#use-the-names-on-the-price-list) and [caller locations](#report-the-callers-location)

## Model the states your program can observe

Choose a sum when alternatives carry different information. A shipment waiting for dispatch has no
dispatched carton count; a dispatched shipment does. Keeping the count inside its alternative makes
that relationship part of the type.

```cod
export data Shipment
  = Queued {}
  | Dispatched { cartons:UInt64 }

"""Returns zero for a queued [Shipment](Shipment) and its carton count after dispatch."""
export func cartons_sent(shipment:const Shipment in O) -> UInt64 ∀[const owner O] {
    case shipment of {
        Dispatched { val cartons <- } -> cartons
        Queued -> 0
    }
}

func sample_count() -> UInt64 {
    ref sent:Shipment = make Dispatched { cartons <- 3 }
    cartons_sent(sent)
}
```

`sample_count()` returns 3. This is **make by init**. Because `Dispatched` has no ctor overload,
the braces establish the payload directly. With no contextual owner, this `make` uses the
current full lexical scope. The query borrows that live target with readonly access and
returns independent bits. The object can therefore finish its lifetime when `sample_count` exits
without invalidating the returned count.

In the case, only a `Dispatched` target supplies `cartons`. The receiver `val cartons <-` reads
that field into an arm-local value of the same name. The `Queued` arm needs only a tag test.
Both alternatives complete with `UInt64`, and the parameter requires a present target. These arms cover the whole subject domain without a catch-all.

Use this form when the payload belongs to the state. Separate flags and a universally present count
would instead require callers to maintain their relationship. If every alternative has the same
independent information, a product with an appropriate discriminant can express that different
intent. Do not introduce a sum merely to rename a Boolean.

Construction names the selected alternative, here `Dispatched`. If its author supplies a ctor
taking a carton count, write `make Dispatched(count_cartons())` (**make by ctor**). Suppose
`count_cartons()` reads a scanner. Ordinary fixed-layout construction reserves the destination
first, so a failed reservation leaves the scanner untouched. Once space is reserved, arguments
are prepared once in written order. If the scan throws, the ctor never runs and no shipment is
delivered. A retry in the same live owner cannot assume the reserved bytes are available again.
[Construction order and failure](../design/ConstructionAndAcquisition.md#make-by-ctor-and-make-by-init)

A guard runs after its pattern's receiving operations. Receive into arm-local variables when the
guard may decline; move writes that should occur only on acceptance into the body. A false guard
does not roll back reception or its own effects.

When a caller only needs to know whether a shipment has left, use `shipment isa Dispatched`.
For a nullable `ptr shipment:Shipment in O`, a null target or a queued shipment gives false.
A true result proves presence and identifies the dispatched alternative while that selection
stays stable. Use a typed test only when the subject could have that type. For example, testing the
`UInt64` carton count with `count isa UInt8` is a static error even when its value is 3.
The same rule applies to a typed case arm. [Membership and refinement](../design/SymbolicDynamicScope.md#type-membership-and-branch-refinement)

[Sum construction](../design/DomainLanguageDesign.md#named-sum-constructors)
[Lexical construction](../design/ConstructionAndAcquisition.md#owner-directed-construction)
[Case reception and completion](../design/DomainLanguageDesign.md#case-expressions-and-branch-local-variables)

### Use an enum for a closed set of payload-free choices

A service priority is a choice with no per-alternative payload:

```cod
export enum Priority:UInt8 {
    Standard,
    Urgent,
}

func handling_order(priority:Priority) -> UInt8 {
    case priority of {
        Standard -> 1
        Urgent -> 0
    }
}
```

In `handling_order(Urgent)`, the parameter supplies the enum type if no lexical name binds
`Urgent`. The call returns 0. The case heads resolve members through the subject’s enum, even if
a lexical variable has the same spelling.

A `Priority` value can supply its code to a `UInt8` result or parameter. `handling_order` gives
`Urgent` the first handling position independently of its declared code. Use a sum when a
priority needs distinct payloads, such as a deadline belonging only to one alternative.

Member aliases retain one value identity, and coverage counts distinct members of the complete
enum. Selecting only some member names does not reduce its domain. An exhaustive case makes each
current choice explicit. Use a wildcard when treating all remaining choices alike is the intended
policy, accepting that it also covers members added later.

[Enum identity](../design/TypedEnums.md#declaration-and-value-identity)
[Member names and case coverage](../design/TypedEnums.md#names-and-case-matching)

### Give row numbers a domain

A manifest and a dispatch queue can each have a row numbered 7. Give the two row types distinct
identities when mixing them would select the wrong shipment. Use a numeric brand when ordinary
ordinal arithmetic makes sense and an opaque brand when the permitted operations need their own
definitions.

```cod
type ManifestRow =: UInt32
type DispatchRow =: UInt32
data ParcelSeal =: UInt32

func in_prefix(row:ManifestRow, used:UInt64) -> bool { row < used }
func row_span(first:ManifestRow, past:ManifestRow) -> UInt32 { (past - first):UInt32 }
```

With `first` at 7 and `past` at 10, `row_span` returns a count of 3. The subtraction produces
a `ManifestRow` at its backing width, so the function explicitly extracts the count. The caller
must supply `past >= first`. The comparison in `in_prefix` can widen to `UInt64` and returns a
Boolean. As an arithmetic expression, `row + 1:UInt64` requests a wider result than the brand allows
and is rejected. The `ParcelSeal` backing grants neither literal matching nor arithmetic.

An already typed `UInt32` ordinal enters the manifest domain with `ordinal:ManifestRow`.
A direct `row:DispatchRow` is rejected. Where two tables deliberately share numbering, the
explicit `(row:UInt32):DispatchRow` preserves the ordinal. If their order differs, look up the
corresponding row. A correct brand still leaves each lookup's bounds and occupancy to check.
Use a transparent synonym such as `type Count = UInt32` when a new name should keep the original
type identity. [Nominal and opaque brands](../design/ScalarUnitsAndIndexTypes.md#nominal-and-opaque-brands)

### ASCII members in a byte scanner

See [ASCII codes and member names](../spec/libraries/String.md#byte-oriented-ascii-names) for the complete table.

Use `UPPER_SNAKE_CASE` for published named compile-time constants. Control-code abbreviations
such as `LF` and `CR` already fit that convention. Give both letter cases distinct readable
names, for example `UPPER_A` and `LOWER_A`. Name style has no effect on lookup or dispatch.

The full ASCII vocabulary assigns a member to each code from 0 through 127. This excerpt
from the bundled ASCII module includes the scanner's five defaults and two less
frequently used members. The module chooses the defaults. Every member belongs to `ASCII`.

```cod
"""Give byte scanners names for ASCII characters and control codes."""
default { ASCII { HT, LF, CR, SPACE, HASH } }

default export enum ASCII:UInt8 {
    HT = 9,
    LF = 10,
    CR = 13,
    ESC = 27,
    SPACE = 32,
    HASH = 35,
    DEL = 127,
}
```

`using "ASCII"` selects the type and its five default members. A scanner reading `byte:UInt8`
can update its `comment:bool` directly:

```cod
comment <- byte != LF && (comment || byte == HASH)
```

After `#`, CR or a byte of value 255 keeps the comment open. LF closes it. In a different
rule, `byte == (ESC:ASCII)` can recognize escape. With no lexical `ESC` binding, the type
supplies the member table. A local binding with that spelling takes precedence in this
expression. Code that needs an enum value for an integer uses `10:ASCII`.

The same vocabulary works in a [method group](../design/SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch).
A `UInt8` slot can match `(=LF)` through its selected constant. An `ASCII` slot can match
`(ESC)` through the enum's member table even when `ESC` is outside the defaults.
See [default module selections](../design/ModuleWorlds.md#default-and-complete-public-selections).

## Make storage and access visible

An interface should show whether an operation needs a number, a continuing view of a target, or
responsibility for an entire resource. Keep those choices distinct as the program grows.

### Choose independent state, a borrowed target, or an existing place

When a stock count is saved for later comparison, the saved number should survive later updates to
the count. When an operation must update the count itself, it needs a reference to that storage.
Choose between those intentions before choosing a declaration.

The following statements run in one full lexical scope. Both counts belong to that scope.

```cod
val available:UInt64 <- 10
val reserved:UInt64 <- 3
val before <- available
ref current = available

current <- 8
ref retained = current
ref var selected -> current
selected = reserved
selected <- 4
```

`before` remains 10. `available` is 8 and `reserved` is 4. `retained` still selects `available`;
`current` now selects `reserved`. These observations follow from three different operations:

- `val before <- available` transfers bits into independent storage.
- `ref retained = current` creates an independent reference binding to the selected target.
- `ref var selected -> current` declares another name for `current`'s existing binding slot.

The last declaration is **declared place aliasing**. Rebinding through `selected` changes `current`
because they name the same slot. It leaves `retained`'s independent binding alone. The two references
initially selecting `available` illustrate **runtime target aliasing**. That sharing requires no
pairwise declaration and does not merge their slots.

Use a place alias when several operations should address the same selected field, array element or
binding slot. Its selection happens once. Use a new reference when the new name should retain its
own target selection. Neither choice duplicates an object graph, transfers ownership or prolongs
the selected storage's lifetime. A reference rebind must also preserve its fixed actual owner; the
two local counts above satisfy that condition because they have the same lexical owner.

Choose the kind of the **last place selected**. For example, the parser context borrows a session
through `run`. The session stores its cut count directly as a `UInt64`. Inside the library,
a short name for the counter can make an update easier to read.

```cod
var cuts -> @active.run.cuts
cuts <-:+ 1
```

Here `var` makes `cuts` another name for the field. Its kind is inferred from the selected
place. Write `val var` to check that the field stores bits. Reserve `ref var` for a reference
slot such as `current` above. The reference on the way to the field does not determine its kind.

The [augmented transfer](../spec/Source.md#symbolic-tokens-and-operations) adds to a known
`UInt64`. This gives `1` its [numeric context](../spec/Source.md#numeric-inference-and-text-literals).
Leave the surrounding defaults alone. A declaration such as `val step <- 1` has no such
context and uses the integer default in effect there.
[Parser example](../design/ParserCombinatorLibSupport.md#where-to-cut)

See [operation terminology](../design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)
and [declared place aliases](../design/CallableViewsAndCaptures.md#declared-place-aliases).

### Ask an operation for the access it needs

A stock reservation changes existing storage. Express that capability directly in its parameter.
It needs neither authority to allocate in the stock's owner nor access to dynamic context.

```cod
func take_one(stock:UInt64 in O) -> bool ∀[const owner O] {
    if (stock == 0) return false
    stock <-:- 1
    true
}
```

The ordinary `stock:UInt64 in O` formal is a non-null borrowed reference. A successful reservation
decrements its target once; an empty stock leaves it unchanged and returns false. The `const owner`
qualifier withholds allocation authority through `O`. It leaves the writable target access intact.
This ordinary `func` takes inputs that identify the storage it reads and changes. Mutation alone
does not call for a procedure.

Comparing stock levels only needs readonly views. Give independent counts independent owner parameters.

```cod
func same_count(left:const UInt64 in L, right:const UInt64 in R) -> bool
    ∀[const owner L, const owner R] {
    left == right
}
```

`L` and `R` may denote the same owner or different owners. Distinct names allow either situation;
they do not prove disjointness. Repeating one owner parameter would require the arguments to have
the same actual owner. Use that relationship when the operation needs it, such as installing a
reference into a same-owner field. Equal stock levels alone tell you nothing about shared storage.

By contrast, an owner-free bits parameter such as `amount:UInt64` supplies independent callee-local
bits. Adding `in O` changes the contract to external storage. Choose it for a borrow whose identity
or updates matter, rather than adding owner annotations to ordinary numeric inputs indiscriminately.

See [owner-qualified formals](../design/RegionalOwnership.md#owner-qualified-reference-arguments),
[owner constraints](../design/RegionalOwnership.md#confirmed-owner-syntax) and
[allocation authority](../design/RegionalOwnership.md#owner-constness-and-allocation).

### Compare targets within one owner

Two displays both show 17. Use `same_count` above to compare the displayed values.
To learn whether a single update changes both displays, check whether they read the same counter.

```cod
func same_counter(left:const UInt64 in L, right:const UInt64 in R) -> bool
    ∀[const owner L, const owner R] {
    return L is R && left is right
}
```

The [owner test](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner) gives
`false` for separate stores and skips the target comparison. In the same store,
two distinct counters still give `false`. Two loans of one counter give `true`.

If the operation only makes sense within one store, declare both parameters
`in W` with `∀[const owner W]` and use `left is right` directly. With independent
owners the unguarded [reference comparison](../spec/Source.md#reference-identity)
is a static error, even when every call so far used one store.

### Distinguish a fixed binding from readonly access

A fixed selection and a readonly target solve different problems. A cashier may need a reference
that stays attached to one stock count while still updating that count. An observer may need to
switch between counts while retaining readonly access.

```cod
val shelf:UInt64 <- 8
val reserve:UInt64 <- 3
const ref fixed = shelf
ref observed:const UInt64 = shelf

fixed <- 7
observed = reserve
reserve <- 4
```

`fixed` still selects `shelf`, whose value is now 7. `observed` selects `reserve` and reads 4.
Declaration-leading `const` prevents rebinding `fixed`; it permits the shown target write.
Type-leading `const` prevents writes through `observed`; it permits the shown rebind. Combining both
qualifiers fixes the binding and restricts its target access.

`fixed = reserve` is rejected because the binding is fixed. `observed <- 5` is rejected because
that view is readonly. The legitimate write through `reserve` shows why readonly access is not a
promise that the underlying value never changes. Readonly access also propagates through reference
fields and derived views; another spelling cannot recover write permission from that path.

See [independent qualifiers](../design/RegionalOwnership.md#independent-binding-and-target-qualifiers).

### Share a regional counter or take a snapshot

In make by init, the caller’s field initializer determines whether a scalar reference field shares
an existing target or receives independent storage. Suppose the writable region `r` has room for
the counters and their new scalar targets.

```cod
data StockCounter { ref remaining:UInt64 }
ref shelf = make StockCounter in r { remaining = 12 }
ref desk = make StockCounter in r { remaining = shelf.remaining }
ref audit = make StockCounter in r { remaining = (shelf.remaining) }
desk.remaining <- 9
```

The desk sees the shelf’s live count. Both now read 9. The parentheses in the audit initializer
project the scalar bits, so the audit has its own target in `r` and still reads 12. A writable
reference field can share an existing target only with compatible access and the same actual
region. For a nullable scalar field, `limit = null` establishes absence and `limit = 0`
constructs a present zero. [Regional scalar ref and ptr fields](../design/ConstructionAndAcquisition.md#initializing-a-regional-scalar-ref-field)

### Choose the result contract before choosing the receiver

A scalar result without an owner, such as `-> UInt64`, supplies independent bits. A result such as
`-> ref const UInt64 in O` supplies a readonly view of existing storage in O. Choose the result mode
according to what the caller is meant to retain.

```cod
func read_count(count:const UInt64 in O) -> UInt64 ∀[const owner O] {
    count
}

func count_view(count:const UInt64 in O) -> ref const UInt64 in O
    ∀[const owner O] {
    count
}
```

These two operations select the same input target, but make different promises. In one scope:

```cod
val count:UInt64 <- 3
val saved <- read_count(count)
ref live = count_view(count)
count <- 9
```

`saved` remains 3; reading `live` observes 9. The readonly view limits writes through that view.
It does not prevent the owner from using another writable path to the same target.

The receiver cannot change the operation's contract. `ref local = read_count(count)` materializes
the returned bits in new local storage; it does not turn `read_count` into a borrow. Conversely,
`val snapshot <- count_view(count)` reads the returned target into independent bits. State the
borrow in the result signature when target identity matters, and use a value result when the caller
needs a measurement or decision independent of later mutation.

Under the [unreleased bodyless result rule](../spec/ResultsAndCleanup.md#bodyless-view-result-requirements),
a library can require `-> view UInt64` when both of those contracts
serve its callers. Each concrete implementation must still establish
one definite contract. Use [fresh reception](#receive-a-byte-or-a-written-leaf)
to keep the selected one. When every caller needs an existing target,
require the loan explicitly.

For a fresh scalar ref declaration, an independent initializer can materialize local storage.
Later reference assignment only selects an existing compatible target. Thus updating the existing
target and selecting a different target remain separate operations. A returned reference also needs
an owner that survives the call; a function cannot export its local scalar's lifetime by returning
a view of it.

These distinctions become especially useful in interfaces: a query that returns a count can expose
`UInt64` without making every caller track the queried storage, while an editing or observing interface
can deliberately return a borrowed view. Do not choose a borrow merely to avoid the small bits result.
Choose it when the continuing connection to that target is part of the operation.

[Scalar result modes](../design/ScalarCallResults.md#result-mode-belongs-to-the-callable)
[Receiving new storage](../design/ScalarCallResults.md#call-site-matrix-new-declarations)
[Updating existing storage](../design/ScalarCallResults.md#call-site-matrix-existing-variables)

### Choose an array by its index domain

A stock ledger with one count per bin needs one index. A named array can keep the bin index type
fixed while letting each ledger choose the type of its entries. Given a writable region `r`:

```cod
array BinLedger[T][UInt64]:T

ref stock = make BinLedger[UInt32](3, 0) in r
ref bin = stock[1]
val before <- bin
stock[1] <- 9
```

The first bracket group in the declaration binds the element type parameter. The second declares
the single index domain. `BinLedger[UInt32]` holds 32-bit counts indexed by `UInt64`. Construction fills
three slots with zero. The borrowed `bin` now reads 9, and `before` still holds 0. If an
index must distinguish a bin from another kind of row, declare `type BinRow =: UInt64`
and use `array BinLedger[T][BinRow]:T`. The same read now takes `stock[1:BinRow]`.
`stock[1]` and an index branded for a different domain both reject. [Numeric brands](../design/ScalarUnitsAndIndexTypes.md#numeric-and-opaque-brands)

Use the [array’s own size](../spec/libraries/Collections.md#array-size-and-index-type) as the exclusive stop.
For the original ledger, `for (i in 0 .. stock.size)` supplies a `UInt64` index.
For the branded ledger, write `for (i in 0:BinRow .. stock.size)`. Both let you read
`stock[i]` directly. A literal such as `["Jo", "Lin"]` uses the default `UInt32` axis,
so [the same loop with a bare zero](../spec/Iteration.md#array-indices-in-a-range) gives a `UInt32` index.

A warehouse grid that distinguishes aisles and shelves can give a library type an indexed read
taking two typed arguments. `grid[aisle, shelf]` calls that operation once. `grid[aisle][shelf]`
first selects a result from the grid and then indexes that result. Distinct axis types can catch
swapped coordinates at the call. The library defines axis origins, layout and whether a slice
returns independent items or borrows storage. Check that result contract before editing a slice.

Suppose this grid accepts integer aisle numbers and offers the selected bins in range order.
`grid[1 ..= 6 /+ 2, shelf]` supplies a bounded slice and selects aisles 1, 3 and 5.
Use `grid[5 ..= 1 /- 2, shelf]` to visit the same aisles in reverse order.
For a signed step computed at runtime, `/+ stride` keeps its sign. [Slice steps](../spec/Iteration.md#choosing-the-step-marker)
`grid[.., shelf]` instead supplies a slice with omitted bounds. The grid uses its own aisle
axis to select every aisle at that shelf.

Call spelling also matters when adapting an existing grid. Suppose the grid offers variadic
member methods for indexed reads and for a named `read` operation. The module supplies an
applicable fixed one-index free method for each, and there are no other applicable methods.
`grid[7]` selects the fixed free indexed read. `grid.read(7)` selects the variadic member.
`read(grid, 7)` calls the named free method directly. Choose the form that reaches the intended family.

[Generic named arrays](../design/DomainLanguageDesign.md#generic-named-arrays)
[Bounded ranges and axis-relative slices](../design/RangedForAndGenerators.md#concrete-types-of-range-and-slice-literals)
[Builtin element access](../design/CollectionsAndBuiltinContainers.md#fold-and-array-access)
[Multidimensional subscripts](../design/CollectionsAndBuiltinContainers.md#multidimensional-subscript-overloads)
[Family lookup by call spelling](../design/DomainLanguageDesign.md#when-a-dotted-call-uses-a-free-callable)

### Publish a complete result

When a line names two tokens, the parser can fill in both spans before it discovers
unexpected trailing text. Keep the draft separate from the node the caller can read.
For spans made entirely of byte offsets, publish the complete node after the terminator.

```cod
val first <- offset()
val empty <- plan.read()
end_line()
scratch.extent.first <- first
scratch.extent.past <- scratch.value.past
root <- scratch
```

The caller can keep using the offsets after scratch closes. It still needs the matching
source revision. The next successful write to `root` changes what an earlier loan sees.

If the result holds links to tokens, say which edges must reproduce sharing.

```cod
data Token { code:UInt64, ptr next:Token }
data Range { ref first:Token, ref last:Token }

transfer Token { next }
transfer Range { first, last }
```

For a one-token range, `out <- input` leaves `out.first is out.last` true. Two different
tokens with the same code stay distinct. Test that relationship instead of counting
allocations. Even a freshly reserved token receives the stored code and mapped link
without rerunning a ctor. Use a handwritten `(<-)` for a different policy, such as interning tokens.
Choose [reuse fields](../spec/BuiltinModules.md#manager-selection-and-field-policy)
separately. Sharing a token during transfer gives no permission to retire it twice.

[Transfer rules](../spec/Transfer.md) · [Reader and required cycle](../design/GraphTransfer.md)

### Give a region named entry points

How does the next user of a grammar find its plan after the builder returns? Give the
structural region a [root](Glossary.md#region-and-root) for that entry point. Do this by
default even for a graph that will live only in RAM.

```cod
using "cod/operators" (==)
using "pcl" ByteLength

data Plan { maximum:ByteLength }
region Grammar { ref plan:const Plan }

func prepare_grammar(limit:ByteLength) -> own region :Grammar {
    return make region {
        plan = make Plan { maximum <- limit }
    }
}

proc check_grammar() -> void {
    own region grammar:Grammar <- prepare_grammar(3:ByteLength)
    assert grammar.plan.maximum == 3:ByteLength
}
```

Here the plan holds just the maximum payload length. The caller receives one owner and
reads 3 through `grammar.plan.maximum`. The root must be initialized before the builder
can deliver the region. As the plan grows, it can reach the reader graph through its own
fields. Add another root when callers need a second independent entry point.

**When responsibility moves**, pass or return the whole `own region`. A recipient can find
the plan through the schema without a separate `ref` from the builder. **When a reader only
needs the plan**, lend it `grammar.plan` for the call. The grammar owner remains responsible
for release. Input, scratch and result storage can each have their own lifetime.

For a [DBMR](Glossary.md#dbmr), a later process opens the image against the expected root
schema. It has no access to a reference local to the builder. Named roots give it a way in.
Publication and reopening still require a compatible persistent layout and valid stored
selections.

An empty structural region is legal. Reserve it for work such as temporary scratch where
all users already have their loans and nobody needs to recover an entry from the owner.

[Root access](../spec/Regions.md#root-access-and-owner-roles) ·
[Construction](../spec/Storage.md#region-construction-options) ·
[Publication](../spec/Regions.md#publishing-a-private-graph) ·
[Reopening](../spec/Regions.md#dbmr-acquisition-modes)

### Keep borrowing separate from responsibility for a region

A query needs access to stock. An ownership handoff gives another operation responsibility for the
whole region. Declare the latter only when that transfer belongs to the operation's purpose.

```cod
region Stock {
    remaining:UInt64
}

func stock_count(region stock:const Stock) -> UInt64 {
    stock.remaining
}

func accept_stock(own region stock:Stock) -> own region :Stock {
    return stock
}

own region incoming:Stock <- make region Stock {
    remaining <- 12
}
val before <- stock_count(incoming)
own region inventory:Stock <- accept_stock(incoming)
val after <- stock_count(inventory)
```

After successful construction, both observations are 12. `stock_count` borrows the region and
acquires no release responsibility. `accept_stock` consumes its input at successful call entry and
returns that same region through an owning result. The caller receives responsibility in
`inventory`; no stock graph has been copied. `incoming` is consumed: reading or transferring it
again before reinitializing it is rejected. It does not silently become a nullable region.

The still-held `inventory` is released at its owning scope's exit. Construction must initialize
every required root before delivering the new owner; a failure releases the unfinished region.
Argument preparation precedes consumption at call entry. A failure while preparing arguments does
not, by itself, transfer the owner to a callee that was never entered.

An interior `ref` or an ordinary whole-region borrow grants neither release responsibility nor a
longer lifetime. Return a borrowed view only under an owner that remains valid after the call. When
the result must carry the resource's lifetime responsibility, use the owning result contract.

The [DBMR database service guide](https://github.com/e-wrks/dsds/blob/main/docs/BuildingADatabaseServiceInCoD.md) extends this choice to a shared catalog, mutable stock and a receipt that belongs to the caller after the request ends.

See [region construction](../design/ConstructionAndAcquisition.md#region-construction-and-named-root-initializers),
[region declarations](../design/RegionalOwnership.md#region-as-a-declaration-keyword-throughout-the-language),
[consumed names](../design/RegionalOwnership.md#named-owner-consumption) and
[call entry and owning results](../design/ExceptionControl.md#e4--consuming-calls-and-results).

### Choose the graph pointer width for each owner

A retailer keeps a daily catalog and builds a temporary index across a year of catalogs.
The daily catalogs each fit in a 32-bit backing. The index needs 6 GiB in one backing.
Keep the catalogs compact and give the index 64-bit [graph pointers](Glossary.md#graph-pointer-width).

Put `owner here(64 -> ptr_bits)` at the start of the full scope that builds the index
if its nodes live in that scope. If the index must survive the builder, choose
`64 -> ptr_bits` on the `make region` that owns the nodes. Setting the builder’s
lexical width alone would leave a newly created intrinsic region at its 32-bit default.
Neither choice changes the catalogs the builder reads.

Estimate the largest backing the job will need, including its header, roots and alignment.
A 32-bit backing tops out at 4 GiB. Growing it cannot widen existing offsets. A 64-bit
selection still leaves the job subject to capacity limits and available storage.
When reopening a saved catalog, supply its original width even inside the wider index builder.

[Region options](../spec/Storage.md#region-construction-options) ·
[Backing growth](../spec/Regions.md#graph-edges-and-backing-movement) ·
[Opening a DBMR](../spec/Regions.md#dbmr-acquisition-modes)

### Decide when a spare slot can change occupants

Consider a cache page with a private byte buffer and a reference to a shared dictionary. When
the page is retired, the cache wants to recover the page and buffer. Other pages still use the
dictionary. In the module defining `Page`, declare the traversal explicitly:

```cod
array PageBytes[UInt64]:UInt8
data Dictionary { version:UInt64 }
data Page { ref bytes:PageBytes, ref dictionary:Dictionary }
reuse Page { bytes }
```

With the manager and page in the same owner, `pool.spare(page)` offers the buffer first and
then the page. The dictionary stays in use. Omitting the declaration gives shallow reuse.
The type’s defining module chooses which fields to follow. The concrete manager chooses how
to record and fit the offered extents.

Checking whether a new object fits leaves the old one usable. Writing a free-list link into the
old header already repurposes the storage. From that write onward, access through the displaced
typed reference has undefined behavior, even while the region remains live. Initialize the new
occupant before reading it. When writing a policy, offer disjoint extents. For example, offering
an array and its first element separately overlaps storage. Revisiting the *same* target twice
instead raises an unchecked error by default. [Field selection and traversal](../design/RegionalOwnership.md#intrinsic-field-selection-for-reuse) · [Destructive reuse](../design/RegionalOwnership.md#fitting-and-reusing-storage)

### Hand work to a child or send a packet

Suppose an inventory rebuild has two parts. One child indexes a large partition held in a swarm
region. A separate service needs only the completed list of stock IDs.

| Work | Ownership and delivery |
| --- | --- |
| Launch the indexer | Target the partition’s actual swarm. Its provider must support the owning handoff and place the child where it can use the partition. The child borrows the swarm, and that same live swarm releases the region. |
| Notify the service | Build a self-contained ordinary region containing the IDs and send it through a typed `chan` that accepts it. Even two children of the same swarm must use an ordinary region for a packet. |

Every launched go process starts on a dedicated OS thread with fresh initial thread-local state.
Install the dynamic bindings its work requires there. The main process keeps the swarm alive
through child borrows and region releases. If the service must confirm that it applied the
index update, make that confirmation part of the application protocol. Sending the packet alone
establishes no receipt. [Go process launch](../design/SymbolicDynamicScope.md#go-process-launch) · [Provider handoffs](../design/ActorChannels.md#declaring-a-swarm-providers-handoff-operations) · [Typed packets](../design/ActorChannels.md#confirmed-basis)

## Choose a storage parent and a receiver interface

### Share storage when an ancestor must see the same object

Use `extends` when code borrowing a parent must operate on the parent part of the very same
object. A product has at most one direct storage parent, fixed by its definition, and the chain
must be acyclic. Use `<:` to express nominal conformance to an abstract type. If a shipment
merely *has* a rate, give it a rate field. If every pickup rate *is usable as* a parcel rate and
must carry its established storage, give it that storage parent.

Consider three rates in a single module. A parcel adds a handling charge to the base fee.
Customer pickup carries the parcel data, but its quote applies a pickup fee directly to the
base fee.

```cod
data ShippingRate { base_fee:UInt64 }
data ParcelRate extends ShippingRate { handling:UInt64 }
data PickupRate extends ParcelRate { pickup_fee:UInt64 }

func ShippingRate(base:UInt64) { base_fee <- base }

func ParcelRate(base:UInt64, extra:UInt64) {
    super(base)
    handling <- extra
}

func PickupRate(base:UInt64, extra:UInt64, pickup:UInt64) {
    super(base, extra)
    pickup_fee <- pickup
}
```

A constructor has field initialization places. `super(base, extra)` initializes the embedded
**direct** parent in place. That parent initializes its own parent. On every normally completing
construction path, exactly one direct-parent call must succeed, including its cleanup. An
independent child field may be initialized first. An inherited field may be read or written only
after the parent is ready. Catching a parent failure does not establish readiness. Even after
success, the constructor works with field places and has no whole-object `self`. Write `super()`
only when the direct parent actually supplies an applicable niladic constructor.

[Product storage inheritance](../design/DomainLanguageDesign.md#product-storage-inheritance)
[Parent initialization and failure](../design/ConstructionAndAcquisition.md#initializing-the-storage-parent-of-a-product)

### Choose the ancestor implementation deliberately

Choose the call form that expresses the dependency. `as_shipping.quote()` asks the actual receiver for its member. A free call `quote(as_shipping)` looks up the callable name in the current scope. When the dotted form reaches that free callable, the production compiler warns by default. Select the free family and call it by name if that dependency is intended, or lower the finding to info at compile time. For an indexed collection, a library can supply a default through a declared abstraction and a caller can select an adapter by choosing its module view. [Which family does each operation use?](../design/DomainLanguageDesign.md#how-receiver-dispatch-works)

```cod
const func ShippingRate.quote() -> UInt64 { self.base_fee }
const func ParcelRate.quote() -> UInt64 { super.quote() + self.handling }
const func PickupRate.quote() -> UInt64 { super(ShippingRate).quote() + self.pickup_fee }

ref pickup = make PickupRate(10, 3, 1)
ref as_shipping:ShippingRate = pickup
val price <- as_shipping.quote()
```

`price` is **11**. The reference selects the original pickup object under the same owner.
The ordinary call chooses the most specific applicable method for its actual type in the selected
method family. In `PickupRate.quote`, `super(ShippingRate).quote()` starts lookup at
`ShippingRate`, so the result is 10 + 1. If the business rule included parcel handling too,
`super.quote()` at that same site would start at `ParcelRate` and give **14**. Inside
`ParcelRate.quote`, its own `super` still starts at `ShippingRate`.

A super-call selects the implementation for **that call**. The selected body receives the
original `self`. A subsequent ordinary call on `self` again uses the actual type.
Write a dotted super-call inside a member method, computed accessor or call-operator body that has
an implicit receiver. A helper taking a parent reference can make an ordinary call.
An assertion such as `(pickup:ShippingRate).quote()` also makes an ordinary call and gives 11.
The named ancestor must be a strict storage ancestor and its method must accept the receiver's
access. A parent borrow permits no slicing, replacement of a child-typed slot with a plain parent,
or writable array covariance.

[Super-calls in OO bodies](../design/DomainLanguageDesign.md#super-calls-in-oo-bodies)
[Concrete dispatch](../design/DomainLanguageDesign.md#concrete-data-dispatch-through-abstract-parameters)

### Publish a minimum charge before an order exists

The customer wants to see a minimum charge before entering a parcel weight. Put that operation on the tariff type. Handling adds 30 cents and the peak tariff doubles its underlying charge. Use an ordered parent list when the published price depends on whether the handling fee is doubled.

```cod
type BaseRate;
func BaseRate::minimum() -> UInt64 { return 100:UInt64 }

type Handling <: BaseRate;
func Handling::minimum() -> UInt64 { return super::minimum() + 30 }

type Peak <: BaseRate;
func Peak::minimum() -> UInt64 { return super::minimum() * 2 }

type HolidayParcel <: Handling, Peak;
type PeakWithHandling <: Peak, Handling;

val base_minimum <- BaseRate::minimum()
val handling_minimum <- Handling::minimum()
val holiday_minimum <- HolidayParcel::minimum()
val peak_with_handling <- PeakWithHandling::minimum()
```

The base minimum is 100 cents. Handling alone gives 130. For a holiday parcel, `Handling` delegates to `Peak`, which doubles the base. Handling adds 30 on return, giving **230**. For the other tariff, `Peak` doubles the charge after handling, giving **260**. Each chain reaches the 100-cent base once.

Write `super::minimum()` when the next policy in the selected tariff should contribute. Write `BaseRate::minimum()` when the business rule explicitly calls for the unadjusted base. A generic checkout with T constrained by BaseRate can ask for `T::minimum()` before it has an order. If the price depends on a particular parcel’s weight, ask that parcel for its quote with `parcel.quote()`.

Suppose the holiday receipt must also show the unadjusted amount. Inside the tariff, use
`super(BaseRate)::minimum()` to start a fresh lookup at that specific ancestor:

```cod
func HolidayParcel::before_adjustments() -> UInt64 {
    return super(BaseRate)::minimum()
}
```

`HolidayParcel::before_adjustments()` gives 100, not 230. Unlike a direct `BaseRate::minimum()`
call, the named `super` form requires `BaseRate` to be a strict ancestor of the declaring type.

[Type-qualified methods](../spec/Calls.md#type-qualified-methods) · [C3 lookup](../spec/Calls.md#c3-for-type-qualified-calls) · [Syntax showcase](../examples/syntax/showcase.cod)

### Give a price card to the caller

The checkout wants a card it can keep after the holiday calculation finishes. Pass the tariff as a type literal. Let the calculator call the published operation and build the card in its caller's scope.

```cod
data PriceCard { cents:UInt64 }

func card(rate:Type[T]) -> ref PriceCard in there ∀[T <: BaseRate, owner there] {
    return make PriceCard in there { cents <- T::minimum() }
}

func holiday_card() -> ref PriceCard in there ∀[owner there] {
    const ref sample = card(BaseRate) where [here -> there]
    assert sample.cents == 100
    return card(HolidayParcel)
}

const ref offer = holiday_card()
```

The sample stays in `holiday_card` because the call explicitly selects `here`. The final call forwards the checkout's owner. The checkout can still read `offer.cents`, which is 230. Returning the sample instead would let a reference outlive its target.

The argument `HolidayParcel` supplies T. The code that calculates the price is the explicit `T::minimum()` call. A different library could take the same literal simply to look up a tariff name.

[Type literals](../spec/Source.md#type-literals) · [Call arguments](../spec/Calls.md#declaration-and-call-clauses) · [Lexical placement](../spec/Calls.md#forwarded-lexical-placement)

### Put type and value specializations in one method group

A carrier publishes a surcharge for any `ShippingRate` and `Priority`, using the rate types above
and the earlier priority enum. Parcels incur their handling charge and urgent shipments incur a
flat charge of 10. Express the two rules and their intersection in one `func` definition.

```cod
func surcharge(rate:const ShippingRate in S, priority:Priority) -> UInt64
    ∀[const owner S] of {
    (parcel:const ParcelRate in S, Urgent) => parcel.handling + 10;
    (parcel:const ParcelRate in S, _) => parcel.handling;
    (_, Urgent) => 10;
    (_, _) => 0
}
```

For a parcel with handling charge 3, the standard surcharge is 3 and the urgent surcharge is 13.
An ordinary shipping rate incurs 0 and 10 respectively. A caller can pass the parcel through a
`ShippingRate` reference and still get 13. `parcel` names the same readonly object in its actual
owner `S`. The public labels remain `rate` and `priority`. `Urgent` matches a member of `Priority`.

Each `=>` supplies a method. Reordering these arms preserves the result. Omitting the first
leaves two equally applicable, incomparable specializations for an urgent parcel. An integrating
module with extension permission can supply that intersection when it brings the rules together.
Use `case … of` inside a method when a guard or the order of tests carries business meaning.
[Grouped methods and value dispatch](../design/SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch)

### Give distinct stored facts distinct names

When designing both types, names such as `carrier_code` and `label_code` make it clear which
one a caller is reading. When an established interface calls both fields `code`, a child may
shadow the inherited stored field. Each declaration still needs its own initialization.

```cod
data Label { code:UInt64 }
data CarrierLabel extends Label { code:UInt64 }

func Label(value:UInt64) { code <- value }
func CarrierLabel(label_code:UInt64, carrier_code:UInt64) {
    code <- carrier_code
    super(label_code)
}

ref label = make CarrierLabel(7, 9)
ref original:Label = label
val carrier <- label.code
val printed <- original.code
original.code <- 11
```

`carrier` is 9 and `printed` is 7. After the write, `original.code` is 11 and `label.code`
is still 9. A stored-field read starts at the product **view** of its receiver. Even a parent
method called on a child selects its own stored fields through the parent view of `self`.
When both views select the same inherited field declaration, writes are visible through both.

The production compiler reports a legal shadow at the child declaration by default, with a
warning pointing to the nearest ancestor field it hides. Projects may select info or error
severity. Merely inheriting the child field adds no further warning. A repeated field in the
same product, or a collision among a stored field, computed accessor and named method, is a
declaration error when those members become visible together.

[Stored-field selection and shadowing](../design/DomainLanguageDesign.md#product-storage-inheritance)
[Production shadow diagnostic](../design/DomainLanguageDesign.md#production-diagnostic-for-a-shadowed-stored-field)

### Choose a field read, a named action or a call operator

A stock card exposes the number of units available and lets a caller reserve some of them.
The card starts with at most as many reserved units as it has on hand.

```cod
data StockCard { on_hand:UInt64, reserved:UInt64 }

const func StockCard.@available() -> UInt64 { self.on_hand - self.reserved }

func StockCard.reserve(units:UInt64) -> bool {
    if (units > self.available) return false
    self.reserved <-:+ units
    true
}

func (const StockCard in O).held_units() -> ref const UInt64 in O ∀[const owner O] {
    self.reserved
}

ref card = make StockCard {
    on_hand <- 9
    reserved <- 2
}
val before <- card.available
ref held:const UInt64 = card.held_units()
val booked <- card.reserve(3)
val after <- card.available
```

`before` is 7, `booked` is true, `after` is 4 and the borrowed `held` now reads 5. The
accessor marker `@` occurs in its declaration. The caller writes `card.available`.
It returns independent bits. The named action `reserve` signals a state change and needs a
writable receiver. `held_units` names the receiver owner because its result borrows a field.
The result is readonly and its lifetime remains bounded by that actual owner.

Write `const func` or `const proc` on a [short readonly instance head](../spec/Calls.md#short-and-explicit-instance-receivers).
The `available` accessor borrows the card for reading and has no allocation authority through
its unnamed receiver owner. The short head of `reserve` requires writable access.
Both methods have a fixed `self` slot. Inside `reserve`, `self.reserved <-:+ units` can update
the field, while `self = other` is an error.
A writable accessor can change its receiver on every read. Give
that behavior an action name when callers should count invocations. A writable receiver alone
grants no property setter, and a readonly receiver alone promises no purity. The target is
selected once before the written arguments. Later rebinding of the source reference slot does
not redirect a call already being prepared.

A weight limit reads naturally as a predicate. Give the product a call operator when clients
should apply the configured instance directly or pass it to a synchronous `here` parameter.

```cod
data WeightLimit { maximum:UInt64 }
const func WeightLimit.(())(weight:UInt64) -> bool { weight <= self.maximum }
func fits(here allowed(n:UInt64) -> bool, weight:UInt64) -> bool { allowed(weight) }

ref limit = make WeightLimit { maximum <- 12 }
val fits_at_limit <- limit(12)
val fits_over_limit <- fits(limit, 13)
```

`fits_at_limit` is true and `fits_over_limit` is false. `make` constructs the instance. Both later calls
use its initialized receiver. Write the short head when the interface only needs the receiver’s
access. To expose a borrow from the same object, name its owner in the head and in the result:

```cod
func (const WeightLimit in O).(())() -> ref const UInt64 in O ∀[const owner O] {
    self.maximum
}
ref maximum:const UInt64 = limit()
```

The zero-argument overload lends the field while its actual owner is live. The same head lets
another parameter require that owner. The `const` inside `(const WeightLimit in O)` governs receiver
access, the result lends readonly access, and `const owner O` withholds allocation authority. To keep a selected `func`
for later use, give the functor value its actual owner and keep the receiver live through every call.

[Accessors, member names and receiver owners](../design/DomainLanguageDesign.md#receivers-in-field-accessors-and-member-methods)
[Functor receivers and synchronous use](../design/DomainLanguageDesign.md#functor-receivers-and-callback-arguments)
[Callable values and owner dependencies](../design/CallableStorageAndHereAccess.md#function-value-and-functor-value)

## Use knowhow to compare independently authored types

A command-line classifier needs to know whether an argument matches a spelling. A tool that sorts suggestions has a different question. Both `"--ru"` and `"--pu"` sort before `"--run"`, but only `"--ru"` matches its first four characters. Give the sorting operation its own contract. That lets a module compare text with a collection of Runes even when it owns neither type.

For a Haskell reader, CoD's **knowhow declaration** plays the role of the *class declaration*. The `ordering` vocabulary gives the relationship a name and declares its operation family. Each operand is a readonly loan with its own actual owner. The `proc` ceiling allows an in-memory implementation to be a function and a transaction-backed implementation to be a procedure.

```cod
default export knowhow CrossComparable[A,B] {
    default export proc cross_cmp(a:const A in L, b:const B in R) -> Ordering
        ∀[const owner L, const owner R]
}
```

The **implementation block** plays the role of the *instance declaration*. Here is the selectable text adapter in `text_order.cod`. It imports the contract, uses the standard scalar order for Runes and publishes its interpretation. Both cursors start at their own input. The first differing Rune decides the order. If all common pairs compare equal, the first cursor to reach its end identifies the shorter input.

Declare `order` alongside the cursors. Its initial `EQ` covers two empty inputs. Each comparison updates that slot. On a mismatch, `return order` leaves `cross_cmp` before either cursor advances. A return inside `{{ ... }}` would finish only that inner call. [Loop body scope](../spec/Iteration.md#loop-body-scope)

```cod
"""Compare a command-line argument with a sequence of Unicode scalars."""
default {}

import "ordering" CrossComparable
using "ordering" { Ordering {..}, cmp }
using "containers" Iterable
using "string" String

export knowhow CrossComparable[String,R] ∀[R <: Iterable[Rune]] {
    export func cross_cmp(text:const String in S, runes:const R in T) -> Ordering
        ∀[const owner S, const owner T] {
        view left := text.iter()
        view right := runes.iter()
        val order <- EQ
        while (left.has_current()) {
            if (!right.has_current()) { return GT }
            order <- cmp(left.current(), right.current())
            if (order != EQ) { return order }
            left.advance(); right.advance()
        }
        if (right.has_current()) { return LT }
        return order
    }
}
```

The two `export` prefixes serve different callers. A tool using only the bare call can select
`cross_cmp`. A generic client can select the enriched `CrossComparable` head to satisfy the
constraint on `compare_pair`. Removing the prefix from the head leaves direct calls available
and keeps this module from supplying that constraint. Here `default {}` asks callers to make
their selection explicit. See the [default entries in `ordering`](../spec/libraries/Ordering.md#public-module).

The **constraint in `∀`** plays the role of the *class constraint*. A generic client names the relationship once, then uses an ordinary free call in its body. The consuming module selects the adapter that supplies the implementation for these actual types.

```cod
# comparison.cod
"""Compare a pair using the caller's chosen cross-type order."""
default {}

using "ordering"

export func compare_pair(a:const A in L, b:const B in R) -> Ordering
    ∀[A, B, CrossComparable[A,B], const owner L, const owner R] {
    return cross_cmp(a, b)
}
```

The consuming module selects `cross_cmp` for the direct call and `CrossComparable`
for the call through `compare_pair`.

```cod
using "./comparison.cod" compare_pair
using "./text_order.cod" { CrossComparable, cross_cmp }
val direct <- cross_cmp("--ru", Rune["--run"])
val through_generic <- compare_pair("--ru", Rune["--run"])
```

Under the [operation identity rules](../spec/Calls.md#knowhow-operation-identity-and-calls),
selecting the adapter’s head alone also permits the published
`CrossComparable::cross_cmp("--ru", Rune["--run"])`. Use that qualification when two
policies publish the same operation name. Select a short alias for repeated use.
The [parcel comparison](../design/ModuleWorlds.md#two-orders-for-the-same-parcels) uses
both policies in one client.

Both calls return `LT`. Four Rune pairs compare equal, then the left cursor is exhausted while the right still has `"n":Rune`. The array belongs to the static owner. A runtime text argument can belong to a different owner. To see what module selection contributes, replace the adapter selection with `using "ordering"` in a client with no other text adapter. The contract and operation are visible, but the required implementation for these operands is missing. An unrelated free function with the same name cannot satisfy the constraint. A procedure-only cursor needs an implementation and calling context that admit its procedure operations. For an order intrinsic to one domain type, use `Comparable[T]` and `cmp`. [Ordering](../spec/libraries/Ordering.md) · [Knowhow selection](../spec/Modules.md#selecting-knowhow-implementations)

### Match a scanned seal to a manifest

A scanner can check whether a scanned seal matches the manifest without defining an order
on seals. The seal module publishes the `CrossEq` head for generic clients and the
`cross_eq` operation for direct calls. Each client selects the entry it needs.

```cod
# seals.cod
"""Check a scanned seal against the seal recorded on a manifest."""
default {}

import "ordering" CrossEq

export data ScannedSeal { serial:UInt64 }
export data ManifestSeal { serial:UInt64 }

export knowhow CrossEq[ScannedSeal,ManifestSeal] {
    export func cross_eq(scan:const ScannedSeal in S, expected:const ManifestSeal in M) -> bool
        ∀[const owner S, const owner M] {
        return scan.serial == expected.serial
    }
}
```

A helper shared by scanners and other clients can ask for the one operation it uses.

```cod
# matching.cod
"""Let clients match two values using their selected equality relation."""
default {}

using "ordering" { CrossEq, cross_eq }

export func matches(a:const A in L, b:const B in R) -> bool
    ∀[A, B, CrossEq[A,B], const owner L, const owner R] {
    return cross_eq(a, b)
}
```

```cod
# In the receiving module, with scan and expected in their respective owners
using "./matching.cod" matches
using "./seals.cod" CrossEq
val accepted <- matches(scan, expected)
```

A scan of 17 matches a manifest seal of 17 and fails to match 18. The client selects the enriched head, and the helper binds the operation in its own module. This block supplies neither `cross_cmp(scan, expected)` nor `cross_eq(expected, scan)`. [Cross-type equality](../spec/libraries/Ordering.md#cross-type-equality)

### One matcher for both cases

Keep `matching.cod` unchanged. An audit that compares two stored spellings can use the same helper that compared a scan to the manifest.

```cod
using "./matching.cod" matches
using "cod/operators" Eq

val equal <- matches("A1", "A1")
val distinct <- !matches("A1", "a1")
```

Both results are true. The library declares that `CrossEq[T,T]` [reduces to `Eq[T]`](../spec/libraries/Ordering.md#relations-between-the-four-heads). The helper's `cross_eq` uses exact String equality here. In a separate client select [`AsciiBinCode` and its enriched `Eq`](#keep-the-first-spelling-of-a-bin-code) and pass `"A1":AsciiBinCode` and `"a1":AsciiBinCode`. The same helper now finds a match. No test of the types appears in the helper.

### Declare a relation in your own library

Suppose a scanner vendor wants to recognize two scans by serial number by default. Another scanner model carries a plant code as well. Its author needs to be able to supply a more discriminating implementation. Declare the two policies alongside the heads they govern.

```cod
"""Match seals using the identity chosen for each scanner model."""
default {}

export knowhow HasSerial[T] {
    export proc serial(scan:const T in S) -> UInt64 ∀[const owner S]
}

export knowhow SameSeal[T] {
    export proc same_seal(a:const T in L, b:const T in R) -> bool
        ∀[const owner L, const owner R]
}

export knowhow SealMatch[A,B] {
    export proc accepts(a:const A in L, b:const B in R) -> bool
        ∀[const owner L, const owner R]
}

knowhow SealMatch[T,T] reduces to SameSeal[T] ∀[T] {
    accepts = same_seal
}

knowhow SameSeal[T] defaults via HasSerial[T] ∀[T] {
    proc same_seal(a:const T in L, b:const T in R) -> bool
        ∀[const owner L, const owner R] {
        return serial(a) == serial(b)
    }
}
```

Read `reduces to` as a direction to use the mapped operation and `defaults via` as a way to supply a missing implementation. For two scans of one type, `accepts` always uses `SameSeal`. With only the selected `HasSerial` implementation, two serials of 17 match. Supply a `SameSeal` implementation that checks both plant and serial, and 17 from two plants no longer matches. That call skips the fallback body entirely. For a scan and a distinct manifest type, supply `SealMatch[Scan,Manifest]` directly. [Knowhow relations](../spec/Calls.md#knowhow-relations) · [What a selection carries](../spec/Modules.md#publishing-knowhow-relations)

### Use a comparison to answer an equality question

The same `matches` helper can check a command-line flag. In a separate client, select the text adapter’s `CrossComparable` head. This makes its comparison available to the helper. Select the short name `cross_eq` as well if the client calls it directly.

```cod
using "./matching.cod" matches
using "./text_order.cod" CrossComparable
using "ordering" cross_eq

val exact <- cross_eq("--run", Rune["--run"])
val through_helper <- matches("--run", Rune["--run"])
val short_argument <- matches("--ru", Rune["--run"])
```

Both exact checks return true. The shorter argument gives false. Here no explicit equality implementation applies, so each check calls the selected comparison once and tests its result against `EQ`. The adapter is a function for these operands, so a function can make either call. If an explicit equality implementation applies, selection starts there. An ambiguous choice is an error. [Equality selection](../spec/libraries/Ordering.md#cross-type-equality)

In the [flag matcher](#match-a-flag-against-a-static-spelling), the exact branch can use `cross_eq(text, spelling)` with these selections. The prefix branch still needs to check how much of the spelling matched.

### Match a flag against a static spelling

For an exact flag, compare the whole argument with the spelling. For a prefix such as `--ptr-bits=`, accept more text after the spelling. `zip` stops when either input ends, so a run of equal pairs alone cannot distinguish a complete prefix from a truncated argument. Count the matching Runes in the array’s [index type](../spec/libraries/Collections.md#array-size-and-index-type), here `UInt32`, and compare that count with the array’s size.

In a separate client, select just `cross_cmp` from the adapter for the direct call. The `String` selection supplies the text iterator for `zip`. The builtin Rune array already has its iterator. The classifier can borrow a `CString` argument as a readonly `String` while the spelling stays in the static owner.

```cod
using "ordering" Ordering { EQ }
using "containers" zip
using "string" String
using "./text_order.cod" cross_cmp

func matches_argument(text:const String in S, spelling:const array[Rune] in T,
    prefix:bool) -> bool ∀[const owner S, const owner T] {
    if (!prefix) { return cross_cmp(text, spelling) == EQ }

    val matched:UInt32 <- 0
    for { val actual <- first, val wanted <- second } := zip(text, spelling) {
        if (actual != wanted) { return false }
        matched <-:+ 1
    }
    return matched == spelling.size
}
```

The [booter’s classifier](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/booter/cod/__main__.cod#L51-L78) selects `cross_cmp` from its own [ArgumentOrder.cod](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/booter/cod/ArgumentOrder.cod#L1-L23). The classifier calls the operation directly, so that module only needs to export `cross_cmp`. A client of `compare_pair` also needs the `CrossComparable` head from the adapter.

- `matches_argument(text, Rune["--run"], false)` recognizes `--run`. Both `--ru` and `--run!` remain source operands.
- `matches_argument(text, Rune["--ptr-bits="], true)` recognizes `--ptr-bits=32`. The booter then [asks for a separate argument](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/booter/cod/__main__.cod#L290-L295). With `--ptr-bits:32`, the colon mismatches the final required Rune, so the argument remains a source operand.

[Command-line cases](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/workloads/level-2/booter-cli/check.sh#L24-L52) · [Pair visits and exhaustion](../spec/libraries/Collections.md#iterables-and-zipped-traversal)

## Choose a callable by its dependencies

### Pass state explicitly, or borrow the caller's live work

Use **function value** for a capture-free selection (`func …`). Use **functor value** for a
call operator bound to a receiver in its owner (`func … in O`). Choose the latter when a
pricing rule needs that particular receiver on every call. A function-valued holder or
symbol accepts function values. A functor-valued one accepts functor values.
[Function value and functor value](../design/CallableStorageAndHereAccess.md#function-value-and-functor-value)
The [weight-limit example](#choose-a-field-read-a-named-action-or-a-call-operator) supplies a
receiver when the selected rule carries its own configuration. A capture-free selection takes
its runtime state as explicit inputs. For example, billing can select this calculation and
supply the fee with each call:

```cod
func add_fee(total:UInt64, fee:UInt64) -> UInt64 {
    total + fee
}

func quote = add_fee
val quoted <- quote(100, 2)
```

`quoted` is 102. A storable function has no enclosing runtime capture. Referring to a factory's local
fee from such a function is rejected even when that local is readonly. Store the fee as data and
pass it explicitly when the calculation must remain available later.

Use `here` for work that runs while its supplier's activation and referenced owners are live. It can
operate on the supplier's actual slots:

```cod
func twice(here visit() -> void) -> void {
    visit()
    visit()
}

func count_quotes() -> UInt64 {
    val count:UInt64 <- 0
    twice() { count <-:+ 1 }
    count
}
```

`count_quotes()` returns 2. Each invocation updates the caller’s `count`. The single-brace body
completes normally and its void callback contract discards the transfer result. A receiver may
forward that work synchronously to another compatible `here` parameter. Its lifetime ends
with the supplying activation.

A function's own statements cannot call named or symbolic procedures. Use a procedure when the
operation itself needs that authority.

A `here` body written in a procedure keeps its lexical permissions when a function invokes it.
That permits a general function library to drive caller-supplied work without giving the library's
own statements permission to access dynamic bindings. The choice of braces also controls return
and exception destinations; choose those boundaries deliberately.

A named procedure is directly callable. A local, ordinary parameter or result cannot hold a
procedure value. A cap-qualified `functor` can initialize an action in its receiver’s owner.
For delayed business work, keep the operation's data and dispatch to a named procedure in the
delivery context. A synchronous callback uses `here` while that context is still live.

See [callable kinds](../design/CallableStorageAndHereAccess.md#callable-value-kinds),
[function inputs](../design/CallableViewsAndCaptures.md#callable-owners-and-captures) and
[direct lexical access](../design/CallableViewsAndCaptures.md#here-callables-and-direct-lexical-access).

### Pass a stateless rule by name

Use a [`functor` declaration](../spec/Source.md#owned-callable-declarations) to define a stateless
[owned callable](Glossary.md#owned-callable) once. Let an established operand supply the
placement. In this example frameLength and payload share owner g and the Manifest cap.
The grammar supplies its current draft when the rule runs.

```cod
Manifest::functor readCopy() -> bool {
    named("copy", "copy name")
    keyword("from")
    return target("source frame", 2)
}

functor isEmpty(n:ByteLength) -> bool { return n == 0:ByteLength }
```

Select [`ByteLength`](../spec/libraries/Bytes.md) from `pcl`. Use `isEmpty(0:ByteLength)` directly, or write `func test = isEmpty` to pass the function on.
Call `readCopy()` directly under the current Manifest supplies. Neither call needs a grammar
owner. In the grammar builder, use the procedure as an alternative and the function as a mapper.
Select the operations and the implementations that Manifest inherits from Parsing.

```cod
using "monad" { (>>=), (<|>), (<&>) }
using "pcl/Rules.cod" { Monad, Alternative }

action frame = (frameLength >>= payload) <&> isEmpty
action rule = frame <|> readCopy
```

`isEmpty` and `readCopy` each select their own [singleton](../spec/Storage.md#read-only-singleton-results)
in g. Write the name directly in a composition. When you need the reference itself, name its
owner explicitly:

```cod
const ref copy = make ℩ readCopy in g
const ref same = make ℩ readCopy in g
assert copy is same
```

Both references designate the same readonly receiver. Each call still reads its own input.

If neither operand establishes the owner, write `action rule in g = readCopy <|> readRoute`.
To name the selection, write `action copy in g = readCopy`.

### Keep configuration on the receiver

Ask what the rule must remember between calls. `isEmpty` receives a length on each call.
`readCopy` sees the current parser session and draft through dynamic bindings. Both are
stateless. The frame reader remembers the limit chosen when the grammar was built.

```cod
data InlineFrame { maximum:ByteLength }
func InlineFrame(n:ByteLength) { maximum <- n }

const proc InlineFrame.(())() -> ByteLength {
    named("frame", "frame name")
    lexeme("[")
    cut()
    val n <- byte_count(self.maximum, "payload length")
    described("closing payload bracket") {{ lexeme("]") }}
    return n
}
```

In the grammar factory, construct the receiver with its limit.

```cod
Manifest::action frameLength = make InlineFrame(limit) in g
```

The constructor receives `limit` once. Each later `frameLength()` reads a fresh length from
the input and checks it against `self.maximum`. With `frame first [4]:ABCD`, a limit of 4
admits the length and a limit of 3 rejects it. Both receivers can live in the same grammar
owner. Sharing one singleton would lose the choice of limit.

`const` makes the receiver read-only through this method. It still carries state. Use
`const func` for a read-only method that needs only function permissions. Use a writable
receiver method when the operation must update the receiver's fields.
[Owned callables](../spec/Calls.md#owned-callables) ·
[Complete choice and failure cases](../design/ParserCombinatorLibSupport.md#stateless-rules-as-operands)

### Retain an archive policy in its owner

For an immediate lookup, call `shelf_for_batch(filing_batch(id))`. For a workflow that applies
the policies later, use those same names as operands. The supervisor needs the current duty
and output bindings at each call. Include both in its cap.

```cod
export functor filing_batch(id:ReportId) -> FilingBatch {
    return ((id:UInt64) / 1000):FilingBatch
}

export functor shelf_for_batch(batch:FilingBatch) -> ArchiveShelf {
    return ((batch:UInt64) / 10):ArchiveShelf
}

export cap Supervision { using @on_duty, using @print }

export Supervision::functor consult_supervisor(team:UInt64) -> bool {
    behave @print(50 + team)
    return @on_duty != 0
}
```

The desk can allocate receivers. Its `report` stage takes a `BookingOutcome` and files a
`ReportId`. Its shipment workflow runs without arguments. Select `(·)` and `(<$>)` from
the bundled `"monad"` module. Bind the archive policy once in the desk
and use the operator that matches the source.

```cod
func locate in desk = shelf_for_batch · filing_batch
action shelve_report = locate · report
action shelve_shipment = locate <$> shipment(request, limit, report)
action check in desk = consult_supervisor
```

Calling `shelve_report(outcome)` files once. For report 171080 the batch is 171 and the shelf is 17.
Calling `shelve_shipment()` runs the shipment first. A failed quote skips the archive policy.
If a policy takes a quote and returns a ready filing action, write `locate <$> policy(quote)`.
This selects the action now and runs it on invocation. A later `check(team)` consults the duty
binding installed for that call. The receivers stay usable through valid borrows while the desk lives.

If a library exposes only an ordinary overloaded function, give the desired signature a name
in the client. For example, `functor batchFor(id:ReportId) -> FilingBatch { return filing_batch(id) }`
selects the overload accepting a report ID. Use `batchFor` in the composition.
[Effects Composition](#effects-composition) ·
[Migrating a named family](../design/CallableStorageAndHereAccess.md#migrating-a-named-family) ·
[Function composition](../design/SymbolicDynamicScope.md#function-composition) ·
[Mapping a report action](../design/CallableViewsAndCaptures.md#mapping-a-report-action)

### Choose which dynamic context an operation should observe

A procedure is appropriate when an operation depends on installed dynamic context. A direct named
procedure call uses current bindings. Symbolic calls also select the operation through a symbol:
`behave` uses the current dynamic values, while `perform` temporarily installs the selected
handler's saved dynamic values.

This module-scope example distinguishes those values from a live lexical fee:

```cod
symbol @rate:UInt64
proc @quote() -> UInt64

val fee:UInt64 <- 1
effect @rate <- 10
effect @quote() -> UInt64 { return @rate + fee }

fee <- 2
effect @rate <- 20
val saved <- perform @quote()
val current <- behave @quote()
val scoped <- {{
    effect @rate <- 30
    behave @quote()
}}
val restored <- @rate
```

`saved` is 12: the installation saved rate 10, and the live lexical fee is now 2. `current` is 22.
`scoped` is 32, and `restored` is 20 after the inner full scope ends. `effect` installs a scoped
binding. `perform` and `behave` invoke an installed handler; neither is another installation syntax.

Choose `behave` when work should adapt to the active caller context. Choose `perform` when it should
use the symbolic values retained when that handler was installed. Both preserve the handler's
lexical accesses and restore bindings on scope exit, including unwind. Restoration does not undo
writes through valid references, copy a regional graph or extend its owner's lifetime. A quoted
rate retained as a symbolic value is consequently different from freezing an entire invoice.

See [call forms](../design/SymbolicDynamicScope.md#functions-and-procedures),
[capture and restoration](../design/SymbolicDynamicScope.md#captured-values-and-call-behavior) and
[symbolic snapshots](../design/CallableViewsAndCaptures.md#symbolic-snapshots-at-definition-activation).

For a function-valued symbol declared as `func @score()->UInt64`, prefer
`return @score()` inside a procedure. This reads the installed function and calls it.
With a procedure symbol, the same spelling calls the lexically selected family.
Use `perform` or `behave` when the caller wants the installed procedure handler.
[Call by symbol kind](../design/SymbolicDynamicScope.md#calling-a-function-valued-symbol)

When installing a family, account for the incoming bindings of all its visible methods. Suppose
the ordinary shipment quote reads `@base` and a refrigerated quote also reads `@cold`.
Under the pre-2.0 rule the installing scope must supply both for replay, even for a batch of
ordinary shipments. If the refrigerated method installs its own `@cold` before every use,
only `@base` remains an incoming requirement. A helper called inside that installation shares
its binding. An independent extension in a different module view adds no requirement here.
[Family-wide effects](../design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20)

### Keep symbolic procedure families at integration boundaries

Decide what a billing client needs to select. A client that installs its own tariff needs the
typed symbol. Write `export symbol @quote:proc() -> UInt64` or, for an existing declaration,
`export symbol @quote`. The vocabulary can keep its own implementation private.
[See the two tariffs](../design/ModuleWorlds.md#selecting-a-symbolic-procedure-family).

A provider contributing the first method needs the empty family too. Write
`export proc @quote() -> UInt64` or add `export proc @quote` after the typed declaration.
Both choices [publish the family](../spec/Modules.md#publishing-a-symbol-and-its-family).

For a rate supplied as data, use `val @rate:UInt64` to save its value at installation.
Use `ref @rate:UInt64 in O ∀[owner O]` when billing should observe later edits
to the selected cell. With `ptr @limit:const UInt64 in O ∀[owner O]`, an absent cap permits
spending, while a cap of zero permits none. [Symbol declarations](../spec/Calls.md#declaring-a-symbol-by-kind-or-by-type)

Prefer an ordinary named function or procedure when the program wants one implementation. A caller
that should obey the active policy can select the vocabulary identity with `symbol from` and call
`behave` or `perform`. Ordinary callers rarely need `using proc` or `import proc`. A direct call to
a lexically selected family would bypass an active replacement for that operation.

The companion guide puts this decision into practice by routing two detectors' requests and tracing a missing or misplaced handler. [Facing Complexity with Scoped Effect Composition](https://github.com/e-wrks/cod-effects/blob/main/docs/ScopedEffectComposition.md)

Suppose the billing engine calls `behave @quote(shipment)`, and the carrier tariff supplies
a fixed fee for each shipment type. Its family needs no incoming bindings. Selecting that
family in the command entry gives billing its default handler:

```cod
using "./carrier-tariff.cod" proc @quote
using "./billing.cod" rate_pending_shipments

rate_pending_shipments()
```

If a tariff method instead needs an application-supplied rate, the entry can still select the
family. Establish the rate, then execute `effect proc @quote` before running the batch. Even
a method unused by this batch counts toward the family's capture. [Late capture example](../design/AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults)

Use `import proc` only when a module needs to **contribute a method to that same operation**. For
example, an integration package may add a rate for its own refrigerated shipment type and publish
the extended family for the entry to install. Write `import "./carrier-tariff.cod" proc @quote;`
to select the carrier’s symbol and gain extension permission. If the package already selected
that vocabulary identity with `symbol from`, the import reuses it. A different identity conflicts. Downstream billing code can keep using the
vocabulary identity. When one call simply needs a different calculation, give that calculation an
ordinary name. [Module selection](../design/ModuleWorlds.md#default-and-complete-public-selections)

To replace a policy just for one batch, install the complete set of local methods together. Suppose
`@credit` has the public signature `proc(Priority) -> UInt64`. Inside the following scope each urgent
shipment receives one credit. On scope exit the previous policy is restored.

```cod
{{
    effect @credit -> UInt64 {
        (Urgent) => { return 1 }
        (_) => { return 0 }
    }
    rate_pending_shipments()
}}
```

Here the batch requests the installed policy with `behave @credit(priority)`. The symbol signature
supplies the enum domain and the wildcard covers every remaining member. Installing this group
changes one dynamic binding. Publishing a reusable extension uses the module's procedure family.
[Grouped handler installation](../design/SymbolicDynamicScope.md#installing-a-local-family-with-several-methods)

## Effects Composition

A shipping desk can know the order before it knows the booking outcome. When the outcome arrives, the desk can prepare a filing job. Printing and choosing the report number belong to the later call that files it. Select the operators from `monad`. In this example `record` is an action bound in `desk` with two inputs, `UInt64` and `BookingOutcome`. The desk has authority to allocate the new receivers.

```cod
using "monad" { Ordinary, Monad, ($), (\), (·), (<$>), (<&>), (>>=), join }

action for_order:[BookingOutcome -> ReportId] from (@report_base, @print) in desk = record $ order
action file:[-> ReportId] from (@report_base, @print) in desk = for_order $ outcome
```

Read the type after each binding. `for_order` still needs a booking outcome. `file` needs zero arguments and still has work to do. Both actions can be built before `@report_base` and `@print` are installed. Later, `file()` uses the bindings active at that invocation. For order 17, outcome 1080 and report base zero, it prints `33` and returns report 171080. Calling `file()` again files again. The desk must remain live while the job is used. [Booking operation](https://github.com/e-wrks/cod-effects/blob/4b97c693e695fe0bf6a1ed6f1ea4bdf30758423b/applications/monad/audit.cod#L7-L10)

A bits argument saves the value it has at binding. A reference argument retains its selected
target and declared access. `report $ read_outcome()` calls `read_outcome()` now and saves the
outcome for `report`. To compute the outcome later, have the desk prepare three steps: ask for
a quote, book at that quote and file the resulting `BookingOutcome`.

The `from` lists above state which symbols the filing jobs need. They do not select a rule for
sequencing. Declare a common [cap](../spec/Calls.md#asserting-and-forwarding-a-cap) for the three
steps. `extends Ordinary` lets `Shipping` inherit the selected `Monad[Ordinary]` implementation.
Including the same three symbols without `extends` would not provide that implementation.

```cod
cap Shipping extends Ordinary { using @tariff, using @report_base, using @print }

proc shipment(request:const QuoteRequest in O, limit:const BookingLimit in O,
              report:const ReportRequest in O)
    -> action[-> ReportId] with Shipping throwing QuoteUnavailable in O ∀[owner O] {
    Shipping::action ask = request
    action book:[Quote -> BookingOutcome] with Shipping in O = limit
    Shipping::action file = report
    return ask >>= book >>= file
}

# In the desk, with the archive policies selected
action job = shipment(request, limit, report)
action shelve = job <&> filing_batch <&> shelf_for_batch
```

Use `Shipping::action` when only the cap needs stating. Write `with Shipping` when you also
want to show the input and result, as for `book`. Both binds preserve `Shipping`. The caller
supplies all three symbols when it invokes the job. The cap installs none of them.
[Bind and invocation](../spec/libraries/Monad.md#invocation-contracts-under-composition)

`shelve()` requests a quote, books at that quote, files the outcome and maps the returned report number to a batch and shelf. Report 171080 gives batch 171 and shelf 17. If the quote fails, the same failure reaches the caller and the remaining stages are skipped. `mapper <$> job` gives the mapper-first spelling for one result map. If a stage returns another action, that selection is its result. Use `join(ask >>= filing_policy)` when both operands are under `Shipping` and the job should also run the filing selected by the policy. [Earlier shipment and filing policy](https://github.com/e-wrks/cod-effects/blob/4879f60559a31375a1ef11a0889013a7ddf17523/applications/monad/shipping.cod#L10-L42) · [Mapping the ready shipment](https://github.com/e-wrks/cod-effects/blob/4879f60559a31375a1ef11a0889013a7ddf17523/applications/monad/shipping.cod#L99-L103) · [Mapping, sequencing and join](../spec/libraries/Monad.md#operation-families)

### Read tight and loose argument binding

`\` and `$` each bind the next formal to the supplied value. Tight, left-associative `\` lets you supply successive arguments. `record \ order \ outcome` prepares the same filing job as `(record $ order) $ outcome`. Use `$` when the callable on its left is an entire composition.

| Expression | Grouping | What the caller still supplies |
| --- | --- | --- |
| `shelf_for_batch · filing_batch $ id` | `(shelf_for_batch · filing_batch) $ id` | A final `()` computes the shelf for the known report ID. |
| `filing_batch · record \ order` | `filing_batch · (record \ order)` | A booking outcome. Calling this stage with it files the report and computes its batch. |
| `filing_batch · record \ order $ outcome` | `(filing_batch · (record \ order)) $ outcome` | A final `()` files and returns the batch. |

These fragments assume the configured receivers are in the desk. A bare `functor` name selects its readonly singleton there once the owner is established. The same precedence explains `f \ x + y` and `f $ x + y`. The first binds `x` before `+`, while the second binds the sum. Constructing the receivers requires storage and can fail. The receivers’ declared incoming effects are needed when they run. [Argument binding](../spec/libraries/Monad.md#binding-one-argument) · [Standard precedence](../spec/Source.md#standard-operator-vocabulary) [Archive receiver example](#retain-an-archive-policy-in-its-owner)

The `monad` author establishes that grouping once, in the module defining these families:

```cod
infix left 1700 (\)
infix right 900 (·)
infix right 800 ($)
```

The shipping desk selects those operators with `using`. It inherits their ranks and directions;
adding an overload cannot change how the expression groups.
[User-defined infix fixity](../spec/Source.md#user-defined-infix-fixity)

### Forward the inputs still needed at filing time

After binding the order, the filing receiver must still accept the outcome. A library author
can preserve the remaining formal contracts with a pack instead of collecting the arguments
in an array. Here is the by-value case from `monad`:

```cod
data BoundValue[I, R..., A, X, F, owner O] {
    action target:[I, R... -> A] throwing X from F in O,
    saved:I,
}

const proc BoundValue[I, R, A, X, F].(())(rest:R...) -> A throwing X from F {
    return self.target(self.saved, rest...)
}
```

For `record $ order`, `R` contains just `BookingOutcome`. Calling `for_order(outcome)` forwards
`order` and `outcome` in that order. For `for_order $ outcome`, the new pack is empty:
`file()` supplies no further arguments. A borrowed input in a longer pack keeps its access and
owner requirements. [Formal parameter packs](../spec/Calls.md#formal-parameter-packs) ·
[Binding factories](../spec/libraries/Monad.md#an-ordinary-residual-receiver)

### Pass a fresh result to a continuation

Suppose a parser delivers a lexical record and the next step only needs to inspect it.
A library helper can receive the record locally and lend it to the continuation. The same
helper can pass a scalar to a continuation that takes independent bits.

```cod
proc apply(action x:[-> A] with M in G,
           ∃[arg P, A -> P] action k:[P -> B] with M in G)
    -> B ∀[cap M, view A, view B, const owner G] {
    view a:A := x()
    return k(a)
}
```

Unlike `>>=`, `apply` runs the actions immediately. The caller supplies the actions, not P.
The prefix on `k` asks whether the fresh result A can be passed to its actual formal P.
For a `Hit[G]` record, `view const Hit[G]` can borrow the slots for the call. A continuation
that needs to keep those slots after `apply` returns cannot use that borrow. For a `UInt64`
result and a `UInt64` formal, the continuation gets the bits instead.
[Argument contracts](../spec/Source.md#view-and-argument-contract-binders) ·
[Passing a result](../spec/Calls.md#passability-at-an-action-parameter)

### Read it with Haskell experience

Haskell calls `f x y` **function application by juxtaposition**. CoD’s `f \ x \ y` borrows its left grouping. Haskell’s `f . g $ x` is a useful way to read CoD’s `f · g $ x`. In CoD that expression prepares a ready action whose `()` runs `f(g(x))`. CoD’s `$` also binds more tightly than mapping, so `mapper <$> report $ outcome` maps the ready job `report $ outcome`. [Haskell application syntax](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html) · [Haskell fixities](https://www.haskell.org/onlinereport/haskell2010/haskellch9.html)

The distinction shows up in `f $ g $ x`. Both languages group it as `f $ (g $ x)`. In CoD, if `g` is unary, the argument supplied to `f` is the ready action `g $ x`. That is useful when `f` schedules or stores work. If `f` needs the ordinary result of `g`, write `f · g $ x`. Similarly, `<$>` and `<&>` spell the two directions of `fmap` for ready actions. The familiar operator shapes tell you how to read the expression. The CoD action signature tells you which arguments are still needed and which invocation requires the effects. [Haskell mapping operators](https://github.com/ghc/ghc/blob/ghc-9.8.2-release/libraries/base/Data/Functor.hs#L94-L119)

### Decide whether a false result should skip work

A rejected item needs no approval check, but the desk still needs a label for the rejection.
Here `item`, `customer` and `supervisor` are ready Boolean actions. The unary functor value
`approval_label` maps a Boolean to a label. All four receivers share an owner in which the desk
can allocate.

```cod
using "monad" { both, either, (<&>) }

action approved = both(item, either(customer, supervisor))
action displayed = approved <&> approval_label
```

Constructing `approved` prepares both operands. When `displayed()` runs, a false `item` skips
both approval checks. The mapper still receives false. If the item passes, a true `customer`
skips `supervisor`. A false `customer` runs `supervisor`.

Use `<|>` for [choice under Alternative](../spec/libraries/Monad.md#parser-choice-and-sequencing).
For example, `readCopy` returns false after it recognizes a copy. In `readCopy <|> readRoute`
the route rule must then stay idle. [Migrating Boolean actions](../spec/libraries/Monad.md#migration-from-v060)

### Supply the current parse to a reusable grammar rule

A transfer manifest accepts both inline frames and references to earlier frames. The grammar keeps the inline payload limit in `inline` and the reference syntax in `alias`, both in owner `G`. Each call to `choose_frame` receives the source bytes and line index in `S`, the session and diagnostic in `P`, and the two result destinations in `N`. Its synchronous `here` arguments can use all of them directly.

```cod
ordered_choice(
    () => {{ parse_inline_frame(inline, source, lines, run, issue, frame) }},
    () => {{ parse_frame_reference(alias, source, run, issue, reference) }},
    run, issue
)
```

The selected `here` parameters require void. Both bodies can end with the parser call itself.
Each invoked parser still updates the session. [Discarding normal tails](#let-the-receiver-decide-when-to-discard)

Write each branch as a complete rule. On `frame dispatch = notice` the inline rule reads the keyword and name, then misses `[`. [Choice](../spec/libraries/Parser.md#backtracking-at-choice) restores the entry checkpoint and tries the reference rule at `frame`. Reverse the two rules and `frame dispatch [4]:ABCD` still works. Neither branch needs a rewind wrapper. With ready actions the same edit is a single line.

```cod
action frame = reference <|> inlineFrame
```

On `frame dispatch [x]:ABCD` both arms reject. Report the bad length at `x` even though the reference rule failed earlier. Adding a final rule that accepts any line would swallow this error. With [pcl](../spec/libraries/Parser.md#committing-to-a-production), commit as soon as the production is known. In the length reader, write

```cod
named("frame", "frame name")
lexeme("[")
cut()
```

Now read the length and the closing bracket. Keep `frameLength >>= payload` intact. The cut covers a malformed payload even after the length reader returns. In the reference reader, put `cut()` after `lexeme("=")`. The common prefix remains open to either rule.

Put recovery around the complete declaration so that a malformed line leaves a diagnostic and the next declaration can still succeed. Keep tentative tree writes in scratch until a branch wins. Use a fresh session and output owner to run the same grammar again. [Earlier manifest caller](https://github.com/e-wrks/cod-seed/blob/e3b437dd31ccb048583ffd81f06d387aba63b0aa/workloads/level-3/transfer-manifest/Manifest.cod#L10-L19) · [Direct lexical access](../spec/Calls.md#direct-lexical-access)

Consider what `target $ inline` would save here. An owned action for the inline parser could retain the rule in `G`. Its remaining formal parameter pack would preserve the owner relationships already established for the target. Binding `inline` supplies `G` alone. A typed action field that names `P` needs that owner in scope when its contract is declared. Calling the parser directly inside the branch lets each invocation supply its own `S`, `P` and `N`. [Formal parameter packs](../spec/Calls.md#formal-parameter-packs) · [Binding one argument](../spec/libraries/Monad.md#binding-one-argument)

### Borrow the current cursor

A nested parse must switch the input bytes and the offset together. Put them in one lexical
record. A [view symbol](../spec/Calls.md#borrowing-a-lexical-record) lets a rule advance the
caller's cursor without taking a snapshot of the offset.

```cod
using "pcl" { SourceBytes, ByteOffset, ByteLength }
using "bytes" (+)
using "cod/operators" (<)

view Cursor[owner S] {
    const ref source:const SourceBytes in S,
    val offset:ByteOffset,
}
view @cursor:Cursor[S] ∀[const owner S]

proc skip_byte() -> void {
    if (@cursor.offset < @cursor.source.size) {
        @cursor.offset <- @cursor.offset + 1:ByteLength
    }
}

proc skip_first(view cursor:Cursor[S]) -> void ∀[const owner S] {
    effect @cursor = cursor
    skip_byte()
}
```

Start at offset zero with a nonempty input. After `skip_first(cursor)`, the caller sees offset
one. An empty input stays at zero. The installation borrows the existing slots with `=`.
On exit the previous binding is restored, but the change to the borrowed offset remains.

### Borrow a cached or fresh tree

A cache hit lends a tree from X. A miss lends one from the current parse in Y.
Give the producer an [explicit result bound](../spec/ResultsAndCleanup.md#declaring-the-result)
when the caller can use either tree.

```cod
data Tree { ptr next:Tree, atom:UInt64 }
view Roots[owner X, owner Y] {
    const ref cached:const Tree in X,
    const ref fresh:const Tree in Y,
}

proc select(hit:bool, view pair:Roots[X,Y])
    -> [const owner N within (X,Y)] ref const Tree in N
    ∀[const owner X, const owner Y] {
    if (hit) { return pair.cached }
    return pair.fresh
}
```

To inspect the tree while both owners are live, write `const ref tree = select(hit, pair)`.
Name the owner when the next operation needs proof of where the loan belongs.
For example, a caller returning a tree in X can keep the selection only on the
path where the [owner test](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner)
establishes X. Here the cache supplies the fallback.

```cod
proc retain(hit:bool, view pair:Roots[X,Y])
    -> ref const Tree in X ∀[const owner X, const owner Y] {
    const ref tree:const Tree in O = select(hit, pair)
    if (O is X) { return tree }
    return pair.cached
}
```

Test the owner before either loan expires. Two different trees in X both pass
that test. Use `O is X && tree is pair.cached` when the operation needs the
cached target itself. The first operand justifies the second.

A wrapper around a ready reader need not know how many owners the reader can use. Carry the
reader's whole [owner set](../spec/Calls.md#owner-set-parameters) through the wrapper when
adding a snapshot to the loan. Here the parser supplies are active at the call.

```cod
view Reading[owner R] { const ref root:const Tree in R, val atom:UInt64 }

∃[owner set S] proc inspect_tree(
    action read:[-> [const owner N within S] ref const Tree in N] with Parsing in G)
    -> [const owner R within S] Reading[R] ∀[const owner G] {
    const ref tree = read()
    return { tree -> root, tree.atom -> atom }
}

view result := inspect_tree(reader)
```

If `reader` promises a tree in X or Y, S contains both. Each successful call delivers a root
in one actual owner R. The caller supplies no argument for S. Change the tree's atom through
a writable alias while the loan is live: `result.root.atom` reflects the change and
`result.atom` retains the number read at delivery.

### Read a spelling before its trailing space

The formula grammar accepts `infixr 9 ( ·+ )`. Its fixity table needs just `·+`. Install the [current parse](#supply-the-current-parse-to-a-reusable-grammar-rule) once for the file. After the rank, read the parenthesized spelling with the [pcl predicates](../spec/libraries/Parser.md#rune-predicates-and-lexemes).

```cod
using "pcl" ByteSpan
using "pcl/Parsing.cod" { space, lexeme, symbol }

proc spelling() -> val ByteSpan {
    space()
    lexeme("(")
    val op <- lexeme(symbol, "operator")
    lexeme(")")
    return op
}
```

At byte 11, `·` takes two bytes and `+` takes one. The span is `[11,14)`. The intervening space puts the cursor at 15 for the close. Given a row with a `spelling:ByteSpan` field, write `row.spelling <- spelling()`. A missing close rejects before the field changes. Keep the source revision with the table. The two offsets are [bits](../spec/Transfer.md#intrinsic-transfer).

Use the same [byte types](../spec/libraries/Parser.md#byte-positions-in-a-revision) in the grammar and its caller. Here `row.spelling.past` is `14:ByteOffset` and `row.spelling.byte_length` is `3:ByteLength`. A scanner can pass the end of the whole input directly to `read_rune`. A diagnostic needs the width of the spelling, which excludes the following space.

```cod
using "pcl" { ByteOffset, ByteLength, read_rune }
using "bytes" { byte_distance, (+) }
using "cod/operators" (==)

val first <- row.spelling.first
val past <- row.spelling.past
val width <- byte_distance(first, past)
assert past == 14:ByteOffset && width == 3:ByteLength
assert first + width == past
val next <- read_rune(source, past, source.size)
```

Here `next` describes the space at 14. Reading the Rune leaves the parser cursor untouched. Use `source.byte_length` for the number of bytes in the entire source.

For a name, select `initial` and `following` from the same child and write `val name <- lexeme(initial, following, "name")`. This accepts `费用2` as a single identifier. Pass your own predicates for a narrower grammar. Choose `token` when the next rule must see the spaces. For example, a unit suffix that must immediately follow a quantity should see any intervening space.

### Match a complete token

In `using "M" { .. }` the wildcard selects [every explicitly published
entry](../spec/Modules.md#selecting-a-module). Changing the spelling to
`..=` gives a [different token](../spec/Source.md#dot-tokens).
Check the entire token before accepting the wildcard. On a miss leave
the whole leaf available to the next alternative or the diagnostic.

The [v0.13.1 literal matcher](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#rune-predicates-and-lexemes)
`token("..")` matches two bytes at the start of `..=` and leaves `=`.
Use it when a byte prefix is what the grammar asks for. A CoD reader
using that API still needs to establish the full lexical boundary.

The [planned token-stream support](../design/ParserCombinatorLibSupport.md#one-input-cursor-per-session)
lets a grammar match a whole leaf directly. Let pcl restore the input
on retry. A separate probe can use its own session on the same leaves.
Keep source positions in bytes, including the precise location of a bad
byte inside a token.

### Keep the input index with its revision

In a byte parser, `source.size` is both the end of the input and
its exclusive [byte position](../spec/libraries/Bytes.md#size-and-length).
Under the [unreleased `IndexedInput[E,I]` contract](../spec/libraries/Parser.md#indexed-inputs),
keep the session's place in the index type `I`. For `SourceBytes` this
is still `ByteOffset`. For the compiler's written leaves it is
`PieceIndex`. A saved index only makes sense with its original input.

Leave `E` and `I` ordinary type parameters. The input provider owes a dense
zero-based axis. The compiler checks the operations your generic rule
uses at specialization. A helper mapping an existing index to a byte
position has no arithmetic to perform.

For a consuming loop, start at zero in the input's index type.
While `i < input.size`, read `input[i]` and advance by one element
when you consume it. Respect the axis when writing that step.
For a byte cursor the [byte operations](../spec/libraries/Bytes.md#moving-between-endpoints)
allow `i + 1:ByteLength` and give a `ByteOffset`. In a piece sequence
use a step that gives a `PieceIndex`. Advance once for a complete
comment, however many bytes it contains.

For example, a reader can pass over the single leaf `..=` in one
step. Its byte span has length three. For any saved start `first`
and current position `i`, get the two endpoints from
`input.byte_offset(first)` and `input.byte_offset(i)`. This still
works after consuming trailing whitespace, when `i == input.size`.
Stop there. Reading `input[i]` at EOF is out of bounds.
The [released pcl API](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
continues to expose byte positions.

### Receive a byte or a written leaf

The [unreleased indexed reader](../spec/libraries/Parser.md#receiving-a-read)
declares `-> view E` on its bodyless indexed read. Use one fresh
binding when the rule needs the current element. Inside
the branch where `i < input.size`, write

```cod
view element := input[i]
```

Use `element` for the rest of that step. The read runs once. Its
producer has already determined what you receive. For the source
`77`, the byte at index zero gives independent bits equal to
`55:UInt8`. At piece index zero you borrow the single original token
for both digits. Keep its revision alive for every use of the loan.
Advancing the cursor leaves the earlier selection intact.

Avoid assuming that every element has an address or supports copying.
Use operations on `E` only where your rule needs them. For example,
mapping the end position needs only `input.byte_offset(input.size)`.
It works even on empty input. See [how the implementation fixes the
result](../design/ParserCombinatorLibSupport.md#receive-the-selected-element).

### Forward a read through a generic function

Use [`-> view E` on a generic function](../spec/ResultsAndCleanup.md#forwarding-a-view-result)
when the function should preserve how its producer delivers `E`.
This extension is unreleased. For example, the [`peek` helper](../spec/libraries/Parser.md#forwarding-an-indexed-read)
returns `input[i]` directly. Once you have established the input
arguments and checked that `i` is readable, receive it with

```cod
view element := peek(input, i)
```

The read happens once. Advancing the session later leaves the saved
byte or the selected leaf unchanged. To get the position at EOF,
call `input.byte_offset(input.size)` without reading an element.

Keep a borrowed scalar as a loan too. If `input[i]` lends a counter,
inserting `val saved <- input[i]` and returning `saved` would freeze
the count. Returning the read directly lets a later read through
`element` observe an update to the counter. [Compare the two results](#choose-the-result-contract-before-choosing-the-receiver).

### Save the element before advancing

Use a generic `proc` for [`take`](../spec/libraries/Parser.md#taking-one-element)
when the parser must reject at EOF. The unreleased `-> view E` result
works with both callable kinds. Choose the kind for the operations
you need. Only the procedure can use the installed rejection symbol.

Check the session index `i` first. At EOF, record the expectation at
`input.byte_offset(input.size)` and invoke `behave Parsing::@reject()`.
Leave the cursor there. You need no dummy element for that path.

On success, [name the received element](../spec/ResultsAndCleanup.md#returning-a-freshly-received-element).
Here `past` is the checked successor of `i`.

```cod
view element := input[i]
i <- past
return element
```

Write `return element` explicitly. A bare final expression in a
procedure would discard the result. A second
lookup would select something else. In `7 7`, one step from the
first digit reaches the space. The saved loan still names the first
digit after the grammar skips ahead to the other `7`. Keep the
revision alive until the loan's last use. The helper's local binding
can end earlier. [Follow both reads](../design/ParserCombinatorLibSupport.md#advance-after-one-read).

### Choose between synchronous producers

In the unreleased [`choice` example](../spec/libraries/Parser.md#choosing-an-element),
each `here` parameter promises `-> view E`. To inspect one result,
write `view candidate := first()`. Check that the arm succeeded
before returning `candidate`. A failed arm can still hand back a real
[span](../design/ParserCombinatorLibSupport.md#when-an-arm-returns-a-span-and-fails).

Use a full callback such as `() => {{ return read() }}` when
`return` should answer the invocation. A single-brace group
`() => { return read() }` returns from its lexical supplier.
Forwarding a group preserves that destination.

If the two arms lend from different owners, keep both owners live
for the intended use or establish which one you received. Two
successes with the same bound can select different targets and
owners. If one arm instead returns a value, decide whether you
want independent values or loans. Make that choice explicit in
the producers before joining their results.

### Keep a reader for later calls

For an action receiver in G, the unreleased
[`action read:[-> view E] with Parsing in G`](../spec/Calls.md#view-results-of-action-invocations)
preserves what the selected invocation delivers. Write
`view a := read()` to receive it once. Use `∀[view A]` when you
want a parameter for the entire result contract.

If you prepare a reader from a typed field, a later rebind affects
fresh reads of the field. Your saved reader keeps its selection.
Keep the owner of each borrowed result live for its own uses.
See [two receivers in one grammar](../design/ParserCombinatorLibSupport.md#replace-a-stored-reader).

For `read >>= k`, check whether the result can supply the actual
parameter of `k`. For `left <|> right`, check what both alternatives
can promise on success. A continuation can read a count from a
loan even when a choice between that loan and independent bits
would need an explicit [common result](../spec/libraries/Monad.md#composing-actions-with-view-results).

### Keep operator declarations local to a parse

Suppose the first line of a formula file declares `+` and the next line uses it. An editor first tries reading the file as a single statement followed by EOF. The statement succeeds, but EOF fails. When the editor retries with a list of statements, the first line must still introduce `+` for the first time.

Use [transactional parsing state](../spec/libraries/Parser.md#transactional-parsing-state) for the part of the vocabulary that changes during a run. Here `run` is the session. The result region holds the spelling bytes and a writable array of fixity rows, both accessible through `file`. Import `GrammarMark` from `pcl`. Convert the mark once to get the length of the visible prefix and the index of the next available row.

```cod
val i <- run.state.visible:UInt64
const ref table = infix_table(file.bytes, file.rows, i)
```

Inside the statement's recovery boundary, append a new definition once its spelling and fixity are known. Here `row` is the draft, and the grammar has reserved space for the next entry.

```cod
const ref rows = file.rows
rows[i].first <- row.first
rows[i].past <- row.past
rows[i].rank <- row.rank
rows[i].associativity <- row.direction
run.state.visible <- (i + 1):GrammarMark
```

If the terminator fails, recovery sees the earlier vocabulary. If it succeeds, the next statement can use the operator. If the single-statement alternative later fails at EOF, choice restores the earlier mark before trying the list. The brand prevents an accidental assignment of `run.state.published` to `visible`. Keep those earlier rows intact. Editing an existing row in place would also change what the parent sees after rollback. A fixed vocabulary shared by every run can stay in the readonly grammar.

## Treat absence as part of the interface

When a missing stock entry means the item is unavailable, return that ordinary business outcome.
Reusing `take_one` above, a nullable wrapper can handle absence before requesting a required borrow:

```cod
func take_if_present(ptr stock:UInt64 in O) -> bool ∀[const owner O] {
    if (stock is null) return false
    take_one(stock)
}
```

The remaining path proves presence for the argument selection. A missing entry and a present entry
with zero stock both return false under this interface's stated policy. If callers need to tell
those outcomes apart, give them distinct domain results rather than relying on a null exception.

When absence is a failure that the caller must handle, make that checked selection explicit:

```cod
using "std:exceptions" NullPointerException

func take_required(ptr stock:UInt64 in O) -> bool
    throws NullPointerException ∀[const owner O] {
    take_one(not null stock)
}
```

`not null` selects the target once at that argument's evaluation position. Absence throws before
entering `take_one`; presence supplies the same target and access. Declaring `throws` alone would
not make an unproved plain pointer argument valid. Accept a `ptr` directly when handling absence
belongs to the callee; use a ref formal when every call must supply a target.

Presence is only one obligation. The target must also be initialized, suitably accessible and owned
by a live owner. Rebinding a tested slot, or invoking work that may change it, can invalidate the
presence fact before a later selection. A null check never repairs an expired owner.

See [reference argument selection](../design/RegionalOwnership.md#owner-qualified-reference-arguments)
and [separate storage obligations](../design/RegionalOwnership.md#separate-initialization-absence-and-access).

### Ask the receiver for its operation

Select `dict` from `containers/dict` when building a tally, or `map` from `containers/interfaces` when consuming one. The tally carries its public members. Prepare the lookup once and retain the returned slot for the increment.

```cod
case tally.lookup(sheet) of {
    _ -> { audit_lookup(sheet); fallthrough }
    null -> { tally.put(sheet, 1) }
    ref count -> { count <-:+ 1 }
}
```

For a packing slip with sheets A, F, B, F, the finished tally has `tally.len() == 3` and F has count 2. A function can query the concrete in-memory dictionary. A report that can also receive a transaction-backed map needs a procedure and its required bindings. A traversal that combines two sources chooses the free algorithm `zip(left, right)`. Each source supplies its own `.iter()`. [Collection operations and dispatch](../spec/libraries/Collections.md#collection-operations)

### Decide what to retain from a lookup or pop

A stock lookup borrows a value still in the map. A deque pop lends an item slot that has just
left the deque. Both operations return a nullable pointer. Test it once to distinguish a miss
or an empty queue from a present item whose value is zero. What the caller can observe afterwards depends on the operation.

| Operation | What a successful caller can retain |
| --- | --- |
| Look up the stock for a bin | The pointer borrows the live map value. If a writer changes that slot from 7 to 13, the earlier pointer observes 13. Transfer the observed count into a `val` before the update to retain 7. |
| Pop an item from a deque | The pointer borrows the detached slot. The deque can reuse its internal link on the next push. The caller can still read 7 from the first slot after pushing and popping 13. For a record with a reference field, mutations to the referenced object remain observable. |

A vector lends its inline cells. To retain a count across growth, write `val saved <- counts[i]`
while the cell is live. If growth replaces the storage, read `counts[i]` again to select the new cell. [Deque and vector slot lifetimes](../spec/libraries/Collections.md#detached-deque-items-and-vector-slot-loans)

Each borrow depends on the slot’s actual owner. Choose an independent value when a stock report
must survive that owner. For a value containing references, decide which referenced data the report
also needs to own.

[Container pointer results](../design/CollectionsAndBuiltinContainers.md)
[Interned map keys and iteration](../design/CollectionsAndBuiltinContainers.md#interned-map-keys-and-iteration)

### Keep the first spelling of a bin code

A scanner reads `"A1"`, `"B2"`, then `"a1"`. The audit dictionary records each distinct spelling.
The stock dictionary treats ASCII upper and lower case alike and prints the first spelling on the
packing slip. Lowercasing the stored key would lose the capital A.

Choose a [nominal brand](../spec/Storage.md#nominal-and-opaque-brands) so the packing slip can
use String's ordinary display. Select the public String view from `containers/interfaces` to
derive `Hashable`. Override the exact spelling comparison inherited from `Eq[String]` and
replace the inherited hash with one that folds the same letters.
The [two helpers](../design/CollectionsAndBuiltinContainers.md#one-spelling-two-key-types) fold
ASCII A–Z identically and process the entire text, including any bytes after a zero. The equality
operator compares the folded sequences. The hash member must give equal sequences the same result.
Using an inconsistent pair in a hash collection has [undefined behavior](../spec/libraries/Collections.md#selecting-key-operations).

```cod
# bin.cod
"""Give inventory importers a case-insensitive key for ASCII bin codes."""
default {}

using "containers/interfaces" String
import "cod/operators" Eq
using "./ascii_keys.cod" { equal_codes, code_hash }

export type AsciiBinCode =: String

export const func AsciiBinCode.hash() -> UInt64 {
    return code_hash(self:String)
}

export knowhow Eq[AsciiBinCode] {
    export func (==)(a:const AsciiBinCode in L, b:const AsciiBinCode in R) -> bool
        ∀[const owner L, const owner R] {
        return equal_codes(a:String, b:String)
    }
}
```

Select the brand for its hash member and the enriched `Eq` head for its equality. This client
only asks the dictionary to compare keys. A client that writes `a == b` or `a != b` directly
can also select `(==)` from `bin.cod`. Both dictionaries live in the writable region `bins`.
They use `noreuse` because the warehouse discards the whole region after this import.

```cod
using "containers" { KeyedStore, dict }
using "./bin.cod" { AsciiBinCode, Eq }
using "string" { str, (++) }

const ref audit = make dict[String,UInt64]() in (bins:KeyedStore { noreuse as reuser })
const ref stock = make dict[AsciiBinCode,UInt64]() in (bins:KeyedStore { noreuse as reuser })

audit.put("A1", 1)
audit.put("B2", 2)
audit.put("a1", 3)

const ref code = "A1":AsciiBinCode
stock.put(code, 1)
stock.put("B2":AsciiBinCode, 2)
stock.put("a1":AsciiBinCode, 3)

const ref spelling = str(code)
const ref label = code ++ "!"
```

Now `audit.len()` is 3. Visiting `stock` gives `"A1" → 3` followed by `"B2" → 2`. Remove the first
entry and reinsert `"a1"` to put that spelling last. A visitor can read the original label with
`key:String` even when the value slot is writable.

The inherited `DisplayRenderable` member gives `spelling` the text `"A1"`. The general `++`
procedure builds `"A1!"` in `label`. A function can use `(code:String) ++ "!"` to select
the String function overload. A free function taking String still needs `code:String`.
[Rendering and concatenation](../spec/libraries/String.md#building-and-rendering)

A key without a selected `Eq` implementation can use a function `cmp` from `Comparable` to answer
the same equality question. Select that head at construction and keep the hash consistent
with `EQ`. The scanner needs only equality, so it supplies `Eq` directly without inventing
an order for bins. [Same-type equality](../spec/libraries/Ordering.md#same-type-equality)

For a runtime String `scan`, use `stock.lookup(scan:AsciiBinCode)`. The conversion borrows the
scanner’s text. Inserting a new bin retains its original spelling in the stock owner, so the
scanner can release its input afterwards. Use `String` directly when spelling determines identity.
[Hashable keys and selection](../spec/libraries/Collections.md#hashable-keys)

For a label whose display should be redacted by default, choose `data SecretText =: String`.
This opaque brand gives the author control over which renderers to provide. Code holding
the label can still read its original spelling through an explicit conversion.

## Choose control and cleanup boundaries

### Preserve the intended control destination

Choose a body form by where its work should finish. A single-brace supplied `here` body keeps the
supplier's lexical control destinations. Double braces give the body its own callable return.
Adding a scope therefore changes what an early return means.

A function can use its final expression as its result, with explicit returns for early completion.
Let a void procedure finish after its last operation. It executes the operation and discards its
result. Use a value return to deliver a non-void procedure result. A full-scope here invocation
checks its own tail against the result required of that invocation. Keep that result separate from the supplier's
result and from feedback requested by a receiving operation.

```cod
func plus_one(here body() -> UInt64) -> UInt64 {
    body() + 1
}

proc demo() -> UInt64 {
    val n <- plus_one() { continue 7 }
    return n + 100
}
```

With this receiver and supplier, the following alternative bodies have different results:

| Supplied body | Destination | Result of `demo()` |
| --- | --- | --- |
| `{ 7 }` or `{ continue 7 }` | One invocation of `body`; both additions run. | 108 |
| `{{ return 7 }}` | The body's own invocation; both additions run. | 108 |
| `{ break 7 }` | The original `plus_one` call; only the supplier's addition runs. | 107 |
| `{ return 7 }` | The supplying `demo` invocation; neither addition runs. | 7 |

Use `continue` to supply feedback, `break` to finish the receiving call, and `return` to leave the
supplier. A forwarding helper preserves these destinations. The value of a `continue` must satisfy
the body signature; a `break` value must satisfy the original call's result contract. They need not
have the same type. A generator's final result is void, so its traversal accepts bare `break`.

For example, suppose `@account` lends an account with a writable `credit:UInt64` field, and
`appended` builds the next value for the samples sink. Both procedures infer void:

```cod
proc charge() { @account.credit <-:- 2 }
proc samples(n:UInt64) { @samples_sink <- appended(@samples_sink, n) }
```

The writes take effect and the readonly views produced by the transfers are discarded. An
`if returning ()` in either procedure’s defer matches this natural exit just as it matches an
explicit empty return. An escaping ordinary exception takes the other branch.

A successful early exit still owes the cleanup and initialization guarantees of its destination.
For example, a `break` cannot report successful completion if it skips an initialization that the
receiver promised to perform. Cleanup must finish before an outgoing result is delivered.

[Here control destinations](../design/CallableStorageAndHereAccess.md#break-and-continue-in-a-single-brace-here-body)
and [body results](../design/CallableResultInference.md#results-of-proc-func-and-here-bodies).
The example returns independent scalar bits. Replacing them with references also requires proving
that the selected owners remain live through cleanup and delivery.

When a call accepts several `here` arguments, choose the return destination for each one.
An ordinary shipment adds a surcharge to its base fee. A waiver supplies the entire agreed total.

```cod
func select_fee(here normal() -> UInt64, here waiver() -> UInt64, waived:bool) -> UInt64 {
    if (waived) return waiver()
    normal()
}

proc shipment_fee(waived:bool, base:UInt64, surcharge:UInt64, waived_total:UInt64) -> UInt64 {
    return base + select_fee(() => {{ return surcharge }}, () => { return waived_total }, waived)
}
```

Take a base fee of 100, a surcharge of 7 and a waived total of 0. With `waived` false, the
double-brace callback returns 7 to `select_fee`, so `shipment_fee` adds the base and returns 107.
With `waived` true, the single-brace callback returns 0 directly from `shipment_fee`, skipping
the addition. Changing that literal to `() => {{ return waived_total }}` would charge 100.
To name a slot, write the label after the entire literal, as in `() => { return waived_total } -> waiver`.
The selected slot also supplies a double-brace callback’s checked-failure contract.
[Inline here arguments](../design/SymbolicDynamicScope.md#inline-here-arguments)

### Let the receiver decide when to discard

A parser often needs the updated session and diagnostic even when it ignores the success flag.
At the end of a void procedure, write

```cod
continue_with(run, issue) {{
    expect_chunk(run, bytes, issue, "x")
}}
```

The `here next() -> void` parameter discards the matcher’s Boolean on normal completion.
The procedure discards the separate Boolean from `continue_with`. You can test the outer call
in an `if` without changing the callback. A suffix after its closing braces applies to that call.

Omit `:void` on a normal tail when a declaration, the selected parameter or `defer` already requires
void. If an otherwise inferred body needs an explicit discard, put it on the whole independent
group, as in `{ count <-:+ 1 }:void`. Use double braces when the work needs its own locals.

```cod
func count_batch(ref count:UInt64 in O, size:UInt64) ∀[owner O] {
    {{
        val previous <- count
        count <- previous + size
    }}:void
}
```

Here the full scope and `count_batch` both complete with void. If you declare `-> void` on
`count_batch`, omit the suffix too. Keep the braces that express the intended return and cleanup
boundaries. An explicit `return` still checks its operand. When `sample()` produces a value and
you want an early void exit, write `return sample():void`.

[Normal tails in a void context](../spec/ResultsAndCleanup.md#normal-tails-in-a-void-context) ·
[Parser example and compiler coverage](../design/CallableResultInference.md#why-the-callback-and-the-call-can-both-omit-a-suffix)

### Restore a saved value on exit

The parser saves a counter before giving control to a grammar rule.

```cod
val previous <- run.cuts
defer { run.cuts <- previous }
```

If the counter starts at 7 and the rule raises it to 8, cleanup writes 7 back.
The first line saves the number. The delayed group reads `previous` when it runs,
so assigning 3 to `previous` after registration would restore 3 instead.
The transfer produces a readonly view that cleanup discards automatically.
Use a plain [deferred call](../spec/ResultsAndCleanup.md#deferred-registration-and-execution)
when you need its arguments prepared at registration.

### Choose whether cleanup precedes the next call

A billing desk wants the saving against its regular rate of 100 cents. Prepare the promotional
quote at 80 cents, then let the comparison read the regular rate. The two audit procedures
record which path ran and complete normally without changing the rate.

```cod
val @rate:UInt64

proc offer(here compare(quoted:UInt64) -> UInt64) -> UInt64 {
    effect @rate <- 80
    defer {
        if returning () { audit_result() }
        else if returning { audit_handoff() }
    }
    effect return compare(@rate)
}

proc saving() -> UInt64 {
    effect @rate <- 100
    return offer((quoted) => {{ return @rate - quoted }})
}
```

`effect return` prepares the argument once, while `@rate` is 80. There is no result yet, so
`if returning ()` fails and bare `if returning` records the handoff. After cleanup restores
100, `compare` receives 80 and `saving()` returns **20**. The callback belongs to the still
active `saving` invocation; it needs no storage from the departing `offer` invocation.

With `return compare(@rate)` instead, the comparison runs under the promotional rate and
returns **0**. Cleanup now records a result. Choose ordinary return when the call still needs
the local bindings or storage. An explicit tail transfer requires the prepared call to survive
cleanup. A replacement return or an outstanding cleanup failure cancels the handoff. A chain
of accepted transfers uses bounded control stack.

[Explicit tail transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer) ·
[Inspecting a pending return](../spec/ResultsAndCleanup.md#inspecting-a-pending-return)

### Let a nested input handler finish the right loop

A game window has two ways to leave a turn. Winning delivers a score to the application, which
updates its scoreboard. Closing the window exits the application even when a game is active.
Give each operation its own symbol, and install it in the procedure that should return.

Here `requestedGames()` yields game IDs. For each game, `gameEvents(game)` yields input events
on the same synchronous call chain. If the event stream ends naturally, the game scores zero.

```cod
type GameResult =: UInt64
enum GameEvent:UInt8 { Won, WindowClosed, OtherInput }

here @quitApp() -> ⊥
here @endGame(score:GameResult) -> ⊥

proc handleInput(event:GameEvent) -> void {
    case event of {
        Won -> { behave @endGame(42:GameResult) };
        WindowClosed -> { behave @quitApp() };
        OtherInput -> {}
    }
}

proc runGame(game:UInt64) -> GameResult {
    effect @endGame = (score) => { return score }
    for val event <- gameEvents(game) { handleInput(event) }
    return 0:GameResult
}

proc runApp() -> void {
    effect @quitApp = () => { return }
    for val game <- requestedGames() { showScore(runGame(game)) }
}
```

Follow the call to `showScore`. On `Won`, the installed body returns 42 from this invocation of
`runGame`. Game cleanup runs, then `showScore` receives 42 and the application can start another
game. On `WindowClosed`, the selected body returns from `runApp`. Both scopes unwind. The pending
`showScore` call never starts. A nested game installs its own `@endGame`. Returning to the outer
game restores the outer game's destination.

Choose a [dynamically supplied far exit](Glossary.md#dynamically-supplied-far-exit) when
a nested helper can recognize an event but an enclosing operation owns the decision.
Here, only the application decides what to do with a completed score. Treating a closed window
as a score of zero would display a result for an abandoned game.

Each binding implicitly forwards a single-brace [`here` callback](#preserve-the-intended-control-destination).
If you insert `updateWorld` between `runGame` and `handleInput`, it needs no callback
parameters. Both exit requirements still travel through it. Keep the call synchronous so
the invocation that installed the selected body is still there to receive the return.

Use `⊥` when code after the request must be unreachable in the requesting helper. A logging-only
body that falls through fails that contract. For an event received on a worker, queue the event
data and let the owning loop dispatch it. In a native event pump, return the event to CoD before
dispatch if the native callback boundary cannot carry the required unwind.
[Bottom-returning here symbols](../spec/Calls.md#bottom-returning-here-symbols) ·
[Cleanup on an outward exit](../spec/Iteration.md#effects-failures-and-cleanup)

### Give temporary work an actual scope

Ordinary braces group expressions. Use `{{ ... }}` when work needs its own local declarations,
deferred actions or local return. Its return ends that immediate invocation, even inside a loop.
To deliver its result as feedback, put the `continue` outside it.

Here `source()` is an externally supplied generator with contract `yields UInt64 -> UInt64`; it has no
other inputs or checked failures, and the offered values can be doubled within `UInt64`. Its application
contract determines how it uses the feedback.

```cod
for val item <- source() {
    continue {{
        val doubled <- item * 2
        return doubled
    }}
}
```

The local return supplies the number; the outer continue sends it to the active yield. Writing
`{{ continue item }}` cannot continue the outer loop: that full scope has introduced a callable
boundary. Similarly, a return inside an iteration-local full scope does not finish the surrounding
search.

A direct defer in an ordinary loop body registers with the nearest enclosing full scope. It can
accumulate work across iterations. Put the registration inside an explicit full scope when cleanup
must finish for that iteration.

[Full scopes inside a loop body](../design/RangedForAndGenerators.md#full-scopes-inside-a-loop-body)
and [loop scoping](../design/ExceptionControl.md#loop-scoping-rules). The example sends bits out of
the inner scope. A reference to its local storage could not survive that exit.

### Limit a temporary effect to the work that needs it

Each visit prints the current units, then reports once with a temporary setting.
The last report must use the original setting.

```cod
default UInt64
using symbol "std:io" @print
val @units:UInt64;

proc demo() -> void {
    effect @units <- 73:UInt64
    for (i in 0 .. 2) {
        behave @print(@units);
        {{
            effect @units <- 78:UInt64
            behave @print(@units)
        }}
    }
    behave @print(@units)
}
demo();
```

The output is **73 78 73 78 73**. The semicolon separates the first print
from the block that follows. Without it the braces attach to the call.
The inner invocation restores `@units` when it exits. A [direct installation](../spec/Iteration.md#loop-body-scope)
in the loop body is invalid. Keep a `continue`, `break` or outward `return`
in the ordinary loop body when it must retain its original destination.

### Install a temporary binding inside a callback

An invoice bills 81 units. Its report needs to display a temporary count of 78.
Keep the deferred record with the caller and give only the report a new scope.

```cod
default UInt64
using symbol "std:io" @print
val @units:UInt64;

proc record(n:UInt64) -> void { behave @print(n) }

proc invoice(here report() -> void) -> UInt64 {
    effect @units <- 81:UInt64
    report()
    return @units
}

proc demo() -> void {
    effect @units <- 73:UInt64
    val billed <- invoice() {
        defer record(@units);
        {{
            effect @units <- 78:UInt64
            record(@units)
        }}
    }
    record(billed)
    record(@units)
}
demo();
```

This prints **78 81 73 81**. The report prints 78 and restores 81 before
`invoice` reads the bill. On return, `demo` sees 73 again. Its deferred call
then prints the 81 it saved before the temporary installation.

Removing just the inner double braces makes the installation invalid in the
[single-brace callback](../spec/Calls.md#effect-installations-in-here-callbacks).
The same rule applies to `invoice(() => { ... })`. You can also put the
temporary work in a separate procedure. Giving the **whole** callback
double braces would move the deferred call to that callback’s exit.

### Register cleanup at the time you mean

Use a deferred call to save a particular invocation's inputs. Use a deferred block when its work
must read the state present at cleanup. Assume `record(value:UInt64)` is a procedure that records its
bits argument and completes normally.

```cod
proc record_timing() -> void {
    val n:UInt64 <- 1
    defer record(n)
    defer { record(n) }
    n <- 2
}
```

This records 2, then 1. Registrations run in reverse order. The block reads `n` during cleanup; the
plain call prepared its bits argument when registered. Its callable selection and argument
preparation also happen then. A failure during preparation registers no partial call.

Preparing a reference saves its selected target under its access and owner contract, rather than
copying that target's contents. Keep that owner alive until the deferred invocation. Preparing a
direct procedure call does not freeze unrelated dynamic bindings: its execution still follows
ordinary current-binding rules.

If an invoice writer owns a native output handle, register any CoD finalization after acquiring
the handle in the same scope. For `defer prepare_cleanup(output)()`, the application’s `prepare_cleanup(output)`
prepares and returns a callable **now**. The final `()` invokes it at scope exit, while the
still-held handle is live. Native disposal follows exactly once. If preparation throws, the
existing disposal still runs. If the saved action throws, the defer pass continues to disposal.
The native disposal hook and any library close routine it uses must stay in native code.
[Native handle disposal](../design/NativeInterop.md#native-handle-disposal)

A deferred block does not provide an implicit scope for new variables or effect installation.
Introduce an explicit nested full scope if that cleanup needs either. The nested scope owns and
drains its own deferred work; an action cannot append another defer directly to the scope already
being drained.

[Deferred calls and blocks](../design/ExceptionControl.md#deferred-work-and-explicit-scopes)
and [nested defer](../design/ExceptionControl.md#nested-defer-declarations). The example's outer
scalar remains live throughout its cleanup. A borrowed loop-control slot cannot be kept alive
merely by registering a deferred call.

### Handle failure where cleanup occurs

Keep ordinary failure propagation and deferred failure handling explicit. A checked operation in
ordinary execution needs a covering catch or an appropriate declared `throws` contract. Checked
failures from deferred work must instead be covered before their owning defer pass finishes.

In this fragment, the buffer API supplies an already acquired buffer whose owner survives the
procedure. `flush_buffer()` declares `throws FlushException`, its library's checked failure type.
`report_flush_failure` borrows that exception synchronously and handles its own failures.
`write_buffer()` completes normally.

```cod
proc update_buffer() -> void {
    defer catch (failure:const FlushException) {
        report_flush_failure(failure)
    }
    defer { flush_buffer() }
    write_buffer()
}
```

The handler is registered first, so it is visited after the flush. It can handle a checked flush
failure before the pass completes. Registering it after the flush would visit and retire it too
early. Adding `throws FlushException` to `update_buffer` would not repair missing deferred
coverage. An attached catch on the flushing action is another way to handle that action's failure.

If the caller needs to know whether the flush succeeded, perform it in ordinary execution.
A wrapper declared `proc finish() -> void throws FlushException` can write `return flush_buffer()`.
It calls the flush once. On success, its own cleanup observes a normal void return. If the flush
throws, cleanup sees the pending exception and the caller can catch it. When the operation returns
a value that the wrapper deliberately discards, write `return value():void`.
[Explicit return of a void expression](../design/CallableResultInference.md#explicit-return-of-a-void-expression)

The `report_flush_failure` helper also has a choice. Runtime logging, including warnings,
uses a scoped procedure with a default stderr handler. An invoice run can install its own handler
for that run. Both handlers can throw the checked `IOException`, so a reporter that promises to
handle its own failures must cover the logging call. A write may already have emitted part of the
report when it fails. Retrying can repeat that prefix.
[Runtime logging](../design/SymbolicDynamicScope.md#runtime-logging)

A deferred catch handles deferred failures offered at its position. It does not handle an ordinary
body failure just because cleanup follows that failure. Ordinary deferred actions still run when
another action has failed. Remaining unchecked deferred failures produce `UnhandledDeferError`
after the pass; an outstanding body failure is retained separately from those deferred members.

A catch binding owns its exception-handling scope even when its target annotation is `const`.
Borrow it for synchronous inspection; preserve or transfer the actual owning responsibility when
propagating it. Inside a catch, `throw;` forwards the incoming tip unchanged; `rethrow;` adds a
trace-bearing standard wrapper. Public failure contracts should name the application failure that
callers can handle. Transparent rethrow does not require exposing wrapper names as API outcomes.

A storage failure can declare its checked exception kind once. A short write adds a count to
that same kind of failure.

```cod
data StorageException <: Exception { code:UInt64 }
data ShortWriteException extends StorageException { written:UInt64 }
```

When a `ShortWriteException` arrives directly, a catch for `StorageException` sees its inherited
`code`. The same object retains `written`, available through its child view. Each concrete
exception object has one runtime base, with its own creation
trace and nullable readonly immediate cause. Initializing its domain parent creates no additional
exception or trace. A wrapper is a new exception object with its own creation trace and cause,
even in the same region. When the catch matches a cause, `failure.tip` still selects the
incoming tip for this handling scope.
[Exception runtime base](../design/ExceptionControl.md#runtime-base-of-an-exception)

Honor declared checked obligations. An explicit `throws Exception` remains checked even if a
particular implementation currently produces only unchecked errors. A runtime-type observation
cannot silently narrow the public contract.

[Deferred failure handling](../design/ExceptionControl.md#exceptions-between-deferred-actions),
[catch ownership](../design/ExceptionControl.md#exception-declarations-and-catch-bindings),
[application-facing failures](../design/ExceptionControl.md#application-facing-failure-contracts)
and [declared obligations](../design/ExceptionControl.md#declared-handling-obligations).
The reporting helper must not retain a borrow after the catch releases its holder.

## Traverse and compose through declared protocols

### Traverse one input directly

When you need each name in order, put the array in the loop header. In the
[notice example](../design/CollectionsAndBuiltinContainers.md#one-cursor-for-a-direct-loop)
the factory prepares the text it will keep in the transaction's owner.

```cod
const ref names = ["Jo", "Lin"]
for (name in names) {
    on_commit(tx, make_callback(log, name))
}
```

Use the [index loop](#choose-an-array-by-its-index-domain) when you need the position
or want to write a cell. Direct array traversal gives you independent bits values or
readonly loans. For a generic consumer, state the capability you use. This function
can count Runes in a static Rune array, text with the String view selected, or an
independently authored input with functional cursor operations.

```cod
using "containers/interfaces" Iterable

func rune_count(input:const T in O) -> UInt64 ∀[T <: Iterable[Rune], const owner O] {
    val count <- 0:UInt64
    for (rune in input) { count <-:+ 1:UInt64 }
    return count
}
```

Both `Rune["a界"]` and `"a界"` supply two Runes. The [direct loop](../spec/Iteration.md#direct-iteration-over-an-iterable)
does not require a length or an indexed read.

### Use the iterator protocol to compare two inputs

The [flag matcher](#match-a-flag-against-a-static-spelling) compares a text argument with a static array one Rune at a time. The two cursors can use different units for their positions. For example, after traversing `"a界"` and `Rune["a界"]`, the text cursor has advanced four bytes and the array cursor has advanced two elements. Both have supplied exactly two Runes.

A text cursor keeps the selected source in a fixed readonly binding and the current byte offset in its own lexical slot. The source remains in its actual owner. Each call to `.iter()` starts a fresh cursor, even on the same text.

```cod
# In the string module
export view RuneIter[owner O] {
    const ref source:const String in O,
    val offset:UInt64,
}

export func (const String in O).iter() -> RuneIter[O] ∀[const owner O] {
    return { self -> source, 0:UInt64 -> offset }
}

# In the client, with the String view selected
view actual := argument.iter()
view expected := Rune["--run"].iter()
```

The [text cursor](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/booter/library/string/__modu__.cod#L8-L30) advances by the UTF-8 width of the current Rune. The [array cursor](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/booter/library/containers/interfaces/RuneArray.cod#L3-L25) increments its index by one. In [`zip(argument, Rune["--run"])`](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/booter/library/containers/Zip.cod#L1-L12), `first` and `second` give the matcher the two current Runes before either cursor advances. Returning on a mismatch skips both advances. [Cursor selection and lifetime](../spec/Storage.md#lexical-records) · [Returning from a loop body](../spec/Iteration.md#completion-and-feedback)

The limit parser has a different job. Its digits must be ASCII `0` through `9`. A scalar like `"２":Rune` is outside that range. A suffix is valid only as the final character and only for the selected option. For example, `2K` gives 2048 for graph capacity and 2000 for string capacity. Check the option's ceiling before accumulating each digit and before multiplying by the suffix scale. Iteration supplies the characters in order. Those option rules determine which numbers the caller accepts. [Booter limit parser](https://github.com/e-wrks/cod-seed/blob/7dc59841426b89700a2615b7faaf566ca168106c/booter/cod/__main__.cod#L111-L168)

### Drive traversal through its declared feedback

A generator controls when it offers an item and what it does with the body's response. Boolean
false is not an automatic stop instruction. The generator has to act on it. Here
`finish_attempt()` is an externally supplied procedure that records completion and returns
normally.

```cod
proc candidates() yields UInt64 -> bool {
    try {
        if (not yield(7)) { return }
        yield(9)
    } finally {
        finish_attempt()
    }
}

proc first_large() -> UInt64 {
    for val n <- candidates() {
        if (n >= 8) return n
        continue true
    }
    return 0
}
```

The first handoff returns true to `candidates`, which then offers 9. The body's return exits
`first_large`. The generator's finally runs before 9 is delivered to its caller. Its try encloses
both yields, so the finally runs when that protected construct exits, not after every handoff.

Supply the declared feedback on every normally completing body path. A path that returns from the
supplier owes no feedback because it never resumes the yield. For void feedback, use bare
`continue`; for non-void feedback, supply the required result. A normal result in a void-feedback
body is discarded with its effects and cleanup intact.

Use `break` when the traversal should finish and the supplier should continue after it. Use
`return` when the surrounding operation is complete. Put resource cleanup in finally or defer,
rather than only after a yield: an outward exit may never reach that later statement.

A failure escaping a single-brace consumer reaches its supplying loop or call site. A producer
catch around the handoff cannot intercept it; the producer can catch failures from its own work.
A double-brace supplied body instead has ordinary callback exception matching and a local return.
In both cases, entered cleanup remains required. A new escaping cleanup failure can prevent a
pending result from being delivered.

[Generalized loops](../design/RangedForAndGenerators.md#generalized-for-loops),
[explicit feedback](../design/RangedForAndGenerators.md#explicit-continue-feedback),
[finally](../design/RangedForAndGenerators.md#finally-and-defer-are-independent-of-the-transport)
and [supplied body forms](../design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable).
This example yields bits. A borrowed yield component needs one fixed, proven actual owner for the
traversal, and its consumer cannot extend that owner's lifetime.

### Name reusable pipeline connections

Use composition when stages have compatible traversal protocols and the intermediate connection
deserves a name. The invoice library in this example supplies three readonly processor functors,
each taking a `here` source yielding `UInt64` with void feedback and yielding `UInt64` downstream:

| Processor | Contract |
| --- | --- |
| `InvoiceFloor(base, discount)` | Compute the minimum whole-cent total once, rounded up; filter lower totals. |
| `WholeUnits(places)` | Divide each amount by the decimal divisor established at construction. |
| `FirstN(limit)` | Keep a fresh per-invocation count; stop upstream after the limit; skip input at zero. |

Select these processor definitions and methods. Assume no applicable library composition or
attachment overload and a procedure `report(UInt64)` that completes normally. These are the
[documented invoice processor contracts](../design/ProducersAndTransformers.md#processor-functors-in-either-direction).

```cod
proc report_invoices(here src() yields UInt64) -> void {
    ref floor = make InvoiceFloor(12500, 2000)
    ref units = make WholeUnits(2)
    ref limit = make FirstN(2)

    here stages = floor |> units |> limit
    here selected = src !> stages
    selected $> report
}
```

`stages` has both ends open. Binding `src !> stages` prepares a traversal that still needs a
consumer. The final `selected $> report` runs it once. If several sources share the same
reporter, bind the other end with `here reporting = stages $> report` and run each source
with `src !> reporting`.

For an input offering 8000, 12050, 14099 and 16000 cents, the invocation reports 120 and 140. The
floor is 10000 cents, conversion divides by 100, and the limit stops upstream before it offers the
fourth item. Reusing a stage gives it fresh traversal-local state; reusing a source does not promise
that an already consumed cursor will replay.

For a policy that another caller must drive after its builder returns, see [Building reusable domain operations in CoD](https://github.com/e-wrks/cod-effects/blob/main/docs/BuildingReusableDomainOperations.md#keep-a-rule-after-the-builder-returns). Its fare search adds an audit terminal and a replay inventory to the same rule.

For prebound operands, the corresponding downstream-first spelling is:

```cod
report <$ limit <| units <| floor <! src
```

This has the same processing order. Computed operands still prepare once in their written order,
so reversing expressions with observable effects can change behavior. Bind those computations
explicitly before changing direction. Domain operator overloads retain their own effects and result
contracts; composition is not permission to cache mutable configuration or reorder library work.

Keep every receiver and source dependency alive through use. Rebinding an original processor slot
does not redirect the saved target, while permitted writes to that target remain observable.
A lexical connection cannot escape into a region or outlive its supplying activation. Forward
feedback and checked failures through every stage, including the feedback needed for filtered
items. A terminal outward return crosses the entered pipeline cleanups.

[Composition and attachment](../design/ProducersAndTransformers.md#processor-composition-and-source-attachment),
[lexical partials](../design/ProducersAndTransformers.md#lexical-variables-for-open-pipelines)
and [confirmed composite scope](../design/ProducersAndTransformers.md#composite-implementation-target).
All three processor owners in the example remain live until the single traversal and its cleanup
finish. Neither the partial bindings nor the reverse spelling grant ownership or access.

## Make module boundaries express intent

Use `using` when a published component should retain the interpretation its author selected.
Choose `import` when the receiving module deliberately adapts callable dependencies or extends a
selected family. Those choices can change a helper's behavior even when its body text is unchanged.

| Operation | Use it to express |
| --- | --- |
| `using` | Reuse a published definition with its selected source implementation context. |
| `import` | Select the receiving callable implementation context and obtain the applicable extension permission. Source bodies, non-callable lexical resources and captures retain their contracts. |
| `mixin` | Redefine an admitted procedure body in the receiving lexical and dynamic context, with its symbol-role mappings and definition-time capture rules. |
| `export` | Publish a selected identity under a public name. This is an onward interface decision. |

These operations do not make a source module mutable. Importing a type does not automatically turn
every same-named local function into an extension of an associated source family. Explicitly import
the callable you intend to extend. A local shadow and an extension carry different identities and
can lead to different methods for the same arguments.

For `cartons_sent(shipment)`, select the published free family or use a local binding. For
`shipment.cartons_sent()`, the receiver can supply a member. After member lookup, an applicable
locally declared or explicitly selected free family takes priority over a public helper in the
shipment type’s defining module. For `matrix[row, col]`, selecting the matrix type carries its
published indexed read family. Import the receiver to extend that member or import the free
indexing family to extend the free operator. [Named dotted calls](../spec/Calls.md#named-dotted-calls) ·
[Receiver-owned operations](../design/DomainLanguageDesign.md#how-receiver-dispatch-works)

### Choose the public interface for the workflow

A packing clerk wants to know what `using "cartons"` brings into scope. The person changing
the pallet limit needs to see whether callers depend on that operation. A small namespace
can answer both questions in one file.

```cod
# cartons/__modu__.cod
"""Check carton counts against the packing desk's single-pallet limit."""
default { fits_pallet }

default export func fits_pallet(cartons:UInt64) -> bool {
    cartons <= 48
}
```

The module doclet names the task. The opening group shows what `using "cartons"` selects.
On the definition, `default export` publishes `fits_pallet` and marks it as a default.
The two marks select one family. Use plain `export` for a public operation outside the
default selection.

Use this layout for each `__modu__.cod` and for ordinary `.cod` files offered to a particular
audience, such as [the text comparison adapter](#use-knowhow-to-compare-independently-authored-types).
Keep the opening list complete, including defaults published under an alias. An explicit-only
module starts with its doclet and `default {}`. Private helpers need no such overview.
[Canonical publication style](IdiomaticsGuideline.md#publication-and-module-documentation) ·
[Public selectors](../spec/Modules.md#publication-prefixes-and-module-defaults)

When a private calculation grows, its parent `__modu__.cod` can select a helper directly
with `using "./tariff/zones/bands.cod" zone_charge`. The library can still publish just one
operation, as in the [parcel quote example](../design/NamespaceModules.md#one-public-operation-backed-by-private-modules).

A freight library may also serve callers who book shipments, prepare standalone filings or
audit their origin. Booking calls the filing workflow. Filing calls the origin assessment.
The author can publish those workflows so a broker or auditor can start at the one they need.

```text
freight/
  __modu__.cod
  booking.cod
  customs/
    __modu__.cod
    filing.cod
    origin.cod
    origin/
      __modu__.cod
      evidence.cod
```

The origin namespace selects the private dossier review from its own directory:

```cod
# freight/customs/origin/__modu__.cod
"""Help origin reviewers identify missing evidence before filing."""
default { assess_origin }

using "./evidence.cod" review_evidence as assess_origin
export assess_origin
```

The root gives the same procedure another name for the audit desk. Both operations come
from other files, so standalone exports publish the selected aliases.

```cod
# freight/__modu__.cod
"""Book a shipment or let an auditor review its origin separately."""
default { book_shipment }

using "./booking.cod" book_with_carrier as book_shipment
using "./customs/origin/evidence.cod" review_evidence as audit_origin
export book_shipment
export audit_origin
```

A broker can select `using "freight/customs" prepare_filing` and a specialist can select
`missing_proof` directly from `"freight/customs/origin/evidence.cod"`. Publishing the audit
alias leaves the root free to offer only `book_shipment` by default. The
[worked consignment](../design/NamespaceModules.md#follow-one-consignment-through-the-public-interfaces)
shows where each caller starts and which operation actually reserves capacity.

An omitted selector takes the module's declared defaults. When the default set is empty,
write an explicit selector. `{..}` selects the complete public table. `export from` can
publish an upstream public name directly. `export import` can publish a receiving-context
interpretation. [Public selectors](../spec/Modules.md#public-selectors) ·
[Selection and publication](../design/ModuleWorlds.md#public-definitions-and-grouped-selections)

### State whether a module path is relative or logical

Use `./` for a path relative to the selecting file. In a source `using` or `import`,
an extensionless path selects the directory's `__modu__.cod`. From
`freight/customs/filing.cod`, `"./origin"` and `"./origin/__modu__.cod"` reach the
same namespace module. Write `"./origin.cod"` for the sibling file. A relative miss
is an error.

For a private helper, check who is selecting it. In the example above,
`freight/__modu__.cod` selects `review_evidence` by name from a descendant through
a relative `using`. An `import` can use that path too. Copying the selection into
`freight/booking.cod` fails because the latter is an ordinary module.

For a logical dependency, write the complete path even within one package.
For example, `"freight/customs/origin"` selects the origin interface under
the package roots available to the caller. The working directory gives no package
priority. Multiple eligible package matches are ambiguous.
A project file competing with a bundled module also conflicts. To switch
dictionaries for every library, choose a package whose manifest declares
replacement of `containers/dict`. Add it to the project's direct dependencies. This intentional switch
is silent. A missing or broken module in the replacement reports its own error.
[One dictionary for Billing and Reports](../design/CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports) ·
[Module lookup](../spec/Modules.md#selecting-a-module)

### Keep the command entry separate from its library interface

Suppose the booking team adds `freight/__main__.cod`. Running the `freight` command
selects that entry. An entry that writes `using "freight"` gets `book_shipment`
from `freight/__modu__.cod`, just like any other client of the library.

Put shared operations in library modules. Callers cannot select or re-export an entry.
The adjacent interface participates in startup only when a dependency reaches it.
Repeated paths to one resolved module initialize it once. After successful initialization,
including the entry's own `postpon` blocks, the entry's ordinary top-level code runs.

[Project layout](../design/CodProjectStructureAndPkgMgmt.md#default-production-project-layout) ·
[Entry and lifetime](../spec/Modules.md#entry-and-lifetime)

### Select a symbol's identity before using its current binding

A module can share a symbolic variable's identity without reading an installed value. These two
alternative declarations select the same published output identity:

```cod
using "string" { var @sout }
```

```cod
symbol from "string/__modu__.cod" { @sout }
```

The `var` selector checks that the published resource is a symbolic variable; it does not grant a
writable target or acquire ownership. A later procedural read uses the binding installed at that
execution point. Select the identity in the vocabulary that needs it, and establish a live,
suitably accessible target before any path reads it.

A symbolic procedure selector uses `proc @name` under its receiving verb's rules. It does not turn
a procedure into an ordinary function value. Keep publication, identity selection, binding
installation and invocation as separate decisions.

[Symbolic variable identity](../design/ModuleWorlds.md#selecting-a-symbolic-variable)
[Kind-qualified selectors](../design/ModuleWorlds.md#default-and-complete-public-selections)

## Give domain values a display vocabulary

A price label and a diagnostic serve different readers. The price module publishes both forms
on the same type. It selects the two rendering capabilities, the `emit` procedure and the
public `UInt64` view for `self.cents.emitStr()`.

```cod
using "string" { DisplayRenderable, DiagnosticRenderable, UInt64, emit }

export data Price <: DisplayRenderable { cents:UInt64 }
data Price <: DiagnosticRenderable;

export const proc Price.emitStr() -> void {
    self.cents.emitStr()
    emit(" cents")
}

export const proc Price.emitRepr() -> void {
    emit("Price(cents=")
    self.cents.emitStr()
    emit(")")
}
```

Both `const proc` methods read the price through `self` and write through the installed stream.
A client selects the type from the price module and the collectors from `string`. In a procedure:

```cod
using "./price.cod" Price
using "string"

ref price = make Price { cents <- 4200 }
ref label = str(price)
ref detail = repr(price)
```

The two results contain `4200 cents` and `Price(cents=4200)`. Each collector supplies its own writer and returns immutable text. When assembling a report on the current writer, call `price.emitStr()` to stream the label there. Inside the diagnostic member, `self.cents.emitStr()` appends the decimal digits of the builtin `UInt64` directly. A writer failure propagates; leaving a collector restores the writer that was active before it.

A type can publish just its diagnostic form. For example, select `InvalidPathComponentException` from `os/path` and `repr` from `string`. A failure caused by the slash in `"图/out"` renders as `subpath: separator at byte 3 in "图/out"`. For a redacted report in the same caller, give redaction its own named operation. Renaming a type import still selects the same exception identity. Give persisted or interoperable text its own format. [Rendering and type-view publication](../spec/libraries/String.md#publishing-and-migrating-a-renderer)

### Keep text working storage local; choose the owner of retained text

`StringBuilder` is lexical working storage. `++` builds text there, while `make String(builder) in D`
constructs immutable text in the explicitly chosen allocation-capable owner D. For example, inside
a procedure selecting `(++)` from `string` and `Price` from its defining module, with the standard String
construction selected and a live allocation-capable owner D:

```cod
ref price = make Price { cents <- 4200 }
ref builder = "Total: " ++ price
ref retained = make String(builder) in D
```

`retained` contains `Total: 4200 cents` and follows D's lifetime. The builder remains usable in its
own lexical scope. Constructing the String consumes the accumulated contents for the result, not
the builder's ownership or ability to be used again.

The standard text-only concatenations are functions. Formatting an arbitrary domain value uses
procedural display members, so choose a procedural context for that path. Operand preparation occurs
before rendering. A borrowed operand remains connected to its selected target; a later operand
that writes that target can affect what the formatter sees. When an earlier scalar snapshot is the
intent, prepare it explicitly in a `val` before the operation. Prefer such named preparation when
side effects would make a compact concatenation hard to read.

Put per-record builders inside a helper or explicit full scope when their workspace should end with
that record. Stream completed pieces when a report need not be retained as one String. Collect when
the caller actually needs the complete text, and make its owner visible when it must outlive the
current scope.

[Building text](../design/StringBuilding.md#building-a-piece-of-text)
[Display operand preparation](../design/StringBuilding.md#preparing-display-operands)
[Rendering members](../design/StringBuilding.md#user-defined-display-and-diagnostic-representations)

## Use canonical source form

CoD source follows the canonical style, including the initial maximum of **100 columns**.
Break long signatures at their structural boundaries and keep related information recognizable.
Canonical style is an acceptance requirement. CoD's planned formatter is almost configuration-free.
Automatic formatting in commit hooks, backed by
independent formatting checks at submission or integration, is the recommended enforcement workflow.

Omit a final empty return when falling through completes the same invocation with the same result
and cleanup. Keep an early return and a single-brace callback’s outward return. In a function or
full-scope here, check what becomes the tail before removing a return.
[Formatter examples](IdiomaticsGuideline.md#canonical-code-style)

Use augmented transfer when updating a place from its own value. It selects the destination
once. For an addressable array element, `counts[next_bin()] <-:+ 1` calls `next_bin()` once.
Put spaces around the whole token, as in `stock <-:- 1`.
Separate consecutive operators you intend to apply individually. Write `n <- -1` for a negative
assignment, `ready && !closed` for a negated condition, or `not not flag` for double negation.
[Symbolic operator tokens](../design/SymbolicDynamicScope.md#symbolic-operator-tokens) · [Augmented transfer](../design/SymbolicDynamicScope.md#augmented-transfer)

Omit semicolons when token boundaries already make the intended structure clear. Use commas
between field declarations, enum members and receiving entries. Inside a labeled make by init,
the field writes are ordinary statements. A semicolon marks an expression boundary. The surrounding
context still determines how the result is consumed. Use [explicit discard](#let-the-receiver-decide-when-to-discard)
when the enclosing contract leaves the result open. Effects and cleanup still occur. [Fields and receivers](../design/DomainLanguageDesign.md#comma-separated-fields-and-receivers)

For example, suppose `run` has a defaulted niladic callback and `work() -> void` completes normally.
When the work must run independently after the call, make that boundary explicit:

```cod
run(); # The following scope runs after the call.
{{ work() }}
```

Omitting the semicolon attaches the block to the call, even with the comment in place.
Its execution then depends on `run`'s callback behavior. Between tokens a line break, or a
`#` comment through its ending newline, has the same effect as a space.

In a method list, close a short expression with `;` before the next arm. A directly braced method
body ends at its own `}`. When a method body supplies a parameterized trailing `here` callback at
the list's direct level, put single braces around the **entire method body**. For example, the function
`read_fee()` returns 10. The function `apply_to_fee` calls its supplied body with that fee and
returns the result.

```cod
func adjusted_fee(extra:UInt64) -> UInt64 of {
    (0:UInt64) => { read_fee() }
    (n:UInt64) => {
        apply_to_fee() (fee) => { fee + n }
    }
}
```

`adjusted_fee(0)` returns 10 and `adjusted_fee(2)` returns 12. The first arm can also be
written `(0:UInt64) => read_fee();`. In the second, the inner `}` ends the callback and the outer `}`
ends the method. Keep both levels when wrapping lines. The same boundary applies in a grouped
`effect` installation. [Method arm boundaries](../design/SymbolicDynamicScope.md#method-arm-boundaries)

In the [carton library](#choose-the-public-interface-for-the-workflow), the triple-quoted text
before `default { fits_pallet }` documents the module. A second doclet immediately before
`default export func fits_pallet` would document that function alone.

The shipment example's triple-quoted doclet sits directly before the exported function. It documents
that definition. Its `[Shipment](Shipment)` link resolves in the documented declaration’s
context and retains that target through a renamed import.

Put the operation's intent and useful preconditions in its doclet. Use ordinary `#` comments to
explain a local choice where the code needs it. Keep doclets in leading documentation position:
an intervening semicolon or unrelated item breaks attachment, while a triple-quoted expression in
a return remains a text result.

[Canonical style](IdiomaticsGuideline.md#canonical-code-style)
[Separators and whitespace](../design/SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux)
[Definition doclets](../design/DomainLanguageDesign.md#definition-doclets)

### Use the names on the price list

When the invoice and the price list use the same vocabulary, keep it in the calculation.
Here the unit price is in cents and the total fits in `UInt64`.

```cod
func 总价(单价:UInt64, 数量:UInt64) -> UInt64 { 单价 * 数量 }
val 金额 <- 总价(125, 4)
assert 金额 == 500
```

The scanner reads the whole name before checking for a keyword. `while变量` is one name,
and `@价格` names a symbol. Use the same [reserved word list](../spec/Source.md#reserved-words)
for field names, selectors, parameters and labels. For instance, select `step.operation`
when the field holds an action. The symbol `@action` can keep its spelling. The middle dot in `金额·税率` separates two names even without
spaces. Use the spaced form `金额 · 税率` when composing two policies.
[Unicode names and operators](../spec/Source.md#unicode-names-and-operator-characters)

Use ASCII dot for member access as in `row.total`. Write digits on both sides
of a decimal point. In `1.5..=2.5` the inclusive range marker stays separate
from both numbers. Prefer `1.5 ..= 2.5` when the extra space helps the reader.
[Dot tokens](../spec/Source.md#dot-tokens)

When migrating an operator such as `(.+)`, choose an available spelling without
ASCII dot, for example `(<+>)`. Update its fixity, declarations, selectors and
uses together. Changing a top-level family's declared name changes its
[defining key](../spec/Modules.md#stable-uuid-derivation). Changing only a local
alias preserves the family identity.

### Report the caller's location

To identify the call that requested a report, give the reporting helper's
location parameter a caller-context default. Only the helper's module needs to select the
intrinsic. Here `record` consumes a readonly location.

```cod
using "cod/lang" { SourceLocation, source_location }

export proc report(site:const SourceLocation in static {{ return source_location() }}) -> void {
    record(site)
}
```

Suppose the client writes this line starting at column one:

```cod
if (label == "界🚀") { report() }
```

When the branch runs, the report identifies the client's package-relative filename and this
line. The call starts at byte column 27: the prefix occupies 26 UTF-8 bytes. A display column
or a UTF-16 offset would give a different answer.

Use `{ source_location() }` instead to identify the default in the helper's declaration.
A call written in the helper body likewise identifies its own site. To preserve a location
through another helper, pass `site` explicitly. The seed and booter may supply a fixed location,
so use the production contract for the position above.
[Source locations](../spec/BuiltinModules.md#source-locations) ·
[Argument defaults](../spec/Calls.md#argument-binding-and-defaults)

### Write numeric literals in context

Write `func marker() -> UInt8 { 255 }` and `grid[7]` when the result or selected index formal
supplies a builtin numeric type. If a local counter needs a particular width, declare it once
with `val count:UInt64 <- 0`. Later updates can use `count <-:+ 1`. For a manifest indexed
by `ManifestRow`, write `grid[7:ManifestRow]`.
If otherwise equally applicable methods accept `UInt8` and `UInt64`, `send(7)` is ambiguous because 7 fits both. Write `send(7:UInt64)` to select that overload.
A module can set `default UInt32` for standalone literals such as `val count <- 7`. A default
applies only after overload resolution and other inference, so it cannot settle an ambiguous call.
[Overload resolution before literal typing](../design/NumericLiterals.md#overload-resolution-before-literal-typing)

An annotation gives a numeral its requested type directly. `256:UInt8` is a static error.
In `(256:UInt64):UInt8` the operand already has a type. The attempted integer conversion raises
the catchable `InexactError` when evaluated. The colon binds before infix operators. For `x:UInt8`
holding 255, `x + 1:UInt32` produces 256 in `UInt32`. In `(x + y):UInt32`, the addition uses
the operands' arithmetic first, including any overflow.
[Postfix annotations](../design/NumericLiterals.md#postfix-type-annotations)
[Scalar conversions](../design/ScalarUnitsAndIndexTypes.md#explicit-scalar-numeric-conversions)

Parenthesize an annotated expression to index it. In `(x:T)[i]`, `i` is a value supplied to
the indexed read. In `x:T[i]`, the brackets supply a type argument to `T`, so an ordinary value
named `i` fails there. For the type family `Table`, `x:Table[K][i]` applies the family to `K` and
then indexes the annotated result. [Brackets in type heads](../design/DomainLanguageDesign.md#brackets-in-generic-type-heads)

A spaced prefix `- 1` invokes negation, while `-1` is a signed literal. With the Julia power
vocabulary and `e` equal to 2, `-2^e` gives −4 and `(-2)^e` gives 4.
[Sign grouping](../design/NumericLiterals.md#group-first-then-recognize-a-sign)

For an exact deposit share, the fraction design spells
one third as `val share:Int64//Int32 <- 1//3`. The type names give the numerator and denominator
widths in that order. Use `/` for ordinary division and `#` for line comments.
[Fraction types and construction](../design/FixedWidthFractions.md#purpose-and-type-model)
