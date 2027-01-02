# CoD language specification

Use the specification to look up a source form, public name, signature, result or failure. Read the version tag for the contract delivered by a release. [Release history](https://github.com/e-wrks/cod-lang/releases)

## Changes in v0.14.0

**Read a byte or borrow a written leaf.** The [indexed input](libraries/Parser.md#indexed-inputs) contract in `pcl` has three readonly operations. `input.size` gives the exclusive end in index type `I`, `input[i]` reads one element of type `E` and `input.byte_offset(i)` maps a position to the original source. At EOF the mapping includes trailing trivia. Reading an element there is out of bounds. Existing byte parsers keep their operations and byte positions. [Input decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8288587329)

**Preserve the producer's result.** In [`-> view E`](ResultsAndCleanup.md#bodyless-view-result-requirements), `E` names the type. Each implementation or specialization establishes one mode, an independent value or a required readonly loan. In `view element := input[i]`, a byte read saves the bits and a piece read retains the original leaf in its revision. A [generic function or procedure](ResultsAndCleanup.md#forwarding-a-view-result) can forward the result directly or [return the fresh binding](ResultsAndCleanup.md#returning-a-freshly-received-element) without reading again. A procedure returns explicitly. The existing [`∀[view A]` binder](Source.md#view-and-argument-contract-binders) names a complete contract. [Result decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8288802545) · [Forwarding decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8289076914)

**Compose readers.** A [synchronous `here` producer](Calls.md#view-results-of-here-producers) or [action invocation](Calls.md#view-results-of-action-invocations) can also promise `-> view E`. The action receiver's owner alone cannot identify a returned loan's owner. Joining compatible loans preserves the union of their published owner bounds. Joining a value with a loan requires explicit reconciliation. [Bind and choice](libraries/Monad.md#composing-actions-with-view-results) keep the existing `Monad` and `Alternative` operation declarations. [Composition decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8289245986)

## Changes in v0.13.1

**Check the family import at the first method.** A [cap member](Modules.md#selecting-cap-members) declared with `export proc @quote(n:UInt64) -> UInt64` publishes the typed symbol and its whole lexical family, even while empty. Use `export symbol @quote:proc(n:UInt64) -> UInt64` for the symbol alone. To contribute a method through the cap, write `import "./billing.cod" Billing { @quote }` and require the published family. A cap import alone, a `using` selection, defaults and wildcards grant no extension permission for a symbolic procedure. [Decision #39](https://github.com/e-wrks/cod-lang/issues/39#issuecomment-8264187197)

## Changes in v0.13.0

**Migrate free symbol declarations.** Put the [kind directly before the symbol](Source.md#reading-a-symbol-declaration), just as in a cap. Replace `ref symbol @cell:UInt64 in O ∀[owner O]` with `ref @cell:UInt64 in O ∀[owner O]`. Keep type-led and grouped `symbol` declarations, `symbol from`, and the `var @name` selector. A [synchronous exit](Calls.md#bottom-returning-here-symbols) now reads `here @found(cert:Certificate) -> ⊥`. Lexical callbacks and dynamic calls keep their existing rules.

**Check exports even when the source still parses.** Under [v0.12.2](https://github.com/e-wrks/cod-lang/blob/v0.12.2/spec/Calls.md#declaring-a-symbol-by-kind-or-by-type), `export symbol @quote:proc(n:UInt64) -> UInt64` published the family too. It now publishes [only the typed symbol](Modules.md#publishing-a-symbol-and-its-family). Use `export proc @quote(n:UInt64) -> UInt64` or add `export proc @quote` to keep the family public. Check clients that call it lexically, import it to supply the first method or rely on entry default installation. The [reuse vocabulary](BuiltinModules.md#intrinsic-storage-reuse) needs the empty family. [Decision #39](https://github.com/e-wrks/cod-lang/issues/39#issuecomment-8263858713)

## Changes in v0.12.2

**Deferred work.** [`defer` supplies a void context](ResultsAndCleanup.md#deferred-registration-and-execution) for normal completion. Write [`defer { run.cuts <- previous }`](../docs/IdiomaticCoD.md#restore-a-saved-value-on-exit). The transfer runs during cleanup and its result is discarded. The explicit `(run.cuts <- previous):void` spelling remains valid. [Decision #145](https://github.com/e-wrks/cod-lang/issues/145#issuecomment-8255460292)

**Check explicit returns.** A group keeps its enclosing return destination. A delayed full scope has its own void result. In `defer {{ return sample() }}`, a value-producing `sample()` requires explicit discard for that local exit. Write `return sample():void` or leave `sample()` as the normal tail. Review [nested full scopes](../design/ExceptionControl.md#full-scopes-as-immediate-ordinary-calls) in the same position.

**Callback clarifications.** [Trailing bodies](Calls.md#argument-binding-and-defaults) supply the first parameter. [Forwarding](Calls.md#direct-lexical-access) preserves the supplying activation and control destinations. Dynamic bindings come from the invocation. [PR #294](https://github.com/e-wrks/cod-lang/pull/294) · [PR #295](https://github.com/e-wrks/cod-lang/pull/295)

## Changes in v0.12.1

**Source-breaking patch.** [Adjacent opening braces](Source.md#adjacent-opening-braces) select a full scope at a body boundary. A space, newline or comment between them prevents that reading. Closing braces follow nesting. In [`retry_once() {{{ behave @send(); }}}`](../design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable) the receiver catches the first failure. In `retry_once() { {{ behave @send(); }} }` that failure reaches the supplier. Check return destinations and cleanup even where both readings succeed. [Decision #145](https://github.com/e-wrks/cod-lang/issues/145#issuecomment-8218132953)

Keep [caller defaults](Calls.md#argument-binding-and-defaults) adjacent. Move an intervening comment inside `{{` to preserve caller lookup. [Delayed work](ResultsAndCleanup.md#deferred-registration-and-execution) supports both `defer {{ ... }}` and `defer { {{ ... }} }`. Retain structural braces in [receiving lists](ResultsAndCleanup.md#receiving-destinations-and-overlap) and named returns. Migrate these forms together with the [v0.12.0 reserved words](Source.md#reserved-words).

## Changes in v0.12.0

**One source migration.** The [41 reserved words](Source.md#reserved-words) include the two already reserved words `while` and `knowhow`. Rename ordinary declarations, fields, labels, selections and aliases together. For instance, change a field named `action` to `operation` and update every `step.action` to `step.operation`. Check the [defining key](Modules.md#stable-uuid-derivation) when a definition changes. A new alias alone preserves identity. [Decision #32](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8217627467)

**Read the complete token.** Keep `while界`, `@action`, explicit operator names such as [`(not)`](Source.md#naming-unary-negation), `make (·)`, `effect init @s` and [`return init candi(n, raw)`](Source.md#recognizing-an-in-place-construction). In `f(x is not)` the right operand is missing. After a call, [`where [T]`](Source.md#a-call-clause-or-an-indexed-read) supplies a clause. Rename any table formerly called `where` or `forall`.

**Review code that still parses.** In [`x == lo .. and q()`](Source.md#a-grouped-operand-or-a-separate-call) the omitted stop keeps `q()` under short-circuit control. A false comparison skips it. If a routine was called `by`, rename it to `limit` and update its uses to `lo .. limit(k)` and `lo .. /+ limit(k)`. The first call supplies the stop and the second the step. The [step markers](Iteration.md#choosing-the-step-marker) remain `/+` and `/-`.

The [compiler roadmap](../design/ProductionCompilerRoadmap.md#the-production-parser) records the seed-built reader milestone separately from independent self-hosting. Earlier entries below describe their tagged releases.

## Changes in v0.11.1

**Slice syntax changes.** Write `lo .. hi /+ d` for a [step](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#choosing-the-step-marker) of d and `hi ..= lo /- d` for its negation. Use `m[.. /- 1, j]` to reverse the first axis. In [patterns](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Iteration.md#matching-a-stored-step), either marker binds the stored step unchanged. Replace `(.. by val d)` with `(.. /+ val d)`. [Decision #32](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8211941953)

**Check old source even when it still parses.** `lo .. by(k)` now calls `by` for the stop. Write `lo .. /+ (k)` for a step of k or `lo .. /+ by(k)` for a step computed by the call. Keep unrelated uses of `by`. Rename any operator family using the newly [reserved spellings](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#symbolic-tokens-and-operations) `/+` or `/-`. For division followed by negation write `x / -y`.

**Other grouping decisions.** A short [case receiver](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#case-heads-and-control) can follow an omitted stop. When two complete readings fit, keep the first viable [`case` keyword](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#choosing-the-subject), recognize a [named in-place construction](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#recognizing-an-in-place-construction) and keep a [grouped right operand](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#a-grouped-operand-or-a-separate-call) with its word operator. The reference also distinguishes [owner projections from labels](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#grouping-an-owner-projection) and [explicit unary calls from grouped names](https://github.com/e-wrks/cod-lang/blob/v0.11.1/spec/Source.md#naming-unary-negation).

## Changes in v0.11.0

**Replace a whole package.** [Billing and Reports](../design/CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports) can use the same dictionary through `containers/dict` and `containers`. The provider declares its [replacement targets](Modules.md#package-replacement) in its own manifest. Only a direct dependency of the top-level project activates those declarations. The decision applies throughout the build, including aliases and re-exports. Two eligible providers of the same logical module conflict. A missing module in the replacement cannot fall back to the displaced package. [Decision #206](https://github.com/e-wrks/cod-lang/issues/206) · [PR #207](https://github.com/e-wrks/cod-lang/pull/207)

**Builtin and bundled identities.** [Builtin facilities](BuiltinModules.md#intrinsic-dependencies) remain available independently of the [19 replaceable bundled packages](Modules.md#bundled-package-identities). The builtin `cod/lang` supplies `UUID` and `Iterable[T]`. The equality fallback uses the builtin comparison vocabulary in `ordering/Scalar.cod`. Ordinary libraries can re-export these identities.

**Migration.** Replace implicit file shadowing with an explicit package replacement or distinct module paths. Use dependency selections for [paths crossing package boundaries](Modules.md#selecting-a-module). Regenerate results that relied on the [former bundled catalog, moved definitions or changed routes](Modules.md#stable-uuid-derivation). Check stored identities and [layout compatibility](Modules.md#compatibility-checksums) separately.

**Call terminology.** [Overload resolution](Calls.md#overload-resolution) determines which methods apply and whether there is a unique winner. Method selection settles the choice at compile time. Method dispatch uses prepared operands to settle a remaining choice at runtime. [Micro-dispatch](../docs/Glossary.md#from-a-name-to-a-call) chooses an operation inside a method at runtime. This clarification preserves call behavior. [Decision #204](https://github.com/e-wrks/cod-lang/issues/204) · [PR #205](https://github.com/e-wrks/cod-lang/pull/205)

## Changes in v0.10.0

**Nominal brands of bits products.** With [`type FamilyId =: UUID`](Storage.md#nominal-brands-of-bits-products), a caller can use the product's public fields, [constructors](Calls.md#methods-of-a-nominal-brand) and [patterns](Source.md#case-heads-and-control). A parameter of type `FamilyId` rejects a `SymbolId` with the same layout. Explicit conversion between the brand and its exact backing gives an independent value. A bits sum can be a field. The sum itself cannot be a backing. Numeric, String and opaque brand rules are unchanged.

**Procedure symbol identities.** A procedure symbol S names a lexical family with [UUID `D(S, "family")`](Modules.md#stable-uuid-derivation), even before the first method. A contributed method has its own [definition key](Modules.md#method-definition-keys). Renaming a selection preserves all three identities. Selecting only the symbol grants no lexical family access or extension permission. [Rebuild incompatible interfaces and dependent results](Modules.md#compatibility-of-symbolic-procedure-keys).

**Compiler design.** The [CoD IR plan](../design/CoDIR.md) follows a checked operation through module formation and execution preparation. It keeps the route that authorized a selection separate from the location of its definition. [Decision #201](https://github.com/e-wrks/cod-lang/issues/201) · [Specification and design PR #202](https://github.com/e-wrks/cod-lang/pull/202)

## Changes in v0.9.0

**Nested regions.** With a writable borrowed region `pkg`, [`region child:const Module = pkg <- source`](Transfer.md#transfer-into-a-borrowed-region) builds a compact, immutable child in the package. The source keeps its owner and remains usable. An `own region` destination keeps its ownership assignment rules. [Decision #198](https://github.com/e-wrks/cod-lang/issues/198) · [PR #199](https://github.com/e-wrks/cod-lang/pull/199)

**Borrowed region fields.** A root, product or sum alternative can [select an immediate child](Storage.md#borrowed-region-fields). Several paths can select the same child. [Compaction](Transfer.md#root-directed-compaction) starts from all actual roots together, preserves reachable sharing and cycles, and omits disconnected storage. Each child keeps its own graph width and offset origin. Its capacity is fixed at the compacted extent. All descendants [live with the outermost region](Regions.md#nested-regions).

**Compatibility.** [`alignment(r)`](BuiltinModules.md#region-alignment) reports the required base alignment in bytes, including the requirements of embedded children. [Opening a DBMR](Regions.md#opening-an-image-with-nested-regions) checks the recorded alignment and validates the nested images. Regenerate incompatible images. Ordinary references stay within their actual owner. Direct [publication](Regions.md#publishing-a-private-graph) still trims only the unused tail.

## Changes in v0.8.9

**Initialize a bits symbol in place.** Use [`effect init @s { ... }` or `effect init @s(args)`](Calls.md#initializing-a-bits-symbol) for a free symbol or a visible `val` cap member. The declaration supplies the type. The block initializes the fields directly. Parentheses call a constructor. During preparation, reads of the symbol still see the preceding binding. Publish the new payload only after initialization and required cleanup succeed. [Decision #194](https://github.com/e-wrks/cod-lang/issues/194) · [PR #195](https://github.com/e-wrks/cod-lang/pull/195)

**Update a writable field.** In the [module reader](../design/SymbolicDynamicScope.md#keeping-diagnostic-progress-across-parser-calls), a helper sets `Grammar::@diag_progress_state.dependency_failed <- true`. The [field update](Calls.md#writing-a-field-of-an-installed-bits-value) survives the helper's return. A nested installation restores the edited outer payload on every exit, including unwinding.

**Compatibility.** Keep `effect @s <- value` for bits transfer and `effect @s = target` for reference binding. Bare replacement of a binding remains invalid. The [contextual spelling](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Source.md#direct-initialization-of-a-bits-symbol) preserves a cap named `init`. Both new forms follow the existing restrictions on installations in [ordinary loops](https://github.com/e-wrks/cod-lang/blob/v0.8.9/spec/Iteration.md#loop-body-scope) and [single-brace callbacks](Calls.md#effect-installations-in-here-callbacks).

## Changes in v0.8.8

**Byte positions and lengths.** The [`bytes` namespace](libraries/Bytes.md) defines the numeric brands `ByteOffset` and `ByteLength`. [`pcl`](libraries/Parser.md#byte-positions-in-a-revision) republishes the same declarations. The file reader and parser share one named array. Use `source.size` as the exclusive end, `source.byte_length` for the number of bytes and `span.byte_length` for the length of a spelling. [Decision #190](https://github.com/e-wrks/cod-lang/issues/190) · [PR #191](https://github.com/e-wrks/cod-lang/pull/191)

**Compatibility.** Update cursor and span endpoints to `ByteOffset`, payload counts and diagnostic widths to `ByteLength`. Write explicit literals such as `3:ByteLength`. Select [`byte_distance` and the mixed `(+)` and `(-)` methods](libraries/Bytes.md#moving-between-endpoints) from `bytes`. Use `byte_distance(first, past)` for a length because subtracting two offsets retains the offset brand. Rebuild dependent clients and check [persisted layouts](Regions.md#layout-checksums). The [migration examples](../design/ParserCombinatorLibSupport.md#where-a-byte-read-stops) cover short reads and two buffers with different starting positions.

## Changes in v0.8.7

**Compatibility.** ASCII dot leaves the [operator alphabet](Source.md#unicode-names-and-operator-characters). Outside a decimal numeral, [dot tokens](Source.md#dot-tokens) take the longest match among `.`, `..`, `..=` and `...`. In `1..=-3` the sign starts a separate token. In `1.5..=2.5` the points between digits belong to the numerals. Write `0.5` and `1.0` with a digit on each side. A [wildcard](Modules.md#public-selectors) needs exactly `..`. The middle dot in `a·b` keeps its operator role. [Decision #187](https://github.com/e-wrks/cod-lang/issues/187) · [PR #188](https://github.com/e-wrks/cod-lang/pull/188)

Replace operator spellings containing ASCII dot in declarations, fixities, [selections and aliases](Modules.md#selecting-user-defined-infix-operators) and uses. A new declared family name changes its [defining key](Modules.md#stable-uuid-derivation). The [pcl predicate](libraries/Parser.md#rune-predicates-and-lexemes) `symbol(".":Rune)` now returns false. Literal matching keeps its existing prefix behavior.

**Engineering guidance.** Use [self-hosting](../design/ProductionCompilerRoadmap.md#improving-cod-through-self-hosting) to improve how people and agents maintain large CoD projects. Give each major namespace a [public interface in `__modu__.cod`](../docs/IdiomaticsGuideline.md#publication-and-module-documentation). Ordinary files can serve narrower audiences through their own interfaces and defaults. [PR #185](https://github.com/e-wrks/cod-lang/pull/185) · [PR #186](https://github.com/e-wrks/cod-lang/pull/186)

## Changes in v0.8.6

**Compatibility.** [Type names](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#type-names) exclude `val`, `ref`, `ptr`, `const` and `forall`. Rename affected types, type parameters and aliases and update references to them. The five words retain their contextual roles elsewhere. Renaming a nominal definition changes its [defining key](Modules.md#stable-uuid-derivation). Renaming a selection alone preserves that key. [Decision #181](https://github.com/e-wrks/cod-lang/issues/181) · [PR #183](https://github.com/e-wrks/cod-lang/pull/183)

[An infix wins a tie with a prefix or postfix](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#user-defined-infix-fixity). At rank 1800, `-a ⊗ b` groups as `-(a ⊗ b)`. At rank 1900, `a ⊗ b(1)` calls the result of `a ⊗ b`. [Decision #176](https://github.com/e-wrks/cod-lang/issues/176) · [PR #177](https://github.com/e-wrks/cod-lang/pull/177)

[Every nonempty comma-separated list](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#comma-separated-lists) permits one optional trailing comma. The rule for parameters and calls also covers static literals, indexed operations, type arguments, binders and selectors. For example, the [argument contract prefix](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#view-and-argument-contract-binders) `∃[arg P, A -> P,]` still has one binder and one requirement. [Decision #174](https://github.com/e-wrks/cod-lang/issues/174) · [PR #175](https://github.com/e-wrks/cod-lang/pull/175) · [Decision #180](https://github.com/e-wrks/cod-lang/issues/180) · [PR #182](https://github.com/e-wrks/cod-lang/pull/182)

[`export data default {}`](Modules.md#publication-prefixes-and-module-defaults) declares a public empty product named `default`. Write `export data; default {}` to publish the existing binding `data` and follow it with an empty defaults group. [Decision #178](https://github.com/e-wrks/cod-lang/issues/178) · [PR #179](https://github.com/e-wrks/cod-lang/pull/179)

[`publish`](Regions.md#publishing-a-private-graph) names three optional parameters on every target. A caller can supply `linux_fsync_parent`, `macos_full_fsync` and `windows_write_through` together. The two-argument call remains valid. The default values remain open. [PR #170](https://github.com/e-wrks/cod-lang/pull/170)

## Changes in v0.8.5

**DBMR publication.** [`publish`](Regions.md#publishing-a-private-graph) succeeds at atomic installation of the fresh name. If a subsequent synchronization in that call fails, [`PostPublishSyncException`](BuiltinModules.md#standard-exceptions-and-output) preserves the native error information. The complete image remains installed. This includes synchronization failures caused by space or quota exhaustion. [Decision #110](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8047106770) · [PR #168](https://github.com/e-wrks/cod-lang/pull/168)

**Compatibility.** An `IOException` handler covers the new checked subtype. [Catch the subtype first](../design/ConstructionAndAcquisition.md#when-synchronization-fails-after-publication) to distinguish successful publication. Before installation succeeds, a space or quota refusal still raises unchecked `DiskSpaceExhaustedError`. The two-argument call stays valid. Future platform options must be usable together on every target. [PR #167](https://github.com/e-wrks/cod-lang/pull/167)

## Changes in v0.8.4

**Reference identity.** [`is` and `is not` on references](Source.md#reference-identity) require static proof of one actual owner. Reject both a known mismatch and missing proof. [Decision #160](https://github.com/e-wrks/cod-lang/issues/160) · [PR #161](https://github.com/e-wrks/cod-lang/pull/161)

**Compatibility.** Code accepted by [v0.8.3](https://github.com/e-wrks/cod-lang/blob/v0.8.3/spec/Source.md#symbolic-tokens-and-operations) can fail to compile even if every observed call used one owner. Require a shared owner in the signature or [test the owner names first](../docs/IdiomaticCoD.md#compare-targets-within-one-owner). A qualified `null in R` retains R and requires the same proof. Bare null tests and payload equality keep their existing behavior.

## Changes in v0.8.3

**Declaration identities.** A [top-level type UUID](Modules.md#stable-uuid-derivation) uses the package UUID, type tag, original package-relative filename and declared name directly. Modules have no identity. A renamed selection or re-export preserves the type UUID. [Decision #151](https://github.com/e-wrks/cod-lang/issues/151) · [Worked keys](../design/ModuleWorlds.md#rebuilding-the-parcel-module)

**Compatibility.** [Package UUIDs stay stable](Modules.md#compatibility-with-v082). Affected declaration and dependent UUIDs change. Rebuild interfaces and use a compatible reader or migrate persisted data carrying earlier keys. [Layout checks](Regions.md#layout-checksums) remain separate.

## Changes in v0.8.2

**Callback scope correction.** [Every single-brace `here` body](Calls.md#effect-installations-in-here-callbacks) rejects direct effect installations. This extends the loop rule to non-traversal calls and bodies installed on here symbols. [Decision #147](https://github.com/e-wrks/cod-lang/issues/147#issuecomment-7998647050) · [PR #149](https://github.com/e-wrks/cod-lang/pull/149)

**Compatibility.** Move the installation and the work that needs it into an inner `{{ ... }}` or a called procedure. Keep any outward return and deferred work intended for the supplier outside that invocation. The [invoice example](../docs/IdiomaticCoD.md#install-a-temporary-binding-inside-a-callback) shows how to preserve the bill and the order of cleanup.

## Changes in v0.8.1

**Loop scope correction.** [Ordinary loop bodies](Iteration.md#loop-body-scope) and zero-iteration alternatives reject direct effect installations. Move the installation and its dependent work into an inner `{{ ... }}` or a called procedure. Keep loop exits and deferred work intended for the outer scope outside that invocation. [Decision #147](https://github.com/e-wrks/cod-lang/issues/147)

**Normal tails.** A [void context](ResultsAndCleanup.md#normal-tails-in-a-void-context) discards each normal tail independently. Both brace forms of a [supplied callback](Calls.md#direct-lexical-access) use the selected `here` contract. In the [parser example](../docs/IdiomaticCoD.md#let-the-receiver-decide-when-to-discard), neither Boolean needs an explicit discard. [Decision #145](https://github.com/e-wrks/cod-lang/issues/145)

**Compatibility.** Review discarded full scopes. In `{{ ... }}:void`, write `return sample():void` to discard a value on an explicit local exit. Deferred payload and result-owner patterns now reject there. Fresh unused owning results are disposed of before the invocation drains its deferred work. A suffix on a call leaves its callee’s contract intact. Recheck code that used to inspect a returned payload or depend on later disposal.

**Production plan.** The [lexical collection plan](../design/ProductionWidgetOwnership.md#independent-backing-for-each-collection) clarifies independent growth and release for each constructed collection. It adds no bootstrap requirement.

## Changes in v0.8.0

**Caller locations.** A helper can use [`source_location()`](BuiltinModules.md#source-locations) in a [caller-context default](Calls.md#argument-binding-and-defaults) to identify the call that requested the default. The readonly `SourceLocation` in `static` carries the package UUID, logical filename, line and UTF-8 byte column. Explicit forwarding preserves the selected location. [Decision #139](https://github.com/e-wrks/cod-lang/issues/139)

**Compatibility and bootstrap.** The new `cod/lang` exports leave existing declaration identities and stored layouts unchanged. The [bootstrap allowance](../design/ModuleWorlds.md#building-the-compiler-before-locations-are-available) permits one fixed, correctly typed record in the seed and booter. Production compilers must supply actual locations. Diagnostic spans still come from the user's source.

**Production plans.** The [file libraries and scoped Logger](../design/ProductionFileIO.md) and [widget ownership and lexical collections](../design/ProductionWidgetOwnership.md) describe future work. Their example interfaces remain outside the v0.8.0 language contract.

## Changes in v0.7.3

**Direct iteration.** [`for (name in ["Jo", "Lin"])`](Iteration.md#direct-iteration-over-an-iterable) visits each name in order. The same loop accepts a source with a unique visible `Iterable[T]` contract. [Builtin arrays](libraries/Collections.md#array-iteration) supply independent bits values or readonly loans. Their conformance also applies to `zip` and generic calls. Recheck overloads that depend on `Iterable`. [Decision #134](https://github.com/e-wrks/cod-lang/issues/134)

**Array size.** [`a.size`](libraries/Collections.md#array-size-and-index-type) now has the array's index type. A default-axis array yields `UInt32`. Recheck overloads and inferred bindings that previously received `UInt64`. A zero-based array's count must fit its axis, so a previously admitted full-axis image with 2³² elements on a `UInt32` axis requires migration. Collection `.len()` remains `UInt64`. [Typed range loops](Iteration.md#array-indices-in-a-range) · [Decision #132](https://github.com/e-wrks/cod-lang/issues/132)

## Changes in v0.7.2

**Module worlds.** A [declaration UUID](Modules.md#declaration-identities) identifies the same definition wherever it is used. Each use still follows the names and views available in its own module world. In the [parcel example](../design/ModuleWorlds.md#global-registration-anti-pattern), the adapter quotes 130 cents and the client quotes 100 for the same type. At [startup](Modules.md#entry-and-lifetime), a global’s name can be visible before its value is ready to read.

**Action calls.** The [invocation rules](Calls.md#owners-bound-at-action-invocation) drop an obsolete open question. A niladic action using a borrowed view symbol still checks the effective installation on every call, including after shadowing and restoration.

**Compatibility.** These clarifications require no source or data migration from v0.7.1. The [design index](../design/README.md#where-to-follow-a-compiler-decision) links language decisions to compiler guidance and implementation evidence.

## Changes in v0.7.1

**Stable UUIDs.** The [defining key](Modules.md#stable-uuid-derivation) starts with the repository URL and stable branch. Moving a checkout, renaming an import or adding an overload preserves existing identities. Moving or renaming the original declaration changes its key. Recreating the old key reproduces its UUID. [Method errors](Modules.md#method-identities-in-error-reports) show the module-qualified use, original declaration and full UUID of the family or individual method.

**Compatibility.** A reader relying on an independently built `data` layout checks a [separate layout checksum](Regions.md#layout-checksums). [Swapping two fields](../design/ModuleWorlds.md#checking-a-reused-parcel-layout) can change their interpretation without changing the type’s ID or byte count. Rebuild identity records produced with earlier graph-local coordinates before exchanging them as stable IDs.

**UUID constructors.** The [constructor example](../design/DomainLanguageDesign.md#constructor-labels-that-match-field-names) keeps the public labels `high` and `low` and gives their parameters distinct local names. The [bundled UUID API](libraries/UUID.md) is unchanged.

<a id="changes-since-v060"></a>

## Changes in v0.7.0

**Borrowed results.** A producer returning `[const owner N within (X,Y)] ref const Tree in N` can lend a tree from either owner. The caller can [name the actual owner and test its identity](ResultsAndCleanup.md#receiving-and-testing-an-owner). This adopts the [explicit result bound](ResultsAndCleanup.md#declaring-the-result) from the [v0.6.0 proposal](https://github.com/e-wrks/cod-lang/blob/v0.6.0/spec/ResultsAndCleanup.md#bounded-existential-owners). For a [returned action](ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader), the binder's position determines whether the producer establishes the owner once or on every successful invocation.

**Owner sets and overloads.** A reader can [collect the possible owners](Calls.md#owner-set-parameters) of its inputs in `∃[owner set S]`. An invocation supplies no argument for S. Among otherwise aligned applicable overloads, prefer [strictly stronger input owner equalities](Calls.md#specificity-of-input-owner-equalities). Crossed requirements can remain ambiguous.

**Declaration identities.** The compiler preserves a [UUID for each defining identity](Modules.md#declaration-identities), including method families, nominal types and symbols. Imports and exports bind names to these identities. Renaming a selection preserves the ID.

**UUID values.** The bundled [`uuid` module](libraries/UUID.md) provides a two-word value, equality and hashing, `parse_uuid(text)`, rendering through `str(id)` and public `uuid4()` generation.

**Method family selection.** [Select a family through its declaring type or head](Modules.md#selecting-method-families). Two heads can independently declare `cmp`. Qualify their operations or give them distinct short names. [Explicit sharing](Calls.md#sharing-an-operation-by-using) preserves the original family. A signature on `using` specifies which overloads an implementation must cover.

**Action composition.** Select [`>>=` through Monad and `<|>` through Alternative](libraries/Monad.md#capabilities-for-composition) under the operands’ common cap. Both keep their fixities. Move Boolean disjunctions to `either(p, q)` alongside `both(p, q)`. The [source migration](libraries/Monad.md#migration-from-v060) covers explicit receiver types and binds with only an effect list. The former families have no compatibility overloads.

**Optional literal.** [`optional_token("(")`](libraries/Parser.md#rune-predicates-and-lexemes) can distinguish a call from a name. A missing closer still fails the call.

## Changes in v0.6.0

**Product and graph transfer.** [Ordinary field transfers](Transfer.md#ordinary-fields) compose checked component operations. A [`transfer` declaration](Source.md#transfer-declarations) authorizes graph mapping on selected edges. A [transfer session](Transfer.md#transfer-session) preserves correspondence through shared children and required-reference cycles. [Intrinsic transfer](Transfer.md#intrinsic-transfer) copies the bits payload and adapts references and pointers without calling a ctor. The [v0.5.2 text](https://github.com/e-wrks/cod-lang/blob/v0.5.2/spec/Storage.md#payload-transfer-and-place-selection) already permits pure bits transfer.

**Unicode names and operators.** The [source rules](Source.md#unicode-names-and-operator-characters) and [pcl predicates](libraries/Parser.md#rune-predicates-and-lexemes) use Unicode 18.0.0 across all planes. `金额·税率` has two names and a composition operator. `while变量` is one name. Matching preserves the original spelling and byte offsets.

**Grammar authoring.** Use `lexeme(symbol, "operator")` or `lexeme(initial, following, "name")` to receive a `ByteSpan` before trailing horizontal space. Use `token` to leave that space for the next rule. Grammars can supply their own Rune predicates and retain byte operations for sized payloads. [Worked example](../docs/IdiomaticCoD.md#read-a-spelling-before-its-trailing-space)

## Changes in v0.5.2

**Owned callables.** A [`functor` declaration](Source.md#owned-callable-declarations) supports [direct calls and owned operands](Calls.md#owned-callables). `readCopy()` enters the procedure directly. In `frame <|> readCopy` the same name selects a [read-only singleton](Source.md#singleton-construction) in the grammar owner. The [v0.5.1 family markers](https://github.com/e-wrks/cod-lang/blob/v0.5.1/spec/Calls.md#callable-selection-and-storage) are removed. Review [overloaded families](../design/CallableStorageAndHereAccess.md#migrating-a-named-family) and [persisted selections](Regions.md#stable-receiver-identity) before migrating.

**Cap member visibility.** When updating a [v0.5.1 example](https://github.com/e-wrks/cod-lang/blob/v0.5.1/spec/Source.md#cap-declarations-and-binders), put `export` before each directly declared member that clients should name. Private members still count toward the [complete ceiling](Modules.md#selecting-cap-members).

**Parser choice.** [Ordinary rejection restores the checkpoint](libraries/Parser.md#backtracking-at-choice), even after consumption. Use [`cut()`](libraries/Parser.md#committing-to-a-production) once the grammar commits to a production. The [grammar mark](libraries/Parser.md#transactional-parsing-state) rolls back with the parser. A successful false or zero still succeeds.

**Storage and inference.** The [session counter](Storage.md#declared-place-aliases) illustrates how a selected field fixes the alias kind and how the arithmetic operation supplies a literal’s type. A [span made of bits fields](Storage.md#bits-payloads) can be published across owners by value.

## Earlier migrations

**Cap-qualified local actions.** To declare a local action under a cap and infer the invocation, write `Parsing::action frameLength = reader`. This replaces `action frameLength with Parsing = reader` in the [v0.5.0 proposal](https://github.com/e-wrks/cod-lang/blob/v0.5.0/spec/Calls.md#asserting-and-forwarding-a-cap). The [cap](Calls.md#cap-declarations-and-parameters) sets the incoming environment ceiling. A [written signature](Calls.md#asserting-and-forwarding-a-cap) still uses `with Parsing`.

**Source change since [v0.4.0](https://github.com/e-wrks/cod-lang/releases/tag/v0.4.0).** The [released declaration](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#formal-parameter-packs) used `where {…}`. For this working specification, migrate that form and the [intermediate `where […]` declaration](https://github.com/e-wrks/cod-lang/blob/9e12d92/spec/Calls.md#declaration-and-call-clauses) to `forall […]` or `∀[…]`. Keep explicit calls such as `identity(42) where [UInt64]` unchanged. Preserve the list contents, binder order and labels, body braces and default expressions. Neither earlier declaration spelling is a compatibility alias. See [declaration and call clauses](Calls.md#declaration-and-call-clauses), [forwarded lexical placement](Calls.md#forwarded-lexical-placement) and [type literals](Source.md#type-literals).

## Specification chapters

| Chapter | What to look up |
| --- | --- |
| [Reading CoD source](Source.md) | [Unicode names and operators](Source.md#unicode-names-and-operator-characters), delimiters and literals, symbolic operations, [reference identity](Source.md#reference-identity), enum codes, expected enum members, case heads and control. |
| [Product and graph transfer](Transfer.md) | Ordinary fields, mapped edges, identity, [root-directed compaction](Transfer.md#root-directed-compaction), joint initialization, manager selection and failure. |
| [Modules and program execution](Modules.md) | Git package identity, stable UUID derivation, method error reports, local worktree dependencies, module paths and public selection, entry files, family visibility, startup, shutdown and type-level option guards. |
| [Values, types and owners](Storage.md) | Nominal declarations, specialization, constructor selection, numeric and unit conversions, [Rune scalar values](Storage.md#rune-scalar-values), [nominal and opaque brands](Storage.md#nominal-and-opaque-brands), stored fields, lexical records, transfer, allocation authority and region options. |
| [Regional graphs and persistent images](Regions.md) | Relative references, [nested regions](Regions.md#nested-regions), required base alignment, backing growth and resize, root access, DBMR acquisition, publication and migration, layout checksums, stable receiver identity. |
| [Calls, effects and failures](Calls.md) | Receiver lookup and [overload resolution](Calls.md#overload-resolution), [knowhow reductions and fallback implementations](Calls.md#knowhow-relations), argument defaults, callable storage, direct lexical access, symbolic installations, checked exceptions and propagation. |
| [Results, deferred work and scope exit](ResultsAndCleanup.md) | Inferred and declared results, view results on [bodyless declarations](ResultsAndCleanup.md#bodyless-view-result-requirements), [generic functions and procedures](ResultsAndCleanup.md#forwarding-a-view-result), [`here` formals](Calls.md#view-results-of-here-producers) and [action invocations](Calls.md#view-results-of-action-invocations), [void contexts](ResultsAndCleanup.md#normal-tails-in-a-void-context), scalar and structural reception, overlapping destinations, [explicit tail transfer](ResultsAndCleanup.md#explicit-tail-transfer), deferred execution, return state and exception ownership. |
| [Ranges, slices and synchronous iteration](Iteration.md) | Ranges, slices, direct iteration, generators, loop receivers, feedback, nonlocal exits and cleanup. |
| [Native C calls and handles](NativeInterop.md) | Scalar result transport, owner-relative borrowed locations through callbacks, C strings, owned and borrowed native handles. |
| [Actors, swarms and typed channels](Concurrency.md) | Launch and completion, TLS, same-swarm ownership, channel transfer and delivery observations. |

## Builtin modules and bundled libraries

[Package replacement](Modules.md#package-replacement) applies to [individual bundled packages](Modules.md#bundled-package-identities). Only direct project dependencies can activate it. An undeclared collision is an error. [Builtin facilities](BuiltinModules.md#intrinsic-dependencies) remain irreplaceable even when a library re-exports them. See [identity migration](Modules.md#stable-uuid-derivation) for existing builds.

| Module or resource | Public reference |
| --- | --- |
| `std:exceptions`, `std:io` | [Standard exception identities, classification and output](BuiltinModules.md#standard-exceptions-and-output) |
| `os`, `runtime` | [Launch values, host queries and process or Actor termination](BuiltinModules.md#host-modules) |
| `cod/operators` | [Standard vocabulary, absolute ranks and defining libraries](Source.md#standard-operator-vocabulary) and [same-type equality with Eq](libraries/Ordering.md#same-type-equality) |
| `cod/lang` | [Builtin UUID and Iterable](BuiltinModules.md#intrinsic-dependencies), [source locations](BuiltinModules.md#source-locations), [intrinsic storage reuse](BuiltinModules.md#intrinsic-storage-reuse) and [transfer session access](BuiltinModules.md#transfer-session-access) |
| `string` | [Text types](libraries/String.md#immutable-text) and [display, diagnostic rendering, UTF-8 writers and text collection](libraries/String.md#building-and-rendering) |
| `uuid` | [UUID values, text conversion and random generation](libraries/UUID.md) |
| `bytes` | [Byte offsets and lengths](libraries/Bytes.md), [array bounds](libraries/Bytes.md#size-and-length) and [distance and movement](libraries/Bytes.md#moving-between-endpoints) |
| `ASCII` | [Default selection and all 128 member names and codes](libraries/String.md#byte-oriented-ascii-names) |
| `ordering/Scalar.cod` and `ordering` | [Builtin scalar vocabulary, comparison and cross-type equality](libraries/Ordering.md) and [knowhow implementation selection](Calls.md#knowhow-constraints-and-free-operations) |
| `monad` | [Operation families](libraries/Monad.md#operation-families), [mapping receiver](libraries/Monad.md#one-mapped-receiver-family) and [composition layouts](libraries/Monad.md#function-and-procedure-layouts-of-composition) |
| `containers/interfaces` | [Shared container interfaces and operation families](libraries/Collections.md#public-modules), including [Hashable](libraries/Collections.md#hashable-keys) |
| `containers` and its six collection implementation modules | [Import paths for individual collection implementations](libraries/Collections.md#public-modules), [operation contracts](libraries/Collections.md#collection-operations) and [indexing](libraries/Collections.md#indexed-storage-and-traversal) |
| `containers/maybe` | [Tagged optional values](libraries/Collections.md#public-modules) |
| `pcl` | [Parser operations and public receiver members](libraries/Parser.md), [rune predicates and lexemes](libraries/Parser.md#rune-predicates-and-lexemes), [transactional parsing state](libraries/Parser.md#transactional-parsing-state) and [indexed inputs](libraries/Parser.md#indexed-inputs) |
| `os/path` | [Path types and component alternatives](libraries/Paths.md#path-and-component-types), [operations](libraries/Paths.md#operations) and [root traversal modes](libraries/Paths.md#root-traversal) |

A rule in these chapters describes the observable behavior of a conforming program. Compiler coverage is a separate question. A compiler supporting a subset must preserve the specified behavior of programs it accepts and diagnose unsupported forms. An explicitly open question remains open at publication. Subsequent changes to this specification follow the [design issue, PR and release process](../AGENTS.md#design-issues-pull-requests-and-releases).

## Scope of this edition

These chapters cover the core forms and public library interfaces listed above. The [design chapters](../design/README.md) explain the choices with worked examples. The [glossary](../docs/Glossary.md) defines the shared terminology, and the [idiomatic guide](../docs/IdiomaticCoD.md) and [syntax showcase](../examples/syntax/showcase.cod) illustrate usage.

The catalogs describe the public language and library contracts in this edition. A toolchain can also provide compiler and storage helpers for its own implementation.

This edition specifies individual source forms. A complete grammar, the durable type-table format, DBMR power-loss guarantees and channel backpressure remain open. Each relevant chapter identifies the boundary of its contract.
