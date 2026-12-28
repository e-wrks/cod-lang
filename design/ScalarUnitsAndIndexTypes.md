# Scalar units, strict brands and array index domains

Discussion revision: 52 · Recorded: 2026-12-15 · Status: alternatives under discussion.


## Initial increment and compound-UoM roadmap

H-132 requests compound UoMs in the plan, particularly for future physical-quantity calculations, without requiring their immediate implementation. The initial work uses independently identified named UoMs, typed scalar/index values, pure conversion methods and parenthesized operator names. It does not need automatic products, quotients, powers or algebraic unit normalization.

For example, the first pool program can define named `SetCount`, `SlotsPerSet` and `SlotCount` domains and an explicit multiplication method connecting them. That provides typed arithmetic without yet requiring the compiler to derive a compound result such as `Set * (Slot/Set)`. The compound notation in the research comparison below describes future capability, not an implementation prerequisite.

The roadmap retains unit-expression products/quotients, powers where useful, normalization, unit-polymorphic inference and the distinction between algebraic aliases and fresh nominal identities. It must preserve H-128 identity and H-134 using-selection semantics. No solver, implicit conversion graph, automatic scaling policy or physical-unit catalog is selected merely by retaining that roadmap.

The immediate choices are recorded in [the language increment review](DomainLanguageDesign.md#immediate-increment-decisions): existing regional references use the calling procedure scope, UoMs use one-shot selections rather than definition import, and parameter annotations control automatic conversion and route preference. Compound-unit equivalence and inference are deferred rather than blockers for this run.

## Representation-independent units and planned fractions

[FixedWidthFractions](FixedWidthFractions.md), D-16, records H-254/H-255's planned separation of unit identity, numerical representation and admissibility. Unit definitions do not fix a storage width/layout; conversion input/output types constrain their accepted and produced representations. Intrinsic fractions such as `Int64//Int32` are numerical bits representations that may carry applicable UoMs. A denominator is not itself a unit. Conversion routes must remain valid across their typed representation endpoints, without silently introducing overload resolution by return type or a promotion rule.

The fraction plan requires unreduced ordinary arithmetic, explicit same-type canonicalization and fixed storage without special regional allocation/ownership. Its planned constructor/output separator is `//`; line comments use `#`. K-401/K-402 implement the H-256 comment reservation and quantity refactor; fraction implementation remains deferred. Future changes to numeric representations, conversion routing, overload resolution, compound units or related language features must check D-16. Conflicts with its accepted requirements must be discussed before implementing the affected choice; unrelated qualified work may proceed. D-16's open promotion, layout, grammar and signature choices remain open.

### Priority UoM refactor boundary

H-256 requests prompt implementation planning for representation-independent UoM, separately from fraction support. A unit declaration establishes semantic identity without fixing one numerical representation. Value/parameter/result types retain the representation information needed for layout and typed arithmetic. Conversion methods state their accepted inputs and produced outputs; route applicability checks the intermediate representations as well as unit identities. Identity-preserving aliases and receiver-local selected bundles remain unchanged obligations.

Acceptance for this prerequisite should demonstrate one shared unit identity used with multiple supported integer/floating representations, preservation of distinct same-spelled unit identities, typed conversions with differing input/output representations, rejected incompatible routes, source/receiver isolation and preserved per-argument conversion order. No fraction runtime is needed to establish those properties. K-402 records native acceptance of this prerequisite; full fraction execution remains deferred.

H-260 selects independent `unit m;` declarations and quantity annotations such as `f64(m)`, `u64(m)` and `x:f64(m* <- cm <- mm)`. `m(3:UInt64)` associates m's identity with the supplied u64 bits; `scalar` exposes the underlying representation. H-261 selects whole-type lossless widening.

### Quantity types and lossless widening

```text
unit m;
unit cm;
conversion function cm_to_m(x::Float64(cm))::Float64(m) {
  m(scalar(x) / 100.0)
}
function distance(x::Float64(m*))::Float64 { scalar(x) }
```

Units are compile-time identities; quantities combine one identity with a numeric representation. Aliases do not change either component. The first quantity design uses whole-type lossless widening.

For example, every `UInt32` fits in `Float64`, whereas some `UInt32` values lose precision in `Float32`. [Numeric conversion table](../spec/Storage.md#numeric-conversions)

Identity conversions remain valid. Bool is not numeric. The rule concerns every value of a source type, rather than the magnitude of one literal. In particular, Int64/UInt64→Float64 and UInt32→Float32 require explicit conversion. Fraction-specific promotion remains deferred. Floating widening preserves numerical values, signed zeros and infinities, not a promise about NaN payload encodings.

Exact applicable methods take precedence. Otherwise there must be a unique most-specific applicable signature under lossless widening; incomparable candidates reject. Builtin mixed scalar arithmetic chooses the unique least common safe representation: UInt32 with Float32 uses Float64, whereas Int64 with Float64 has none. Quantity operations retain their declared overloads; widening can adapt their arguments while preserving the unit identity. Mutable reference targets are not widened.

Quantity parameter `Float64(m)` permits safe representation widening within m; `Float64(m*)` additionally permits selected unit conversions. Each declared conversion has typed input/output quantities. A route may widen to an input or from an output only under the [specified widening rules](../spec/Storage.md#numeric-conversions); its intermediate representation must remain compatible. Numeric widening is compatibility, not another semantic conversion edge or an extra source of path ambiguity. Direct unit conversion remains preferred, then an explicit unit itinerary, then the existing searched-route/warning policy. Conversions complete before the next argument's effects. No implicit narrowing, ordinary return-type-only overload resolution, runtime unit tag or source-world editing is introduced.

<a id="explicit-numeric-conversion-and-loss-warnings"></a>
### Explicit scalar numeric conversions

For `x : T` between dimensionless builtin fixed-width integer and binary floating types, evaluate `x` once and convert its numerical value to the canonical destination type. Transparent synonyms select the same operation. The written destination determines the result. When either side is a numeric brand, first apply the [nominal conversion rules](#numeric-and-opaque-brands).

| Destination | Result |
| --- | --- |
| Binary floating (`Float32` or `Float64`) | Round directly from the source value to the destination format with IEEE round-to-nearest, ties-to-even. This includes floating narrowing, subnormals, and signed infinity on rounded overflow. Preserve signed floating zeros and infinities. A floating NaN converts to a NaN with no payload guarantee. |
| Signed or unsigned integer | Return the source value exactly if it is finite, integral and within the destination range. Floating negative zero converts to integer zero. Otherwise raise the unchecked `InexactError` at the conversion expression. |

The default compiler accepts possible precision loss in an explicit floating conversion. A tool may offer opt-in precision advice. A plain integer conversion that may fail also compiles under the ordinary exception rules. The compiler may elide a check when it proves the result, or fold an executable constant conversion to the same value or the same located throw. In a context requiring a successful compile-time constant, report the failing conversion at its site. In executable code, a handler can catch even a failure known at compile time. Operand failures take precedence. If argument preparation reaches an inexact integer conversion, subsequent operands and the callee are skipped, and recorded cleanup runs normally. [Numeric conversion failures](ExceptionControl.md#numeric-conversion-failures)

| Observation | Expected result |
| --- | --- |
| Convert the integer values `2^53 + 1` and `2^53 + 3` to `Float64` | Respectively `2^53` and `2^53 + 4`. These are mathematical powers. |
| Convert `2^62 + 2^38 + 1` from `Int64` directly to `Float32` | `2^62 + 2^39`. A detour through binary64 would give the lower neighbor. |
| `(255.0:Float64):UInt8` or `(-0.0:Float64):UInt8` | 255 or 0. |
| `(300:UInt64):UInt8`, `(3.5:Float64):UInt64`, negative one to unsigned, NaN or infinity to integer | Catchable `InexactError` on reaching the expression. |

Compare constant and runtime operands, including rounded overflow and underflow for floating narrowing. Use a reached handler and a later observable argument to check failure order and cleanup. Preserve whole-type losslessness for implicit compatibility and overload resolution. Boolean values, enum decoding, changing units, planned fractions, references and user-defined conversions have separate contracts. This decision specifies the builtin by-value conversions. [Julia numerical conversions](https://docs.julialang.org/en/v1/manual/mathematical-operations/#Numerical-Conversions) · [Julia default rounding](https://docs.julialang.org/en/v1/manual/integers-and-floating-point-numbers/#Rounding-modes)

## The requirement

A machine integer is insufficient to describe the role of an array index. An incoming-set ID, a global slot position, a class-local set position and a neuron ID can share the same representation while addressing different domains. The array must state its accepted index domain. Arithmetic must preserve or deliberately transform that meaning, without requiring callers to erase it to an ordinary integer at every operation.

Related arrays can usefully share a domain: parallel source-ID and weight arrays use the same slot positions; A and B state arrays use the same neuron positions. Sharing a declared domain is a proposal consistent with SoA, not an assumption that every array allocation needs a fresh type. Per-instance brands and dynamic pool/class membership are separate choices.

The requirements have three distinct parts:

1. **Semantic identity:** which domain a value belongs to.
2. **Arithmetic relations:** which operand meanings produce which result meaning.
3. **Value validity:** whether the result fits the representation and is inside this array or class.

A solution to one part does not automatically solve the other two.

<a id="numeric-and-opaque-brands"></a>

### Nominal and opaque brands

```cod
type AstRow =: UInt64
type ExportRow =: UInt64
data Opaque64 =: UInt64
type RawRow = UInt64
```

`AstRow` and `ExportRow` are numeric brands, the [nominal brands](../spec/Storage.md#nominal-and-opaque-brands) of an intrinsic numeric type. Both can use ordinal arithmetic while keeping AST and export rows distinct. The author of `Opaque64` chooses its operations explicitly. The synonym `RawRow` denotes UInt64.

The same distinction applies to immutable text. In `type AsciiBinCode =: String` the programmer can keep display and traversal while supplying case-insensitive equality and a matching hash. In `data SecretText =: String` even display needs an explicit choice. Conversion to either brand preserves the immutable text loan. [Two key types for a scanner](CollectionsAndBuiltinContainers.md#one-spelling-two-key-types)

**A compiler needs several kinds of UUID.** A [method diagnostic](ModuleWorlds.md#identifying-a-method-in-an-error) can identify a family or one contributing method. Each UUID occupies two UInt64 words. Using a synonym for each lets a caller swap the two by mistake. Wrapping each key in its own product adds a field selection and requires separate rendering and equality implementations. The compiler can use [nominal brands of the UUID product](../spec/Storage.md#nominal-brands-of-bits-products).

```cod
using "uuid"
type FamilyId =: UUID
type MethodId =: UUID

func same_family(left:FamilyId, right:FamilyId) -> bool {
    return left == right
}
```

The [uuid selection](../spec/libraries/UUID.md#public-module) supplies the enriched Eq head and its equality operation. Derive `Eq[FamilyId]` with both operands branded. A MethodId cannot fill either position. The derived hash still returns UInt64. A visible explicit equality for the brand takes precedence and must agree with the selected hash. The original `parse_uuid` still returns UUID. A conversion can change its domain after the caller has established what the text denotes.

The public constructor in `make FamilyId(7 -> low, 3 -> high)` preserves both labels and initializes the branded destination directly. Its public fields read back as 3 and 7. Save an independent UUID using `id:UUID`, then edit the writable scratch value's high word. The saved UUID must still have high word 3. A [published identity](CoDIR.md#one-identity-one-effective-definition) needs readonly access even when its backing allows edits.

**Why stop at products?** With two brands of a sum, `make Found { ... }` would have to identify which sum the author is constructing. A destination cannot choose the constructor. Leave sum branding out until a caller motivates a naming rule that works for both construction and matching. A field whose declared type is already a bits sum needs no such choice. A [planned fraction](FixedWidthFractions.md) keeps its own intrinsic numeric contract. A pair of integer fields alone confers no literal, promotion, indexing or arithmetic rules.

**Where the signature comes from.** For `type Row =: UInt64`, subtraction of two rows returns Row while `row.hash()` returns UInt64. Replacing every occurrence of UInt64 would break the Hashable requirement. Rechecking a renderer after replacing every use of its receiver would also require new overloads of private helpers. The [derived method](../spec/Calls.md#methods-of-a-nominal-brand) keeps the declared contract and the body's original bindings. For instance, a String renderer can keep calling a private `write_display(String)` while an unrelated `open(path:String)` still requires an explicit conversion.

A [knowhow implementation](../spec/Calls.md#deriving-knowhow-for-a-nominal-brand) has explicit type positions for the same purpose. Consider a library's own `SameLength[String,String]` that compares byte lengths. Both positions change together. Deriving the mixed pairs as well would make a domain comparable with arbitrary raw text without an author choosing that relation. The [text comparison adapter](../docs/IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types) deliberately gives its second operand a separate type parameter, so a derived comparison still admits a Rune array.

Suppose the library also supplies `SameLength[Code,String]` for `type Code =: String`. Both blocks can yield `SameLength[Code,Code]`. Equally specific distinct candidates are ambiguous at that demand. The library can implement that pair explicitly.

The standard library chooses one meaning for same-type equality by [reducing `CrossEq[T,T]` to `Eq[T]`](../spec/libraries/Ordering.md#relations-between-the-four-heads) before ordinary implementation selection. A mixed-pair implementation therefore cannot compete with the bin author's folded `Eq[Code]`.

**Explicit scalar conversion.** Given `site:AstRow` and `raw:UInt64`, `site:UInt64` extracts the backing value and `raw:AstRow` gives that value the AST row identity. Conversion to or from the exact backing type preserves every bit. For a different builtin numeric type, use the ordinary [scalar conversion](#explicit-scalar-numeric-conversions) between the representations. A direct `site:ExportRow` is a static error, even though both domains use `UInt64`. To deliberately reuse the ordinal, write `(site:UInt64):ExportRow`. A transparent synonym of `UInt64` also denotes the builtin type.

**Inherited arithmetic.** With one distinct numeric brand among the operands, apply the ordinary whole-type promotion rule to their representations. A numeric result at the brand’s backing type carries that brand and follows its overflow rules. Reject builtin arithmetic that would require a wider result. For two `AstRow` operands, both `past - first` and `past + first` produce `AstRow`. To express a count, write `(past - first):UInt64`. Authors who want subtraction to return a count and addition of two positions to reject can declare an opaque `data` brand and define the desired operators. Two distinct numeric brands require an explicitly applicable operator method to participate together.

```cod
type SmallRow =: UInt32

func advance(row:SmallRow, delta:UInt64) -> SmallRow {
    return (row:UInt32 + delta):SmallRow
}

func in_prefix(row:SmallRow, used:UInt64) -> bool {
    return row < used
}
```

With `site:AstRow`, `site + 1:UInt32` produces `AstRow`. With `row:SmallRow`, `row + 1:UInt64` rejects even though the literal value fits in `UInt32`: its written type requires a wider sum. In `advance`, extracting `row:UInt32` lets the addition take place in `UInt64`. A completed sum of 4,294,967,296 raises catchable `InexactError` at the final conversion. In `in_prefix`, the comparison widens losslessly to `UInt64` and produces `bool`.

To give a numeric literal a brand, write its postfix type explicitly, for example `7:AstRow`. This is checked literal typing at the written site. The target's numeric representation must admit the literal. Transparent synonyms retain the identity of their referents. Neither an expected branded type nor a module numeric default can implicitly supply a brand. Apply this at binding, return, overload resolution, array construction (including fills and literal elements) and indexed access. An ordinary subscript on the branded domain accepts `rows[7:AstRow]` and rejects `rows[7]` and `rows[7:ExportRow]`.

Given only `f(AstRow)` and `f(ExportRow)`, `f(7)` has no applicable method and `f(7:AstRow)` selects the first. If the family also contains `f(UInt64)`, `f(7)` selects the builtin formal. `AstRow[7]` requests a branded element but supplies no annotation on the numeral. Write `[7:AstRow]` to infer the branded element type, or `AstRow[7:AstRow]` to spell both. In `[7:AstRow, 8]`, the first annotation cannot brand the second numeral. With an established `site:AstRow`, inherited arithmetic can still take a plain numeric displacement and produce a branded result under its existing representation rules. Already typed conversions and enum decoding keep their own rules. [Literal inference](NumericLiterals.md#overload-resolution-before-literal-typing)

The first compiler workload uses one declared AST-row domain for tables keyed by the same syntax node and a separate domain for published export rows. Check a valid lookup, a swapped site and export row rejected at the call, and a wrong-domain subscript. A correctly branded index still needs the source revision, published-prefix, occupancy and bounds checks required by the lookup. Keep UoM for quantity calculations.

## Independent UoM identity

H-128 confirms that a UoM is a named compile-time entity with its own first-class type identity. It is not a runtime value installed under a symbol, and a symbol is not its representation. Two fresh definitions called `Length` in different modules may identify different UoMs. Selecting one through `using` under a local alias preserves that UoM's identity; it does not create a new unit or merge it with another same-named definition.

The following describes identity, not a selected syntax:

```text
module A defines Length; module B independently defines Length
A.Length != B.Length
local alias L selects A.Length
L == A.Length
```

This gives unit algebra nominal atoms rather than string labels. Aliases can be resolved before arithmetic normalization, so `L / Time` and `A.Length / Time` use the same unit identities. The identity category remains separate from symbolic effects even if the compiler shares source-resolution infrastructure. No runtime unit object or per-value identity field is implied by a first-class compile-time type identity.

Three operations need distinct semantics: selecting an alias of an existing UoM; defining a fresh UoM; and naming a derived expression such as `Length / Time`. A name for a derived expression might be an alias of its normalized algebraic value, while a fresh named UoM with a declared conversion need not be definitionally identical to that expression. H-128 fixes independent identity and aliases, but does not settle derived-definition equality or conversion rules. The distinction must be explicit rather than inferred from a shared spelling or numerical conversion factor.

## UoM definitions, one-shot using and conversion bundles

H-134 specifies two UoM mechanisms: create a fresh definition, or select existing definitions with `using`. Copying and rebinding a UoM definition is not supported; different conversion behavior requires a new definition. H-212 names body redefinition mixin and uses import for identity-preserving selection with extension permission. H-134 still governs one-shot UoM bundles; an extension-only unit import form and its interaction with that bundle rule remain undesigned, and unit-definition mixin is not authorized.

A `using` selection brings the selected UoMs and their associated conversion functions together. It may select only part of a source module. A conversion involving an unselected UoM is not added to the receiving module's available conversion set. Repeated using is not an incremental way to extend that set: select the intended bundle in one declaration. Local aliases preserve selected identities.

For a source exporting `m`, `cm`, `mm` and `km`, selecting `{m, cm, mm}` exposes conversions among the selected units and excludes conversions involving `km`. Selecting just `{m, cm}` cannot make an indirect route through `mm` available to the receiver's automatic search. A source-bound conversion body can still depend on its own implementation helpers; those dependencies do not independently expose more conversion candidates to the caller.

Published aliases of an existing conversion-bundle entry remain selectable. The bundle uses the exported local name, rather than requiring the original declaration spelling to be public. Its input/output identities and selected source implementation context remain attached to the entry. Several aliases of that same entry name one automatic conversion edge; they do not create spurious path ambiguity. A private original spelling is not added alongside an exported alias.

This bounded mechanism selects entries already present in the source bundle. Ordinary using/import of a callable is not itself registration of a new automatic-conversion formula. In particular, an import-adapted callable context does not replace an existing bundle entry merely because it shares the source body. Such a callable can retain its ordinary named-call behavior; broader conversion-extension and registration syntax remains pending. The alias repair does not copy a UoM definition, add omitted-unit edges or reinterpret conversion formulas under the receiving module.

Selecting a unit bundle selects its conversion entries. The names supplied by the bundle have lower priority than explicit local bindings. A local function, global or explicitly selected type name may shadow that name. An explicitly selected callable controls its own using/import extension permission. Name lookup completes before overload resolution. A shadowing function with no matching parameter type does not fall back to the hidden converter. Automatic conversion retains its selected edge independently of ordinary name lookup. Same-spelled converters from distinct unit vocabularies remain separate identities: automatic routes use their typed endpoints, while an ambiguous direct name requires explicit callable selection.

The bounded interpretation is local to the receiving module: each source selection is made once, rather than progressively reopened, and another receiving module may select its own bundle. A second selection from the same source or duplicate selection of an already included UoM is diagnosed. This is declaration composition, not a global prohibition against multiple modules using the same UoM identity. Exact batch spelling is an implementation choice within H-134's identity and selection rules.

Conversion formulas keep their source lexical bindings and remain pure functions. Layout or array data required by an operation must be explicit inputs or valid fixed lexical data; a conversion cannot fetch a hidden dynamic region, access effects or call a procedure. Declared units remain compile-time entities. Scanning and cross-module encounters follow D-10 rather than an implicit exemption for unit declarations.

## Parameter-controlled automatic conversion

H-135 makes acceptance a declaration-site choice. [Unit conversion policies for parameters](../spec/Storage.md#units-and-nominal-scalar-domains).

The star is a parameter conversion policy, not a new UoM identity, a compound unit or a runtime flag on the numeric value. Matching `m` needs no conversion. An actual conversion changes the value through the selected pure formulas; it does not unify source and destination identities. Scalar representation and rounding remain part of those formulas and the numeric contract.

H-136–H-138 establish the selection order:

1. Use a direct applicable conversion when one exists.
2. Otherwise follow the parameter's declared indirect route, when supplied; its steps must be available and form a source-to-target route.
3. With no declared route, discover conversion paths at compile time. Select a unique path automatically.
4. When multiple routes remain unresolved, issue a warning. A compiler option can promote that warning to an error. Warn-and-continue is supported; it is not silently replaced by unconditional rejection.

Warnings should identify the selected route and alternatives so the source can state an intended route. The prototype may use a deterministic fallback for warn-and-continue; the choice must be reported and must not claim different formulas or rounding paths are equivalent. Search must terminate on conversion cycles; revisiting the same UoM does not create an endlessly growing set of useful alternatives. These are implementation requirements for a finite, reviewable compile-time choice, not a runtime conversion registry.

A declaration that names an unavailable or disconnected route needs a direct diagnostic rather than silently ignoring the user's choice. Selection is restricted to the receiving module's conversion bundle; omitted UoMs do not become reachable merely because the compiler scanned their source definitions. Priority resolves the choice before assessing remaining ambiguity; a direct or explicitly chosen valid route is not an unresolved choice among every route in the source library.

### Argument evaluation and automatic conversions

H-148 requires left-to-right argument evaluation with each selected automatic conversion completed before evaluating the next argument. Each original argument is evaluated exactly once. This applies consistently to functions, procedures and overloaded operators, including their parenthesized call spelling.

A conversion function can fail a numeric check; its function context excludes dynamic-effect access. For `consume(source(0:UInt64), { behave @print(99); 1 })`, if the first parameter converts through `target(100:UInt64 / scalar(x))`, division by zero stops execution before `99` is printed. Function syntax does not permit moving a potentially failing conversion past another argument’s effects.

Overload and route selection remain compile-time operations. The compiler can collect the argument types before choosing the method, provided the emitted execution order follows H-148. Exact arguments need no conversion, and the callable body starts only after all arguments and their conversions finish.

Memory access follows D-10: functions may edit explicit writable inputs, and no automatic read-only snapshot spans nested calls or conversions. Borrowed arguments retain their storage provenance. H-201 const bits arguments retain the value evaluated at their argument position; H-202 const non-bits arguments are read-only views whose targets may change through other writable aliases. The prototype's scalar-by-value/reference subset remains recorded separately from the unimplemented qualifier syntax.

<a id="pure-method-dispatch-and-array-integration"></a>

## Resolving pure method overloads and integrating arrays

H-130 uses Julia-style overload resolution by argument type. Conversion permission is independently controlled by H-135's parameter annotation; exact-only parameters remain exact even when conversions are available. Conversion functions retain the function dynamic-context restriction, without implying a read-only snapshot. Operand expressions are evaluated once and conversion insertion must preserve the language's evaluation rules.

Illustrative method shapes, pending the complete numeric/array grammar:

```text
function consume(amount:f64(m)) { ... }
function consume_convertible(amount:f64(m*)) { ... }
function consume_via_cm(amount:f64(m* <- cm <- mm)) { ... }

convert_index(layout::PoolLayout, set::SetIndex, slot::LocalSlot)::GlobalSlot
getindex(a::SlotWeights, i::GlobalSlot)::Weight
getindex(a::NeuronRates, i::NeuronIndex)::Rate
```

The unit annotation supplies the unit identity and acceptance policy; it need not replace independent numeric-representation annotations. A nontrivial layout-dependent mapping can remain an explicit pure function with layout arguments. Automatic search cannot invent unavailable runtime inputs or dynamic resource bindings.

Whole-program compilation can specialize known method choices and conversion paths. The source forms select functions through argument types, not receiver-owned conversion operators. Normal method-definition conflicts remain distinct from H-136's warning about multiple valid conversion routes. No Julia runtime method mutation is implied; H-261 supplies the primitive lossless-widening policy, while the selected using/import extension distinction and mixin redefinition are recorded separately in D-07/D-10. [Julia methods](https://docs.julialang.org/en/v1/manual/methods/), [Julia conversion and promotion](https://docs.julialang.org/en/v1/manual/conversion-and-promotion/)

## Region-root constraints for transfer methods — design scope

H-206/H-208 extends the typed-method requirement to graph transfer: both source and destination structural region requirements participate, named policy roots can carry nominal abstract interfaces, and the selected method receives actual borrowed regions and selected policy objects. This is a dependency of D-14's transfer contract, not an implicit change to UoM conversion routes or their selection scope.

The candidate method key includes both value/access types and both owner/root types. Matching a region requirement and its named policy-object interface preserves concrete field layout, nominal component types and the actual owner instance; it does not convert one region representation into another or imply covariance of writable regional storage. Owner identity must still prove that each supplied region owns its paired object. Same nominal root type alone is not sufficient.

H-209 requires a unique best method independently of declaration order. Among applicable candidates, narrower accepted argument tuples take precedence over broader ones; a nominal constraint narrower on each argument and strictly narrower on at least one dominates its fallback. Incomparable crossed specializations or equivalent distinct applicable signatures cannot be resolved by declaration order. No applicable method or no unique best method is an error. H-210/H-211 supplies nominal abstract-to-abstract <: relationships. Concrete data applicability requires explicit conformance under H-218, with import required to declare on an external ADT and using/import able to obtain an adapter's relations under H-220. Declaring conformance to two unrelated abstractions does not rank one above the other. No structural implication between independent abstract identities is inferred. The complete abstract/generic constraint language remains pending. [Julia method ambiguities](https://docs.julialang.org/en/v1/manual/methods/#Method-Ambiguities) documents the relevant crossed-argument case and order independence.

Type declares abstractions whose methods may be distributed across modules; no Interface body exists. Abstract <: inherits methods nominally; data <: explicitly declares conformance. No matching method set or data structure implicitly grants that relationship. No closed inventory of complete visible bodies is required; demanded method calls still require a visible valid implementation. An abstract type may inherit from multiple abstract parents; a concrete type may also declare several explicit conformances through head-only declarations in different modules. These are distinct mechanisms. A generic method on a selected policy root may retain its nominal bound R <: RootPolicy; that relationship does not make the region product a nominal R or establish mutable-region covariance. Declaration/body and bound syntax are reviewed in [D-07](DomainLanguageDesign.md#abstract-types-and-data-declarations). UoM identities and parameter-enabled conversion routes remain their existing mechanism; the unique-best rule for overload resolution gives no new priority between subtype-applicable and conversion-enabled candidates or change conversion-route warnings into method tie breakers.

A bare conversion call resolves the operation name before considering overloads. An explicit alias with no matching overload reports an error rather than falling back to a hidden implicit name. This leaves UoM conversion paths and their warnings unchanged. Ordinary helpers inside conversions can receive H-227 caller-selected implementations, while compiler operation/intrinsic candidate lookup remains lexical. Distributed abstract methods require visibility and inheritance rules independent of declaration order. Explicitly declared conformance in the module's visible adapter context supplies the relationship used for applicability; inherited candidates no longer need to prove it through circular structural inference.

Known concrete roots on demanded WPO paths permit static specialization; runtime root alternatives still need an explicit discrimination contract. Real owner arguments must be obtained from operand provenance with declared permissions, not ambient @region lookup. Lexical bits storage is not disguised as region ::RT. Full source examples and acceptance obligations are in [D-14](RegionalOwnership.md#root-policy-overloads-and-actual-owner-arguments); the compiler supports explicit-conformance abstract parameter matching and unique-most-specific selection, followed by parameter-enabled UoM conversion where needed. Scalar examples do not settle structural roots, mutable-region covariance or graph transfer.

## Parenthesized operator method names

### Eager arithmetic and fixed operators

See [Operator families and fixed operations](../spec/Source.md#symbolic-tokens-and-operations).

Each of `+`, `-`, `*`, `/` and `%` names its own ordinary overload family. All five use the same overload resolution rules. The selected vocabulary determines grouping. Within the selected family, arity and operand types determine the applicable methods, including typed builtins. Apply the ordinary unique-best and ambiguity rules, callable permissions, and module rules for extension and override. Infix or prefix notation and the corresponding explicit call evaluate each written operand once in the same order. Inside an overload, `default (/)(left, right)` delegates to the preceding view of the slash family on those actuals. The existing numeric methods retain their result types and failure behavior. The reserved `//` fraction constructor has its own design. [Operator delegation](SymbolicDynamicScope.md#delegating-to-the-preceding-operator-family) · [Fraction construction](FixedWidthFractions.md#purpose-and-type-model)

For the package resolver, `root / relative` and `(/)(root, relative)` select the same path-joining method. An integer byte count divided by an integer element width selects numeric division in the same family. Exercise overload resolution for all five spellings, with an effectful operand to observe evaluation order. [Scalar operations](https://github.com/e-wrks/cod-seed/blob/main/design/ScalarValues.md)

Conjunction (`&&`, `and`) and disjunction (`||`, `or`) have fixed control-flow semantics. The left operand decides whether the right runs and which branch facts hold there. Reference identity (`is`, `is not`) has fixed observation semantics. It compares the selected actual owners and target locators, and a test against null supplies presence information on the appropriate branch. These forms admit no overloads. For example, in `offer is not null && offer.nbytes > 0`, a null offer skips the extent read, and a present offer permits it. [Short-circuit control](SymbolicDynamicScope.md#short-circuit-conjunction-and-disjunction) · [Reference identity](RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator)

### Declaring and calling operator methods

H-131 requests operators in parentheses as magic-method names, making operator definitions and overloads concise. Pure numeric/index operations use function methods and resolve overloads by argument type under H-130. H-154/H-155 also permit procedural overloads under the same operation spelling; their bodies may use effects, and a pure caller cannot select them. Parentheses delimit an operation name in a callable declaration, without introducing a CoD symbol, effect binding or separate runtime dispatch mechanism. H-158/H-159 preserve compiler-internal operation representation and current-binding invocation for a selected procedure. Conversion formulas remain pure functions regardless of their spelling.

Illustrative definition syntax, with helper names used only to show the body boundary:

```text
function (+)(i::SlotIndex, step::I64)::SlotIndex {
    shift_index(i, step)
}

function (-)(x::SlotDelta)::SlotDelta {
    negate_delta(x)
}

function (-)(a::SlotIndex, b::SlotIndex)::SlotDelta {
    index_difference(a, b)
}
```

The candidate call relationships are:

```text
i + step  ≡ (+)(i, step)
-x        ≡ (-)(x)
a - b     ≡ (-)(a, b)
```

Unary and binary methods share the parenthesized name and differ by argument count/types. No extra unary-magic spelling is needed. The overload family can express heterogeneous input/result types, including UoM products, rather than requiring every operator to return its operand type. These examples do not independently approve the SlotDelta type or its arithmetic policy.

For an eager operator, infix/prefix notation should resolve to the same method and preserve the same operand evaluation as its explicit call: each operand is evaluated once, and resolving the call cannot reorder, duplicate or discard it. The expression grammar applies the selected vocabulary’s precedence and associativity (planned julia.cod repository) before resolving overloads in `a + b * c`. Parenthesized operator names also work in the existing bootstrap vocabulary.

The one-axis case of [ordinary indexing overload resolution](CollectionsAndBuiltinContainers.md#multidimensional-subscript-overloads) is:

```cod
func ([])(a:const SlotWeights in R, i:SlotIndex) -> Weight ∀[const owner R] {
    return slot_read(a, i)
}
```

Both `a[i]` and `([])(a, i)` supply the same array and typed index to this indexed read method. Under H-197/H-198, functions may modify explicit writable regional inputs; dynamic-context access and procedure calls remain excluded. Operator naming does not change that boundary. Short-circuit control and dynamic binding forms require their own evaluation semantics and cannot simply be rewritten as eager operator calls. Operator naming alone does not override these rules.

Acceptance should cover a declared binary method reached by both spellings, unary/binary arity resolution, heterogeneous UoM results, rejected index-domain combinations and preserved operand evaluation/grouping. Parenthesized eager operator names, equivalent prefix/infix calls and typed intrinsic overloads retain their qualified language scope. Explicit numeric-operation methods can accept a nominal index value without enabling implicit brand erasure or adding an automatic unit-conversion edge. The reference-binding writer `a[i] = value` receives `([]=)(a, value, i)`. Keeping the original array/container and index types permits the same overload resolution by nominal type and the same conversion checks as explicit method calls. A selected procedural write remains forbidden in a pure function. Each additional written axis supplies a further positional argument to the indexing family.

## What the language precedents establish

Haskell `newtype` introduces a distinct type with the representation of its underlying type; wrapping/unwrapping can have no execution overhead. It is stronger than a type synonym. This supplies an identity mechanism, but does not itself specify useful arithmetic between different meanings. [Haskell 2010, §4.2.3](https://www.haskell.org/onlinereport/haskell2010/haskellch4.html)

The standard Haskell `Num` operations use one type for both operands and the result. That is awkward for a multiplication whose inputs and output have three different semantic types. `GeneralizedNewtypeDeriving` can reuse an existing numeric instance, but reproduces its operation family rather than deriving dimensional relationships. This is a limitation of that interface, not a proof that Haskell or newtypes cannot support units; richer classes or libraries can supply another interface. [Haskell numeric classes](https://www.haskell.org/onlinereport/haskell2010/haskellch6.html), [GHC newtype deriving](https://ghc.gitlab.haskell.org/ghc/doc/users_guide/exts/newtype_deriving.html)

F# makes unit expressions part of static typing: addition/subtraction preserve matching units, multiplication/division compose them, and unit expressions normalize algebraically. Unit parameters are erased at runtime. Its distinction between numeric representation and measure parameters is directly relevant to CoD's integer indices and floating-point data. [F# specification, chapter 9](https://fsharp.github.io/fslang-spec/units-of-measure/)

Unit-polymorphic inference has a formal basis beyond ad hoc overload generation. Kennedy's work develops dimension-polymorphic types, inference and dimensional invariance. CoD would still need its own bounded rules for finite-width integer operations, effects and regional values; those results do not establish a CoD implementation. [Programming languages and dimensions](https://www.cl.cam.ac.uk/techreports/UCAM-CL-TR-391.html), [Relational Parametricity and Units of Measure](https://www.microsoft.com/en-us/research/wp-content/uploads/1997/01/relationalparametricityandunitsofmeasure.pdf)

## Comparing the mechanisms

| Concern | Strict wrappers with individually defined operations | UoM arithmetic over nominal base measures |
| --- | --- | --- |
| Distinguish unrelated scalar meanings | Direct: each declaration is a distinct type. | Distinct base measures can prevent interchange; reducing every count to dimensionless would lose this. |
| Infer a new result meaning after multiplication/division | Requires a declared operator relation or an additional generic algebra. | Follows from unit products, quotients and cancellation. |
| Reuse sum, scale and numerical helpers | Requires suitable generic operation constraints, or repeated definitions. | Unit-polymorphic signatures can express common relationships once. |
| Prevent inappropriate operations on opaque IDs | Only explicitly supplied operations need exist. | Unrestricted quantity algebra permits expressions such as ID squared; an index/opaque-role boundary may still be needed. |
| Distinguish positions with different origins | Can use separate declarations and conversion functions. | Equal units alone do not distinguish local/global positions or point/difference roles. |
| Numeric literals and scalar offsets | Requires a literal/construction/overload policy. | Requires a measure-inference policy; a nonzero scalar cannot universally acquire the other operand's unit. |
| Runtime representation | Scalar wrapping can be erased. | Measure annotations can be erased. Neither implies that a real conversion has zero arithmetic cost. |
| Compiler and library work | Simple identity checking; usable generic arithmetic can transfer substantial work to operators/libraries. | Adds normalization and unit constraints; can remove many per-domain arithmetic declarations. |

The attractive UoM route is therefore more than replacing one tag spelling with another. It makes selected arithmetic relationships inferable. Its cost should be compared against the complete usable wrapper/operator system, not against a wrapper that has no arithmetic support.

## Applying units to the actual pool formulas

The following is semantic notation, not selected CoD grammar. `Set` and `Slot` are independently named count measures; they are not silently erased to dimensionless values. A quantity `Quantity{u64, Slot/Set}` has the integer representation of slots per set. Positions and their origins are discussed separately below.

For the pool geometry (planned steady-snn repository):

```text
A, q                  : Count{Set}       # A = q * 2^b
j, e, t, b            : dimensionless integer representations
c0 = 100              : Quantity{Slot/Set}
c1 = 144              : Quantity{Slot/Set}
beta = 2*c0 + c1       : Quantity{Slot/Set}  # numeric value 344
capacity(j)           : Quantity{Slot/Set}
set_prefix(j)         : Count{Set}
slot_prefix(j)        : Count{Slot}
k                     : class-local set displacement, measured in Set
l                     : local slot displacement, measured in Slot

slot_displacement = k * capacity(j) + l
```

UoM derives the result as `Slot`: `Set * (Slot/Set) + Slot`. Substituting a slot count for k produces a different unit and is rejected at the expected result. A wrapper-only solution needs a corresponding operation declaration or conversion helper. The computation still needs the correct class and origin; unit agreement is not that proof.

The prefix formula also type-checks without dropping units:

```text
slot_prefix(j) = beta*A - (((beta - c0*t)*A) >> e)
```

Every summed/subtracted term is a slot count. The shift amount is dimensionless; the shifted quantity retains its measure. Numeric rounding, range and shift validity require their own integer rules.

The inverse formulas reveal a useful boundary. After expressing a position as a coordinate from the appropriate origin:

```text
set_ratio  = (2*A - one_set - set_coordinate) / q
slot_ratio = (beta*A - one_slot - slot_coordinate) / ((beta/8)*q)
```

Both ratios are dimensionless, suitable for the positive-integer `floor_log2` used by the existing exact inverse. Treating q as an untyped scalar, or the numeric factor 344 as dimensionless, would obscure these relationships. The resulting class ordinal still needs its semantic domain and range; a logarithm does not manufacture an array-valid index.

The source-ID array's byte displacement is `slot_displacement * 4 * unit(Byte/Slot)`; the weight array uses `1 * unit(Byte/Slot)`. These have the same byte measure but different array origins. Arithmetic derives the displacement; array selection supplies the correct origin. There is no proposal to store unit tags in either array.

## What UoM alone does not establish

**Position versus displacement.** A local slot coordinate and a global slot coordinate share the Slot measure, but require different origins. A position plus a displacement yields a position, and a difference of positions yields a displacement; ordinary quantity algebra does not distinguish these roles. Affine-space libraries model this explicitly. This is a useful design precedent, not a requirement to introduce a general affine-space framework into CoD. [mp-units affine-space model](https://mpusz.github.io/mp-units/2.3/users_guide/framework_basics/the_affine_space/)

For this workload, a named index domain with a checked coordinate-conversion function may suffice. Whether that domain is a separate strict wrapper, a parameter of an index type or part of a unified scalar type remains open. An origin/domain identity must not be canceled merely because the underlying units match. A/B and parallel SoA arrays can intentionally share a coordinate domain while retaining distinct storage bases.

**Bounds and pool membership.** An index with the right type can still be negative, beyond the end, from another class with a different capacity, or invalid after arithmetic. The first increment need not solve arbitrary dependent proofs. Array access/construction must retain necessary checks unless the compiler proves them, and a class-local position needs its class supplied to the mapping. A brand is not a bounds proof.

**Representation and arithmetic.** u32/u64 and FP32/FP64 are choices independent of units. Overflow, truncation, narrowing and rounding remain observable. Integer division in the inverse formulas is deliberate; unit inference must not silently change it to real division. A type-preserving shift is not permission to wrap on overflow. Physical unit conversions, where requested, may need arithmetic and are not automatically exact.

**Information lost by algebraic cancellation.** Ratios with identical numerator/denominator measures become dimensionless in ordinary UoM. If two such ratios have distinct business roles, those roles require another identity constraint. This is a reason to retain strict types for appropriate values, not to disable useful cancellation everywhere.

## Practical choices to evaluate before implementation

| Topic | Useful candidate | Failure to avoid |
| --- | --- | --- |
| Base identity | H-128: independent named compile-time UoMs with first-class type identities; local aliases preserve identity, and symbols do not represent units. | Same spelling or representation merges unrelated domains. |
| Arithmetic | Initial named-unit methods and pure coordinate conversions; compound product/quotient normalization belongs to the H-132 roadmap. | Hand-written overloads for every routinely derivable product, or implicit reinterpretation of an index. |
| Literals | Distinguish scalar factors, measured constants and offsets; evaluate narrowly scoped inference for zero/step literals. | Allowing every bare number or numeric variable to acquire arbitrary units to make an expression type-check. |
| `index + scalar` | A deliberately defined ordinal-shift operation or contextual offset construction. | Quietly weakening the same-unit addition rule for all quantities. |
| Generics | Unit parameters for operations with an actual reusable relation, such as sums and scaling. | Reproducing Haskell's entire numeric hierarchy or adding a general theorem solver without a workload. |
| Non-arithmetic operations | Require explicit semantics for bit masks, ordinal extraction and logarithms; preserve measures where meaningful. | Automatically inheriting all integer operations on every index type. |
| ABI / storage | Erase compile-time units/brands; keep scalar widths and checked conversions explicit. | Runtime wrappers, extra SoA fields or an implicit serialization contract. |

Haskell's distinctions among nominal, representational and phantom parameter roles illustrate why generic containers must not silently allow semantic relabeling merely because layouts match. CoD needs the relevant invariant; it need not reproduce GHC's complete role system or coercion API. [GHC roles](https://ghc.gitlab.haskell.org/ghc/doc/users_guide/exts/roles.html)

## Working assessment and acceptance cases

UoM has a concrete advantage for the pool's count/stride/offset arithmetic and generic numeric helpers. H-128/H-130/H-134–H-138 establish independent UoM identities, one-shot using, overload resolution for pure methods and parameter-controlled conversion paths as local design requirements. A promising candidate is **nominal base identities plus UoM arithmetic, with explicit index-domain conversions where origins or opaque roles matter**. This is an agent assessment for discussion, not a confirmed replacement for strict brands or an instruction to implement three independent type frameworks. The algebraic/equivalence and index-conversion details remain under discussion; the confirmed local UoM requirements do not need reconfirmation.

The full comparison/acceptance catalog below covers both the initial increment and the compound-UoM roadmap. Automatic dimensional inference and unit-polymorphic cases are deferred by H-132; the initial implementation uses explicit named-unit methods. Compare the source and inferred types for:

1. A pure function computing class capacity and returning a structured index conversion result.
2. A set displacement multiplied by slots-per-set, and an intentionally swapped Slot/Set operand.
3. Shared A/B neuron indices and shared source-ID/weight slot indices; a neuron/slot mix must fail.
4. Local-to-global conversion, including a local index from the wrong class or pool.
5. A unit-polymorphic sum, scalar scaling, and a dimension-changing product.
6. Zero, nonzero literals and runtime scalar offsets without implicit loss of domain identity.
7. Correctly typed out-of-range values, direct floating rounding, caught inexact integer conversions, ordinary overflow and positive-integer inverse arguments. Check the first failure and its cleanup under the applicable operation.
8. Representation inspection showing no per-element tag or wrapper allocation; actual conversion instructions remain visible.

The bounded implementation increment uses the confirmed call, using and conversion rules. Compound-UoM algebra remains planned for later and is not a prerequisite.

## Implementation availability

See [scalar context, representation and conversion](https://github.com/e-wrks/cod-seed/blob/main/design/ScalarValues.md)
for the implementation and its limits.

[Named quantities and numeric compatibility](NamedQuantitiesAndNumericCompatibility.md) owns the pending bounded contract review. Unit conversion, generic inference, compound algebra, regional array integration and D-16 fraction behavior retain their separate authority and acceptance requirements.
