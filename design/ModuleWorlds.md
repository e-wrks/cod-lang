# Module worlds and flat TLS bindings

[Language contract](../spec/Modules.md) · [CoD IR plan](CoDIR.md) · [Production engineering](https://github.com/e-wrks/cod/blob/main/design/ModuleWorlds.md)

Earlier implementation evidence concerns the preserved source compiler.


## The two sets of entities

A module world is a module's own semantic runtime environment, containing registered symbol objects, types, callable contracts, methods and related semantic information. Runtime values and module initialization state have their own construction events. It is more than a source-name or declaration index. Different modules have independent world copies and explicitly select what to publish and integrate.

A TLS world is the thread's **flattened set of typed symbolic bindings**. Each symbol has its own identity and required type identity. Independent bits payloads are stored directly in TLS; H-482 separately admits explicit ref/ptr symbols borrowing scalar targets from region-symbol-backed storage. H-561's explicit owner-parameter references also borrow lexical or ordinary regional targets without installing an owner symbol. Other region-selector/group forms keep their resource constraints. Scoped rebinding may select another valid target/owner; all forms retain actual-owner lifetime checks. Values may originate from different module-world copies without importing those worlds into TLS. Region resources retain their ownership contracts. A handler activation retains its required symbolic bindings.

These worlds do not model the same set of entities. The relevant connection is **typed reference to a value**, not a pair of matching world records representing that value.

## Module-world inventory

| Entity or information | What belongs to the module's world | What must stay distinct |
| --- | --- | --- |
| Type | Type identity and its world-local type information: abstract relationships, data representation and other admitted type semantics. | Type identity versus the address of one copy of its type information; a type versus a particular value of that type. |
| Function/procedure | A callable identity’s declarations, methods and selected interpretation. | A family, one method, a materialized dispatcher value and an invocation. |
| Overloaded method | Signature, body, origin and membership in the callable's available method set. | A world-local method set versus a process-global shared mutable method table. |
| Explicit type relation | Selected abstract inheritance and data-interface declarations. | Declared conformance versus inference from similar fields or a value's storage address. |
| Symbol | One defining identity and the declared contract with its type, mode and owner relationships. Aliases name the same symbol. | The symbol, its active binding and any family named by the symbol have different roles. |
| Lexical procedure family named by a symbol | Its [own family identity](#selecting-a-symbolic-procedure-family), the naming symbol and the methods in this interpretation. | An empty family, a selection of the symbol alone and an installed anonymous handler have different call permissions. |
| UoM/conversion | Unit identities and the selected pure conversion definitions. | A unit type versus a particular measured amount/index value. |
| Module globals and initialization | Permitted global declarations/values and the initialization semantics that establish module resources. | Module state versus an automatic thread-local copy of every global; exact sharing/copying details cannot be inferred from a host compiler container. |
| Names, selection permissions and exports | Source-local access to the world's definitions, extension permission and explicit publication. | Aliases versus identity; local availability versus onward export. |

Types, functions/procedures and their methods are the core entities in H-234. The additional rows locate existing language facilities; they do not add new categories of heap object or public syntax.

A symbolic procedure definition registers or extends module-world method information during compilation; it does not install TLS or capture runtime bindings. Reaching an effect with a body installs a fresh anonymous family containing its written methods. Name-only activation installs the selected lexical family. Each installation retains its defining interpretation and required symbolic bindings.

Each module constructs its own interpretation of the definitions it selects. A type keeps its original identity across module worlds. Importing it gives the receiver permission to extend its own view. The source and every other importer keep their own views.

### Local references during formation

Take the [private parcel policy](#global-registration-anti-pattern).
Inside the adapter, the minimum is 130. In the client it is 100. The
[declaration UUID](../spec/Modules.md#declaration-identities) of `Parcel`
survives publication. Its two records belong to different worlds.
Accepting the adapter's reference in the client's lookup already breaks
isolation, even if a particular lookup would give the expected price.

Start each world with its own type-level objects and tables. Compare
objects for identity and order them only inside that world. Never share
a local reference or index, dereference it elsewhere or use it in another
world's candidate set. This also applies while forming an import and
when a signature refers to a type nested inside another definition.
A module has no identity. Adding a module number to a global table
would still allow the forbidden operation.

At an authorized boundary carry a description with the original defining
keys and UUIDs. Establish local references for the receiver before combining
the contributions. Reconcile the defining identities there. Two local
aliases of one declaration reach one record. Keep the permission of each
spelling, the order of parent contributions and the interpretation of each
contributed body. Exposing a field's layout need not expose a binding for
its type. A [direct verbatim target](CoDIR.md#two-paths-to-keep) identifies
the unchanged interpretation. Its path grants no right to follow a
foreign graph edge.

Make deliberate access to several worlds explicit. For example, the
builder of the fused world can request each checked target in its own
context. A review must trace how that information is used. An inspector
able to describe a target's origin does not by itself demonstrate that
origin influenced local selection. Keep ordinary operations confined
without requiring extra machinery solely to prevent deliberate inspection.

### Extending a type in the receiving world

The [existing parcel check](https://github.com/e-wrks/cod-seed/tree/48f70d4f9147eb5d25415a9f867e399f360322ec/workloads/level-2/type-qualified/public/parcel/local) quotes a minimum before any parcel exists. The shipment module publishes `Parcel` with a base minimum of 100 cents. An adapter imports that same type and adds a handling policy with a minimum of 130 cents. The adapter exports only its quote function.

```cod
# Private.cod
import "./Shipment.cod" Parcel
using "./../../Rates.cod" Handling

export func policy() -> UInt64 { return Parcel::minimum() }
data Parcel <: Handling;
```

Here `Handling <: BaseRate`. The adapter sees its own conformance even though the declaration follows the function. Its two inputs are `[BaseRate]` and `[Handling]`. The subtype must precede its ancestor, giving the adapter the direct parents `[Handling, BaseRate]`. Both identities remain present. The shipment module still has just `[BaseRate]`.

```cod
# Published.cod
using "./Private.cod" policy
using "./Shipment.cod" Parcel
using symbol "std:io" @print;

behave @print(policy());           # 130
behave @print(Parcel::minimum());  # 100
```

The client gets the adapter’s quote without acquiring its private conformance. If the adapter also exports its enriched `Parcel`, a client can select that view explicitly.

The [CoD IR plan](CoDIR.md#when-a-definition-changes) uses conservative copy-on-write. A changed interpretation has a complete definition in the receiving world. Both aliases see the result. The declaration UUID and storage layout still agree. This requires no copy of a runtime parcel.

### Global registration anti-pattern

In the [parcel caller](#extending-a-type-in-the-receiving-world), a compiler finds the UUID of `Shipment.cod::Parcel` twice. Suppose it stores one answer to `Parcel::minimum()` under that UUID for the entire program. Checking the adapter first can give **130 and 130**. Checking the client first can give **100 and 100**. Both violate the contract. The adapter must quote **130** and the client **100**, whichever body the compiler checks first.

This is the **global registration** anti-pattern in CoD. It treats a fact established in one module world as available in every world that knows the declaration. A shared index of immutable definitions is fine. A lookup result needs the interpretation in which it was established.

| Engineering question | Evidence in this caller |
| --- | --- |
| Which declaration? | Both paths identify the same [defining UUID](../spec/Modules.md#declaration-identities) for `Parcel`. |
| Available via which path, in which world? | The adapter imports `Parcel` and adds `Handling`. The client selects `policy` from the adapter and `Parcel` from Shipment. Selecting the function gives the client no private conformance or permission to extend the type. |
| Which behavior applies? | The body of `policy` retains its adapter interpretation. The client resolves its own call against [its view of the type](../spec/Modules.md#a-type-in-the-receiving-module-world). |

The adapter needs `Parcel` to check `policy`. A client selecting only `policy` can call that function without gaining a binding for `Parcel`. The compiler can therefore know the type's UUID even where the client cannot name the type.

Conversely, when several selected paths contribute to one type in a single world, its aliases see the [combined view](#combining-the-same-type-through-two-selections).

The prices illustrate the consequence of choosing a view. If both policies happened to quote 100, the private conformance could leak and every observed price could still be correct. [Review the justification for each selection](README.md#when-tests-cannot-settle-a-design-question). The general obligation is a [candidate for CoD² research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research).

The [module-value probe](https://github.com/e-wrks/cod-lang/issues/84#issuecomment-7896523529) illustrates the same mistake at startup. An entry-local `val` that prints 42 establishes a local binding. It establishes neither a path from another declaration nor a separate registration mechanism for globals. A module-level value would follow the ordinary identity and visibility rules. Whether its value is [ready to read](../spec/Modules.md#entry-and-lifetime) is a further question. [Engineering correction](https://github.com/e-wrks/cod-lang/issues/84#issuecomment-7907192701)

### Combining the same type through two selections

Suppose the shipment module publishes a plain parcel with no abstract parent. Two independent adapters contribute a handling rate and a peak rate, each implementing the same `BaseRate::minimum()` family. For this example the two methods return fixed prices of 130 and 200 cents. Neither calls `super::`.

```cod
# In Handling.cod
import "./Shipment.cod" Parcel
using "./Rates.cod" Handling
data Parcel <: Handling;
export Parcel;
```

```cod
# In Peak.cod
import "./Shipment.cod" Parcel
using "./Rates.cod" Peak
data Parcel <: Peak;
export Parcel;
```

```cod
# Client.cod
using "./Handling.cod" Parcel as Packed
using "./Peak.cod" Parcel as Timed
using symbol "std:io" @print;

behave @print(Packed::minimum());  # 130
behave @print(Timed::minimum());   # 130
```

The client forms one list, `[Handling, Peak]`, for both aliases. [C3](../spec/Calls.md#c3-for-type-qualified-calls) gives `Parcel, Handling, Peak, BaseRate`. Reversing the two selections puts Peak first and both calls return 200. Replacing either or both `using` selections with `import` keeps the same [parent list](../spec/Modules.md#a-type-in-the-receiving-module-world) for that written order.

The adapters need permission to declare new conformances. The client only combines existing ones. With the two `using` lines above, declaring `data Packed <: ExpressHandling;` would require selecting `ExpressHandling` and changing the selection of `Packed` to `import`. The new conformance would then be visible through `Timed` as well. Neither adapter would change.

A representation that sorts handles for lookup can lose the written
order of the contributing selections. [Bootstrap module selection](https://github.com/e-wrks/cod-seed/blob/main/design/ModuleWorlds.md#what-a-shared-lookup-can-lose)

## Importing a helper can change its calls

[Public selectors](../spec/Modules.md#public-selectors) distinguish
`using` from `import`. Consider two paths through the same helper in
one executable.

```cod
# Base.cod
export func price(x:const String in X, y:const String in Y) -> Int32
    ∀[const owner X, const owner Y] { return 11 }

export func direct(s:const String in T) -> Int32
    ∀[const owner T] { return price(s, s) }

# Adapter.cod
import "./Base.cod" { price as quote, direct }
export func quote(x:const String in S, y:const String in S) -> Int32
    ∀[const owner S] { return 29 }
export func policy() -> Int32 { return direct("z") }

# __main__.cod
using "./Base.cod" direct as original
using "./Adapter.cod" policy
using "os" { argv, exit }
using "cod/operators" (==)

if (argv.size == 1) { exit(original("z")) }
exit(policy())
```

With no extra argument, `original` retains Base's interpretation and
returns 11. With an argument, `policy` calls the imported `direct` in
Adapter's interpretation. The call inside it still names the family
selected as `quote`. Both arguments come from `s`. The new overload's
[owner equality](../spec/Calls.md#specificity-of-input-owner-equalities)
holds and is strictly stronger, so this path returns 29.

Change just Adapter's selection to `import "./Base.cod" price as quote`
and `using "./Base.cod" direct`. Both paths now return 11. A fresh
call to `quote` in Adapter would still return 29 and would miss this
distinction. A same-spelled local family with a different identity
cannot redirect the call. Nor can a new overload on `direct` alone
establish which `price` its existing body calls.

Carry this distinction through intermediate helpers and re-publication.
Preserve private bindings and the earlier interpretation wherever the
selection retains it. The [fused world](CoDIR.md#from-module-worlds-to-execution)
can contain both checked executions of the same declaration. The module
worlds must already have decided their meanings. Keep the two outcomes
and the change of verb as a candidate CoD² proof obligation.

### What the editor shows in Base

Put the cursor on `price` in `return price(s, s)` in `Base.cod`. **Only Base's
analysis supplies semantic highlighting and navigation for that occurrence.**
**Go to Definition** leads to the method returning 11. Checking Adapter first,
opening it in another pane or switching its selection from `using` to `import`
cannot redirect that link to the method returning 29. Adapter's CoD IR must
still represent the call that selects the stronger overload under `import`.

The [shared CST](ProductionCompilerRoadmap.md#from-concrete-syntax-to-cod-ir)
can store display information directly on the occurrence. A table of answers
indexed by importing world would offer a spurious choice in Base. Conversely,
using Base's display link to check Adapter would silently change the result of
`policy()` from 29 to 11. Trace an imported execution through its checked
operations and their source locations. Never use that trace to overwrite the
display in the defining source.

Now move Base's original `price` into a dependency and select it in Base.
After that edit, keep Base's text fixed and move the selected declaration
within the dependency. The old navigation location can now be stale even
though Base's CST is still valid. Invalidate the affected analysis. If its
replacement finishes before the earlier analysis, the earlier result must
neither overwrite the new location nor revive a link the new check rejected.
Keep both the importer and the dependency change as counterexamples for
[CoD²](ProductionCompilerRoadmap.md#counterexamples-for-proof-research).

## Identity records, aliases and publication

For a [type family](DomainLanguageDesign.md#type-families-and-member-types), resolve the family and its ordered type arguments through their bindings. Two modules that declare their own `deque[T]` define distinct families. A module that re-exports either declaration under a new name preserves its identity and the identities of its member types. The set of methods visible in a receiving world can change which operations are available on a member type while preserving its identity.

Identity is the key of semantic information. A module can have several local aliases and several public aliases for that identity. Aliases provide access; they neither own separate copies of the method set nor redefine the object. Selecting more information for the same identity merges into the receiving world's record, so every alias of that identity sees the locally combined information (H-234/H-248).

Import selects a receiving implementation context for a source callable. That receiver records one imported identity per source callable identity; different aliases of that import share its information. Scanning may register local overloads before their import is encountered. When an explicitly imported callable alias identifies their callable, those declarations join that receiver record. A family made available only implicitly by type selection has the lower-priority lookup behavior below; a same-named local definition does not automatically join that family. A second imported alias does not create another interpretation context. Distinct source/extension identities and explicit same-alias unions retain their own identities. This is compiler construction metadata, not RTTI or a runtime identity layout.

If one module declares overloads through several local aliases of the same callable identity, the compiler warns with `[-Wmulti-alias-extension]` and identifies the aliases and declaration locations (H-252). All aliases still access the shared method information; the diagnostic makes that non-obvious consequence visible. Prefer one alias for declarations within a module. Merely selecting several aliases, or declaring several overloads through one alias, does not trigger this warning. `-Werror=multi-alias-extension` promotes this category to an error; `--warnings-as-errors` promotes all language warnings. The unit-conversion warning remains separately selectable.

An imported helper retains the source-to-receiver sequence of its selected implementation contexts. Each receiving interpretation considers inherited definitions and the source-related callable information selected in that world, by identity. Several aliases of one identity contribute its information once. A repeated view of a declaration supplies its selected interpretation only through the same identity or its explicit receiver import. Sibling identities remain distinct even when they share a source body, so nested helper interpretations cannot silently replace one another. A distinct overload definition remains a candidate. [Overload resolution](../spec/Calls.md#overload-resolution) must yield a unique winner. In H-253's case, A's score(Sample)=7 and B's score(Sample)=11 conflict when B is selected while importing A's helper, so compilation rejects and identifies both definitions.

This candidate comparison does not merge the published identities or edit any source world. Direct calls through distinct aliases still select those identities, while `using` preserves the helper's existing interpretation. `import` adds the receiving interpretation. An explicit same-signature imported method override keeps its predecessor available for delegation. Explicit syntax for informed conflict arbitration is a future design possibility, not a current feature. Source globals, non-callable names, procedure captures and runtime data layout retain their separate contracts. No arbitrary choice by alias order, original ancestor or preferred source identity resolves a conflicting overload.

<a id="taking-over-an-imported-operator-signature"></a>
<a id="imported-method-overrides"></a>
**Imported method overrides.** When a module explicitly imports a family for extension and declares a local implementation with the same declared signature as an upstream method, the local definition occupies that signature in the receiving view. This applies to named free methods, named OO methods and operators. An operator override is the operator instance of this rule. For an OO override the receiver type is part of the signature, and the declaration must have extension authority for the nominal receiver and selected family. Specializing an inherited operation on a child is a receiver override. Adding a different argument signature adds an overload. Other overloads remain candidates. The declared extension and its explicit import establish this relationship even for a complete replacement. Inside the definition, a [`default` call](SymbolicDynamicScope.md#delegating-to-the-preceding-method-family) resolves against the predecessor view. Every layer retains its own predecessor. Source lines, scan order, and the order of imports grant no precedence.

A public named OO member family travels with the owning type view through `export`, `import` and `using`. A free method family has its own selection. An extension must identify the exact family and have extension authority for it, including the nominal receiver where applicable. Importing the `Sub` type for extension carries its public `Sub.score` family. An override identifies that member on `Sub`. An unrelated free `score` requires its own import and its own explicit extension. Selecting `Sub` through `using` permits ordinary member calls and preserves the source interpretation. Across either kind of family, enforce the published [checked-exception ceiling](ExceptionControl.md#checked-exception-ceiling-of-a-method-family).

Two local definitions of the same signature in one family are an error. Identical signatures in independent families are valid. A `using` selection or a re-export preserves the selected interpretation. Combining independent sibling replacements that claim the same signature reports a conflict in either import order. Reaching the same definition with the same interpretation through two aliases follows the ordinary identity rule.

Future diagnostics issue a **warning** when a cross-module imported method override contains no bound delegation to its predecessor. The author can opt in to **info** severity for this diagnostic. Full replacement is legal. A delegation in one branch suffices, including when a particular invocation takes another branch. This diagnostic applies only to an imported same-signature override. Adding an overload or specializing a child receiver carries no obligation to delegate.

Export means **make an identity importable under a public alias** (H-247). Publishing a [symbolic procedure family F](../spec/Modules.md#publishing-a-symbol-and-its-family) exposes the entire method set available in that interpretation (H-374), including an empty set. No per-method private subset is hidden inside the published family. Publishing the typed symbol S alone exposes its contract and leaves F private unless separately published. View compatibility constrains which calls are usable.

Public aliases are a separate mapping from local lookup names. An ordinary `export name;` publishes the identity selected by that local name. `export from "source.cod" name [as public_name];` instead publishes the explicitly selected upstream object without creating an own local alias or extension target; a private local namesake remains private. `export import` publishes the identities selected by the import, including public member families carried by a selected type. A competing local name does not retarget that publication. Two public aliases may expose the same identity; a single public alias cannot denote two conflicting identities. Selection-as followed by export can publish that local alias; export from also permits an independently chosen public alias.

The [declaration identity rules](../spec/Modules.md#declaration-identities) require the following information.

| Information | Authoritative record and access |
| --- | --- |
| Callable information | Each method family has a UUID. Its record in the receiving world retains the visible definitions and their origins. A virtual union refers to its member identities. |
| Type information | Local names resolve to the defining type UUID. Selected conformance belongs to the receiving world. |
| Symbols | Aliases resolve to the defining symbol UUID. The declaration fixes the type. An installation supplies the active binding. |
| Globals | Values are indexed by declaration identity; local aliases point to them. |
| Publication | Public alias maps to a typed identity: symbol, type, callable or global. Consumers resolve that identity directly instead of looking up the exporter’s local spelling again. |

Source selection receives a read-only source module. It reads the source's published identity and information, merges permitted information into the receiver, binds a local alias and optionally publishes that identity. Mutable receiver construction and runtime TLS changes remain separate. Shared immutable definitions are compatible with independent worlds; shared mutable selection tables are not.

These operations give implementation helpers their purpose: declare an identity, select source information, merge a local record, bind an alias, combine a local union, or publish an identity. H-246/H-249 requires deriving such operations from the architectural contract and removing obsolete bookkeeping, rather than preserving helpers merely because earlier code used them. This is an engineering rule within confirmed semantics; it does not settle unrelated dispatch, ownership or syntax choices.

## Type selection and free callable names

Selecting `Node` carries its public OO behavior. Suppose the model also publishes a free `score(Node)` and the client has only selected `Node`. A caller writing `n.score()` gives lookup a receiver. If no member or applicable client free family supplies the operation, the call can reach the public `score` in the module that defines `Node`. A bare `score(n)` requires the caller to select that free family or declare its own. [Named dotted calls](../spec/Calls.md#named-dotted-calls)

A client that wants the free name can select it alongside the type. A public family can have several overloads, including ones whose signatures never mention `Node`. Selecting the family makes those overloads available under the selected spelling.

```cod
using "./model.cod" { Node, score as rank }

func client(n:const Node in O) -> UInt64 ∀[const owner O] {
    return rank(n)
}
```

If the client extends the free family, it must `import` that family. A named OO extension identifies the exact member family on its imported nominal receiver. A body that uses a private helper retains the interpretation in which that helper was bound. [Visibility and family identity](../spec/Modules.md#visibility-and-family-identity)

### Selecting a writer and a comparison

A command-line tool compares a spelling with a token, then writes a prefix and a prepared message. Can its imports say which methods belong to which abstraction? The [v0.4.0 selector rules](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Modules.md#public-selectors) already group enum members. Use the [same shape for methods](../spec/Modules.md#selecting-method-families) while retaining each family's invocation rules.

The tool uses the [text adapter and generic comparison](../docs/IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types). A façade can offer the enriched head and its operation together, and require the writer family by name.

```cod
# cli.cod
"""Compare command spellings and stream a diagnostic."""
default { CrossComparable { cross_cmp }, Utf8StreamOut { writeUtf8 } }

export from "./text_order.cod" CrossComparable { cross_cmp }
export from "string" Utf8StreamOut { writeUtf8 }
```

```cod
# Client
using "./cli.cod"
using "./comparison.cod" compare_pair
using "string" StringBuilder

val direct <- cross_cmp("--ru", Rune["--run"])
val through_generic <- compare_pair("--ru", Rune["--run"])

proc report(out:Utf8StreamOut in D, prefix:const String in S,
            detail:const StringBuilder in T) -> void
    ∀[owner D, const owner S, const owner T] {
    out.writeUtf8(prefix)
    out.writeUtf8(detail)
}
```

Expect `LT` twice. The generic helper binds its operation in its definition and receives the implementation through the constraint. The direct call needs a lexical binding for the short name. The [writer](../spec/libraries/String.md#building-and-rendering) receives each piece synchronously and in order. With a recording writer, prefix `"flag "` and a builder containing `"--ru"`, expect the bytes of `"flag --ru"`. A readonly destination fails even when both overloads were selected.

Replace only the first client selection in each row. Assume no other provider of the text comparison or of its free name.

| Selection from the façade | Direct call | Generic call | Writer |
| --- | --- | --- | --- |
| `using "./cli.cod" { CrossComparable {..}, Utf8StreamOut }` | LT | LT | Both pieces |
| `using "./cli.cod" { CrossComparable, Utf8StreamOut {..} }` | Missing bare name | LT | Both pieces |
| `using "./cli.cod" { cross_cmp, Utf8StreamOut }` | LT | Missing evidence | Both pieces |
| `using "./cli.cod" { CrossComparable { cross_cmp as compare_text }, Utf8StreamOut }` | LT after renaming the call to `compare_text` | LT | Both pieces |

Now publish only the enriched head from the adapter. A wildcard can still select the head. The explicit `cross_cmp` request in the façade must fail, even if an unrelated public helper has that spelling. A separate misspelling of `writeUtf8` should be reported in the same check. Conversely the author of the adapter can replace its two publication marks by a single local `export CrossComparable { cross_cmp }` with the same public entries.

For an extension test, select the adapter with `import "./text_order.cod" CrossComparable { cross_cmp }`. An ordinary further overload of the imported operation family has the same permission as with the flat import of both names. Change the verb to `using` and that extension loses permission. Importing just the head still permits fulfilling its requirements in an implementation block. Repeating a selection through the façade leaves the same implementation unique when its interpretation agrees.

Flat selection remains useful when a client wants only the direct operation. Generating a free `writeUtf8(out,piece)` wrapper would change the candidate set for clients with their own helper. The grouped selection preserves that helper, the explicit receiver and both overloads. The grouped form needs no change to the bundled libraries.

### Carrying declaration identities

A client selects the same type and rate directly and through a façade. A second feed happens to use identical declarations.

```cod
# prices.cod
export type Price =: UInt64;
export val @rate:UInt64;
```

```cod
# desk.cod
using "./prices.cod" { Price as Quote, var @rate as @desk };
export Quote;
export var @desk;
```

```cod
# client.cod
using "./prices.cod" { Price, var @rate };
using "./desk.cod" { Quote as Offer, var @desk as @offer };
using "./other.cod" { Price as Fee, var @rate as @fee };
using symbol "std:io" @print;

func price(x:Price) -> Price { return x }

proc test() -> void {
    effect @rate <- 3:UInt64
    effect @fee <- 7:UInt64
    val quoted <- 11:Offer
    assert price(quoted) == quoted
    behave @print(@offer);
    {{
        effect @offer <- 5:UInt64
        behave @print(@rate)
        behave @print(@fee)
    }};
    behave @print(@rate)
}
test();
```

Take other.cod to contain its own copy of the two declarations. The client can pass an Offer to a Price formal directly. Changing only `11:Offer` to `11:Fee` must fail at `price(quoted)` because Fee is another nominal brand. With `@rate` installed as 3 and `@fee` as 7, reading `@offer` gives 3. Shadowing `@offer` with 5 makes `@rate` read 5 in that scope and 3 afterwards. The other feed stays at 7. Expect `3 5 7 3` both here and if the second selection reads `using "./prices.cod" { Price as Offer, var @rate as @offer };` directly. Neither copying declaration text nor repeating an access path changes these results.

Use the [defining UUID](../spec/Modules.md#declaration-identities) for each identity. Resolving the three selections above must produce two type identities and two symbol identities. A key made from public spellings splits Price from Offer and can merge the two original Price declarations. Assigning a fresh UUID on each import also splits one origin. Retain the identity with the definition and carry it through interface records. Preserve the spelling and origin for diagnostics alongside it.

A compiler can intern UUIDs within each world and use compact references for that world's lookups. Both sides of an interface must agree on the origin independently of traversal order, aliases and checkout paths. Repeated bootstrap builds must reproduce their outputs. The bundled [UUID library](../spec/libraries/UUID.md) provides equality, hashing and text conversion for the builtin value. Calling `uuid4()` while reading every module would give successive builds unrelated IDs. The compiler must establish and reconcile the defining IDs independently of the public random generator. A program author need not write a UUID. Neither the UUID nor a table index needs to travel in every value, call or TLS slot. A [DBMR compatibility agreement](../spec/Regions.md#migrating-a-dbmr-between-stable-branches) has its own purpose.

The compiler also needs an ordinary value for comparing and indexing these IDs. The [bundled `uuid` module](../spec/libraries/UUID.md) re-exports the builtin nominal bits product with two words. This works with ordinary bits transfer, [hash collections](../spec/libraries/Collections.md#selecting-key-operations) and the existing text writer. It needs no special literal or arithmetic conversion. Only public random generation needs a host source. A fresh request ID is a good use of `uuid4()`. Resolving a second path to a declared symbol must recover the existing ID instead.

### The original filename and a renamed row

`Types.cod` exports `data Row { value:UInt64 }` and `array Rows[UInt64]:Row`. A relay re-exports `Row` as `Prior`. A caller constructs `const ref prior = make Prior { value <- 41:UInt64 }` and writes `rows[0] <- prior` into a writable `Rows` with two initialized elements. Reading `rows[0].value` must give **41**, just as it does with the constructor inline.

Both spellings resolve to `D(P, "type", "Types.cod", "Row")`. Using the relay’s filename would split the type. Comparing source positions alone would merge an unrelated `Row` declared at the same position in `Twin.cod`. Changing only the relay to select that declaration must make the transfer fail. A layout match cannot repair the mismatch. A module world determines availability. Only the original declaration supplies the type UUID. [Decision #151](https://github.com/e-wrks/cod-lang/issues/151) · [Compiler engineering](https://github.com/e-wrks/cod-seed/blob/main/design/ModuleWorlds.md#no-module-identity)

### Rebuilding the parcel module

The parcel desk recompiles `shipping.cod` after a pricing change. A customer also imports its Parcel type through a façade as Item. Which IDs should the second build reproduce?

Use the [stable derivation](../spec/Modules.md#stable-uuid-derivation) with repository URL `https://example.org/store` and stable branch `stable`. Put the [parcel comparisons](#two-orders-for-the-same-parcels) and the [two quote overloads](#one-required-quote-and-two-callable-overloads) in that module, with one declaration of Parcel. These values are reproducible examples of the specification. CoD in the table stands for the fixed namespace UUID.

| Key | Derivation | UUID |
| --- | --- | --- |
| P | `D(CoD, "package", "https://example.org/store", "stable")` | `b742aa36-c96b-8b68-b2eb-2ea702de6b48` |
| T | `D(P, "type", "shipping.cod", "Parcel")` | `be6a1469-34d2-88cd-840e-3568874875bb` |
| H | `D(P, "knowhow", "shipping.cod", "ByWeight")` | `2b4a3c80-33b3-8f13-b10f-74cf9414dbc3` |
| V | `D(P, "knowhow", "shipping.cod", "ByVolume")` | `2e2da690-64c0-83c5-8c63-0f35d68b428b` |
| ByWeight::cmp | `D(H, "family", "cmp")` | `d9a5ad57-0a8d-849f-adbd-fa3946f1a404` |
| ByVolume::cmp | `D(V, "family", "cmp")` | `893e5625-602a-8100-b2f1-ee5117d94aa6` |
| F | `D(P, "family", "shipping.cod", "quote")` | `e927747e-e012-8ab6-bece-fc0c83c95624` |
| Unary quote | `D(P, "method", "shipping.cod", F, K("free"), K(K("const-ref", T, "0")))` | `ddc43032-9ffd-8cb8-9f55-66f8fd5d68ae` |

The façade’s Item keeps T. Explicit `using ByWeight[T]::cmp` in FreightOrder preserves the ByWeight operation UUID. Both quote methods belong to F. The tier method has a second parameter and therefore its own [method definition key](../spec/Modules.md#method-definition-keys). Rename the unary method’s owner binder, change the charge, reverse the declaration order or remove the tier overload. The unary method ID stays the same.

Changing only the stable branch to `legacy` gives package UUID `ff86793e-444f-8560-bc09-224d82fb3c80` and changes its descendants. A genuine rename of Parcel to Item also changes the type UUID, even if a façade publishes the new type as Parcel. Reintroducing Parcel in `shipping.cod` restores T without a registry. Moving the definition to `archive/shipping.cod` changes T even though the basename stays the same. [Decision in #84](https://github.com/e-wrks/cod-lang/issues/84#issuecomment-7904129606)

### Checking a reused parcel layout

Consider two versions of the same declaration under T, built separately.

```cod
data Parcel { mass:UInt64, volume:UInt64 }
```

```cod
data Parcel { volume:UInt64, mass:UInt64 }
```

Both occupy 16 bytes in this example. Reading the old parcel of mass 12 and volume 3 with the new offsets would report a mass of 3. A valid payload checksum on the old bytes cannot detect that mistake.

For this example only, the profile `example-u64-le-v1` fixes two little-endian UInt64 fields in offset order, size 16, alignment 8. Each field record is `K(name, decimalOffset)`. Apply the [layout checksum rule](../spec/Regions.md#layout-checksums) with that profile and the two records.

| Ordered field records | SHA-256 checksum |
| --- | --- |
| `K("mass", "0"), K("volume", "8")` | `cba19cce6344b10310d14b0c99972a1cf0223396ee039b8328da3e018f20d155` |
| `K("volume", "0"), K("mass", "8")` | `84f1ad297f060bb2886bc145a7961ea641e2587b425d6073733b2ac6efdf499c` |

Reject the incompatible typed read before inspecting either field. To retain the data, [read with the old schema and migrate](../spec/Regions.md#migrating-a-dbmr-between-stable-branches). An edit confined to a method body leaves both the type UUID and the layout checksum intact.

### Two orders for the same parcels

**Follow-up to [#84](https://github.com/e-wrks/cod-lang/issues/84).** A depot sends heavy parcels down one line and bulky parcels down another. The same parcel can come first on one line and last on the other. Both policies naturally call their operation `cmp`. Start with [distinct operation families](../spec/Calls.md#knowhow-operation-identity-and-calls) even when the supplier declares both in the same module.

```cod
# shipping.cod
"""Compare parcels by weight or volume."""
default { ByWeight, ByVolume }

using "ordering" Ordering {..}

export knowhow ByWeight[T] {
    export proc cmp(a:const T in L, b:const T in R) -> Ordering
        ∀[const owner L, const owner R]
}
export knowhow ByVolume[T] {
    export proc cmp(a:const T in L, b:const T in R) -> Ordering
        ∀[const owner L, const owner R]
}
```

Stop after checking these declarations. There are two knowhow heads and two operation families. Each family already has its own UUID. No client has selected a bare `cmp`. A module-wide duplicate check on the spelling here would reject a valid program. [Verification correction in #84](https://github.com/e-wrks/cod-lang/issues/84#issuecomment-7893400240)

Give the two heads ordinary implementations on Parcel in this same module. Compare mass in the first and volume in the second. For a of mass 12 and volume 3, and b of mass 8 and volume 5, use these clients in turn.

```cod
using "./shipping.cod" { ByWeight, ByVolume }

val heavy <- ByWeight::cmp(a,b)
val bulky <- ByVolume::cmp(a,b)
```

```cod
using "./shipping.cod" {
    ByVolume { cmp as compareVolume },
    ByWeight { cmp as compareWeight },
}

val heavy <- compareWeight(a,b)
val bulky <- compareVolume(a,b)
```

Expect `GT` then `LT` under either declaration order. Both clients use the same two family UUIDs. A generic helper that resolved `cmp` through ByWeight still compares mass when its caller uses `cmp` for volume. Substitution preserves the resolved operation and its selected evidence. Exchange the operands for `LT` then `GT`. Now add an independent free `cmp` returning `EQ` in the client. Only the free call should give `EQ`. Opening both operation names without aliases fails at the conflicting selection, even before a call. Requesting just the heads preserves both qualified calls. A same-spelled free method or a handler installed by the caller cannot settle that conflict.

Now add a third head in the supplier.

```cod
export knowhow FreightOrder[T] {
    using ByWeight[T]::cmp
    export proc surcharge(x:const T in O) -> UInt64 ∀[const owner O]
}
export FreightOrder { cmp }
```

Supply the surcharge and reuse the checked weight comparison. A client selecting both `ByWeight { cmp }` and `FreightOrder { cmp }` should receive one comparison and get `GT`. Adding a volume comparison to the same short spelling still conflicts. Remove just the weight provider. The volume body has exactly the requested signature and cannot fill the resulting hole.

For a stronger test, add a second required operation `weigh` to ByWeight and fulfill it there. A helper constrained only by `FreightOrder[T]` can compare and compute the surcharge. It cannot discharge a separate demand for `ByWeight[T]` or rely on its `weigh`. Adding a [mandatory prerequisite](../spec/Calls.md#head-prerequisites-and-implementation-environments) permits that demand. Removing the member reference while keeping the prerequisite removes the spelling `FreightOrder::cmp`. It leaves the proof for `ByWeight[T]` available.

The [ordering library](../spec/libraries/Ordering.md#same-type-equality) tests the other direction of reuse. The existing free equality family is deliberately shared. A plain declaration under Eq would create a fresh identity. Globally merging families by signature would also merge the two parcel policies. Requiring wrappers for every shared operation would introduce competing definitions where an explicit reference suffices. The [operation identity rules](../spec/Calls.md#knowhow-operation-identity-and-calls) preserve both distinctions.

### Identifying a method in an error

Which operation should the author investigate when `charge(a)` fails in another module? In the [parcel example](#two-orders-for-the-same-parcels), give FreightOrder the prerequisite `∀[ByWeight[T]]`. Have ByWeight and ByVolume each declare `export proc weigh(x:const T in O) -> UInt64 ∀[const owner O]`. Their implementations return mass and volume respectively. Deliberately give ByVolume a misleading local alias in the helper.

```cod
using "./shipping.cod" { ByVolume as Weight, FreightOrder as Desk }
export proc charge(x:const T in O) -> UInt64 ∀[T, Desk[T], const owner O] {
    return Weight::weigh(x)
}
```

Save that helper in `fees.cod`. Use this caller in `__main__.cod`.

```cod
using "./shipping.cod" { Parcel, FreightOrder, ByVolume, ByWeight }
using "./fees.cod" charge
using symbol "std:io" @print
proc bill() -> void {
    const ref a = make Parcel { mass <- 12:UInt64; volume <- 3:UInt64 }
    behave @print(charge(a))
}
bill();
```

The prerequisite establishes ByWeight. The helper asks for ByVolume. The [error report](../spec/Modules.md#method-identities-in-error-reports) should let the author find the expression and its original declaration from the failed call. This illustration uses a sample UUID.

```text
__main__.cod:6:19  missing evidence for the required operation
fees.cod:3:12      use          fees.cod::Weight::weigh
                   definition   shipping.cod::ByVolume::weigh
                   family UUID  00112233-4455-6677-8899-aabbccddeeff
```

No method body has been selected. The UUID identifies the ByVolume operation family. Re-exporting ByVolume as Size from a relay and selecting Size as Weight in the helper preserves both displayed names and the family identity. In a single resolved graph, a direct use of `ByVolume::weigh` must identify that same family. The independent `ByWeight::weigh` has a different UUID.

Changing the helper’s import to `ByWeight as Weight` gives 12. Keeping the import and requiring `Weight[T]` as well as `Desk[T]` gives 3. The local spelling alone cannot distinguish those fixes. [Diagnostic review in #84](https://github.com/e-wrks/cod-lang/issues/84#issuecomment-7903599203)

### One required quote and two callable overloads

A checkout needs a base price for every item. The parcel desk also offers a quote by service tier. Can the checkout require just the first operation while the desk keeps both? [Required overloads](../spec/Calls.md#required-overloads-of-a-shared-family)

```cod
# prices.cod
"""Offer a base quote and a parcel service tier."""
default { Parcel, Quoted { quote } }

export data Parcel { mass:UInt64 }

export func quote(item:const Parcel in O) -> UInt64 ∀[const owner O] {
    return 17:UInt64
}

func quote(item:const Parcel in O, tier:UInt64) -> UInt64 ∀[const owner O] {
    return 17:UInt64 + tier
}

export knowhow Quoted[T] {
    export using proc quote(item:const T in O) -> UInt64 ∀[const owner O]
}

export knowhow Quoted[Parcel] {}
```

The implementation block establishes the head for Parcel. Its sole requirement reuses the existing unary function. A `proc` requirement admits a compatible `func`. Publishing the family on its first declaration also publishes the second overload. The [qualified name and the short alias](../spec/Modules.md#selecting-knowhow-implementations) retain both.

```cod
using "./prices.cod" { Parcel, Quoted { quote as price } }

proc checkout(item:const T in S) -> UInt64 ∀[T, Quoted[T], const owner S] {
    return Quoted::quote(item)
}

proc checkDesk(p:const Parcel in P) -> void ∀[const owner P] {
    val base <- checkout(p)
    val express <- Quoted::quote(p, 6:UInt64)
    val repeated <- price(p, 6:UInt64)
    assert base == 17:UInt64
    assert express == 23:UInt64
    assert repeated == 23:UInt64
}
```

Predict 17, 23 and 23. Compare these edits independently.

| Edit | Expected result |
| --- | --- |
| Remove the tier overload | The implementation and checkout still work. Both tier calls fail at their call sites. |
| Keep only the tier overload, moving the publication mark with the family | Reject the implementation for the missing unary signature, even with no calls. |
| Add the tier argument inside generic checkout | Reject for arbitrary T. The unary requirement alone cannot justify this call. |
| Require the tier signature too with a second `using proc quote` | Check both contracts. The generic tier call now has evidence. Removing the tier overload breaks the implementation. |
| Make only the tier overload a procedure reading an uncovered effect symbol | Preserve the ordinary pre-2.0 family-wide check, including on the unary call. |

Filtering the family at the head declaration would lose both 23s. Requiring every visible overload would make the generic tier call appear justified for every T and make a library addition change the head's promises. The signature states exactly what the author needs to be able to call. The [standard equality example](../spec/libraries/Ordering.md#same-type-equality) uses the same rule for an operator. The [earlier two-declaration sketch](https://github.com/e-wrks/cod-lang/blob/00ae09e678cbad5406f1d0b9f0630ebb92c15004/spec/libraries/Ordering.md#same-type-equality) required readers to associate two separate entries.

### Merging type-owned method families

When several `using` or `import` declarations select views of the same nominal data type, the receiving module merges the published contributions by family identity for its public named OO methods, constructors, data call operator and the indexing operations it provides. All names for that type in the receiving world see the merged information. A definition reached by multiple paths with the same interpretation contributes once. Compatible overloads coexist. Conflicting contributions reject the module composition even when no expression uses the disputed method. The diagnostic identifies both definitions. Import order gives neither definition precedence. A separate world retains its own selections.

The constructor overload family belongs to the nominal type. Its dctors are methods of that family. For a sum, `export Receipt;` publishes every dctor and its visible initializer overloads. A constructor selector makes the named dctors explicit, and importing a dctor permits extending it. In the merged family, the overloads for the dctor named at the `make` site determine whether braced initialization is available. See the [constructor selectors and combined-world example](DomainLanguageDesign.md#publishing-and-selecting-data-constructors).

For the three indexing operations, selecting a type view likewise brings its published receiver families; an explicit import of the receiver permits an OO extension. Distinct ADTs can each supply their own variadic indexed value transfer in the same world. Selecting multiple views of one receiver applies the existing contribution identity, conflict and visibility rules. A declared conformer receives visible abstract indexing defaults. An unprefixed operator declaration belongs to the ordinary local or explicitly imported free family. In ordinary indexing its applicable fixed methods precede OO variadic methods. A named dotted call considers applicable OO methods before the free name. [Family priority and a two-world test](CollectionsAndBuiltinContainers.md#abstract-defaults-and-free-indexing-operators)

### Publication of type-carried call operators

Exporting a nominal data type also publishes the `(())` family visible on that type in the exporting world. Re-export of a selected type view carries its family. Plain `using` selects the family with the type. An `import` of the type also permits local extension. A standalone `export`, `using` or `import` of `(())` is invalid. Calls use [type-level lookup](DomainLanguageDesign.md#type-level-call-operator-lookup).

```cod
# model.cod
data Threshold { minimum:u64 }
export Threshold;

# checks.cod
import "./model.cod" Threshold;
func (const Threshold in O).(())(n:u64) -> bool ∀[const owner O] {
    n >= self.minimum
}
export Threshold;

# limits.cod
import "./model.cod" Threshold;
func (const Threshold in O).(())() -> u64 ∀[const owner O] {
    self.minimum
}
export Threshold;

# app.cod
using  "./checks.cod" Threshold;
import "./limits.cod" Threshold;
func at_limit(t:const Threshold in O) -> bool ∀[const owner O] {
    t(t())
}
```

The inner `t()` reads the minimum through the method from limits. The outer call uses the predicate from checks and returns true. If limits also independently defines the same `(Threshold, u64)` method as checks, app rejects the two definitions when it combines the views. If limits instead re-exports the checks definition, both paths lead to a single method. Within a valid combined family, overload resolution determines the unique best applicable method for each call.

For `using "./model.cod" Receipt {Accepted}`, the constructor list explicitly selects the Accepted dctor with its initializer overloads. Selecting Receipt itself carries the whole visible call-operator family. A separately named free callable such as `score` has its own selection.

### Types carried by symbol selection

A `symbol from` selection retains the symbol’s declared nominal type, even across a local type-name shadow. Its public OO methods are available on a receiver of that type. The symbol’s source view can supply type names under the ordinary visibility rules.

```cod
# vocabulary.cod exports ticket, its declared type Ticket and Ticket's id method.
symbol from "./vocabulary.cod" @ticket;
# Ticket is available as a type. Its public id member is usable on a Ticket receiver.
data Ticket { code:u64 };
# This local Ticket shadows the implicit type name.
# The declared type of @ticket is still vocabulary.cod's original type identity.
```

This does not redefine the selected symbol, retag values, install an effect, construct a callable view or capture dynamic state. Private dependencies can remain required semantic information without becoming selectable local names. Only published resources gain imported names through this rule. Imported symbol aliases retain identity and share their existing TLS slot; name shadowing cannot replace its declared contract. H-481's definition/view materialization and H-482's reference-symbol owner rules remain unchanged.

### Source fallback, proximity and publication

See [Visibility and family identity](../spec/Modules.md#visibility-and-family-identity).

For non-callable names such as types, ordinary lexical bindings and explicit selections take priority. In the selected source view, a public alias at the spelling wins, including an explicit re-export. A private binding at that spelling blocks a deeper path. A direct source is nearer than a source reached through its fallback. Equal-priority or unordered candidates require explicit selection, unless the paths resolve to one identity with an equivalent interpretation. Lookup grants no extension authority.

For example, `symbol from "./vocabulary.cod" @packet` preserves the symbol’s declared `Packet` identity. A type annotation can find a published `Detail` through the symbol’s source. Calling a free `detail_code(packet)` requires a local binding or a selection of `detail_code`. If both a model and an unrelated vocabulary publish `render`, selecting one type from each gives neither free family a bare name. For `node.render()`, only the defining module of the receiver supplies the final lookup tier.

### Identity, visibility and acceptance

Repeated selection paths preserve identities and do not duplicate implementations. Different free families sharing a spelling do not become one family merely by name. Export publishes selected identities according to the existing explicit-publication rules, not whichever later spelling happens to hide them. No module-qualified access syntax or automatic re-export is added.

Source-preserved helper bodies and already selected callable values retain their established definitions/contexts and captures. H-253 still rejects distinct equally applicable definitions admitted to an import-adapted helper; lookup shadowing cannot silently arbitrate that conflict. A new local family has its own identity. Sharing a spelling cannot make it replace a helper’s source dependency. Existing explicit family adaptation remains valid. Connecting an imported family through an explicit callable import permits its ordinary extension rules; competing applicable implementations still obey H-253. Selection and declaration registration are compile-time operations; this rule does not hoist runtime initialization or define a live name-replacement event.

The call-form examples in the [specification](../spec/Calls.md#named-dotted-calls) distinguish an absent, inapplicable or applicable local free family. Check public and private helpers, renamed type and callable selections, explicit type and free-family re-exports, symbol-carried type identity, and independence of other module worlds.

### Follow-up decisions for type-carried names

Identity merging and helper interpretation remain independent of name lookup. Distinct aliases can select the same family. A local declaration establishes its own family unless the author explicitly imports the family for extension.

```cod
# base.cod exports Scorable, Node, score and twice.
# Node conforms to Scorable. The base score is deliberately broader.
func score(x:Scorable in O) -> u64 ∀[owner O] { return 1u64; }
func twice(x:Node in O) -> u64 ∀[owner O] {
    return score(x) + score(x);
}

# receiver.cod
import "./base.cod" Node;
import "./base.cod" twice;
func score(x:Node in O) -> u64 ∀[owner O] { return 7u64; }
# For a Node n: local score(n) is 7; imported twice(n) is 2.
# The local family has no source-identity connection merely from its spelling.
```

In a separate receiver, explicitly importing base's score under the local declaration alias makes score(Node)=7 an extension of that imported family. It is more specific than score(Scorable)=1, so the established import-adapted twice uses it and returns 14. Equal-specificity conflicts still reject. These are consequences of existing identity/context contracts, not new source implementation evidence.

A source view can retain the public names needed to interpret types without traversing their fields. A dotted free call uses only the receiver’s defining module at its final tier.

### Multilevel fallback and private shadow barriers

H-486 requests multilevel source fallback; H-487/H-488 establishes its public/private boundary. Inside a module, ordinary local lookup retains its own binding. For a non-callable name eligible for downstream source fallback, apply these steps at each visited module.

1. If the module explicitly publishes the requested alias, use that public identity and context, even if its private local binding at the same spelling is different.
2. Otherwise, an own binding is private and blocks deeper fallback. Diagnose the module/declaration and require an explicit same-named public choice there: publish the local object, or explicitly re-export an upstream object while retaining the local private binding.
3. Only when neither an own binding nor a public alias settles the name may lookup continue through that module's source fallbacks.

The check uses published identity directly, without resolving the module's private local spelling again. Source-body lookup still uses its private bindings normally.

```cod
# core.cod
export data Core { value:UInt64 }
export data Detail { value:UInt64 }

# facade.cod
using "./core.cod" Core
data Detail { marker:UInt64 }  # Private
export data Facade { value:UInt64 }

# app.cod
using "./facade.cod" Facade
# A type annotation naming Detail meets the façade’s private binding.
# The façade can publish its own Detail or explicitly re-export core’s Detail.
```

If the façade has no own binding for `Detail`, a downstream type annotation can resolve core’s public type through fallback. A private alias in the façade blocks the same path until the façade publishes that spelling. A public re-export selects the published identity even when a private local name denotes another type. A downstream bare call to a free family always needs a local binding or an explicit selection.

The following consequences preserve deterministic lookup without a richer arbitration mechanism:

- **Nearest permitted lookup tier:** for ordinary acyclic chains, an own binding is nearer than any fallback beneath it; a direct source binding is nearer than one reached through an extra source edge. An explicit re-export belongs to the exporting module's own public bindings, regardless of the definition's older origin. Distinct peer bindings, including conflicting interpretation paths, require explicit selection. General contextual orderings that cannot be proved remain rejected.
- **Private barriers participate in lookup:** do not discard an inaccessible own binding as though the name were absent. Without an explicit public alias at that spelling, a winning private barrier is an error; a private barrier competing at the same priority cannot be silently removed in favor of a public peer. A strictly higher-priority explicit/public binding may already settle lookup without traversing the blocked lower path.
- **Diamond paths:** repeated paths to the same selected identity and equivalent interpretation do not duplicate a candidate or initialize a module again. Same definition with observably different using/import contexts is not equivalent merely because the source body is shared. Preserve the selected context sequence; unresolved equivalence or competing contexts reject.
- **Definitions keep their context:** app-level shadowing controls app's mention. It does not re-resolve a helper body's lexical names at app or turn an independent family into an imported helper dependency. Existing explicit adaptation and H-253 conflict checks continue.
- **Checking order cannot change names:** implicit lookup results may be cached, and selected information may merge by identity, but neither operation declares a private alias. A source body mentioning a fallback name does not newly block downstream access to it. Visibility comes from declarations/publication and the lookup graph, not which body was checked first.
- **Graph traversal does not activate modules:** retain existing once-only initialization and owner/capture rules. H-492 separately admits declaration-only module cycles; lookup traversal must terminate and retain public/private/identity distinctions. This does not itself authorize cyclic runtime initialization; the [ordered postponed initialization](#ordered-top-level-postpon-suffixes) contract requires statically proved readiness and defines its execution order. All private barriers and ambiguous winners remain compile-time diagnostics.

This permits an intermediate dependency change or a new nearer binding to change a downstream implicit resolution. That is a consequence of implicit lookup; H-485's future use-site information can expose the path, and explicit source selection can state the intended dependency. No stability against arbitrary dependency edits is promised. Acceptance includes all four facade cases (absent, private without publication, local public, upstream public alongside local private), private aliases of the same original identity, peer barriers, diamond contexts, declaration-kind shadows, check-order independence and explicit-export/implicit-reachability distinction. Full graph representation, general distance proofs and source implementation remain separate; these rules add no runtime pointer or method-table protocol.

### Resolving source module paths

Classify the decoded path by its spelling **before** filesystem normalization. A leading `./` resolves the request relative to the directory of the source module containing the selection. Only this form gets that interpretation. A relative miss is an error at that dependency site. Other source module paths are logical namespace paths in the project's resolved package set, including the project's own package. Specify the complete namespace path even when both modules are in the same package. A bare filename requests that exact root namespace entry. A leading `../` or an absolute filesystem spelling cannot turn into an implicit relative or host-file import. This rule governs dependency edges. The launcher may still accept a filesystem path to an entry source.

For a sibling file use `"./origin.cod"`. The namespace spelling `"./origin"` selects its `__modu__.cod`. [Dependency spellings and lookup order](../spec/Modules.md#selecting-a-module)

Bootstrap package lookup uses the project root and its [hand-prepared dependency roots](CodProjectStructureAndPkgMgmt.md#directory-layout). Resolve [package replacements](../spec/Modules.md#package-replacement) before module lookup. Competing providers of the same logical path conflict, including a project file beside a bundled file. Directory enumeration and the invoking process’s working directory give no package priority. Report a missing or broken selection at its own site. The physical installation layout and the development-tree mapping are implementation concerns.

[Billing and Reports](CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports) receive the same selected dictionary through different public paths. Keep the paths that authorized both uses. A new direct dependency can change the provider even if neither client changed. Invalidate stale selections and check both clients against the new definition. Repeated routes to one resolved module execute its initialization once. A successful explicit replacement is silent.

For `using` and `import` of CoD source, an extensionless operand selects the namespace’s `__modu__.cod`. An ordinary source module requires its `.cod` suffix. A parent namespace's `__modu__.cod` can select a private descendant by name in a `using` or `import` with a path beginning with `./`, even across nested namespaces. Defaults and `{..}` still draw only from the public table. A published alias at the requested spelling takes precedence. The author controls publication and may expose the same identity under different names. Ordinary resolution, kind and verb rules apply. [Single-file module](NamespaceModules.md#a-single-file-module) · [Worked tree](NamespaceModules.md#one-freight-library-for-booking-filing-and-audit)

<a id="scope-of-the-bundled-codlang-module"></a>

### Scope of the builtin cod/lang module

Reserve `cod/lang` definitions and re-exports for declarations closely tied to CoD language intrinsics. For example, `Reuse` and `@reuse` give the intrinsic storage-reuse operations their canonical manager type and policy family. A seed client can build `using "cod/lang" Reuse` independently of the monad library. [Intrinsic field selection for reuse](RegionalOwnership.md#intrinsic-field-selection-for-reuse)

Two callers fix the [builtin boundary](../spec/BuiltinModules.md#intrinsic-dependencies). A diagnostic helper reads `source_location().pkg_uuid` even without a UUID parser. A loop over a builtin array has an `Iterable[T]` contract even without a collection library. Keep the product and constructor, and the interface and its required member, in `cod/lang`. The `uuid` and `containers/interfaces` packages publish those same identities. The product's core has no need to select `Hashable` or a text writer.

The comparison rule has a similar dependency. The [current Eq implementation](https://github.com/e-wrks/cod/blob/9b0c8bbbf0c46aac96972eb21455c5fb9cb14f62/bundled/cod/operators/Vocabulary.cod#L3-L16) already selects the scalar contract. The [equality default](../spec/libraries/Ordering.md#relations-between-the-four-heads) needs the scalar ordering vocabulary. Keeping that vocabulary builtin lets `ordering` supply cross-type comparisons without making an intrinsic depend on the distributed comparison library. The rule selects the actual comparison in the receiving interpretation.

The [`@transfer` symbol](../spec/BuiltinModules.md#transfer-session-access) belongs here because the compiler supplies its dynamic extent and enforces the distinction between a registered identity and a readable target. A module alias preserves that intrinsic identity.

The [`alignment(r)` query](../spec/BuiltinModules.md#region-alignment) reads an intrinsic region's base alignment requirement, including requirements of embedded children. A library reading visible roots cannot derive that fact. Selecting the function from `cod/lang` keeps a root called `alignment` available under its own name.

The monad library defines and exports the composition families, including `(·)`, `(<$>)` and `(>>=)`. Clients select them from that library. This applies to both overloads of `(·)`, including the one composing two receiver-bound functions. Recognizing a symbolic token or generating efficient code for a selected method gives it no intrinsic dependency. [Function composition](SymbolicDynamicScope.md#function-composition)

### Source locations in helpers

The compiler supplies the location for [`source_location()`](../spec/BuiltinModules.md#source-locations). Its result type and function belong together in `cod/lang` because the operation depends on the written use. The [production logging library](https://github.com/e-wrks/cod-lang/issues/137) is one consumer. An assertion helper can use the same intrinsic without importing logging.

Consider a helper selecting the intrinsic in its own module. The client selects only `report`. Here `record` consumes a readonly source location.

```cod
using "cod/lang" { SourceLocation, source_location }

export proc report(site:const SourceLocation in static {{ return source_location() }}) -> void {
    record(site)
}
```

Suppose this line starts at column one of line 12 in `frontend/Inference.cod` in the client package.

```cod
if (label == "界🚀") { report() }
```

The selected location carries the client package UUID, `frontend/Inference.cod`, line 12 and byte column 27. A rule for that file reaches the report even if the helper is renamed or re-exported. Change the default to `{ source_location() }` and both this client and a second caller identify the default in the helper module. A wrapper that simply calls `report()` identifies the wrapper. Give the wrapper its own caller-context default and call `report(site)` to pass its caller’s location through. These distinctions are [candidates for proof research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research).

The prefix before `report` occupies 26 UTF-8 bytes and 22 UTF-16 code units. An editor using zero-based UTF-16 positions needs line 11 and offset 22. Convert against the corresponding source revision. A terminal computes display width separately. A tool that knows the root of this package can show an absolute path. A deployed executable can keep the relative name without access to the checkout. Package identity alone cannot identify a particular revision.

Two independent loose-file compilations can both report `adhoc` and `scratch.cod`. Keep their compilation contexts separate. Using the zero marker to publish a common declaration identity would equate unrelated definitions. An actual package called `adhoc` still has its own package UUID.

### Building the compiler before locations are available

The [v0.8.3 bootstrap allowance](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/BuiltinModules.md#source-locations) concerns the trusted C++ seed and the checking CoD booter in `cod-seed`. Both recognize the canonical `source_location()` call under this plan, including in caller-context defaults. Preserve the nominal result, readonly `in static` lifetime and ordinary forwarding. The booter still checks admitted calls and access. Both bootstrap translators may supply the same hardcoded record at every site, for example the zero UUID, `bootstrap.cod`, line 1 and byte column 1. The example reserves no filename.

In that build, check that a caller can receive, read and forward the fixed record. Neither tool needs to ship the production logging or file libraries. The [seed translator](ProductionCompilerRoadmap.md#building-from-haskell) must supply real locations for the production compiler's own logs from the first use. The [ordinary site selection rules](../spec/BuiltinModules.md#source-locations) apply even when the call is in a default.

Always locate diagnostics in the actual user input. Even the first production compiler must emit real locations for the programs it compiles. Compile two calls in different files and observe distinct filenames in the resulting program.

### Default and complete public selections

A library author can mark existing public names as the default selection and can also mark a name at its definition:

```cod
# string/__modu__.cod
"""Build display text and diagnostic reports for application output."""
default { str, repr, (++) }
```

The [carton library](NamespaceModules.md#a-single-file-module) shows the same default entry
at the front and at its definition.

```cod
default export func fits_pallet(cartons:UInt64) -> bool {
    return cartons <= 48:UInt64
}
```

`default { ... }` names public entries under the module's exported spellings, including public re-exports. An unknown or private entry rejects. `default export` publishes a named definition under the ordinary export rules and adds that public entry to the same set. Marking one method selects its whole published overload family. Repeated marks for the same entry are idempotent. `default` is contextual in these module declarations.

For example, `using "string"` selects the formatter defaults, while `using "string" {..}` also brings in the writer and builder interfaces. [Public selectors](../spec/Modules.md#public-selectors)

For a public enum `ASCII`, the module can write `default { ASCII { HT, LF, CR, SPACE, HASH } }`.
A consumer's `using "ASCII"` then selects the same type and member bindings as
`using "ASCII" ASCII { HT, LF, CR, SPACE, HASH }`. The complete member table remains
available through the type. A consumer without a lexical `ESC` binding can write `ESC:ASCII`
for that member. [Byte scanner example](../docs/IdiomaticCoD.md#ascii-members-in-a-byte-scanner)
[Enum lookup](TypedEnums.md#names-and-case-matching)

For example, a module can publish a symbolic variable and a symbolic procedure family under their respective kinds. The entries in its default list have the same spelling as the entries in a consumer’s list:

```cod
# hooks.cod
"""Give report writers an output stream and a way to flush it."""
default { var @sout, proc @flush }

using "string" Utf8StreamOut
default export ref @sout:Utf8StreamOut in O ∀[owner O]
default export proc @flush() -> void
```

For each of `using`, `import` and `mixin`, writing only `"./hooks.cod"` has exactly the meaning of writing `"./hooks.cod" { var @sout, proc @flush }` after that verb. Substitution is a source-level equivalence. The compiler can retain checked selectors with their published spellings, kinds, origins and order. Apply ordinary privacy, renaming, destination, access, extension and body-availability rules at the receiving directive. If the explicitly written list would fail for one item, the omitted form fails there too. Items are never silently dropped to make a verb applicable. This also governs generated entries from the complete public table where module `{..}` is admitted. The public table excludes private entries and implicit fallback names. Type-owned methods and nested type-member selectors retain their existing rules.

Use `var @name` for a symbolic variable resource and `proc @name` for a symbolic procedure resource in export, using, import and mixin selectors. The prefix states what is requested of the source. Match it to the published declaration and reject a missing or wrong kind. `var` in a selector declares no local place or writable access. It preserves the published storage and access contract, including a reference symbol’s owner role. `proc` selects the procedure family under the receiving verb. For both `using proc` and `import proc`, a free receiving name introduces the published symbol identity. An existing selection of that identity is compatible. Reject a conflicting identity even when the procedure signatures agree. Apply these checks at the local spelling selected by `as`, where present. `using` preserves the selected source interpretation. `import` brings the family into the receiving interpretation with its ordinary extension permission. `mixin` keeps its destination and body requirements. It does not extract a first-class procedure or perform a call. Bare `@name` remains the operand of the separate identity operation `symbol from "./hooks.cod" @name`. That operation can establish the typed identity before an `effect` installs anything. For a published variable, `using var` also selects that typed identity. For a published procedure, the `using proc` selector itself suffices.

For `var` under `using`, apply the [same identity selection as `symbol from`](#selecting-a-symbolic-variable). A missing dynamic installation cannot make either declaration fail.

A complete definition with an attached `export` already states the kind. For example, `export ref @sout:Utf8StreamOut in O ∀[owner O]` publishes the same variable resource as the corresponding declaration followed by `export var @sout`. Likewise an already declared procedure symbol can be published by `export proc @flush`. A default mark on a definition contributes the same kind-qualified selector. Publication alone reads no active binding. Preserve explicit symbol identity selection for a caller that only wants to install a writer. Verify that omitted and explicit lists give the same result for a free procedure-import name, a conflicting symbol, a wrong kind, and a missing destination for a verb that requires one. A complete or default selection preserves the interpretation of each expanded entry under that verb. Retain the written selector too. An extension of a symbolic procedure requires a named family import.

A newline between a module path and an explicit selection is ordinary whitespace. Recognize a path-only directive at an unambiguous grammar boundary, with an explicit semicolon available for disambiguation. Preserve multiline named selectors and an ordinary identifier named `default` wherever the contextual declaration does not apply.

A consumer selecting `"string"` or `"containers/deque"` should still
resolve the same declarations when its toolchain moves. Preserve named
selection, receiver-world extensions and re-exports when formatting.
[Source grouping and lookup](https://github.com/e-wrks/cod-seed/blob/main/design/ModuleWorlds.md#from-text-to-a-selected-definition)

### Selecting a symbolic procedure family

A tariff author wants applications to supply their own quotation policy while keeping a local doubling rule private. These two files illustrate the [publication choice](../spec/Modules.md#publishing-a-symbol-and-its-family).

```cod
# tariff.cod
using "cod/operators" (*)
proc @quote(n:UInt64) -> UInt64 { return n * 2 }
export symbol @quote
```

```cod
# __main__.cod
using "cod/operators" (+)
symbol from "./tariff.cod" @quote
effect @quote(n:UInt64) -> UInt64 { return n + 1 }
val current <- behave @quote(7)
val saved <- perform @quote(7)
```

Both calls return 8. The local handler needs no dynamic inputs. Its installation ends with the scope. The client cannot call `@quote(7)` to get 14. It cannot extend the private family or use it as a startup default. Computing the family UUID from the symbol UUID gives none of those permissions.

Change only the publication to `export proc @quote`. A client selecting `using "./tariff.cod" proc @quote` can now call the doubling method directly for 14. Its lexical call still returns 14 inside the replacement handler's scope. To contribute another admissible method in the receiving interpretation, select the family with `import`. An identity-only client retains the original behavior under either publication.

The same distinction applies when a publisher changes the spelling. A façade can select `symbol from "./tariff.cod" @quote as @price` and publish `export symbol @price`. Clients of that façade still need a handler in their dynamic scope. Expanding its public table with `{..}` cannot recover the private family. Including the symbol with `using @price` in a cap also preserves its original identity and visibility.

The [Billing cap](../spec/Modules.md#selecting-cap-members) makes the distinction visible at the first method. Suppose a provider writes this contribution.

```cod
import "./billing.cod" Billing { @quote }
proc @quote(n:UInt64) -> UInt64 { return n }
```

The declaration contributes to the original F in the provider's interpretation if Billing publishes F. Replace the named selection with `Billing {..}`. The provider still sees the same public names, but the contribution must fail. Otherwise adding a member to a cap or to the publisher's defaults could let a client extend a family it never named in an import. With only S published, even the named selection cannot authorize the contribution. The incoming ceiling is identical in all these cases.

The same need for an empty family arises in a free vocabulary.

```cod
# vocabulary.cod
export proc @p() -> Int64
```

```cod
# provider.cod
import "./vocabulary.cod" proc @p
proc @p() -> Int64 { return 7 }
```

The declaration publishes the symbol and the empty family it names. With [the store package P](#rebuilding-the-parcel-module), the [defining keys](../spec/Modules.md#stable-uuid-derivation) give three different answers.

| Object | Key | UUID |
| --- | --- | --- |
| Symbol S | `D(P, "symbol", "vocabulary.cod", "p")` | `30912190-5a9d-84d3-9882-7ba05b912375` |
| Family F | `D(S, "family")` | `55e6e898-6c04-8248-8ee9-52a7dccd2997` |
| Provider's method | `D(P, "method", "provider.cod", F, K("free"), K())` | `8d56f4ea-122f-8065-bf8e-05288b8f7f03` |

Move only the method into a different contributing file and only the last key changes. Rename a selection or change the declaration spelling while preserving family publication and all three stay the same. Recreate the defining keys after deletion and obtain the same UUIDs. Moving the symbol declaration changes S and both dependent keys. An ordinary free procedure `p` in place of the symbolic declaration would use `D(P, "family", "vocabulary.cod", "p")`.

An author listing typed contracts can write `symbol @p:proc() -> Int64` followed by `export proc @p` for the same interface. With just `export symbol @p:proc() -> Int64`, the provider's import would fail before it could contribute the first method. [Symbol declarations](../spec/Calls.md#declaring-a-symbol-by-kind-or-by-type) In the provider, the single `import` both binds the vocabulary’s `@p` identity and grants permission to contribute the first method in the provider’s interpretation. Writing `symbol from "./vocabulary.cod" @p;` as well is valid. Both directives refer to the same symbol, and the import supplies the family and extension permission. Identity selection alone grants no extension. The vocabulary and an independent source-preserving `using` still see zero methods. Either can install a local body for that symbol without publishing a method. A `using` can select the empty family into a free name but grants no extension permission. A different preselected identity still conflicts under its verb’s rules. Export, import and using can all occur before a handler is installed. Written, default-expanded and complete selections apply the same identity and visibility checks. Only an explicit family import permits a contribution. A body mixin still requires a body. [Procedure declarations](SymbolicDynamicScope.md#procedure-families-before-the-first-method)

These excerpts belong to three separate modules. The tariff package publishes methods in the family named by the billing vocabulary's `@quote` symbol.

```cod
# Billing engine calls the active tariff through behave @quote(shipment).
symbol from "./billing-vocabulary.cod" @quote
```

```cod
# Batch entry selects the complete carrier tariff as a candidate default.
using "./carrier-tariff.cod" proc @quote
```

```cod
# Refrigerated-shipping integration extends the published carrier family.
import "./carrier-tariff.cod" proc @quote
```

The batch entry can introduce a free `@quote` with the single `using` directive. Startup installs that selected tariff if default TLS supplies its capture. Otherwise the entry can activate it explicitly for the billing run once its inputs are available. The refrigerated-shipping import introduces the tariff’s published symbol at a free name. An explicit identity selection from the billing vocabulary is also valid when it denotes that same symbol. Its contributed methods undergo the ordinary extension and overload checks. A module with only `using` cannot add that method. Prefer an ordinary named callable for a fixed calculation. [Programming guideline](../docs/IdiomaticsGuideline.md#selecting-a-symbolic-procedure-family) · [Worked example](../docs/IdiomaticCoD.md#keep-symbolic-procedure-families-at-integration-boundaries)

### Selecting a symbolic variable

These two alternative declarations have exactly the same meaning when the module exports `@sout` as a symbolic variable:

```cod
using "string" { var @sout }
```

```cod
symbol from "string/__modu__.cod" { @sout }
```

The singleton `symbol from "string/__modu__.cod" @sout` has the same meaning. Braces group identity selections. The `var` spelling checks the published kind. Both select the same identity, declared type, owner role and access contract. The ordinary rules for visibility, local naming and conflicts, source-context fallback, and module dependency and initialization apply equally. Both declarations are valid before any stream is installed. Neither acquires the owner's release responsibility, captures a target, requires an incoming effect or adds an extension grant.

A use such as `(@sout).writeUtf8(piece)` inside a procedure reads the currently installed target and its actual owner at argument evaluation. The checker must prove an installation with the required access and lifetime on each path reaching that read. A procedure can carry that requirement to its caller. A nested installation selects the inner writer until scope cleanup restores its predecessor. Existing operations that explicitly prepare an operand or capture an installed value keep their established evaluation points. Ordinary module initialization still runs under its own dependency and effect rules.

Verify an external module can select an uninstalled variable using either spelling, including a renamed local name. Install an outer writer, call a helper using the other spelling, shadow it in a nested scope and call the helper again after cleanup. Verify the outer, inner and restored targets on normal and caught-failure paths. A reachable read with no supplying installation must reject in either program. If a module's default list contains `var @sout`, the same checks follow by substituting the list under `using`. A wrong `var` kind, private source symbol or incompatible local name retains its ordinary declaration diagnostic.

### Public definitions and grouped selections

Write `export` immediately before a named, publishable module-local definition. The
[publication prefixes](../spec/Modules.md#publication-prefixes-and-module-defaults) also
apply to the head and named operations of a `knowhow` block independently. A CLI author can
keep the constraint local and write `export func cross_cmp` on the implementation to offer
only a direct comparison. Publishing the whole block as one unit would also expose the
constraint to generic clients. [Knowhow selection](../spec/Modules.md#selecting-knowhow-implementations)

For example, [pcl source storage](../spec/libraries/Parser.md#byte-positions-in-a-revision) publishes a synonym of the shared array and declares a separate line index.

```cod
using "bytes" { Bytes, ByteOffset }

export type SourceBytes = Bytes
export array SourceLines[UInt64]:ByteOffset
export data SourcePosition {
    line:UInt64,
    byte_column:UInt64,
}
```

The prefix publishes the same local identity that a separate `export name;` would publish after the declaration. This includes named `data`, `array`, `func`, `proc`, `enum` and `handle type` declarations. It applies to a foreign-marked declaration with a separately publishable identity under its existing rules, including a local `data "C"` or `proc "C"` declaration. Marking one method publishes its complete locally resolved callable family. Likewise a public type carries its existing constructors, methods or member table according to that type's contract. A private definition sharing only a foreign object's spelling cannot publish that foreign object by accident. Use the [publication-only re-export](#publication-only-re-export) when the public identity comes from upstream.

Consider a file `Public.cod` that gives a selected type the local name `data`.

```cod
using "pcl/SourceStorage.cod" SourceBytes as data
export data default {}
```

Under the [publication rule](../spec/Modules.md#publication-prefixes-and-module-defaults),
`using "Public.cod" default` selects the new empty product. The alias
`data` stays private. Replacing the second line with `export data; default {}`
lets a client select `data` and retain the identity of `SourceBytes`.
That file declares no product named `default`. Neither version supplies
a default entry.

Giving the complete declaration priority keeps its meaning stable when
a selection is added or renamed. The [usual placement of the defaults
group](../docs/IdiomaticsGuideline.md#publication-and-module-documentation)
near the start of a module avoids the overlap in ordinary code. A later
group remains legal. [Decision and alternatives](https://github.com/e-wrks/cod-lang/issues/178)

The declaration `export functor filing_batch(…)` publishes a type with its direct invocation and receiver contract. A client selecting it as `batch` can write `batch(id)` and `ready <&> batch`. Both select the original declaration. A separate free family needs its own selection. Importing a type grants no right to add overloads to an unrelated free family. [Visibility and family identity](../spec/Modules.md#visibility-and-family-identity)

The prefix applies to a declaration that has a single publishable name, including a named overload family. For `export symbol @s :own handle S;`, the published name is the symbol identity `@s`. Another module can name its identity with `symbol from "m" @s` before any resource is installed. Anonymous forms, expressions, initializer blocks and individual fields have no such publication. Split a declaration of multiple independent identities when their visibility differs, or select them using standalone exports. Prefixing a declaration adds no initialization, repeats no method body and confers no additional extension grant. Existing `export name;`, `export from` and `export import` retain their uses and privacy checks.

For several selections with one source and operation, place a comma-separated list **after the quoted module path**. Each item obeys the same source-name, destination-name and suffix grammar as a singleton of that operation. For example:

```cod
using "./SourceStorage.cod" { SourceBytes, SourcePosition as Position }
using "./CompilerStatus.cod" { CompilerStatus { Rejected, OpenFailed } }
```

The outer braces group selections from one source. [Path and visibility rules](#resolving-source-module-paths) apply to each name. The braces following `CompilerStatus` select members of that type. The same distinction applies to sum constructors. A per-item `as` and a mixin's `with { ... }` symbol map attach only to their item, wherever that singleton already permits the combination. A parenthesized operator occupies one item. Commas inside a member selector and semicolons inside a symbol map belong to the nested production. An enumerated list requires at least one item and permits a trailing comma. The single-selection spelling remains idiomatic for one item.

The outer `}` completes an explicit module selection group. At end of file or before the next module item, the trailing semicolon is optional for `using`, `import`, `mixin` and grouped `export import`. The rule applies to every admitted item kind and to a module-level `{..}` wherever that verb admits it. For example, both directives here are complete:

```cod
using "string" { var @sout }
symbol from "string/__modu__.cod" { @sout }
```

A space in place of the newline yields the same two directives. The next item parses by its own grammar. A comma, item modifier or unmatched brace after the closed group cannot extend it. Inside the list, a newline cannot supply a missing comma or closing brace. An inner type-member selector's `}` closes only that selector. [Semicolon policy](SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux)

Apply grouped items in written order using the same source module and verb. A group can contain ordinary names and kind-qualified symbolic items, for example `using "./hooks.cod" { emit, var @sout, proc @flush }`. Each item has the same rules as its singleton. An identity-only dependency uses `symbol from`. The `using units` form keeps its own grammar. A grouped `export import` applies publication to each imported item. There is no group-wide post-brace modifier.

Repeated selections of the same identity/context, conflicting explicit names, private sources, adaptation, whole-family import and mixin mappings all receive the same outcome as their expanded source. A group neither resolves ambiguity by order nor initializes the source once per item. For migration, consolidate same-module items that express one purpose. Preserve semantically significant intervening declarations, selection order and business-meaningful separation. Identify an error at the offending item. Exercise both frontends on the migrated `applications/cod-booter/cod` modules, including grouped lookup of sibling type names, private helpers, prefixed publication of an overloaded family, re-export under another name and generated C declarations. An unsupported underlying singleton retains its ordinary capability boundary.

### Publication-only re-export

H-491 selects:

```cod
# facade.cod; core.cod publicly exports answer.
func answer() -> u64 { return 2u64; }  # Private local object.
export from "./core.cod" answer;
# Local answer() still returns 2.
# Downstream answer resolves to core's exported object.

export from "./core.cod" answer as original_answer;
# A second public alias for that same upstream object.
```

Export from selects the source's explicitly published object and preserves its identity and selected interpretation. It adds a public alias, not an own local alias, extension target, method definition, callable capture or TLS installation. The source remains a normal construction dependency; source fallback can retain that upstream relationship without promoting the selected public alias into a local declaration. Existing once-only initialization rules apply. Local lookup still follows local bindings before fallback; it does not consult the publication map as a replacement for those bindings.

The forms express different operations: export name publishes an existing local resolution; export from publishes an explicit source object; export import performs its established receiving-context import and publication. Export from does not silently perform import adaptation. A pure re-export is not a new callable definition. Public aliases of distinct objects cannot collide merely because one was declared later; repeated identical identity/context publication is harmless. Private upstream names cannot be selected. A type re-export carries its member families. A free callable needs its own public selection.

Acceptance distinguishes local answer=2 from downstream answer=1, verifies both public aliases and unchanged private status, rejects conflicting public identities/private source access, and preserves source interpretation and initialization across multiple re-export levels. This surface is planned source behavior; current compiler support is not claimed.

### Deferred information diagnostics for implicit lookup

H-485 reserves a later compiler/tooling capability: emit an **information-level diagnostic at a source mention whose successful resolution depends on implicit fallback**, recommending an explicit using/import selection. This is planned capability, not an implemented diagnostic or an immediate prerequisite for supporting fallback.

The diagnostic should identify the use site, resolved public name, actual defining module and selection path sufficiently to explain the dependency. Under H-488, a transparent re-export chain should recommend explicit selection from the actual defining module, using an available public alias and preserving any local renaming, rather than merely recommending the nearest forwarding module. Recommend an explicit selection preserving the resolved identity and using/import interpretation, with an alias when needed. Do not blindly replace a source-preserving selection with import or imply that the suggestion changes the symbol's declared type or installs TLS. An imported/adapted callable identity is distinct from an older source body; "actual defining module" must identify the selected semantic object, not discard its interpretation by jumping to that body's ancestor. An unsafe or unproved textual replacement must not be offered as an automatic fix.

For the example above, a use of the type Detail can report: `information: Detail resolved implicitly through vocabulary.cod; consider selecting it explicitly with using.` A use already covered by an equivalent explicit selection no longer depends on that fallback. Ambiguous lookup remains a rejection, rather than a successful implicit resolution accompanied only by information. Informational output does not change name priority, overload resolution or program validity. Diagnostic category spelling, controls, repeated-use grouping and automatic fixes are deferred; no warning/error escalation policy is selected.

Future acceptance covers the actual mention location, correct source/identity/context provenance, a meaning-preserving explicit-selection suggestion, no implicit-use report after equivalent explicit selection, and unchanged ambiguity/privacy rules. Shared or specialized checking must not manufacture a new source mention for every generated instance. D-16 fraction and UoM identity, overload resolution and storage rules are unaffected.

### Type-carried disjoint constraints and endpoint ancestry

[D-10](SymbolicDynamicScope.md#disjoint-declarations-and-exempt-inheritance-paths) owns H-527–H-535's n-ary constraint, warning, authority and independent-parent rejection rules. H-534 defines exemptions as already established ancestry among the listed endpoints, represented by the ordinary retained type graph. Export of any participating type publishes the complete record and its semantic ancestry information; using/import carries them automatically. The record supplies type evidence. Separate rules govern name lookup and extension permission. Preserve it through aliases/re-export and applicable ancestor relations of selected subtypes. Referenced identities/relationship facts required to check a public record are public; unrelated private fields/bodies and private-name lookup retain their own contracts.

Retain each selected source world's established relation meaning while preparing the receiver. Combining constraints cannot newly grandfather a relation that an originating contract forbids. H-534 requires no copied path catalogue or historical whole-graph snapshot for each declaration. H-532 authoring authority is checked for new records; automatic consumption and unchanged re-export require no new grant. Validate the relevant relations/records before the fused world freezes. This metadata is not runtime initialization performed by postpon blocks.

### Shared disjoint information per module world

H-533 proposes one shared disjoint-information pool per module world. Evaluate that option under the [same definition choices](CoDIR.md#when-a-definition-changes) as other type information. A source-preserving selection can retain the meaning of the published records by a checked path. No stored edge into another module's region is available.

| Type information selection | Candidate pool association |
| --- | --- |
| A locally defined type | The defining/receiving module world's shared pool. |
| An explicitly imported type | The receiving world's shared pool, retaining applicable upstream public records and their originating meaning. |
| A type selected through `using` | Retain the applicable source records verbatim while the effective information agrees. Elaborate the complete combined information on change. |

Keep the association on world-local type information or the selected interpretation, not a mutable process-global nominal type object. The same nominal identity can have information in different module worlds; changing its receiver association must not retarget source users or mint another nominal type merely to choose a pool. Existing same-world identity/alias merging and selected using/import interpretations constrain the implementation. A pointer spelling is not semantic type equality or authoring authority.

Four obligations remain even with one pool:

1. **Retain upstream facts.** Preserve the applicable public disjoint records and the ancestry established before the receiving change. A new receiver relationship cannot serve as its own proof that the source previously admitted it.
2. **Combine applicable checking contexts.** A local constraint can mention a type A selected through `using` when another endpoint supplies H-532's authority. Include that rule in the receiving checks even when the original selection predates it. Preserve the source ancestry that justified any exemption.
3. **Filter publication.** Selecting one type carries its complete public n-ary records, not every unrelated private constraint stored in the same source pool. Retain record grouping/identity and publication/applicability information. Referenced semantic identities do not automatically become receiver aliases or expose private layouts/method bodies.
4. **Freeze and retain backing.** Build and validate pools with the static type graph, then share immutable information in the fused world. Retain valid world/record dependencies while they are used. H-534's existing endpoint ancestry comes from that graph; no separate exemption-path copy is required. Physical indexes/handles, cache layout and persistence protocol remain engineering scope subject to the ordinary world/region contracts.

For example, a receiver may use A, define local C, and declare type disjoint A, C. A's combined information now includes the new constraint through every alias. The original world remains unchanged. Neither alias can evade the constraint or gain extension permission from it.

**Acceptance:** many local/imported types sharing a pool; using without source mutation; imports retaining upstream public records; local constraints mentioning source-preserved types; aliases preserving identity and applicable rules; n-ary publication without unrelated private leakage; reuse of endpoint ancestry without path snapshots; stable frozen dependencies and ordinary lifetime/relocation constraints. No per-runtime-value pool pointer, new public ABI, arbitrary cross-world editor or runtime mutation is selected. The full representation/value path and finite generic/cyclic proof procedures remain pending; compiler support is absent.

<a id="static-module-parameters-for-mixin"></a>
<a id="type-evaluation-engine"></a>
<a id="quoted-type-level-expressions-and-blocks"></a>
<a id="product-kinds-and-prefix-projections"></a>
<a id="type-level-functions-with-equations"></a>

## Type-level programming through mixin

The [quoted option guard](TypeLevelProgramming.md#selecting-ordinary-statements-with-an-option) applies in an ordinary module, including a bundled library. The type-level expression takes the parsed `CodeBlock` as an argument. The production compiler reads the entire source and binds and checks the statements selected for the artifact. [Bootstrap handling of quoted guards](https://github.com/e-wrks/cod-seed/blob/main/design/ExecutionPreparation.md#boundaries-of-a-successful-build)

A mixin takes effect in the receiving module’s world. In `e-wrks/cod`, the type-level HLVM runs CoD functors produced from quoted programs. These programs use the graph established by ordinary module analysis and can contribute to the final fused world. The [standalone design](TypeLevelProgramming.md) describes the [evaluation engine](TypeLevelProgramming.md#type-evaluation-engine), [module parameters and nominal identity](TypeLevelProgramming.md#module-parameters-and-nominal-identity), [prefix projections](TypeLevelProgramming.md#product-kinds-and-prefix-projections), and [proposed equations](TypeLevelProgramming.md#quoted-expressions-and-proposed-equation-blocks).

## Vocabulary modules establish shared identities

A vocabulary defines symbols, types and their method collections so cooperating modules can use common identities from an explicit origin (H-242).

| Vocabulary content | Purpose |
| --- | --- |
| Typed symbols | Establish the symbolic identities used by the flattened TLS collection and their declared types. |
| Primarily abstract types | Establish shared semantic/interface identities across independently composed module worlds. |
| A small number of supporting ADTs | Supply concrete shared protocol/value types when the vocabulary needs them. |
| Associated callable/method collections | Establish shared callable identities, operation signatures and their relationships to the vocabulary's types. |
| Comments | Explain the intended meanings and contracts that identity alone cannot convey. |

For example, a vocabulary may define an abstract interface I, a small Request ADT, an operation on Request, and a request symbol whose declared type is Request. Modules A and B select those declarations from the same resolved vocabulary. Their world copies retain the common type/symbol/callable identities, while keeping their own integrated information. The TLS request entry may refer to a compatible Request value supplied by either world.

“Global unified identity” means agreement through the same defining vocabulary, not equality of names and not one shared mutable semantic world. Distinct resolved definitions or package versions remain distinguishable. Local aliases do not manufacture new identities; copying the vocabulary's information into a module world does not by itself redefine the vocabulary's declarations.

The ordinary export boundary still applies: a vocabulary explicitly publishes the definitions consumers may select. A receiver chooses its own onward exports. Vocabulary modules need no special module kind or new import syntax merely to fulfill this idiom.

A vocabulary can publish a callable with typed signature declarations and no implementations. H-257/H-258 separates its identity, declared contracts and executable methods. Each receiving world merges those distinct information sets by identity. Missing implementations matter when calls are demanded; importing the vocabulary does not fabricate a body or install a handler. [D-10](SymbolicDynamicScope.md#callable-declarations-and-methods) specifies generic/variadic signatures and the bounded calling rules.

## TLS-world inventory

The semantic entry is described schematically as:

```text
symbol identity S
    declared type identity T
    current bits payload or permitted reference, compatible with T
```

This is explanatory notation, not a public struct, boxed-value ABI or requirement for a runtime tag check. WPO may prove compatibility and resolve identities before execution. The contract still uses identities even when their checks have been discharged statically.

| TLS concern | Role |
| --- | --- |
| Symbol identity S | Selects the symbolic binding entry. Different module-local aliases of S refer to the same entry within the thread. Different symbol identities remain different entries even when their spellings match. |
| Declared type identity T | Constrains which values the entry may reference. T is not the symbol identity and is not replaced by a module-local type name or type-record address. |
| Current typed binding | Contains bits directly, or a permitted reference. Reference rebinding selects another target/actual owner when its declared selector or owner-parameter contract, type and lifetime checks hold. |
| Dynamic scope behavior | Effects shadow the current association and restore the preceding association on scope exit, following the binding/capture contracts. The flattened active collection does not require a dictionary or a separate TLS namespace per module. |

The [symbolic contract](SymbolicDynamicScope.md#symbolic-storage-and-regional-provenance) distinguishes inline bits, regional object references, whole-region resources and procedure bindings. An independent bits payload comes from `effect @x <- rhs` or [direct initialization](../spec/Calls.md#initializing-a-bits-symbol). Reference binding uses `effect @x = rhs`. These storage categories do not put type definitions, method sets or region contents into TLS. No raw symbolic assignment is permitted.

H-563 confines complete callable-view/environment storage to lexical scopes. Definition-installed handlers retain their family, interpretation and replay behavior; a binding record is not permission to put a callable view in a region or keep its borrowed owner alive.

The flat collection describes active entries. Saved values/pointers needed for scope restoration and procedure captures are supporting execution semantics, not a second catalog of module definitions. This does not prescribe a heap-allocated scope frame or runtime closure.

The pointer carrier alone does not redefine capture by value, bits transfer or resource ownership. Capturing a bits value must still preserve the required value; retaining a pointer to mutable storage is not automatically equivalent. Capturing a regional reference preserves its existing referent/lifetime relationship, without deep-copying the region. Representation must satisfy these existing semantics rather than replacing them.

## Values from different module-world copies

```text
Module world A                      Module world B
  type information with ID T         type information with ID T
  value a : T                        value b : T
            \                         /
             \                       /
TLS for one thread:  S :: T  -> a   # Reference with a declared selector or owner-parameter contract.
                     S :: T  -> b     after a scoped rebinding
```

The two values need not have the same value identity or address. Their originating module-world copies remain distinct. A is not merged into B, and neither world is imported into TLS by the rebinding. The symbol's type requirement is satisfied through type identity compatibility.

Conversely, a same-spelled type with a different identity is not interchangeable merely because its fields or representation look similar. The precise compatibility admitted for abstract/sum/conversion cases follows the type contracts; this inventory does not invent implicit conversions or erase nominal distinctions.

Type compatibility answers whether a value can be associated with S. It does not by itself choose a method set, redefine a callable's source context, grant ownership or extend the value's lifetime. Those are distinct obligations. In particular, origin in a different module world is not a reason to mint a new type identity or create a second per-module TLS entry.

Captured regional references preserve their referents: authorized referent edits remain observable, and capture does not deep-copy a region. Shared typed symbols and aliases retain their identity and scope-restoration requirements; concrete TLS representation is an implementation concern.

<a id="rtti-current-implementation-and-decision-boundary"></a>
## Actual-type dispatch and concrete-type evidence

A source metadata representation leaves runtime type information,
reflection and persistent layout open.

A region-root type identifier describes the stored root. For a call, [overload resolution](../spec/Calls.md#overload-resolution) uses the actual arguments in the effective family. [Compiler coverage](https://github.com/e-wrks/cod-seed/blob/main/design/Selection.md)

H-375 requires actual argument types to govern calls even through abstract parameters and results. A Node or Edge result must retain enough evidence for a subsequent Entity-typed call. Proven facts can permit compile-time method selection in the same family and interpretation. Otherwise runtime method dispatch uses that evidence. A one-method or one-concrete-result implementation guard cannot define the language.

The fused artifact fixes the executable method definitions and interpretations prepared for execution, not every possible runtime type. Under [D-26](AheadOfTimeExecutionPreparation.md#generic-and-recursive-native-coverage), dispatch for an outside-catalog type uses CoD `<any>` without losing actual identity or required owner evidence. Valid uninterpreted passage does not add methods, edit a module world or require an unknown-type catch. An operation requiring unavailable interpretation raises checked `StaticallyUnknownTypeException`; same-T still uses actual evidence and breached established typing raises unchecked `UnsoundRuntimeTypingError`. Validation, access and lifetime remain required. This permits neither arbitrary opaque payload access nor executable method loading/runtime compilation.

The remaining H-251 boundary concerns concrete evidence/ABI, reflection and persistence, not whether dynamic dispatch is allowed. Type identity, selected world interpretation, value layout and actual owner remain separate. H-396 adopts actual concrete-type discriminators for abstract/polymorphic values and call-site facts that can narrow or omit selection. This does not require an object header or a second identity tag; physical transport and a permanent ABI remain separate. Root-type checksums are planned DBMR compatibility metadata, not dispatch discriminators. [AOT execution preparation](AheadOfTimeExecutionPreparation.md) records WPO/AOT coverage and that design backlog.

## Julia comparison and the CoD boundary

Julia provides the useful reference point of a runtime containing types, generic functions, methods and module bindings. Its current documentation describes global method/binding state and task-local world-age visibility; it does not describe independent semantic worlds owned by each module. [Julia world age](https://docs.julialang.org/en/v1/manual/worldage/) · [Julia functions and method tables](https://docs.julialang.org/en/v1/devdocs/functions/)

H-240 makes CoD's distinction explicit: **each module has its own dedicated world copy**. H-234 supplies explicit export/integration and local merging by identity. Julia's global world counter, method-table implementation, task world age and public namespace syntax are not selected by this comparison. CoD's TLS pointer set is not Julia's task-local world-age view.

This module-world independence belongs to the [Global Variables Done Right vision](GlobalVariablesDoneRight.md#two-complementary-worlds). It prevents selected semantic information from becoming one ambient mutable world shared by every module. The TLS side supplies explicit typed dynamic associations across those module boundaries.

## Callable families and explicit installation

The arms of a [named method group](SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch) contribute individual methods to the selected callable identity. The shared header describes their public call contract. Suppose one extension handles refrigerated shipments at any service level and another handles express service for any shipment. A client selecting both needs a unique winner for a refrigerated express request. An integrating module with extension permission can supply the method for that intersection. Reversing the order of selector directives leaves the result unchanged. A `using` of the callable family alone grants no extension permission. A locally installed `effect` group has only its written methods and must cover its procedure symbol when installed.

A declared symbol carries its identity and signature in the module world. Its bare name supplies that identity at runtime. Reject a declaration that would occupy or shadow its lexical name with a different meaning. For a procedure symbol, `perform` and `behave` use the installed handler, whose extraction as an ordinary procedure value rejects.

| Operation | Compilation/integration | Runtime |
| --- | --- | --- |
| Declare or extend a symbolic procedure | Register the method under existing module permissions. | Registration alone installs nothing. |
| An effect with a local method or a [method list](SymbolicDynamicScope.md#installing-a-local-family-with-several-methods) | Check the written family against the symbol contract. Its methods belong to this installation. | Snapshot its required bindings and install the complete anonymous family for the scope. |
| `effect proc @sym;` | Resolve the lexical family under the ordinary selection rules. | Activate it and install the scoped handler. |
| `@sym(args)` for a procedure symbol | Resolve the lexical family. Check overload resolution and prepare any required dispatch. | Dispatch if needed and call under current dynamic bindings, even without an installation for this callee. |
| `@sym(args)` for a function-valued symbol | Check the ordinary call against the symbol’s function type. | Read the current function selection and call it with the arguments. |
| `@sym(args)` for a functor-valued symbol | Check the owner-qualified callable type. | Invoke the installed functor value on its bound receiver. |
| `effect @sym = other` or `effect @sym = @other` for procedure symbols | Reject assignment installation. | |

A family installation retains its interpretation. Calls to the handler follow ordinary overload resolution, with method dispatch where needed. Export, selection, mixin and extension operate on module-world information. The runtime prepares eligible [entry procedure family defaults](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults) from the resulting entry view. Dependency initialization still follows its once-only incorporation contract and can execute its own explicit effects.

A skipped effect installs nothing. Each execution of the same local installation creates a distinct activation. A recursive call can shadow the outer binding until its own scope exits. Whole-program compilation checks admitted actual types and value refinements and prepares dispatch for choices still open. Independent module interpretations remain fixed for that composition and can coexist; a new explicit integration stage is separate from invocation.

A family extended in the entry is subject to the same default-capture test as a source-preserving selection. The [entry installation contract](AheadOfTimeExecutionPreparation.md#entry-installation-and-unused-dependency-code) governs cancellation of affected dependency-initialization writes, their operand effects, and retention of live source interpretations. A skipped default leaves ordinary use-site availability checks in force.

## Storage and execution stages

A referenced object still needs a live region supplied by a region symbol. Regional graphs, packets and application state reside in their regions. Symbolic bits payloads reside directly in TLS; lexical bits retain lexical storage. TLS is not a non-bits allocation arena, and its thread lifetime does not extend the lifetime of a referenced object. Scoped rebinding and captured replay do not transfer or destroy hidden region owners.

Compilation determines the flattened TLS shape: the admitted symbolic identities, their declared type constraints and the binding layout used by generated code. Runtime effects change the bits payloads or permitted references occupying that layout and restore preceding bindings as scopes end. The compiler's analysis of those effects is not execution of a source-program TLS-world edit at compile time.

Cross-module module-world editing is impossible at compile time and runtime (H-245). A module constructs only its own world. Reading another module's exports and merging their information locally is receiver construction, not an edit of the source world. TLS binding to a compatible value from another copy does not grant a way to rewrite that copy's semantic information. The runtime use of referenced values retains the established memory-access, capture and ownership contracts.

## Packages, namespaces and entry selection

Use the following vocabulary across module selection, startup and [bootstrap package inputs](CodProjectStructureAndPkgMgmt.md#terminology):

| Term | Meaning |
| --- | --- |
| Package | The dependency-resolution and version-management unit. Internal source directories do not each become a dependency package. |
| Namespace / subnamespace | A named grouping of modules and nested namespaces, corresponding to an internal source-directory level. |
| Namespace segment | One name component in a namespace path. The whole prefix identifies the nested namespace. |
| Module | A semantic unit with declarations, a module world and any executable initialization. |
| Directory | The physical source-tree location; concrete source-root and filename mapping are toolchain concerns. |

The module namespace hierarchy locates modules. A module's member lookup resolves its definitions, aliases and source fallbacks. Its module world supplies semantic identities and interpretations. These roles remain distinct even when diagnostics use the general word namespace. Namespace ancestry alone creates no module owner, initialization body, implicit import, publication or member-lookup fallback. It does not merge different package identities/versions into one world or introduce Module.f expressions.

H-499 reserves the canonical local entry-module name `__main__`, with two leading and two trailing underscores. H-500 makes the CLI select its containing namespace, not the dependency package as a single executable unit. One package can contain several independently selectable entry namespaces:

```text
acme-tools/                         dependency package
  tools/server/__main__.cod         entry in namespace tools/server
  tools/server/__modu__.cod         reusable server interface
  tools/client/__main__.cod         entry in namespace tools/client
  shared/protocol.cod               ordinary reusable module
```

Running `tools/server` selects `tools/server/__main__.cod` and its dependency
closure. A client selecting `"tools/server"` as a library reaches
`tools/server/__modu__.cod`. The server command initializes that interface
only if a dependency reaches it. The separate `tools/client` entry stays idle.
A library namespace may omit the entry.
Reject a command request if the entry is absent or the package and namespace
are ambiguous. The example leaves the CLI argument syntax open.
[Project roots and entry files](../spec/Modules.md#project-roots-and-entry-files)

Every command launch selects one unambiguous logical entry. Reject a direct loose-file launch that supplies no such identity before running any initializer. Compute the entry name from namespace segments relative to the actual package root. For example, a staged package at `.cod/packages/vendor/` supplies `tools/report` for its own `tools/report/__main__.cod`. Its staging directory contributes no segment. The package-root `__main__.cod` has zero segments. [Project and staged package roots](CodProjectStructureAndPkgMgmt.md#directory-layout)

An entry module is an execution root and cannot be selected or re-exported by another module. This restriction applies to using/import, symbol-from, mixin, export-from and indirect aliases/fallback; selecting its definitions by another route must not evade the restriction. Entry modules may select ordinary library modules. Put reusable definitions in ordinary modules rather than importing another `__main__`. The rule concerns source-module selection; it does not prohibit an entry from passing an otherwise valid runtime value or callback. Publishing a name inside an entry does not make that entry selectable.

<a id="command-body-and-exit-handlers"></a>

### Command body and host modules

The selected `__main__.cod` runs its ordinary top-level code as the command body, after the [scheduled initialization blocks](#static-namespaces-and-the-startup-sequence), including the entry’s `postpon` blocks. A procedure named `main` runs when called by application code. Ordinary CoD code uses its usual function, procedure and scope returns.

The host initializes the builtin or intrinsic `os` and `runtime` facilities before any CoD module executes initialization code. An ordinary `using` selection makes their exported data and procedures available in the selecting module, including a dependency’s first initializer and the entry’s `postpon` blocks. The source uses normal lexical lookup, call-kind rules and the selected signature. These facilities require no dynamic installation or handler capture.

A dependency can read the startup arguments. This command reads their count and calls a procedure that exits if the program received no operand. The example uses explicit module-item separators between the selection, binding, declaration and call. [Semicolon omission](SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux)

```cod
using "os" { argv, exit };

val has_operands <- argv.size > 1;

proc require_operand() -> void {
    if (argv.size <= 1) { exit(64) }
};

require_operand();
```

`argv` exposes the host-supplied argument vector as a readonly sequence of `CString` elements. Preserve the supplied count, order and empty elements. The native wrapper can borrow the original argument payload where the backing satisfies the [immutable UTF-8 text and lifetime contract](Utf8Strings.md#source-text). A command-line library may parse that data and offer its typed results to consumers, including through the library’s own symbolic interfaces. A consumer that needs a parsed result during module initialization depends on the producer’s readiness.

The ordinary OS procedure `exit(ec:Int32) -> ⊥` calls C `exit` directly and delivers the status according to the host C implementation. If a dependency has registered `defer { flush_report() }`, normal command completion runs it in the application-wide [reverse registration order](#cross-module-shutdown-order). An explicit `exit(64)` terminates the hosting OS process without unwinding CoD frames or draining pending CoD module defers. A worker calling that procedure exits its hosting OS process too. C native components keep their C `atexit` facility. CoD code registers application shutdown actions with module `defer { ... }`. [C exit](https://www.open-std.org/jtc1/sc22/wg14/www/docs/n3220.pdf#page=381)

The ordinary `runtime` procedure [`actor_done() -> ⊥`](ActorChannels.md#finishing-the-current-actor) ends the current Actor execution. Called during initialization of the application root, it skips the remaining blocks and the command body and drains established cleanup. A successful drain completes the command successfully. A [bottom result](CallableResultInference.md#the-bottom-result) specifies that the call cannot return normally.

### Host environment and paths

A module can use `using "os" { argv, executable, launcher_executable, entry_module_path, entry_module_dir, project_root }` in a dependency initializer as well as in the command body. These readonly exports describe the launch. Each readonly path is canonical and absolute when supplied. Its recorded spelling stays available throughout the invocation. A later change of working directory, rename or unlink leaves the recorded value intact.

The [host module reference](../spec/BuiltinModules.md#host-modules) lists the launch fields, their availability and the values seen by a deployed command.

For example, running a project’s `tools/report` command from `/tmp` can give `entry_module_path` as `/work/acme/tools/report/__main__.cod`, `entry_module_dir` as `/work/acme/tools/report`, and `project_root` as `/work/acme`. A source location supplied at launch continues to identify the selected input if the file is later removed.

For working-directory and environment queries, the result lifetime affects what a caller can observe across two calls. The [operation table](../spec/BuiltinModules.md#host-modules) gives the full interface.

Apply the existing [OS path contract](Utf8Strings.md#operating-system-paths) and [text borrowing rules](Utf8Strings.md#source-text). A successful text read yields immutable, owner-valid text. Use stable host backing or take a snapshot while it is valid. An environment value requested as text must satisfy the ordinary UTF-8 text boundary. Report an actual query failure separately from a successful empty value or an absent variable. These exports are available before any ordinary module initializer. Each query reads the host state when called.

`os.getenv` declares `throws IOException`. An empty key, a key containing `=`, an actual host lookup failure or malformed UTF-8 in the returned value raises this checked exception. A valid missing key is a successful query. A caller can retain a present value through a native edit or replacement of the environment and observe the new value on a later call. Allocation follows the ordinary storage failure rules. Check both invalid keys and a malformed value independently of an unset key, an empty value and an allocation refusal.

<a id="live-working-directory"></a>
**Live working directory.** A successful `os.pwd()` returns a non-null, immutable `CString` owned by the full lexical scope containing the call. A caller may keep the first result, change directories, and call again. The first result still names the original directory and the second names the new one. Ordinary borrowing and escape checks apply to both. `launch_dir` continues to name the directory at launch. [Use-site ownership for text](StringBuilding.md#library-and-intrinsic-boundary)

The procedure declares `throws IOException`. If the host cannot resolve the current directory, the caller must catch that checked exception or declare it. Earlier successful results remain readable while their owner lives. Allocation follows the existing unchecked allocation and capacity failure rules. For acceptance, exercise an OS query failure after a successful read, as when a Unix process's current directory has been removed. Check the earlier result inside the catch and a caller that propagates the exception through ordinary cleanup. [Storage failures](ExceptionControl.md)

For acceptance, launch a command through a symlink from an unrelated working directory and compare `argv[0]`, both executable paths, the nested entry source and the project root. Repeat by starting an installed command directly. Read a missing, an empty and a nonempty environment variable, retain the last result across a subsequent native update, and change the working directory between two calls to `pwd()` while `launch_dir` retains its initial value. Locating a toolchain and canonicalizing a source path are distinct operations.

#### Source runs and deployed commands

The following values are available from the first dependency initializer. Suppose a project has a command in the namespace `tools/report`. Run it from source with that selector, then build it with `cfe`, copy it to `/opt/bin/audit` and invoke it from that directory as `./audit`.

In this example the logical command name stays `tools/report` in both runs. The deployed process sees `./audit` as its host-supplied first argument and `/opt/bin/audit` as its executable. Its source paths are absent even if the old checkout still exists. [Launch values by mode](../spec/BuiltinModules.md#host-modules)

The other application arguments retain their supplied order and empty elements. A published command can carry its logical namespace without embedding the build machine’s absolute checkout path. Launching it on the build machine follows the same rule as launching it remotely. The default launch performs no filesystem search for the original project.

Optional paths are readonly nullable text pointers. A command that reads resources beside its entry source during development and uses its installed resource layout after deployment can select its own lookup procedures like this:

```cod
using "os" { entry_module_dir, executable }

if (entry_module_dir is not null) {
    load_source_resources(entry_module_dir)
} else {
    load_installed_resources(executable)
}
```

A separate test, `launcher_executable is not null`, answers whether a CoD launcher started this invocation. Neither test identifies which tool originally built a binary. For acceptance, read these values during dependency initialization and in the command body. Run the same published binary directly with the build tree present and again after copying and renaming it on a source-free host. Both executions select the installed branch and retain the same logical namespace.

## Module dependency cycles and initialization

### Static namespaces and the startup sequence

The [module startup sequence](../spec/Modules.md#entry-and-lifetime) specifies the observable order. H-495–H-498 and the [entry default rule](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults) establish the following order for the selected entry and its incorporated dependency closure:

1. Static definitions populate the runtime module namespaces before any initialization block executes. Establish declared identities, types, signatures, method definitions and selected public-name relationships in their module contexts.
2. The host has initialized its [intrinsic module facilities](#command-body-and-host-modules) before any CoD module initializer. With static entry selections resolved, establish eligible [entry procedure family defaults](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults) against fresh default TLS.
3. Execute one compiler-selected linear sequence containing each dependency module's ordinary initialization prefix as one implicit postpon block, together with all explicit postpon blocks, including the entry module's.
4. Execute the selected entry module's ordinary executable prefix last, after successful completion of that sequence.

Static namespace population is semantic preparation of runtime module worlds, not merely a checker symbol table. It does not evaluate arbitrary global initializers, invoke functions/procedures, install dynamic effects, acquire user-owned regions or materialize callable captures. A definition is available before its dynamically initialized value is ready. H-481's definition/view distinction and H-482's installation-selected owners remain in force. No runtime dictionary ABI, user-visible module value or permission to mutate another world's definitions is selected.

For a dependency module A, the required order is A.prefix → A.postpon1 → A.postpon2. Another module's whole block, including its implicit prefix, can occur between these nodes when readiness permits. There is no requirement to finish every dependency prefix before executing any explicit postpon block. Empty declaration-only prefixes need no runtime instructions.

The entry is the prefix-order exception: its explicit blocks retain their mutual source order and participate in initialization; its ordinary executable prefix follows all initialization blocks. Thus an entry postpon block can use registered entry definitions, but cannot rely on a value produced only by the entry's later executable prefix:

```cod
# Selected __main__ module; ordinary forms still precede the suffix in source.
symbol @config:u64, @answer:u64;
assert @answer == 42u64;             # Ordinary entry prefix: executes last.
postpon { effect @config <- 41u64; }
postpon { effect @answer <- @config + 1u64; }
```

This runs config installation, answer installation, then the assertion. Putting the sole config installation in the ordinary entry prefix instead creates an unavailable prerequisite for the earlier postpon block and rejects. Move that installation to an appropriately ordered entry postpon block; do not hoist it silently.

The compiler completes ordering statically and emits a fixed native instruction/direct-call sequence. It supplies no runtime dependency graph, ready queue, retries or runtime choice among alternative schedules. Ordinary branches and calls inside a block remain ordinary code; they do not dynamically reorder initialization nodes. Optimization must preserve the required observable order, without mandating inlining or a particular physical placement of function bodies. If static proof is insufficient, reject the case; any proposed need for runtime scheduling is a separate design question.

### Declaration-only cycles

H-492 allows a cycle whose participating modules contain declarations, with no executable module initialization. Establish the component's declared identities, public aliases and independently available signatures before checking callable bodies. The bodies may refer to one another:

```cod
# even.cod
using "./odd.cod" odd;
func even(n:u64) -> bool {
    if n == 0u64 { return true; }
    return odd(n - 1u64);
}
export even;

# odd.cod
using "./even.cod" even;
func odd(n:u64) -> bool {
    if n == 0u64 { return false; }
    return even(n - 1u64);
}
export odd;
```

Registering these bodies does not invoke them, install effects or materialize captures. Module dependency cycles, callable recursion and runtime initialization dependencies are distinct graphs. A module cycle alone must not become a permanent source-level rejection of this declaration-only case. The current source compiler's acyclic discovery is an implementation limitation.

Ordinary declaration checks still apply: unique/public name resolution, finite and anchored type/callable identities, valid layouts and owner constraints, independent result evidence and valid selected interpretation. A ring of re-export aliases with no defining object does not invent an identity. Mutually embedded by-value types do not gain a finite layout merely because module cycles are allowed. Recursive type inference without an independent anchor still rejects. General cyclic import-adaptation/extension proofs are not supplied by the even/odd case; unsupported proofs must be diagnosed rather than silently collapsing contexts.

Declaration-only cycles can be reached from the selected entry and otherwise normally initialized ordinary modules. Entry unselectability remains in force. A cycle involving executable initialization is governed separately by the postpon contract: its initialization readiness graph must have a proved legal linear schedule. An actual readiness cycle still rejects. This module permission does not authorize cycles in the package manager's dependency/version-resolution graph.

### Here-callable module top levels

The executable top level of each incorporated module is a here callable, including that of the selected `__main__`. Its ordinary prefix and its explicit `postpon` blocks access the same module's live lexical slots. Scheduling another module's block between two fragments preserves both modules' distinct contexts. Static namespace registration precedes this execution. A procedure's symbolic snapshot is taken at its own definition activation. [Here-callable forms](CallableViewsAndCaptures.md#here-callables-and-direct-lexical-access)

```cod
# A dependency module: its ordinary prefix runs before its own postpon suffix.
val count <- 1u64;
postpon { count <- count + 1u64; }
postpon { assert count == 2u64; }
```

The entry module has the same lexical rule and its existing entry-last prefix order. Each read still needs an initialized slot and each dereference a live target owner. Module contexts remain available for successfully registered module-level deferred actions through the [application shutdown drain](#cross-module-shutdown-order). An ordinary callable declared at top level retains its own access contract.

### Ordered top-level postpon suffixes

H-493 proposes the exact spelling `postpon { ... }` at module top level. H-494 requires these blocks to form the module's trailing suffix: after the first postpon form, the suffix may contain further initialization blocks, [module startup catches](#recovering-a-module-initializer) and trivia. Ordinary declarations, exports and executable top-level statements belong before that suffix. Nested postpon is not part of this form.

The compiler must preserve each module's explicit block order. Other modules' whole blocks, including implicit dependency prefixes, may occur between them to meet statically established dependencies. Include each dependency's prefix-before-suffix edge and the entry-prefix-last boundary stated above. If no such linear schedule can be established, reject. An out-of-order variant would require separately designed syntax and demonstrated value; no spelling or permission is selected for it.

For example, with source-order constraints A1 → A2 and B1 → B2, and checked data requirements A1 → B1 → A2, a possible schedule is A1, B1, A2, B2. The compiler cannot emit A2 before A1 to make the graph schedulable. Multiple legal global orders need not themselves reject; each accepted order must respect the same per-module and readiness constraints.

```cod
symbol @x:u64, @y:u64;
postpon { effect @x <- 1u64; }
postpon { effect @y <- @x; }
postpon { effect @x <- 2u64; }
# Source order is mandatory: @y becomes 1; the final @x is 2.
```

Repeated writes are not automatically competing providers: in this example their order and the read's binding version are established by the one module's chain. A compiler must not connect every writer to every reader or postpone the middle read until after the final write. Cross-module cases still require the intended target/binding context and predecessor state to be proved.

The registration pass records declarations and fragment bodies without executing them. Build readiness dependencies for the fragments in the admitted module-incorporation closure. H-140's once-only incorporation and scan-versus-execution distinction continue: scanning an otherwise unincorporated module does not create a new execution root. Encounter order identifies incorporation/provenance; it cannot override the required static initialization order. Repeated aliases and diamonds reuse the same module context and nodes. Resolve the source in its selected package, including the stable branch. Repeated incorporation requires no module identity.

### Recovering a module initializer

A module can declare `postpon catch (e:const E) { ... }` in its top-level postpon suffix. Its clauses apply to exceptions escaping **that module’s scheduled initialization**, including its implicit prefix when it is a dependency and its explicit `postpon` blocks. Clause selection uses ordinary catch matching in written order. The clauses are available when the first covered block enters. Running a successful block performs no handler registration. An exception escaping a call to a helper belongs to the module whose block called it, even when another module defines the helper or the exception type.

```cod
# config.cod, with read_port supplied by another module
symbol @port:UInt64
postpon { effect @port <- read_port() }
postpon catch (e:const ConfigError) { effect @port <- 8080:UInt64 }
postpon { serve_on(@port) }
```

If `read_port()` throws `ConfigError`, entered inner scopes unwind before the handler runs. A handler may use the bindings and owners actually available on the failing path. Its normal completion advances to the **next block in the existing schedule**, which may belong to another module. At the last initialization block the successor is the ordinary command body. The checker must establish each required successor input on every continuing path. In this example both paths supply `@port`. Replacing the fallback with a log message alone leaves the read by `serve_on` unproved and the program is rejected. Effects completed before the exception stand. Execution skips the remainder of the failed block and never retries it.

Without a matching local clause, or if the selected handler itself lets an exception escape, startup stops and [module shutdown](#cross-module-shutdown-order) begins. The handler’s escaping failure goes directly to shutdown without another search of the module’s startup clauses. An entry module’s `postpon catch` covers its own initialization blocks. Ordinary `try` and `catch` govern its subsequent command body. `actor_done()` requests completion directly and supplies no exception for either catch form.

### Readiness dependencies, rather than textual mentions

A proposed dependency is an obligation that must be established before an operation can execute safely and with its selected meaning. Resolve the name to identity and interpretation first. Keep these cases distinct:

| Use in a fragment | Required evidence |
| --- | --- |
| Mention a declared type/callable or inspect an independently known type | Declaration/signature availability; no initializer dependency solely from this mention. |
| Read a scalar, dereference a target or use a current symbolic binding | The selected value/binding/target must have the necessary initialization, access and owner evidence. |
| Pass/store a reference identity, or test identity/nullness | The identity/binding must be available; do not invent a payload-read requirement where ordinary init/reference rules permit identity-only use. |
| Invoke a callable | Include its checked transitive requirements and normal-completion writes in the selected context, not just argument spellings. |
| Materialize a callable value | Include its actual capture and lifetime requirements at materialization; declaration availability does not supply captured runtime bindings. |
| Invoke an installed handler with `perform` | Preserve its captured bindings and owners; do not substitute the requirements of a direct/current-binding call. |

For example, a fragment calling `proc read_b() -> u64 { return @b; }` depends on the supplying initialization even when its own body never spells @b. Conversely, inspecting an independently declared return type does not invoke read_b. Used default expressions follow their selected origin/context and ordinary preparation phase; unused defaults and unselected methods are not execution dependencies.

Dependencies identify actual module/interpretation context and target/binding identity, not just a symbol's spelling. Reordering cannot make another module's unselected dynamic resource visible, reinterpret an offset under another owner, or grant cross-world edits. Aliases, indirect calls and selected methods must retain conservative dependency evidence. Unknown required relationships reject; a name scan that misses a helper's read is not sound initialization analysis.

A provider must establish the required state on every normal completion that permits consumers to execute. Conditional writes are insufficient unless the required fact is proved on all such paths. A path that exits with an uncaught failure need not initialize a consumer that will never run. Static branch proofs may remove impossible dependencies; runtime guesses do not choose a different schedule. Distinguish an actual dependency cycle, a missing provider and insufficient analysis in diagnostics.

### Scheduling granularity, scope and failure

The scheduling node is a whole implicit dependency prefix or explicit postpon block. Keep source order and ordinary evaluation/cleanup behavior inside it. Do not split a node or interleave its statements with another fragment to rescue a cycle:

```cod
symbol @a:u64, @b:u64, @c:u64;
postpon { effect @a <- 1u64; effect @c <- @b; }
postpon { effect @b <- @a; }
# Reject: the first block needs @b, but it must precede the second block.
```

The author can instead split the first block and write three blocks in the intended order: initialize @a, initialize @b, then initialize @c. The compiler cannot invent that statement-level interleaving. Likewise, a first block that reads @b followed by a later block that initially supplies @b rejects even if swapping them would work. Scheduling nodes are not transactions: ordinary effects within a running block can be observable immediately, and no allocation checkpoint or rollback is introduced.

H-495's mental model associates each block with its owning module context as its capture. Blocks of that module share access to the same evolving context, rather than receiving stale value snapshots before initialization. This is an internal execution-context association, not a new ordinary callable capture permission or a requirement to allocate a closure per block. Scheduling another module's block does not make its bindings ambient in this one.

H-319's braces already distinguish grouping from a full scope. Postpon's `{ ... }` is a delayed fragment of its owning module scope, not a fresh callable invocation or an implicit `{{ ... }}` scope. Preserve module lexical resolution, declared exports and its selected dynamic/resource context. Explicit nested full scopes retain their own storage, restoration and cleanup. H-166's process-lifetime module owners remain subject to actual ownership transfer; scheduling does not extend a borrowed owner's lifetime or capture another module's binding automatically. Deferred work registers when the fragment actually runs and belongs to the existing enclosing full scope.

Each scheduled fragment executes once when reached in the emitted initialization plan. A failure escaping a block enters local startup handling. A failure escaping that handling stops the remaining plan before the entry executable prefix. No retry, partial-success readiness, speculative execution or whole-plan rollback is supplied. A failure handled inside the block contributes only the normal-completion state actually proved. Topological schedulability proves an allowed order, not termination of arbitrary called code or freedom from runtime errors.

### Entry installation and remaining analysis boundaries

**Entry callable installations.** A dependency initializer may use an eligible entry default from the start. If default TLS lacks a capture and the initializer needs this family installed, establish it in an earlier entry `postpon` block where its inputs are ready. A write in the final entry prefix cannot satisfy the earlier read. A readiness cycle still rejects. Suppressing a dependency TLS write preserves operand evaluation, effects and failures. [Entry defaults and cancellation](AheadOfTimeExecutionPreparation.md#entry-installation-and-unused-dependency-code)

**Binding versions and proof coverage.** H-494 preserves the same-module repeated-write sequence; H-502 permits another module to observe intermediate state at a legal boundary between separate blocks. For the chosen static schedule, prove each block's incoming state and normal-completion changes using actual contexts, target/binding identities and aliases. Distinct legal schedules yielding different values do not by themselves create an ambiguity error or require every read to follow the last source write. A reference to one symbol identity in two retained module contexts is not automatically a shared provider. Unproved context/alias/initialization facts still reject; more precise recognition can be added without changing the established order.

**Independent ready fragments.** The compiler can choose a reproducible ready-node order, for example using the existing module encounter order as an implementation tie-break. This is not an extra source-level dependency or permission to change per-module order. Missing dependencies, unproved context/alias/initialization evidence and invalid resource contexts cannot be repaired by that tie-break. Different valid block-boundary states alone do not establish such a proof failure. Code needing a cross-module observable effect sequence must establish the corresponding ordering relationship; no inference of external business intent from ordinary mentions is promised.

### Binding visibility at block boundaries

H-502 makes block membership decisive. The scheduler executes each initialization block as a whole; its normal-completion state is available to later scheduled blocks. There is no additional barrier requiring a consumer to wait for all later writes to that binding in its source module.

```cod
# a.cod: both writes are in one scheduling node.
symbol @x:u64;
export var @x
postpon {
    effect @x <- 1u64;
    effect @x <- 2u64;
}
# Other scheduled work cannot run between these writes.
# After normal completion, the source binding holds 2.
```

Splitting the writes exposes an interleaving boundary:

```cod
# a.cod
symbol @x:u64;
export var @x
postpon { effect @x <- 1u64; }  # A1
postpon { effect @x <- 2u64; }  # A2

# b.cod
using "./a.cod" var @x
symbol @seen:u64;
postpon { effect @seen <- @x; }
```

The selection of `var @x` in B names the identity and creates no scheduling requirement for a value. The read is the right-hand `@x` in B’s `postpon` block. If its execution context has the installation established by A1, it can observe 1 before A2 and 2 after A2 replaces it. The schedule and context must prove which binding actually reaches the read. Sharing a declaration across modules cannot establish that the binding reaches B. A value already read retains the ordinary rules for that value.

Source order A1 → A2 remains mandatory. Other established dependencies can force the consumer before or after A2; when both schedules are valid, the compiler may choose a reproducible permitted order under the ready-node rule above. This decision selects neither an earliest-reader nor a latest-writer priority. No special ambiguity rejection or separately named intermediate symbol is required merely because the writes occupy different blocks. Splitting a block deliberately permits additional interleaving; joining blocks removes those scheduling boundaries.

Whole-block scheduling is not a transaction. Ordinary calls and effects inside the block retain their sequencing and can observe its intermediate state; the compiler simply cannot insert another scheduled block between its statements. Failure retains prior allowed side effects. Only successful recovery with the required successor inputs permits the remaining plan to run. No implicit value snapshot, publication buffer or allocation rollback is introduced.

Reuse checked entry requirements and normal-completion summaries by module interpretation/context and binding/target identity. Every read must have valid initialization and owner/access evidence along the chosen static schedule; hidden calls, aliases and cleanup completed inside a block contribute their actual effects. Process-exit defers do not supply startup readiness. Unknown indirect effects may conservatively reject, and D-10's conditional-effect restrictions remain. Summaries describe successive block states rather than imposing a last-write dependency on every external read.

Complete captured values remain independent: if A1 activates a handler with x=1 and A2 later installs x=2, invoking that handler with `perform` still replays 1. Mutable referents and actual owners retain their ordinary semantics, and declaration/type-only queries add no runtime-value edge. Acceptance distinguishes same-block writes from separate-block interleaving, preserved source order, source versus retained receiver/capture values, dependency-forced positions, hidden/aliased writes and block-completion cleanup. The visibility rule is settled; general proof coverage and source implementation remain work.

### Cross-module shutdown order

H-501 extends reverse registration order across the selected program's module-level deferred actions. Module scopes retain their contexts and required owners through the drain. For example:

```cod
# a.cod
symbol from "std:io" @print
postpon { defer { behave @print(1u64); } }  # A1
postpon { defer { behave @print(3u64); } }  # A2

# b.cod
symbol from "std:io" @print
postpon { defer { behave @print(2u64); } }  # B1
```

For the valid emitted startup order A1 → B1 → A2, shutdown runs the deferred actions in order A2 → B1 → A1, producing **3, 2, 1**. Use actual successful registration order, including multiple or dynamically repeated registrations within a block. Do not drain a whole module as one group or substitute source-file order. Each action executes with its retained module context; its current-binding versus captured-value behavior follows the ordinary defer/call rules.

CoD module-level `defer` is the application’s shutdown facility. A [direct OS exit](#command-body-and-host-modules) goes straight to C `exit` and bypasses this drain.

The sequence includes module-level registrations in dependency prefixes, explicit postpon blocks and the selected entry's ordinary prefix. Ordinary nested full scopes keep their own exit behavior and do not contribute their private deferred actions to this module-level sequence. Entry module registrations join at their actual execution points; no separate entry-module cleanup priority overrides registration order.

Only successful registrations participate. Startup failure that escapes local recovery stops future initialization and the entry prefix, then unwinds the established work. Each action uses owners still live at its invocation. Earlier transfers and visible effects remain effective.

**Handler scope is per module.** An exception escaping a module-level deferred action belongs to the module that registered that action. Each bodyless `defer catch` visits only that module’s pending exceptions at its position in the global reverse-registration order. [D-17’s rules](ExceptionControl.md#exceptions-between-deferred-actions) preserve FIFO within each visit, unmatched arrivals, handler outputs at the tail and a once-only attached `finally`. Checked deferred failures need coverage by a reachable handler of the same module, including paths through partial startup or a failed registration. An eligible handler in another module cannot discharge that obligation.

The startup exception that triggered shutdown is also offered to the failing module’s already-registered `defer catch` handlers, in arrival order with that module’s later cleanup failures. A handler that consumes it clears the pending original. Handling during shutdown never resumes startup. If the original survives as that module’s only failure, report it directly. If deferred failures also survive, retain the original once in the module aggregate’s `body_exception` alongside the distinct deferred failures in `exceptions`. A failure from another module cannot absorb or duplicate it. Ordinary callable-body exceptions retain the [ordinary defer rules](ExceptionControl.md#module-level-deferred-actions).

After all established module actions drain, the runtime reports every module’s residual `UnhandledDeferError` with its originating package and filename, and any separately outstanding original failure, then finishes unsuccessfully. A successfully handled failure supplies no residual report. Modules retain their original contexts and owner releases throughout. Independent inner full scopes drain their own actions. Existing [aggregate publication failure](ExceptionControl.md#when-a-defer-pass-cannot-publish-its-aggregate) and nested-aggregate ownership rules apply.

For acceptance, let both flushes throw an unchecked error of the same type. Register A’s matching handler, then B’s failing flush, then A’s failing flush. Shutdown invokes both flushes before A’s handler. That handler sees only A’s failure. B’s residual is reported after the drain. With both failures unhandled, report both modules. Exercise a dependency prefix that calls an imported throwing helper, a successful fallback followed by a dependent block, a fallback missing one required initialization, and an unmatched startup error handled only during shutdown. Check original-only and combined original/cleanup failures for single reporting. Skipped or failed registrations supply no coverage. A child or application-root `actor_done()` exercises the independent [Actor completion cases](ActorChannels.md#finishing-the-current-actor).

### Implementation and acceptance boundary

The graph ordering algorithm is straightforward; producing sound context-sensitive readiness summaries is the substantial work. Reuse checked call, owner, capture, initialization and completion evidence rather than adding a separate textual-name analysis. A first implementation can admit directly established providers, simple references and known callable summaries, rejecting unproved alias, binding-version and indirect-call cases. No runtime scheduler, continuation splitting, general transactional state or automatic graph construction is needed for that subset.

Future acceptance must cover declaration-only mutual imports; rejection of ordinary forms after a postponed suffix starts and nested postpon forms; no-defining-object export cycles; unique identity/context through diamonds; successful interleaving of dependency prefixes and ordered suffixes; rejection when a dependency opposes per-module order; hidden helper and used-default dependencies; declaration/type-only mentions; capture versus invocation; conditional outputs; same-module successive binding versions and unproved cross-module providers; an unschedulable cycle with an explanatory dependency path; ordinary-order constraints; preserved module resource visibility/lifetimes; exact once-only execution; failure cleanup with retained prior side effects; and reproducible independent-node ordering. D-16 fraction validity, bits representation, UoM overload resolution and the separation of explicit init flow from future pure knot-tying remain unchanged.

Startup/entry acceptance additionally requires static definition availability without premature dynamic-value readiness; shared evolving module contexts; entry postpon before entry prefix; rejection of a dependency on a later entry-prefix installation; entry default availability and later explicit activation under P-339; emitted fixed order with no runtime scheduler; a missing/ambiguous namespace entry diagnostic; two selectable entry namespaces in one package with only the selected closure initialized; rejection of entry reuse through every source-selection/publication route; and no entry execution after uncaught initialization failure.

The existing source compiler still discovers only acyclic modules and has no postpon parser/planner. Its CLI accepts --run FILE / --check FILE; namespace-selected `__main__` entry routing and the new static-namespace/startup contract are not implemented by this documentation change. No executable acceptance evidence is supplied. Full dependency-proof coverage, namespace representation and exact CLI grammar remain separate work; the stated ordering and namespace-selection decisions are settled.

## Architecture implementation boundaries

H-245 requires independent module worlds and flat runtime TLS with
the vocabulary identities of H-242. Changing one binding must leave
other worlds' definitions untouched.

The architecture separates three operations:

1. **Receiver-owned module construction:** read explicitly exported source information and merge information for identical identities in the receiver's own world. Local aliases provide access; distinct identities remain distinct. The operation never edits a source world and does not automatically re-export imported information.
2. **Compile-time TLS layout:** determine the flattened typed-binding collection and its declared type constraints, then check demanded paths and captures against that model.
3. **Runtime TLS editing:** change a symbol's current bits payload or permitted reference, potentially selecting a compatible value from another module-world copy, and restore the preceding binding on scope exit. Binding changes do not edit module-world definitions or method sets.

Canonical identity-based composition must follow this ownership boundary. Compiler-internal construction and call machinery stays internal. No cross-module world-edit primitive, TLS editor-target protocol or runtime method-table update mechanism is required or permitted by this goal. Native lowering may specialize statically known semantic information without inventing runtime world objects solely to host an editor.

## Implementation availability and open work

[Module implementation and limits](https://github.com/e-wrks/cod-seed/blob/main/design/ModuleWorlds.md#implementation-and-limits)
and [thread-local slots](https://github.com/e-wrks/cod-seed/blob/main/design/CallEntry.md#thread-local-slots-and-variable-length-state)
cover the bootstrap choices.

Conflict arbitration, extension of unrelated callable unions, general composition and persistent representation retain separate review scope. Declaration-only cycles follow H-492; initialization order and namespace-selected entry follow H-493–H-500, with dependency-proof and representation mechanisms still under review. No cross-module world editor is a pending deliverable.
