# CoD symbols, dynamic scope and callable kinds

Design revision: 321 · Recorded: 2026-12-09 · Phase: language/application co-design.


## Ordinary storage and checked nullable access

H-309–H-315 distinguishes direct val bits, initialization-checked ref targets and nullable ptr targets. [D-14](RegionalOwnership.md#ref-and-ptr-declaration-direction) owns field storage, local lifetimes and H-417's unique static owner requirement and H-418/H-419's declaration-side or literal-side null owner, with here/named-owner qualification and no outer syntax. [D-17](ExceptionControl.md#checked-nullpointerexception) owns checked NPE: local handling or immediate func/proc throws, with mandatory handling at module top level. Symbolic procedure signatures retain this contract; neither perform captures nor behave's current bindings erase it. H-440 uses p is null for the null test; null remains reserved, and the final comparison does not dereference its pointer operand. H-439 selects the fixed is identity operation through [D-28 identity contract](RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator). Syntax/checker migration is not claimed by existing native evidence.

These ordinary storage declarations do not replace the flat typed TLS slots. Effect-only writes, capture, shadow restoration, selected actual owners and non-extractable resources retain their contracts. Val parameters copy supported bits into callee-local storage, while external references retain explicit owners. New source acceptance is recorded with the current validation; earlier native evidence retains its source/compiler scope.

## Symbolic storage and regional provenance

Dynamic symbolic variables have their own storage and rebinding contract (H-277–H-281/H-482). Binding mode is independent of whether the target type is bits. [Symbolic storage and permitted installations](../spec/Calls.md#symbolic-storage-categories).

Symbolic binding writes require `effect`: `effect @x = rhs` performs rebinding, while `effect @x <- rhs` installs the independently prepared bits, owned resource, or callable selection according to the declared symbol kind. Bare `@x = rhs` and bare `@x <- rhs` cannot write a symbolic binding. The proposed object-content transfer form is distinguished below. Both forms have scoped validity: an effect saves the preceding binding and restores it when its scope ends. For bits, the saved state is the preceding bits value; for an object reference, it is the preceding reference and its provenance. Edits to referenced regional contents are not undone by restoration. Every effect expression has type `void` (H-288). A following explicit symbolic read obtains the current binding; an effect cannot supply a value argument or form an assignment chain.

The object-reference rebinding form does not take ownership away from the supporting region symbol. A fresh whole-region resource still uses consuming transfer under the existing no-extraction rule. H-281 requires `<-` for independent TLS bits payloads and `=` for reference rebinding. H-482 applies the latter to explicit ref/ptr symbols even when their target type is bits. `effect @bits = rhs` is rejected; it cannot introduce a pointer to RHS lexical storage. An object-reference binding is not a bits-valued symbol merely because its native address occupies bits. Whole-region borrowing/replay and regional graph transfer retain separate interfaces. Neither syntax admits an implicit graph copy or extraction from an existing region symbol.

The same symbolic identity may select different permitted targets and actual owners over time. This is an explicit exception to initialization-fixed owners for ordinary `ptr` variables. It changes a TLS reference, not a pointer field stored in either regional graph; same-owner stored-edge rules and zero-cost relocation remain intact. The region-selector and existing shared-region forms require their declared regional resource. H-561's explicit owner-parameter form instead admits a proved ordinary regional or lexical owner. Neither form implicitly installs an owning resource or transfers its ownership.

The compiler must preserve the reference's actual region association through branches, capture and restoration, and reject a use that can outlive its supporting resource. Equal root types or equal symbol spellings do not prove equal region instances. Rebinding or shadowing a region symbol does not retarget existing references: a hidden owner remains alive under H-180, and an old reference still denotes its original region. Neither the Actor's lifetime nor its dedicated OS thread's TLS can extend that region's lifetime.

Procedure capture retains bits values or the selected regional reference with its lifetime dependency. Perform replays those captured values; behave uses current bindings. Capturing an object reference does not own the region or copy its graph. Detailed capture/escape lowering must prove this lifetime condition; the earlier proposal to exclude every interior reference is not an accepted restriction on all symbolic bindings. Functions still cannot read or write symbolic bindings.

Bounded acceptance must demonstrate independent TLS bits payloads, bits/reference restoration, one object symbol rebound between two live symbol-backed regions, and a captured reference retaining its original region. H-561 additionally admits proved ordinary-owner backing through the owner-parameter form; references that escape their actual owner lifetime must reject, including through branches/captures. No runtime borrow registry, RTTI, extra per-object ownership or fraction representation is selected. Fixed-width fraction bits, when implemented, retain their declared representation; this rule chooses no new promotion or alignment policy.

### Calling a function-valued symbol

`func symbol @score()->u64` and `symbol @score:func()->u64` declare the same kind of symbol. The bare name `score` denotes its nominal identity. In procedural code, `effect @score <- chosen` evaluates the right-hand side under the declared function contract and installs the selected function for this dynamic scope. Reassigning the source holder leaves the installed selection intact. A failed preparation preserves the previous binding. Normal exit and unwinding both restore it. Function selection uses the ordinary capture-free callable contract and retains its typed interface. [Function-value preparation](CallableViewsAndCaptures.md#definition-mentions-and-runtime-view-construction)

```cod
func symbol @score()->u64;
func seven()->u64 { 7u64 }
func nine()->u64 { 9u64 }

proc trial()->u64 {
    func chosen = seven;
    effect @score <- chosen;
    chosen <- nine;
    {{
        effect @score <- chosen;
        assert @score() == 9u64
    }}
    return @score()
}
```

`trial()` returns seven. The preferred `@score(args)` and the ordinary value call `(@score)(args)` both read the installed function once before preparing the arguments. The read requires an available binding and permission to access dynamic effects. An ordinary function can receive the selected function as an explicit argument and call it. `perform` and `behave` reject a function-valued symbol at the call site, including when checking the type of the call.

Resolve the symbol’s declared kind before choosing the meaning of `@score(args)`. For a **procedure symbol**, that spelling calls the lexically selected family with current bindings. It needs an applicable method and requires no installation for its own callee. `perform @score(args)` and `behave @score(args)` require an installed procedure handler and select its captured or the current bindings, respectively. For a **function-valued symbol**, direct invocation always requires its installed function. Availability of an installation never changes the meaning of the direct spelling. [Procedure call and installation examples](#lexical-selection-installation-and-invocation)

### Installing a functor value

The declaration determines which value an installation must supply. In the following examples `rule` designates a stored receiver with a compatible `func` call operator and a live owner with allocation permission. Each commented line is a separate rejected installation.

```cod
func symbol @plain(x:u64)->u64;
symbol @adjust:func(u64)->u64 in O where [owner O];

func identity(x:u64)->u64 { x }

effect @plain <- identity;
effect @adjust <- rule;
# effect @plain <- rule
# effect @adjust <- identity
```

The unqualified symbol accepts a **function value**. The owner-qualified symbol accepts a **functor value**. A capture-free literal such as `func(x) { x }` is a function value even inside a scope with allocation permission. Matching a functor value requires its own selected receiver and actual owner. An installation selects the receiver once. The installer must prove it remains live wherever this binding can be used, including any saved handler replay, suspension under an inner installation and restoration on unwind. A failed preparation leaves the preceding binding intact.

`func val xxx: (u64)->u64 in O <- @adjust` receives the selected functor value and its owner together. A later dynamic installation cannot redirect `xxx` or its `O`. Every later use must fit the proven lifetime. `make … in O` requires allocation permission on that actual owner. A `const owner O` permits borrowing without allocation. The callable holder itself has lexical storage. Direct `@adjust(x)` invokes the installed functor value in procedural context. `perform` selects a procedure symbol. `behave` also admits a [bottom-returning here symbol](../spec/Calls.md#bottom-returning-here-symbols). [Owner constness and allocation](RegionalOwnership.md#owner-constness-and-allocation) · [Callable terminology](CallableStorageAndHereAccess.md#function-value-and-functor-value)

### Declaring a bits value symbol

`val` is an explicit prefix on a `symbol` declaration. When `T` resolves to a bits type, `symbol @x:T` abbreviates `val symbol @x:T`. Replacing the declaration in place preserves the typed symbol identity, value category and every use of its binding. A declaration supplies the identity and type. Execution of `effect @x <- rhs` supplies the value. An ordinary procedural read observes the current scoped binding. For an installed handler that reads it, `perform` replays the captured bits and `behave` observes the bits current at invocation.

See [Explicit and shorthand symbol declarations](../spec/Calls.md#symbol-declarations-and-installations).

For the second row, `PublishedBits.cod` declares `export enum Verdict:u8 { Pending = 0u8, Approved = 1u8 }`. The type name/identity alias `Approval` retains that enum’s defining identity and bits classification. With either declaration the following consumer prints 0, 1, then 0.

```cod
using "./PublishedBits.cod" { Verdict as Approval {..} }
using symbol "std:io" @print;
val symbol @verdict:Approval;
symbol @read:proc()->u64;
proc @read() -> u64 {
    return if (@verdict == (Approved:Approval)) { 1u64 } else { 0u64 }
}
effect @verdict <- (Pending:Approval);
effect proc @read;
{{
    effect @verdict <- (Approved:Approval);
    behave @print(perform @read());
    behave @print(behave @read())
}};
behave @print(behave @read());
```

For a non-bits `T`, the abbreviation rule does not apply. The explicit `ref symbol`, `ptr symbol` and `region symbol` categories in the storage table retain their target, owner, nullability and lifetime rules.

Run the following program twice, changing only the first declaration to the other spelling in the table. The same handler remains installed across the inner value binding. The catch is outside the scope that installed 30.

```cod
val symbol @level:u64;
using "std:exceptions" Exception;
data ProbeExit <: Exception { code:u64 }
symbol @read:proc() -> u64;
proc @read() -> u64 { return @level }

proc check() -> void {
    val source <- 10u64;
    effect @level <- source;
    source <- 99u64;
    assert @level == 10u64;
    effect proc @read;
    {{
        effect @level <- 20u64;
        assert (perform @read()) == 10u64;
        assert (behave @read()) == 20u64
    }};
    assert @level == 10u64;
    val inner <- 0u64;
    val restored <- 0u64;
    try {{
        effect @level <- 30u64;
        inner <- @level;
        throw ProbeExit { code <- 1u64 }
    }} catch (error:const ProbeExit) {
        (restored <- @level):void
    };
    assert inner == 30u64;
    assert restored == 10u64;
    return
}
check();
```

The reference control binds two writable `u64` cells. The inner write survives scope exit in `second`. The next write reaches the restored target, `first`.

```cod
ref symbol @cell:u64 in O where [owner O];
proc check_reference() -> void {
    val first <- 10u64;
    val second <- 20u64;
    effect @cell = first;
    {{
        effect @cell = second;
        @cell <- 21u64;
    }};
    @cell <- 11u64;
    assert first == 11u64;
    assert second == 21u64;
    return
}
check_reference();
```

Seed and booter implementation coverage (planned `e-wrks/cod-seed`)

### Explicit ref and ptr symbols backed by a region symbol

H-482 selects these declaration forms. See trusted seed translation coverage (planned `e-wrks/cod-seed`) for the supported subset.

```cod
region symbol @arena:State;
ref symbol @bias:u64 in @arena;
ptr symbol @optional:u64 in @arena;
```

The owner-symbol identity is resolved in the declaration's lexical context. Its currently installed region supplies the actual owner for a new reference effect. A declaration supplies no effect value, implicit region installation or default null. For the same payload type, `val symbol @bias:u64` and its shorthand `symbol @bias:u64` both declare an independent bits value. The explicit `ref` above selects the borrowed target category.

`effect @bias = rhs` requires an initialized non-null target with compatible type/access and the actual owner selected through @arena for that installation. `effect @optional = rhs` additionally admits null. `effect @optional = null` obtains owner context from the declaration and the installed region; a qualified null must agree with it. Null remains associated with that owner and does not waive resource availability/lifetime requirements. A non-null proof can admit a ptr source for ref under ordinary rules; nullable dereference and proof invalidation retain their existing behavior.

Installing a reference is distinct from writing its target. `effect @bias <- 7u64` does not initialize a reference effect with independent TLS bits, and bare `@bias = rhs` cannot rebind TLS. Through a writable installed reference, `@bias <- 7u64` follows ordinary admitted target-transfer rules; such a regional write is not undone by effect restoration. Scalar reads/copies retain the ordinary value-receiving rules. Readonly access cannot be upgraded by rebinding, capture, replay or the region symbol's own permissions.

The selected association is **per installed effect**, not a requirement to agree continuously with the visible @arena binding. Later shadowing can hide R1 with R2 without retargeting a reference already installed into R1. The original owning effect, its actual owner identity and the selected target remain the basis of access. Removing the shadow restores preceding bindings with their original owners; it never interprets an old locator relative to a newly visible region.

```cod
# Design sketch: State has a bits field bias.
effect @arena <- make region State { bias <- 10u64; };
effect @bias = @arena.bias;       # Borrow R1's scalar target.
{{
    effect @arena <- make region State { bias <- 20u64; };
    val old <- @bias;                  # 10: R1 is hidden but alive.
    effect @bias = @arena.bias;   # New reference effect selects R2.
    val current <- @bias;              # 20.
}};
val restored <- @bias;                 # 10: preceding R1 binding restored.
```

Effect evaluation retains the existing preparation/publication boundary: evaluate RHS expressions once, left-to-right; establish each new installation's type/access, actual-owner and lifetime requirements; then publish the group together. Resolve the declared owner symbol's actual region in the effective context at this installation boundary. A pending group member is not visible to another RHS. Explicit RHS effects/mutations keep their ordinary semantics; failure installs none of the pending reference bindings and promises no allocation or mutation rollback. This rule adds no syntax or simultaneous-publication contract for a mixed owning-region/reference group; install the region before installing its interior references.

Capturing @bias retains its selected target and actual-owner association, rather than copying the scalar payload or retaining a mutable TLS slot. A later write to that regional scalar remains observable through the captured reference. Rebinding @bias or shadowing @arena does not change the saved reference. Capturing this reference alone does not implicitly capture/replay @arena: owner-resolution evidence and lifetime dependencies are not a replacement symbolic binding. perform may replay an R1 reference while the caller's @arena denotes R2, provided R1's owning effect is still live and all separately declared group constraints hold. behave uses the current reference binding. H-481's fresh-definition-view versus stored-value-copy rule remains unchanged.

Two independent ref/ptr symbol declarations naming @arena can select different actual owners at different installations. The annotation alone does not impose equality between all their effective bindings. H-284–H-286's explicit shared-owner relation remains a separate constraint: incompatible partial rebinding/replay rejects, and touch explicitly adds companion capture dependencies. These declarations neither weaken those groups nor silently create new ones.

The compiler must prove validity through active and saved restoration bindings, branches, calls, aliases, captured/returned callable values and deferred work. A hidden original owner remains valid until its owning effect ends; a reference, capture or restored binding cannot keep it alive afterward. Missing or unproved owner evidence rejects. Reading a reference while its owner symbol is shadowed needs the retained actual owner, not a fresh lookup. A body that installs a new reference effect therefore has a dependency on the declared owner-symbol binding even when that selector appears only in the declaration; reading an existing reference needs only its retained actual-owner evidence. New installation still requires the declared region-symbol resource; an ordinary lexical owner or merely live local region is insufficient. Shared runtime owner information may serve multiple references without redundant per-reference owner records, provided each target is resolved using its own actual owner and locator.

Acceptance covers regional scalar and object targets, unchanged plain TLS scalar copies, ref/ptr nullability, same-owner installation, R1/R2 shadows and restoration, copied reference captures observing target mutation, replay with a hidden live owner, independent selectors versus shared-owner groups, readonly rejection, RHS failure and escaped-lifetime rejection. No refcount, borrow registry, permanent pointer encoding or complete compiler implementation is selected. The owner-parameter section separately admits ordinary lexical owners; they cannot satisfy this form's region-selector constraint by themselves.

### Lexical borrows and symbolic declaration boundaries

H-555 permits an explicit `in O` lexical-owner borrow when it cannot outlive O, including through a callable view. This is independent of the regional symbol form above: a live lexical owner does not implicitly satisfy an `in @arena` declaration or create a regional resource. D-18 owns ordinary references and explicit place-alias captures; all transitive views and deferred uses must retain their actual owner dependencies. No implicit slot sharing, TLS-cell capture or owner extension follows.

Module symbol identities remain static; H-113's exclusion of lexical symbolic variable declarations is unchanged. The owner-parameter form below supplies a declaration-level owner binder, with installation-specific actual-owner evidence, rather than creating a lexical symbol identity. H-561 confirms this extension and staged acceptance; detailed proof algorithms and native representation remain separate. The compiler must reject unproved installations/restorations rather than fabricate a module-visible owner, silently promote a local slot or restore an expired binding. H-482's region-selector form keeps its installation-time owner constraint.

### Borrowing a parser context

The [manifest grammar](https://github.com/e-wrks/cod-seed/blob/42e65aef05a26a0fd9f1d69b75375d1f04a6dcca/workloads/level-3/transfer-manifest/authoring/reject/Rules.cod) passes four inputs to its rules. Bytes and the line index belong to the same source. The session and diagnostic share the owner in which the reader builds expectations. A nested parse needs all four together. Installing four independent symbols would let a caller accidentally replace just the bytes and retain the outer line index.

The [lexical record](../spec/Storage.md#lexical-records) groups the slots and expresses those relationships once. The [view symbol](../spec/Calls.md#borrowing-a-lexical-record) lets a rule borrow the current group through a call. These excerpts adapt the [explicit runner](https://github.com/e-wrks/cod-seed/blob/42e65aef05a26a0fd9f1d69b75375d1f04a6dcca/workloads/level-3/transfer-manifest/authoring/reject/InlineFrame.cod) to the working specification.

```cod
view Parser[owner S, owner P] {
    const ref source:const SourceBytes in S,
    const ref lines:const SourceLines in S,
    const ref run:ParseSession in P,
    const ref issue:Diagnostic in P,
}

view symbol @parser:Parser[S,P] where [const owner S, owner P]
here symbol @reject() -> ⊥

func parser(source:const SourceBytes in S, lines:const SourceLines in S,
    ref run:ParseSession in P, issue:Diagnostic in P)
    -> Parser[S,P] where [const owner S, const owner P] {
    return { source -> source, lines -> lines, run -> run, issue -> issue }
}

proc entered(limit:UInt64, source:const SourceBytes in S, lines:const SourceLines in S,
    ref run:ParseSession in P, issue:Diagnostic in P, result:InlineFrame in N)
    -> bool where [const owner S, owner P, const owner N] {
    view p := parser(source, lines, run, issue)
    effect @parser = p
    effect @reject = () => { return false }
    note(limit, result)
    return true
}
```

The function `parser` needs only the loans. The runner supplies [allocation authority](../spec/Storage.md#owner-qualified-construction) in P at installation. The binding of `run` is fixed and its target is writable. The rule can therefore request an expectation in P. A caller restricted to `const owner P` could still form the record but could not install this symbol.

```cod
proc note(limit:UInt64, result:InlineFrame in N) -> void where [const owner N] {
    named(result.name, "note", "note name")
    val size <- decimal(limit, "note length", "note exceeds 3 bytes")
    skip_manifest_space(@parser.source, @parser.run)
    expect(":")
    payload(result.payload, size, "note byte")
}

proc decimal(limit:UInt64, name:const String in L, overflow:const String in M)
    -> UInt64 where [const owner L, const owner M] {
    val value <- 0:UInt64
    if (!read_bounded_decimal_with_hint(@parser.run, @parser.source, @parser.issue,
        value, limit, name, overflow, name)) {
        behave @reject()
    }
    return value
}
```

Here `named`, `expect` and `payload` use the same projections as `decimal` to call the explicit primitives. The caller keeps the draft in N and publishes it only on success. A child that must observe a rejection can shadow [`@reject`](../spec/Calls.md#bottom-returning-here-symbols) alone while sharing the session. A reentrant reader installs its own parser. If the inner reader fails on `4x`, it reports the failure against its own bytes and diagnostic. On return the outer reader of `2` resumes with its original session and hints. Restoration also runs during exception unwinding. Any edits made through an independent path to the outer slots remain visible.

### Owner-parameter reference symbols and implementation cost

H-561 confirms the owner-parameter source form and staged sound acceptance after H-560's cost review. A first implementation may accept common proved cases and reject unproved ones explicitly. The comparison below identifies shared work and incremental cost; it is not a claim that either reference-symbol form is implemented or that its complete proof/physical value path is qualified.

```cod
ref symbol @current:u64 in S where [owner S];

proc bump() {
    @current <- @current + 1u64
}

proc increment(ref n:u64 in O) where [owner O] {
    effect @current = n;
    bump()
}

proc run() -> u64 {
    val n <- 0u64;
    increment(n);
    return n;  # 1; increment's effect was restored before it returned.
}
```

Both `bump` and `increment` infer void and finish naturally. The transfer in `bump` writes the target once and discards its readonly view. Finishing `increment` restores the previous binding before `run` reads `n`.

The symbol identity is module-declared. S is a declaration-scoped owner parameter, instantiated from the single proved actual owner of the RHS at each installation. It is not a global owner, a newly allocated region, a new symbol or an ambient owner value visible in every procedure. A lexical target and an ordinarily held regional target can both supply that owner. No owning-region symbol needs to be installed first. The existing `in @arena` form adds an installation-time owner-selector constraint; the owner-parameter form omits that constraint, without weakening reference validity.

An installation borrows the selected target; it does not retain n's reference-binding slot. Target writes remain visible to other references to that target: runtime target aliasing. Explicit `var a -> slot` retains its separate declared place-alias meaning, and symbol selection retains name/identity aliasing. Symbol identity, target identity, actual owner and current physical address remain distinct.

The required invariants are the existing ones, applied to the selected actual owner:

- Each installation has one statically established owner association. Different calls or nested shadows may instantiate S differently; that does not authorize a single reference with an unresolved set of possible owners. Separate declarations spelling S do not acquire an owner-equality constraint. Recursive activations remain distinct unless their actual owners are proved equal; sharing resolution information by the spelling S would be incorrect.
- Active bindings, hidden saved bindings, captured views and deferred uses must all stay within that owner's logical lifetime. Scope restoration restores the original target/owner association. Neither temporary shadowing nor copying a view erases the dependency.
- Dereference uses the selected actual owner and locator, including the current lexical backing base when that backing can grow. Stack/register allocation, stable-address optimization and shared owner-resolution information remain available under D-28; no pointer ABI or mandatory per-reference owner allocation is selected.
- Ref/ptr nullability, initialized-target requirements and access permissions remain unchanged. The corresponding `ptr symbol @optional:u64 in S where [owner S];` can receive `null in here` or a suitably named owner. Bare null supplies no evidence for a fresh unconstrained S; it must not acquire an owner from a previous installation or a later first non-null assignment. An independently established contextual owner may still supply ordinary null typing.
- Type-only inspection may use the declared reference/owner contract without reading a TLS binding; declaration alone supplies no installed actual owner. An owner binder does not grant owning access, a region root or lifetime extension. Ordinary owner-parameter permission inference still applies when a selected reference is passed to another callable. Functions remain unable to access dynamic bindings.
- RHS preparation, failure, publication and restoration follow H-482. Saved owner information is restored on every completion path, before its own dependencies end; proof cannot repair an invalid program by reordering observable user cleanup. Target mutations and allocations performed by an RHS are not rolled back.

Nested full scopes may bind `@current` to their own writable locals. The same named procedure reads the active target in either scope. Restoration reinstates the preceding target and its actual owner.

```cod
proc read_current() -> u64 { return @current }

proc read_local() -> u64 {
    val n <- 7u64
    effect @current = n
    return read_current()
}
```

A helper returning a reference to its caller’s target must preserve that target’s actual owner and access in its result contract. Returning the procedure name itself rejects under the [callable value rules](CallableStorageAndHereAccess.md#callable-value-kinds).

#### Cost comparison and source evidence

The comparison is against **complete H-482 reference symbols**, including hidden owners and captured replay, not just the existing bits-valued TLS implementation. The latter cannot already implement either reference-symbol form.

| Work | Required by the region-symbol-backed baseline | Increment for the owner-parameter form |
| --- | --- | --- |
| Declaration and typing | Explicit ref/ptr mode, target/access/null contract and owner-selector identity. | Parse an owner binder without a required region-root type; obtain its actual owner from RHS evidence. Small, localized addition. |
| Effect checking and summaries | Track selected targets and actual owners through installation, demanded calls, saved bindings and restoration. Current symbol-presence facts alone are insufficient. | Admit ordinary regional and lexical owner sources, substitute them through the same summaries and check their validity. Moderate extension; no new analysis category is apparent. |
| Native transport | Carry enough target/owner-resolution information through TLS, saved bindings and captured contexts; a stale raw address cannot stand in for the H-482 owner contract. | Use the already required generic owner resolver for lexical as well as regional storage. No separate ownership manager is justified. |
| Captures and lifetime proof | Retain the original owner under owner-symbol shadowing, copying and replay; reject use after its owning effect ends. | Lexical scope exit and ordinary regional ownership consumption become additional invalidation boundaries. This shares D-18/D-28's ordinary borrowed-view work. |
| Precision and validation | Check branches, calls, cleanup, hidden restoration and independent/grouped owner relationships. | Add lexical nesting, recursive activations, growth and non-symbol-backed region cases. The test matrix grows; no constant-factor or schedule estimate is established. |

The current compiler separates proof owner identities from executable owner handles (`EvidenceOwner` in lang_checked.hh (planned `e-wrks/cod-seed`)), and `CheckedFrame::owners` already transports one owner identity per input-bound owner rather than duplicating it for every target. These are reusable foundations, not proof that reference symbols are implemented. `CheckedSymbol` and the dynamic-symbol checker currently cover supported bits/complete-callable payloads and binding availability; `register_module` explicitly rejects `symbol_owner` contracts. lang_syntax.hh (planned `e-wrks/cod-seed`)'s `SymbolOwner` requires a region root and its parser recognizes the grouped region form, so merely lifting a rejection is insufficient.

lang_llvm.hh (planned `e-wrks/cod-seed`)'s native-call owner transport, saved `perform` bindings and callable-image construction supply relevant integration points. Their current scalar/image paths need checked target/owner provenance before they can transport arbitrary borrowed symbols. No cost conclusion here assumes that copying an image header copies ownership correctly, or that an address remains valid after lexical backing growth. Compiler implementation evidence is read-only inspection at `44bc1765be05f255e576cccce0f5ec4a2209546e`; this is a qualitative architectural assessment, not measured implementation effort or a native acceptance report.

The mainline developer independently reviewed these paths and reached the same bounded conclusion: no inherent source-semantic blocker or separate backend is apparent; the extra form can reuse the owner-bearing installation architecture required by H-482. That review also identifies the current native `owner_identity` gap for an external owner without input-bound actual context. A reference symbol must provide an installed/captured actual-owner source; merely removing that diagnostic would not implement the contract. This consultation is engineering evidence, not human design confirmation or implementation approval.

The difficult total work is therefore the outstanding reference-symbol and borrowed-view support. Requiring a region symbol does not remove its hard hidden-owner, replay and cleanup obligations. Adding an owner parameter is not cost-free, but no separate closure, garbage collector, runtime borrow registry, retained lexical frame or graph-copy subsystem is needed. Restricting ordinary source usage to region symbols would save some cases, not eliminate the core machinery.

#### Bounded implementation profile and remaining review

A first implementation should accept direct lexical and ordinary regional targets, synchronous procedure calls, nested shadow/restoration, ordinary target mutation and normal/exceptional exits whenever existing owner evidence proves them. Keep the same language model for captured replay; implement that acceptance when the corresponding D-18 owner-dependency proof and native carrier are available. Missing precision should produce a specific unsupported/unproved-owner diagnostic, not silently capture an owning region, extend a lifetime or reinterpret a reference as a copied scalar.

Conservatively reject unresolved owner joins, unknown transitive escapes, invalid restoration, consuming/replacing a region while an active/saved/captured binding still requires its owner, cross-context transport without a lifetime contract and reference results whose owner cannot be retained in their contract. Generalize the existing finite summaries only where needed for accepted programs. This is staged compiler coverage, not a permanent language ban on every returned view or an excuse to accept a case without proof.

The confirmed single-symbol scope does not choose combined multi-symbol generic-owner grammar, new source annotations for higher-order escape summaries, a runtime carrier/ABI, thread migration or persistent captured lexical storage. H-284–H-286 govern shared-region declarations. A [mixed installation](#mixed-value-and-reference-effects) uses the declared owner constraints of its entries. Repeating an owner-parameter spelling in independent declarations establishes no shared-region constraint. The source form and staged acceptance are confirmed by H-561; exact proof algorithms, physical transport and the complete value path remain pending-human. D-16 fraction payloads retain fixed bits representation and validity invariants; the proposal changes neither numerical promotion nor regional graph transfer.

### Shared-region symbol declarations

H-284/H-287 extends owner annotations to a set of symbolic object references:

```text
symbol @o1:T1 in r, @o2:T2 in r
  where [region r:RT];

effect @o1 = xxx, @o2 = yyy;
```

The shared r constrains the referenced objects to one actual region instance whose root satisfies RT. It does not merely require equal root types, nor require T1 and T2 to be equal. A concrete root constraint and an abstract root-policy constraint follow the same type identity, explicit visible conformance and concrete-dispatch rules as region owner parameters. Regional lifetime, access permission and region-symbol backing still apply independently. Inferring r does not install a new region resource or transfer ownership.

This existing form concerns non-bits object-reference symbols. H-482 separately admits explicitly reference-marked scalar symbols; the exact combined spelling with this group binder remains outside that decision. Independent bits-valued symbolic payloads stay in TLS, and a declaration does not itself bind either symbol. The source examples retain the explicit @ marker; dropping it from effect targets is not inferred from the abbreviated discussion example.

The declaration-level r expresses a shared owner relation; it is not a new symbol identity or a program-wide region name. The relation instantiates the relation for each effective set of bindings, allowing a joint shadow from region A to region B rather than pinning both symbols permanently to the first region. Local aliases must retain the relation attached to the symbol identities; renaming/selecting a symbol cannot erase it. Separate declarations that happen to spell their binder r do not thereby name one region. The clause does not introduce an ambient lexical r value outside the declaration; obtaining region access in a callable still uses its declared owner/resource inputs.

The same-owner requirement must describe the effective bindings, not just the spelling of a comma-separated effect. When both members are active, rebinding only one to a different region would break the declared invariant and must not be accepted. Replacing one by another object in the same region does not break it. A joint rebind may change both owners together. Shadow exit must restore a coherent preceding set; captures and demanded calls must preserve the same relation. This adds a relational constraint to the existing flat TLS entries, not a runtime tuple object, copied regional graph or another module world.

#### Group evaluation and installation

H-285 confirms the following order for the reference-binding group:

1. Evaluate RHS expressions left-to-right, completing their ordinary evaluation and applicable checks. The group's pending bindings are not installed during this phase, so yyy does not see the proposed o1 binding.
2. Establish each symbol's type/access/lifetime requirements and the shared actual-region/root constraint.
3. Install the group together and retain the preceding bindings for scoped restoration. No source-program call observes this group's half-installed state.

If an RHS throws, none of this group's proposed bindings is installed. This is a binding-publication guarantee, not a transaction on RHS execution. Explicit effects and regional mutations performed by RHS code follow their own scope/exception semantics; no immutable snapshot, rollback of object edits, cross-thread atomicity or hardware atomic operation is implied. WPO must establish required owner relations along admitted paths; this proposal does not choose runtime owner tags or an RTTI fallback for unproven relationships.

#### Explicit capture dependencies with touch

A handler whose family requires only @o1 can capture its value from A, while a later caller has both symbols bound into B. H-286 requires rejecting a perform call that would replay only captured o1 and create an invalid A/B pair. Shared-group membership alone adds no symbol to the family union. A sibling method that requires @o2 would add it. A partial replay that preserves the owner constraint is not rejected merely for being partial.

`touch @o2` explicitly includes that symbol in the containing procedure's dynamic capture dependencies without using its referent for computation:

```text
effect @p() -> void {
  touch @o2;
  work(@o1);
  return;
};
```

Here work denotes an illustrative operation with a void result. At activation of the handler definition, its symbolic snapshot includes both the normally used @o1 and the explicitly touched @o2. Under perform, their captured values are checked and replayed together, then the caller's preceding bindings are restored. Under behave, current caller bindings remain in force. Touch does not request captured replay when the call mode is behave.

Touch uses the existing symbol identity and alias-resolution rules. It declares a dynamic dependency; it does not rebind TLS, dereference object fields, copy a regional graph, invoke an object method or take ownership. It has no meaningful computation result. Ordinary demanded binding, type, shared-owner and capture-lifetime checks still apply, and functions cannot use it to introduce dynamic dependencies. Adding a touched reference adds its lifetime dependency; it does not keep the region alive beyond its owner.

After capture/binding analysis, touch needs no object-access instruction in the procedure body. Its dependency must not disappear merely because the referent is otherwise unused: capturing and replaying the value may still require storage or native instructions. This is a language capture operation, not a volatile read or an optimizer workaround. Only the shown symbol form is specified; arbitrary expression evaluation or member traversal is not introduced.

Acceptance must reject the incompatible partial perform, admit explicitly touching the companion when both captured references have a valid shared owner, preserve current bindings for behave, and retain the dependency through symbol aliases. Missing required bindings and expired captured regions still reject. Removing touch as a dead expression before capture analysis must not silently change those outcomes.

<a id="remaining-source-details"></a>
Acceptance for the shared-region reference group distinguishes two objects in one suitable region from two equally typed objects in distinct regions. Check a joint A-to-B shadow, rejection of a mismatching partial shadow, owner and root constraints, the preceding binding during the second RHS, and restoration on exit. H-286 governs partial capture and replay.

### Mixed value and reference effects

One `effect` directive can combine a bits value installation using `<-` with a borrowed reference installation using `=`. Evaluate each RHS once in written order. A bits entry saves its computed payload during preparation. A reference entry retains the selected target and its actual owner. Check each entry against its declared type and storage mode, including access, initialization, nullability and lifetime as applicable. Publish all prepared bindings together after the last RHS succeeds. The expression yields `void`.

```cod
val symbol @level:u64;
ref symbol @cell:u64 in S where [owner S];

proc compare_installations() {
    val old <- 10u64;
    val next <- 20u64;
    effect @cell = old;
    effect @level <- 3u64;
    {{
        effect @cell = next, @level <- @cell;
        assert @level == 10u64;
        assert @cell == 20u64
    }};
    {{
        effect @cell = next;
        effect @level <- @cell;
        assert @level == 20u64
    }};
    assert @cell == 10u64;
    assert @level == 3u64
}
```

In the grouped form the second RHS reads through the preceding binding of `@cell`. Separate directives make the new binding visible to the next statement. If the second RHS throws, the pending reference and bits installations both remain unpublished. Earlier operand effects, such as a write through an already installed reference, retain their ordinary consequences. After successful publication, both preceding bindings are restored on normal or exceptional scope exit. This decision covers bits transfer and borrowed reference rebinding. Owning-resource handoff and procedure installation retain their own contracts.

### Scoped bindings versus object transfer

H-282 proposes separating scoped binding operations from persistent object mutation; H-283 explicitly requires the two source forms to be treated as different syntax, not an optional effect modifier. This review is pending implementation and does not qualify unspecified graph-overload interfaces.

The specification lists the [scoped installation forms](../spec/Calls.md#symbol-declarations-and-installations). Two proposed rules concern transfer into a non-bits object.

| Proposed source form | Effect |
| --- | --- |
| `effect @object <- rhs` | Proposed compile error for a non-bits object symbol. An object-transfer overload cannot make this binding form valid. |
| `@object <- rhs` | Proposed ordinary transfer expression: dynamically read the destination reference and invoke a matching user overload to edit that object. No scoped binding is created, and no implicit undo occurs. |

The grammar distinction is explicit: the effect-prefixed form is a binding operation checked against the symbol category. The bare form is a transfer expression with a symbolic-read operand; its overload receives the destination object access, not authority to rebind the TLS slot. A missing overload is a compilation error for this whole-object form, including a non-bits object whose fields happen to be bits. Existing bits-field transfers remain a separate operation. Bare `@bits <- rhs`, `@resource <- rhs` and `@object = rhs` are not authorized by this proposal.

A saved bits value or reference is enough to restore a binding. It is not enough to restore a mutated graph: aliases, allocations, pool changes and other edits may be visible independently of the symbol. No transaction log, graph snapshot or inverse overload is needed when object transfer is explicitly persistent. Normal scope exit, finally and caught exceptions restore bindings/perform cleanup without undoing regional writes. The overload defines its failure behavior; partial mutation is possible unless its own algorithm provides a stronger guarantee.

The established transfer contracts constrain the syntax:

- Resolve the destination once before evaluating the RHS under H-148. Retain its actual region and permissions across RHS effects; do not look up the destination symbol again when invoking the overload. Invalid lifetime across the operation must reject.
- Dispatch through the ordinary selected method context, using the object types and relevant root interfaces. H-206/H-208 requires actual source/destination regions for graph algorithms. Those regions come from operand provenance, not an assumed current `@region`, since captured or shadowed references may designate another still-live resource.
- Require writable destination access and preserve source permissions. A user overload cannot create cross-owner stored edges, extract a dynamic region owner or override lifetime checks. Its algorithm defines self/overlap and sharing/cycle behavior; there is no implicit graph-copy fallback.
- A transfer overload may return void or a read-only view of the original evaluated destination. The nonvoid form retains H-270's identity/lifetime safeguard: temporary rebinding inside the method cannot retarget that result. Void writes do not require an addressable result; their use as an intermediate chain value fails type checking. H-308 limits bits-like chaining guidance to libraries intending or recommending chains.
- The expression is available only where symbolic reads are permitted: a procedure or module execution scope. Its selected overload can be a function operating on explicit object/region arguments, or a procedure using current dynamic bindings. This does not authorize functions to read `@object` directly or force every memory-editing overload to be a procedure.

Acceptance covers one overload-backed update, persistent content after the enclosing effect binding restores, destination stability when the RHS shadows the same symbol, actual-owner access under captured replay, and rejection of effect-prefixed object transfer, missing overload, const destination or invalid lifetime. Fixed-width fractions remain bits and use the bits-transfer rule; no fraction layout or promotion choice follows.

## Callable effects

### Definition-installed effectful procedures

A reached installation can activate the lexical family by name or supply its own [local method](#installing-a-local-procedure-body) or [group of methods](#installing-a-local-family-with-several-methods), as in `effect @quote() -> u64 { ... };`. Dynamic calls select its currently installed binding with `perform @quote()` or `behave @quote()`. Assigning a procedure into the slot, extracting the installed handler as a value, or adapting, returning or passing it through a callable type rejects. This applies even to a handler whose body returns a constant. A type-only use of a declared signature and compile-time imports of a symbol identity or its methods request no runtime handler. Independent bits, ref/ptr and owned-region effect bindings keep their respective installation rules.

```cod
symbol @rate:u64;
symbol @quote:proc()->u64;
effect @rate <- 10u64;
effect @quote() -> u64 { return @rate; };
effect @rate <- 20u64;
val replayed <- perform @quote();   # 10
val current <- behave @quote();     # 20
# proc saved = @quote;             # Reject extraction.
# effect @other = @quote;          # Reject assignment installation.
```

The definition activates with the required symbolic bindings, then publishes its scoped installation. Snapshotting occurs once at that activation. `perform` uses the selected handler's snapshot; `behave` uses current bindings. An inner handler can name another symbol and invoke it by either mode. The runtime may retain the selected outer handler internally for replay and restore shadowed installations on normal or exceptional exit. Source code receives no handle to that record. Frame validity covers those internal uses, prepared delayed invocations and restoration. Releasing a separately owned region while a later call still needs one of its targets remains invalid.

**Calls through lexical definitions.** A lexical proc can invoke an installed handler by symbol. Calling that proc by its definition exposes its body and the required binding to the checker (H-185/H-189). Calling an ordinary stored or passed callable that would reach the same perform/behave rejects. This is a source rule: a single possible target, inlining or a live handler at the indirect call site cannot legalize that call.

```cod
# @quote is installed above; @rate is currently 20.
proc read_quote() -> u64 { return behave @quote(); }
proc price() -> u64 { return read_quote(); }

val a <- price();         # 20 through two named definitions.
# proc later = read_quote;  # Reject: proc cannot initialize a callable value.
```

A diagnostic can identify the named procedure and suggest a direct call. Procedure handlers have their own activation and call rules. A handler or proc name cannot supply either a function value or a functor value, regardless of its body. Type-only signature queries never execute a handler.

A standalone `{{ ... }}` is an immediate call to its own definition. A generator's `yield` has a dedicated handoff to the caller's lexical loop body. Both retain their existing effect and binding checks. The proposed unified here parameter lets a receiver, including a func, invoke a procedural literal explicitly supplied from a proc. Its own code retains the restrictions of its declared kind. [Here callback example](CallableStorageAndHereAccess.md#an-effect-in-a-here-callback)

### Installing a local procedure body

The single-method form has two equivalent spellings, `effect proc @verb(...) { ... }` and `effect @verb(...) { ... }`. On each execution it installs a fresh anonymous family with exactly the written method under the resolved symbol. That method alone must satisfy the slot’s callable contract, including its arguments, result and checked failures. Check its required effects and live lexical captures at activation. Neither an earlier installation nor the named family supplies fallback methods. A local installation needs no family extension permission. A same-signature method in the named family remains available to bare `@verb(...)` calls.

For a family whose ordinary method returns `1u64`, the three calls below distinguish the two targets and verify restoration:

```cod
using "./base.cod" proc @verb;

proc check() -> void {
    effect proc @verb;
    {{
        effect proc @verb() -> u64 { return 2u64 };
        assert @verb() == 1u64;
        assert behave @verb() == 2u64
    }};
    assert behave @verb() == 1u64
}
```

Omitting `proc` from the installation with a body gives the same three results. A bare `proc @verb() -> u64 { ... }` declaration through the illustrated `using` still rejects as an unauthorized extension.

An identity with a declared procedure signature and an empty family can also receive this local installation. A dynamic call then has a handler for the scope, while a direct family call still needs an applicable registered method. Each reached installation has its own activation. An inner scope restores its predecessor on normal and exceptional exit. Reading the installed procedure as a first-class value is unavailable.

When a diagnostic identifies the anonymous procedure, label it `local proc @verb` using the spelling at its definition and locate the local body or failing use. With a renamed symbol, include its canonical qualified name under the diagnostic naming rule (planned `e-wrks/cod-seed`). Separate body sites for one identity retain distinct source locations.

The seed currently parses both spellings through the same body path and applies the module-family extension check. The booter’s grammar currently reads the short body spelling. The new same-signature behavior requires implementation in both. Seed reader (planned `e-wrks/cod-seed`) · Booter reader (planned `e-wrks/cod-seed`)

### Grouped method definitions and value dispatch

A group defines one or more methods of one callable. After a complete `func` or `proc`
signature, including its result, checked failures and any `where` clause, `of {` opens
a method list. At that same point `{` opens an ordinary method body and `;` ends a
bodyless declaration. Each list item has a parenthesized parameter head, `=>`, and an
expression or braced method body. Each method owns its parameter bindings, return
destination, cleanup and source location. Result types use `->`. A [case arm](DomainLanguageDesign.md#case-expressions-and-branch-local-variables)
also uses `->` and has its own ordered matching, guards and fallthrough.

The complete header supplies the admitted input types and slots, public argument names,
defaults, result and owner/access contracts. Each arm refines those same slots. An arm may
bind a parameter of its public type or a more specific admissible type, accept a slot with
`_`, match a constant value, or use a [slice pattern](#slice-patterns-in-method-parameters). When the methods instead declare their own input signatures,
write the common name, result and any common constraints once, as in
`proc schedule_retry -> void { (0u8) => { close_attempt() } (n:u8) => { enqueue_retry(n) } }`.
That form can group methods of different arities under the existing family-formation rules.
Both forms permit at most one distinct variadic method per visible family.

Here a `Refrigerated` shipment carries a `cold_fee:u64` field. The public argument label
`item` applies to every call. The name `cold` is local to the method that introduces it.

```cod
enum Service:u8 { Standard, Express }

func surcharge(item:const Shipment in S, service:Service) -> u64 where [const owner S] of {
    (cold:const Refrigerated in S, Express) => cold.cold_fee + 10u64;
    (cold:const Refrigerated in S, _)       => cold.cold_fee;
    (_, Express)                            => 10u64;
    (_, _)                                  => 0u64
}
```

Select the unique most-specific applicable method in the selected family. A narrower type
or a constant restricts the tuples a method accepts. A method accepting a strict subset
of another method's input tuples is more specific. The broad header supplies the public
contract. Only a method with a body supplies an implementation. An ordinary shipment
costs 0 or 10 for standard or express service. A refrigerated shipment with a fee of 3
costs 3 or 13, including through a statically broad `Shipment` parameter. The `cold`
binding preserves the actual owner `S` and readonly access.

Remove the first arm and the refrigerated-express tuple has two incomparable best matches.
A general arm cannot resolve their intersection. A module with extension permission may
contribute that intersection to the named family. A world containing all four methods
returns 13 for refrigerated express service regardless of declaration or import order. Apply ordinary demanded-call and callable-view
coverage to that world. A complete `typeof origin` promise requires all its admitted calls
to be covered. A group itself imposes no global totality requirement on an open named
family. [Callable promises](DomainLanguageDesign.md#standalone-callable-declarations)
· [Actual-type dispatch](DomainLanguageDesign.md#concrete-data-dispatch-through-abstract-parameters)

**Constant heads.** The selected method may depend on an actual argument whose value becomes
known at runtime. Boolean and fixed-width integer literal patterns compare typed values.
For a slot of a known enum type, a bare member in pattern position resolves in that enum's
member table even if a lexical variable has the same spelling. Aliases denote one canonical
member. Two otherwise identical methods differing only by such an alias are duplicate
definitions. Raw backing integers and equal codes in different nominal enums denote
different values. A typed binder such as `name:T` retains its ordinary formal meaning.
Matching uses the established typed value directly. It invokes no user equality, conversion
or effect. [Enum names and matching](TypedEnums.md#names-and-case-matching)

Write `=name` to match a named compile-time constant. Look up that one identifier in the
lexical environment around the method definition, before introducing any formals of this
method. Slot order has no effect on that lookup. An ordinary binding that shadows a constant
must itself qualify as a compile-time constant to appear here. A call such as `=get_limit()`
is outside this grammar. Check the constant against the slot at definition checking time.
An enum constant supplies its declared code when the public slot has its exact backing type.
The resulting typed value determines both applicability and duplicate method domains.

For example, suppose a packet format publishes the `u8` constant `unspecified` with value
`255u8`. The deliberate reuse of its name tests the two scopes:

```cod
func field_size(measured:u8, encoded:u8) -> u8 of {
    (unspecified:u8, =unspecified) => unspecified;
    (_, size:u8)                   => size
}
```

`field_size(9u8, 255u8)` returns 9 and `field_size(9u8, 12u8)` returns 12. The first
body reads its formal. Its second slot denotes the published constant. Replacing that slot
with `255u8` gives the same domain, so defining both versions is a duplicate.

Select the public signature and bind labels and defaults under the ordinary call rules.
Prepare the selected arguments once in their established evaluation order and default
environments. Then their actual types and values choose the method. A default that fills a
shared slot can therefore select its constant arm. Default-presence/count metadata can rank public signatures. Their default expressions are
analyzed and evaluated only for the selected contract. A failed preparation propagates
without trying another method. [Named arguments and defaults](#named-arguments-defaults-and-complete-binding)

A named `func`, `proc` or `proc @name` group registers methods in the permitted lexical
family. An `effect` with bodies installs its written anonymous family when reached. A full
installation signature also introduces the list with `of`, as in
`effect @score(n:u8) -> u64 of { (0u8) => 0u64; (_) => 1u64 }`. The established short
installation below uses the same arms. Ordinary callable-kind restrictions and each
symbol's capture, installation and invocation rules govern its use.

#### Slice patterns in method parameters

A fixed positional parameter of a `func` or `proc` can use the [mirrored slice pattern](RangedForAndGenerators.md#matching-a-slice-in-a-case-arm). Write it directly in a single method or in a grouped method head. The outer parentheses delimit the ordinary argument list. The inner parentheses enclose **one** selector. For example, this method accepts the builtin slice with both bounds omitted, exclusive endpoint policy and an explicit `Int64` step. Calling it with the selector from `a[.. by -1]` binds `d` to −1.

```cod
func stride((.. by val d:Int64)) -> Int64 { d }
```

The direct pattern occupies an unnamed positional slot. Its field binders are local to the method body. A complete public header can give the whole selector an argument label, default or owner/access contract. Each arm then refines that slot under the same contract.

```cod
func stride_code(s:const Slice in S) -> Int64 where [const owner S] of {
    ((..))                 => 0;
    ((.. by val d:Int64))  => d;
    ((.. by _))            => 2;
    (_)                    => 3
}
```

With the selectors from `a[..]`, `a[.. by 1]` and `a[0 ..]`, these arms return 0, 1 and 3 respectively. An explicit unsigned step with the same open bounds returns 2. A different conformer of the public `Slice` type reaches the general arm. A forwarded selector makes the same choice as an inline literal. The call prepares it once. Matching reads the builtin schema, endpoint policy, presence and actual field types, preserving units and the original access and lifetime. The selected method receives the fields it binds. The ordered, guarded form for tests on a field’s value is [`case … of`](RangedForAndGenerators.md#matching-a-slice-in-a-case-arm).

Apply ordinary most-specific dispatch to the accepted argument tuples. Here every selector accepted by `(.. by val d:Int64)` is also accepted by `(.. by _)`. Writing `val d` without a type in place of the underscore gives the same domain, so defining both for otherwise identical slots is a duplicate. For a two-axis method, each pattern refines only its own position. If one method specializes the row and another the column, a call satisfying both requires a unique most-specific method for their intersection. Otherwise that call is ambiguous in either declaration order. An explicitly expanded `axes...` still selects the [variadic method](#runtime-array-expansion-and-one-variadic-parameter), including when it carries two matching slices.

#### Method arm boundaries

A braced body immediately after the method `=>` ends its arm at the matching closing brace.
A bare expression before another arm requires a separating `;`. The final expression may
end at the list's closing brace. At the direct delimiter depth of the method list, a bare
expression body cannot attach a parameterized trailing `here` callback. Enclose the entire
method body in single braces to supply that callback there. A nested callback's own closing
brace ends the callback. It cannot delimit an enclosing bare method body.

```cod
proc score(x:u64) -> u64 of {
    (0u64)  => { read_fee() }
    (n:u64) => {
        apply(n) (v) => { v + 1u64 }
    }
}
```

The first arm may also read `(0u64) => read_fee();`. Removing that semicolon while leaving
the body bare rejects the following `(n:u64) => { … }` at list depth. This rule holds even
when `read_fee` could receive a callback of precisely that shape. To express one method
calling such an overload, write `(0u64) => { read_fee() (n:u64) => { n + 1u64 } }`.
A semicolon after the callback cannot repair a forbidden attachment. Only a separator
immediately after the preceding call starts the next arm. In the bare final expression
`finish(apply(n) (v) => { v + 1u64 })`, the callback is inside the argument parentheses
of `finish`, below the method list’s direct level. A reader can locate these boundaries
using delimiters alone. The nested callback keeps its
ordinary lexical control and [brace semantics](CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable).

The planned configuration-free formatter must preserve the number of methods and which call
receives each callback across formatting and reparsing. Preserve the separators and outer method braces that establish those boundaries, including
when wrapping to the project's 100-column width. Test the two-arm and one-arm cases above, the rejected unseparated form and a second
format of the formatted source. Whitespace cannot repair the rejected source or decide
the author's intent. [Semicolon omission](#semicolon-omission-and-syntax-ux)

### Installing a local family with several methods

The short installation writes the common result and owner clause once, after the symbol. Its declared procedure signature supplies the public input domain, including the nominal enum type of a member-pattern slot. Here the symbol accepts a readonly `Shipment` and returns `u64`. A `Refrigerated` shipment also has a `cold_fee:u64` field.

```cod
effect @quote -> u64 where [const owner S] {
    (item:const Shipment in S)     => 10u64;
    (item:const Refrigerated in S) => { 10u64 + item.cold_fee }
}
```

The optional `proc` in `effect proc @quote -> …` has the same meaning here. The installation records its shared header and the written group of methods. A single method with ordinary formals has the same meaning as its standalone installation. [Method heads, arms and separators](#grouped-method-definitions-and-value-dispatch) apply to installations with or without a public parameter list.

Check the shared header and the complete family against the resolved symbol’s procedure signature. Every argument tuple admitted by the symbol must select a unique most-specific applicable method, and that method must satisfy the shared result and the symbol’s owner, access and checked-failure obligations. The call’s actual arguments supply `S` for that invocation. A missing general case, ambiguous winners or an incompatible winning method reject the installation. Ordinary family formation rules apply, including the limit of one distinct variadic method. [Method selection and coverage](AheadOfTimeExecutionPreparation.md#callable-method-and-native-implementation-hierarchy)

Reaching the effect captures the [outstanding requirements](#family-wide-effect-requirements-before-20) of all arms and installs the whole anonymous family once in the surrounding dynamic scope. A failure during preparation leaves the previous binding active. Bodies execute on invocation. With the general arm written first, an ordinary shipment returns `10` and a refrigerated shipment with a fee of `3` returns `13`. Reversing the two arms gives the same results. Verify calls with shipments from distinct live owners and restoration of the previous handler on both normal and exceptional exit. A bare lexical call still sees its named family. Diagnostics for a local method identify the symbol and the relevant arm under the same naming rule as a single-method installation.

### Lexical selection, installation and invocation

`using "./base.cod" proc @score` brings the exported symbol identity and its source-preserving procedure family into a free receiving name. A prior selection of the same identity is compatible. A different identity with that spelling conflicts, even with identical signatures. A declaration that would hide the selected symbol name fails at its declaration site. A procedure family selected by `using` grants no extension permission. A bare `proc @score(x:u64) -> u64 { ... }` contributes a method and requires extension permission. Either spelling of a body-bearing installation can use the selected identity under `using`. The name-only installation `effect proc @score;` activates the selected family. [Module selectors](ModuleWorlds.md#default-and-complete-public-selections)

The score example uses the [procedure call forms](../spec/Calls.md#procedure-call-forms) and [scoped installations](../spec/Calls.md#symbol-declarations-and-installations).

| Expression in a procedure context | Family and dynamic bindings |
| --- | --- |
| `@score(x)` | Select the family lexically at the call site. Apply ordinary method dispatch to the actual arguments. Its body uses current dynamic bindings. The call needs no installation for its own callee. |
| `effect proc @score(x:u64) -> u64 { ... }` | Install the one local body under the selected symbol. Dynamic calls reach that body. |
| `effect @score -> u64 { … }` | Install the methods under the shared header as one local family. Dynamic calls select the unique most-specific applicable method by actual types, values and the family’s contracts. |
| `effect proc @score;` | Activate the lexically selected family and install its handler in the current dynamic scope. Snapshot the required symbolic bindings at activation. The expression yields void. |
| `perform @score(x)` | Use the currently installed handler and replay its saved symbolic bindings. |
| `behave @score(x)` | Use the currently installed handler with the dynamic bindings current at invocation. |

For example, the client selects a family computing `x + 1u64`. Its caller has installed another interpretation of that same symbol which computes `x + 100u64`:

```cod
using "./base.cod" proc @score

proc check_score() -> void {
    assert @score(7u64) == 8u64
    assert behave @score(7u64) == 107u64
    {{
        effect proc @score;
        assert behave @score(7u64) == 8u64
    }}
    assert behave @score(7u64) == 107u64
    return
}
```

Normal and exceptional exits restore the preceding installation. A skipped installation creates no snapshot. Direct calls and activation both require a compatible family and live defining slots wherever a reachable method needs them. A bodyless signature can identify a symbol but supplies no executable method. Check the selected body's access, required effects, checked failures and cleanup in its defining interpretation. Ordinary `func` restrictions still apply. In a value position a procedure symbol cannot produce a stored callable. Two distinct equally specific methods in one lexical family remain subject to the ordinary ambiguity rules.

### Runtime logging

The runtime supplies a symbolic procedure for log output, including warnings. It installs the standard stderr handler in the initial dynamic bindings, available from module initialization onward. A [fresh go process](#go-process-launch) starts with this default. An application can install a handler with `effect proc` for the ordinary dynamic extent of that installation. Exiting the scope restores the previous handler.

The logging methods declare `throws IOException`. A handler can catch a failed write, report it through the standard handler, or let the exception reach its caller under the ordinary checked-exception rules. If a write succeeded only in part, the application decides whether to emit a second report. The same contract applies when the stderr write itself fails.

For example, a handler can send an I/O failure report to stderr even while nested inside another application handler. In the following fragment, `@log` illustrates the logging symbol, the lexical import selects the runtime's standard family, and `report` is the prepared record.

```cod
{{
    effect proc @log
    perform @log(report)
}}
```

The name-only installation selects the standard family in this scope. The `perform` calls that installation. On return or unwind, the application handler is current again. A rename alone preserves the selected symbol's identity. The [lexical and dynamic call rules](#lexical-selection-installation-and-invocation) determine which handler runs for a nested call.

An opt-in [reuse traversal warning](RegionalOwnership.md#reuse-traversal-diagnostics) is one consumer. Verify default stderr delivery, a scoped replacement, explicit delegation back to stderr, and a checked I/O failure after partial output. The public symbol spelling, record fields and output format can be set with the first logging interface.

### Method registration and scoped installation

A declaration can register or extend a symbol's module-world method family. Import and extension permissions, declaration promises, applicability and ambiguity govern that step. When execution reaches an effect with a body, it installs the local family formed by that body alone. When execution reaches `effect proc @sym;`, it activates the lexically selected family. A skipped branch installs nothing. Leaving the scope restores the prior installation on normal and exceptional exits. The result of installation is void.

A command entry that selects a symbolic procedure family with `using` or `import` gets its final visible family as a default handler when default TLS satisfies its capture. A missing capture leaves the selection valid and the current binding untouched. The application can execute `effect proc @sym` after establishing its inputs. The same rule covers a family extended in the entry. A local `effect` body still installs its own anonymous family for its dynamic extent. [Entry defaults and capture example](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults) · [Dependency initialization writes](AheadOfTimeExecutionPreparation.md#entry-installation-and-unused-dependency-code)

## Native binding boundary

Native binding layout must preserve typed payloads, actual owner provenance, captured/current selection and scope restoration. D-15 governs independent module worlds. Concrete layout and current implementation availability are recorded in the source capability reference; this boundary selects no runtime type registry or new ownership mechanism.

## Module construction and runtime TLS editing

H-245 forbids cross-module module-world editing at compile time and runtime. Each module constructs its own information about types, callables and overloaded methods from explicit source exports; information about identical imported identities merges locally. The source world is not edited, and local integration does not implicitly re-export its contents. Compilation determines the flattened TLS shape and type obligations; runtime dynamically scoped effects change and restore its typed bindings: inline bits or permitted references. [D-15](ModuleWorlds.md) owns the architecture review.

H-238 requires different concrete entity inventories. H-239 specifies one flattened TLS collection of typed symbolic pointers: S identifies the symbol, T independently identifies its required type, and the pointer dynamically refers to a compatible value. That value may originate in another module-world copy. H-240 gives every module its own semantic runtime world; TLS does not duplicate those worlds or their method tables. Identity-compatible rebinding and module information merge are different operations. Capture-by-value, reference lifetime and ownership rules are not replaced by choosing pointers as the carrier. The complete inventory belongs in D-15 and the shared vision in [D-12](GlobalVariablesDoneRight.md), as required by H-241. H-235 requires ordinary CoD calls to avoid exposing the compiler's routing machinery. In particular, manually installing a procedure into a symbol is not a source-language remedy for an internal lookup defect. Existing perform/behave and deliberate effect binding retain their own language purposes.

H-236 requires architecture before local lookup fixes. H-247/H-248 makes that architecture concrete: source exports map public aliases to identities; receiver information is keyed by identity and can have multiple local aliases. Module construction reads source worlds and merges locally. H-246/H-249 directs removal of obsolete technical helpers and autonomous application of these principles within their confirmed scope. Callable-context machinery remains internal; no public world symbol, invocation protocol or special capture exception follows.

## Semantic core supplied by the user

| Construct | Meaning |
| --- | --- |
| `symbol tgt_neuron : T` | Introduce a first-class symbol with strict identity and an explicitly declared value type. The runtime use is `@tgt_neuron`. |
| Import a symbol, optionally under a local alias | Refer to the same exported symbol identity. An alias does not create another symbol. This is distinct from redefining a procedure body with mixin. |
| Vocabulary module | Define typed symbols, primarily abstract types with some supporting ADTs, and their method collections; document their meaning and publish intended shared identities explicitly. A symbol declaration does not supply a default TLS binding. |
| `using` an external procedure | Select source family information and interpretation without extension permission or implicit TLS installation. |
| `import` an external definition | Select an exported source definition with extension permission. An imported helper uses the receiving module's callable implementation context under H-232; source body/non-callable lexical bindings remain. |
| `mixin` an external procedure body | Construct a receiving-context definition with its symbol mapping; the handler snapshots its required symbolic bindings at definition activation. |
| `@var_name` | Read the value under the declared symbol identity; WPO requires a supplied dynamic binding. |
| `effect @s <- value` | Install bits, an owned resource, or a prepared ordinary function selection according to the declared symbol kind. Restore the preceding binding on scope exit. The result is void. |
| `effect @s = value` | Scoped non-consuming reference rebinding under the symbol's declared owner constraint; H-561 admits lexical and ordinary regional owners for the owner-parameter form. Rejected for plain bits-valued symbols; explicit ref/ptr symbols may have bits targets. |
| Install a symbolic procedure | A single method or a group of methods supplies one fresh anonymous family. A name-only installation selects the lexical family. Each activation establishes its required symbolic bindings. |
| `perform @p` | Resolve the procedure, temporarily install its captured effect values in its execution scope, execute its body, and restore the caller's bindings. |
| `behave @p` | Resolve and execute the procedure with its definition's lexical environment and the current dynamic bindings. Its stored dynamic captures are not installed. |
| Function | Lexically defined; compute from explicit inputs to outputs, with no symbolic effect access, `perform` or `behave`. |
| Procedure | May have an ordinary lexical name or a symbolic dynamic binding; may access effects, invoke procedures and call functions in either case. |
| Module top level | Declare symbols, functions and bits globals initialized by literals or function calls; register procedure definitions. Top-level `effect`, `perform` and `behave` expressions are also permitted. Scanning runs none of their execution semantics. |
| Module execution composition | Scan/load definitions first. Populate static runtime module namespaces before executing the statically ordered implicit dependency prefixes and explicit postpon blocks; entry execution runs last. Each block retains its module context. |
| Required bindings | Checked on the effective caller paths during on-demand whole-program compilation; absence is a compilation error. |
| Expression / `void` | Evaluation yields a result; `void` explicitly indicates no meaningful returned value. The language direction uses expressions without a separate statement category. |

Static registration publishes a procedure declaration before its definition activation executes. For an installed handler, activation establishes the required symbolic snapshot. Compiling or importing a definition does not read the current bindings. Ordinary named procedures support direct calls. Symbolic procedures support definition installation and invocation through `perform` or `behave`.

The supplied `effect` spelling operates within the enclosing scope. It need not introduce a separate brace construct. Repeated/nested bindings restore in the corresponding unwind order. A symbolic call selects its handler in the caller’s current context **before** installing its saved bindings; otherwise changing the dispatch symbol could change which procedure is being called.

## Typed symbol definitions

H-184 requires a type for every newly defined symbol, including those used to bind procedures:

```text
symbol a : T1, b : T2;
```

The declaration introduces typed identities into the module vocabulary. Bare `a` and `b` denote those identities, including at runtime. Reads of their dynamically installed values use `@a` and `@b`. The declared payload type constrains installation. Declaring the symbol supplies its identity before any payload has been installed.

A combined `proc @p(...) -> RT { ... }` declaration also satisfies the explicit-type requirement: when `@p` has no prior declaration or import, its signature declares the new symbol's procedure type. The identity and methods are established during compilation; a runtime value and binding require an explicit materialization/installation event. No separate `symbol p : ...` declaration is required.

Identity-preserving aliases and vocabulary selections also preserve the declared type. Procedure selection/installation must respect the destination symbol’s declared procedure type. Mixin body maps translate identities at compile time, with typed uses checked in the receiving context. The implemented procedure-type notation is `proc(T1, T2) -> RT`; parameters/results retain their nominal type identities. Aliasing does not silently retype an identity. Broader callable subtyping remains outside this subset.

The executable requires a type on each `symbol` definition. Both `symbol x : T` and `symbol @x : T` are accepted, including comma-separated definitions. A procedure signature supplies the type in a combined declaration. The compiler-provided `std:io` print family remains scalar-polymorphic; binding it to an explicitly typed procedure symbol checks and restricts its signature.

## Shared vocabulary identities

H-242 extends the vocabulary idiom beyond symbols: the vocabulary also defines types, mainly abstractions with a few supporting ADTs, and their method collections. Selecting the same resolved declarations gives independent module worlds shared symbol, type and callable identities. Local aliases preserve those identities; private declarations still require explicit export before selection.

The TLS entry uses the vocabulary symbol identity and its declared type identity. A compatible value supplied from another module-world copy does not require another symbol or a world-specific version of the TLS slot. This is shared identity provenance, not shared mutable module state. [World inventory](ModuleWorlds.md#vocabulary-modules-establish-shared-identities) · [Global Variables Done Right](GlobalVariablesDoneRight.md#shared-vocabularies-independent-worlds)

This idiom requires no new source module kind. A vocabulary may provide typed callable declarations, implemented methods or both under H-257/H-258; no default dynamic value is inferred merely from a symbol/type declaration.

## Symbol identity, variable identity and compiled location

Keep three identities distinct:

1. **Symbol declaration identity:** identifies the exported declaration and its resolved package/module origin. Re-exports and local aliases preserve it. Distinct package versions or independently selected origins remain distinguishable even when every textual name agrees.
2. **Actor binding:** associates that symbol with its current value in this Actor's active execution context. Different Actors do not share a binding merely because they import the same symbol. Each Actor's dedicated OS thread supplies isolated native TLS storage.
3. **Compiled location:** an offset or other specialized access path chosen for a particular compiled program layout. It is an execution artifact, not the symbol's persistent identity.

A candidate durable identity combines a resolved package-definition identity with a declaration identity. A human-readable version string alone does not distinguish every source/configuration origin; a raw address cannot survive reload. The concrete identity encoding and equivalence of repeated instantiations of the same package remain design choices. Imported aliases must already resolve to the same declaration before layout is assigned.

### The bare symbol name at runtime

With `symbol @score:u64;`, the bare expression `score` denotes the declared symbol identity at runtime. It is available before the first installation. A value read `@score` requires the active binding and produces its `u64` payload. Reading the identity itself requires no dynamic binding. Two selected names for the same declaration denote the same identity. Independent declarations in different modules keep distinct identities even when their names, declared types and installed values agree.

The declaration reserves its lexical name for that identity. Reject a same-scope independent function, value or other binding of that name, in either declaration order. Reject an inner declaration that would shadow the visible identity, including an ordinary formal or owner binder, at the declaration even if its body never uses the name. Assigning a payload to the bare identity name is a type error. These restrictions apply to incompatible bindings. Repeated selections of the same identity still follow the verb’s compatibility and permission rules. A method on a procedure symbol contributes to the existing family under its ordinary grant.

```cod
symbol @score:u64;
proc read_score() -> u64 { return @score }

# Each of these declarations would hide the visible identity.
# func score() -> u64 { 7u64 }
# func ignore(score:u64) -> u64 { 7u64 }

# This initializer requires the payload type. The expression supplies the identity.
# val amount:u64 <- score
```

For acceptance, establish an outer payload of 10 and install 20 in an inner full scope. The bare name denotes the original identity before, during and after that effect. A call to `read_score()` observes 10, 20 and then 10. An identity-aware consumer must obtain the same identity through an explicit rename and a distinct identity for a same-typed namesake. The physical representation, public spelling for an identity type, serialization and lookup by an arbitrary runtime identity have separate design scopes.

A dynamic payload read makes the declared symbol part of the demanded program’s binding requirements. The bare identity is available under H-184’s explicit symbol type declaration. H-102 still checks value availability along demanded whole-program paths. No zero/default value, implicit Any, optional None or type chosen by the latest binding is introduced.

## Symbol origins, aliases and dynamic values

A kind-qualified `using` selects a procedure family and its nominal symbol under the published or explicitly selected local spelling. The name may be free or already denote that symbol. `symbol from` selects the vocabulary identity explicitly. A kind-qualified procedure import also introduces the published identity into a free name. It reuses the same identity if explicitly selected and grants the ordinary receiver extension permission. Receiver-local mixins retain their own permission and mapping checks. [Module selectors](ModuleWorlds.md#default-and-complete-public-selections)

### Compilation and execution have different bindings

| Layer | Binding / value | Consequence |
| --- | --- | --- |
| Module resolution | Source selector resolves to a particular module/package origin | Same spelling from distinct selected origins need not denote the same symbol |
| Symbol identity | `symbol @x:T` introduces a nominal identity S | Bare `x` supplies S at runtime, including when `@x` has no installed value. |
| Compile-time alias environment | A module-local spelling such as `@target` denotes S | Aliases disappear from runtime access; multiple aliases of S denote the same dynamic variable |
| Runtime dynamic environment | S has a current runtime value in the Actor's active binding context | Reads access that value; `effect` installs a scoped binding and restores its predecessor on exit |

Conceptually, compilation resolves `local spelling -> symbol identity S -> program-specific TLS location`. Runtime `@x` accesses the value at that location. WPO can lower a known identity directly to a slot or specialize away the access; this requires no runtime alias map, string interning or symbol dictionary. S's semantic identity is distinct from the physical offset chosen for one compiled program. No particular identity encoding is selected.

The alias environment is a compiler name-resolution relation, not a set of lexical symbolic variables. A module can call S `@x` and another module can call the same S `@target`; both access the same Actor-local dynamic binding. `effect @x <- 2` binds S and yields void; `@x = 2` is invalid. Functions' ordinary lexical parameters/constants remain non-`@` values and do not gain permission to read effects.

In declaration and selection syntax, `@name` identifies the symbol in the directive. In an expression, the bare name supplies the identity resolved for that spelling. A symbolic value read `@name` accesses the current runtime binding. Each keeps its own type and availability checks.

### Identity introduction versus procedure installation

A symbol declaration registers an identity, declared TLS contract and local access name. Bare `p` names that symbol object; it is not a second ordinary callable alias. Declaring a procedure symbol establishes its family. A bodyless callable header records a signature declaration. A method definition contributes an executable body to the family. Installing a current TLS handler is a separate effect. For a symbolic proc, perform/behave resolve the installed handler. A free-standing value expression `@p` rejects. Effect-destination syntax identifies the slot.

| Operation | Semantic result | Runtime installation |
| --- | --- | --- |
| Declare/select a symbol | Introduce or alias its identity and semantics. | None from selection alone. |
| Define/extend a symbolic callable | Construct receiver-local method information under selection permissions. | None without effect. |
| Local body `effect proc @p(...) { ... }` or `effect @p(...) { ... }` | Check the single local method against the slot contract. | Install its anonymous family in the current scope. |
| `effect proc @p;` | Activate the lexically selected compatible family. | Install it until scope exit. |
| `effect @p = source;` or `effect @p = @source;` | Assignment installation of a symbolic procedure. | Reject. |

Two names for one symbol identity address the same TLS slot. Static name/identity aliasing supplies no runtime installation or access to a stored procedure value.

<a id="combined-using-and-identity-checked-abbreviation"></a>
### Source selection and explicit installation

Using/import/mixin composes module information according to existing permissions and selected contexts. Exporting a symbol-identified callable publishes its entire method set. Selecting a bodyless contract does not fabricate an implementation. The selected command entry determines the candidates for [entry procedure family defaults](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults). A dependency can still execute explicit effects in its once-only initialization.

A kind-qualified procedure selector introduces the published symbol at a free name. A repeated selection must agree on identity and satisfy the verb’s family rules. An explicit installation acts on the selected identity when its effect executes. [Procedure family selection](ModuleWorlds.md#selecting-a-symbolic-procedure-family)

A vocabulary supplies identities without a default binding. In the selected model an integration selects those identities and source semantics, then activates the intended handler definition. This separation preserves H-109/H-140 once-only incorporation and H-166 resource lifetime while making the receiver’s runtime mutation visible.

<a id="import-time-alias-translation"></a>
<a id="mixin-time-alias-translation"></a>

### Body templates in the receiving module

A body selected by `mixin` is a code template in the sense of C++ template instantiation. Reason about the result as if the author had written the selected body in the receiving module at the mixin site. Apply the supplied symbol mapping and check the resulting definition there. The receiver’s ordinary type, access, owner and capture rules apply. Installing the resulting symbolic procedure is a separate, explicit effect.

The receiving module can supply a local symbol for a role used by the source body. The example names the local symbol first and the source role second.

```cod
symbol @step : proc() -> i64;
symbol from "./application-vocabulary.cod" @cell as @target;
symbol from "./model-vocabulary.cod" @gain;

mixin "./model.cod" proc @update as @step
    with { @target as @tgt_neuron; };

effect @target <- 2;
effect @gain <- 3;
effect proc @step;
```

In the `with` clause, `@target as @tgt_neuron` supplies the receiving module’s `@target` wherever the body uses its `@tgt_neuron` role. If the body uses `@gain`, the omitted entry resolves the same spelling in the receiver. The receiver must supply the required symbol and its type. A matching spelling can denote a different nominal identity in each module.

Resolve the roles before checking symbolic reads, effect targets and procedure calls or determining captures. The map applies to this instantiated body. The source module keeps its own definitions and once-only initialization. In the example, `as @step` names the receiving definition. When `effect proc @step` executes, its handler captures the required bindings. Subsequent `perform` and `behave` calls follow their ordinary replay and current-binding rules.

The prototype’s bounded mapping checks cover unknown and repeated source roles and two source names for one symbol identity. The latter can map to one receiving identity. Assigning those names to different receiving identities splits the source identity and the prototype rejects it. Two independently declared source symbols mapped to one receiving symbol present a separate [deferred design question](../docs/DesignTopics.md#body-mixin-templates). Current seed and booter delivery excludes body instantiation. Existing selector syntax and diagnostics can be checked independently.

### Syntax and practical use

Use `symbol @local:T` to declare a fresh identity and `symbol from "./vocabulary.cod" @source as @local` to select a published identity. Braces can group selections from one source. Resource selectors include the kind of each symbolic item, as in `using "./hooks.cod" { var @sout, proc @flush }`. Callable uses resolve local names. [Module selection](ModuleWorlds.md#default-and-complete-public-selections)

Keep source provenance at declarations/selections and short names in procedure bodies. A local alias rename accompanied by the corresponding explicit mixin-map update should preserve the selected identities and runtime behavior. Auto-matching source-body spellings is convenient, but a change to one side alone can change or break the correspondence; navigation and diagnostics should show the resolved identities, not just matching text. Ambiguous aliases should require explicit disambiguation instead of depending on selection order.

Symbol selection still triggers source execution under H-109, after complete scanning and during entry-driven composition. The source top-level scope remains alive until process exit under H-166; identity-only selection still does not select a bound resource under H-110’s resource-selection rule. H-140 makes repeated encounters reuse the module incorporated at its first encounter. In `symbol from "string" { @sout }`, the braces group identity selections. A subsequent read through the local name uses the selected identity. H-214 requires calls to use the selected local callable name.

Rust's `use path as name` illustrates local aliases for explicit source paths. Racket's `only-in`, `rename-in` and `prefix-in` illustrate selection and spelling controls. These are useful naming comparisons; they do not supply CoD's dynamic-variable, destination-binding, capture or body-mixin semantics. [Rust Reference](https://doc.rust-lang.org/stable/reference/items/use-declarations.html), [Racket Guide](https://docs.racket-lang.org/guide/module-require.html).

### Module origins without local module names

A module path identifies the source of a selection. Calls use the local name, a receiver, a selected operator or a symbolic procedure call. A diagnostic can show the defining module and the local spelling used at the call. An explicit callable import chooses the family to extend. [Type-associated method visibility and extension](DomainLanguageDesign.md#type-associated-method-visibility-and-extension)

### Explicit callable aliases

Selecting a symbol retains its declared type identity, even if the local type name is shadowed. Selecting a type carries its public OO behavior. Selecting a free family explicitly makes its whole overload set usable by its local name. [Type selection and free callable names](ModuleWorlds.md#type-selection-and-free-callable-names)

The form `import "module" operation as local_operation;` selects a source-preserving callable alias with extension permission. An alias names the selected callable in its import context. H-230/H-232 gives receiving-context callable adaptation and same-alias unions distinct identities while retaining source method definitions; this is not body redefinition as mixin does. Compile-time aliases must not be confused with an explicit effect that installs a value under a predeclared destination identity. The local spelling is not the signature's identity.

A bare call uses the local callable binding. A dotted call can reach a public free callable in the nominal receiver’s defining module after member lookup and the caller’s free-family selection have supplied no applicable method. Ambiguity at a winning tier is an error. Distributed abstract methods still depend on the declared conformance and the selected views. [Named dotted calls](../spec/Calls.md#named-dotted-calls)

A private helper remains a source lexical definition even when its enclosing imported helper adapts public callable dependencies. That selected implementation context propagates through the private body; an unrelated same-spelled receiving definition does not replace it. Direct using/import/mixin of the private name still requires an export.

### Captured callees and selected implementations

A symbolic call uses the active handler definition. Selecting a helper with `using` preserves its source interpretation. An `import` can adapt the helper’s ordinary method calls under the receiving interpretation. Neither operation installs a handler.

For example, take a helper computing `score(x) + @bias`. A source `score` returning 1 and an adapter returning 7 give direct results of 6 and 12 when the current bias is 5. If a handler definition calls the adapted helper and activates with bias 1, `perform` yields 8 and restores the caller’s 5. Calling the same handler with `behave` yields 12. A router can invoke another installed handler through its symbol under the same replay and restoration rules.

### Callee selection and argument rebinding

Symbolic invocation uses the selected handler activation. Argument effects execute in the caller’s environment. `perform` temporarily establishes the selected handler’s snapshot and `behave` uses the effective bindings at invocation. Restoring the handler’s scope preserves changes already made by argument evaluation. H-148 covers written-order argument preparation and conversion. A general ordering guarantee between callee selection and effectful argument evaluation requires its own qualification.

### Explicit conformance: declaration permission and consumer visibility

H-218 permits `data D <: A;` to add conformance for an existing data identity, including declarations in different modules and more than one abstraction. Available signatures never infer conformance. H-220 requires an adapter to import the ADT before declaring such a relation. Using the ADT is insufficient to authorize the declaration; using the adapter is sufficient for consumers to obtain that declared relation. Visibility to use and permission to extend are separate facts.

Source-preserving functions/procedures retain their source body, non-callable lexical bindings and captured values. The native implementation retains source-family provenance while selecting ordinary methods under distinct module/context identities; it does not accumulate every caller-visible method. H-230 requires distinct extension/union identities; H-232 gives using the preserved selected context and import the receiving implementation context; compound alias/context conflicts remain to be specified. H-229 preserves established conformance of concrete arguments through broad constraints and nested traversal, without publishing unrelated caller type relations. Operator/intrinsic candidate lookup remains lexical. Mixin checks the redefined body in its receiving context: interface use needs the corresponding adapter view, and declaring new conformance needs import permission on the ADT. This is independent of perform/behave's dynamic-value selection. No new effect binding, body capture, region permission or runtime type field follows from conformance.

D-07 illustrates selecting the data type through an adapter with using. Explicit export/re-export and export import have a bounded implementation; H-491 additionally specifies publication-only export from, which is not implemented; broader publication choices remain pending. Neither requires module-qualified calls or a runtime interface registry. A source body may use its own declared relations without exporting those facts through every callable selection. Once-only incorporation and explicit alias availability retain their existing rules.

### Disjoint declarations and exempt inheritance paths

H-527 selects the direction `type disjoint A, B, C;`, including larger lists. One declaration constrains every unordered pair of distinct resolved endpoints; textual order within the list does not establish priority. Aliases resolve before comparison. At least two distinct endpoints are needed; duplicate identities should diagnose rather than become a self-disjointness claim. Pair constraints are symmetric, but disjointness between A/B and B/C does not imply disjointness between A/C.

This is **disjointness with existing endpoint-ancestry exemptions**, not an unconditional assertion that the endpoint types have no common values. H-528 fixes the inheritance graph in the fused world before execution. Source declarations and module incorporation supply static evidence; no runtime inheritance mutation, runtime constraint publication or startup scheduling is involved. H-532 fixes declaration authority below; formal validation remains under review.

#### Exemptions are existing ancestry among listed endpoints

H-534 defines the exemption narrowly: an inheritance relation already established **between types named in the disjoint list** remains admitted. The disjoint rule prevents adding a previously absent relation between those endpoints later during static preparation/fusion. Existing intermediate nodes may explain that relation; they are ordinary type-graph evidence, not a separately copied exemption graph.

```cod
type Exception;
type Error <: Exception;
type disjoint Error, Exception;   # Existing Error → Exception remains admitted.
data MyError <: Error { code:u64 }  # Also an Exception through that ancestry.
```

The retained frozen type graph already represents the admitted endpoint ancestry. There is no requirement to copy every path, snapshot each whole module graph, grandfather arbitrary old common conformers or keep a separate per-constraint exemption-path catalogue. Constraint origin and ordinary declaration/relationship evidence are still needed for authoring, publication and diagnostics; that is distinct from duplicating ancestor paths. A candidate new relation must not be installed and then used as the proof of its own exemption. During module composition, retain the selected source-world meaning rather than treating every relation in a newly combined graph as previously admitted.

Consequently an old data type conforming independently to unrelated A and B is not exempt merely because it predates type disjoint A, B. There is no pre-existing A/B ancestry to supply that exemption; such a type is a conflict when validating the constraint. Conversely an existing B <: A relation permits the overlap inherently inherited by B and its descendants. This scopes the negative fact precisely instead of claiming an empty intersection whenever a constraint exists.

H-535 confirms the general rule: a subtype cannot independently declare two types from the disjoint list as parents. Existing ancestry among the listed types permits the relationship inherited through one selected parent; it does not permit adding another independent parent relationship to a subtype that already entered through a different listed type. This is the mechanism that also enforces H-526's checked-to-Error rejection, not an exception-only special case.

```cod
type A;
type B <: A;
type disjoint A, B;
data X <: A { code:u64 }
data X <: B;                  # Reject: a second independent listed parent.

data Y <: B { code:u64 }     # Accept: A is inherited through existing B → A.
data Y <: A;                  # Accept with warning: Y → B → A already exists.
```

The two declaration orders differ because only the second example's final statement asserts an already established relationship. A rejected new relationship cannot retroactively make an earlier declaration redundant. Check inherited relationships too: an intermediate parent or alias must not hide independent conformance to both endpoints. Reuse the ordinary graph and source/selected-world evidence for these checks; no exemption-path catalogue is required.

Multiple applicable constraints remain conjunctive. Their originating identities, endpoint lists and selected-world meaning survive import/re-export; declaration deduplication does not authorize replacing an older contract or inventing receiver exemptions. The source graph and constraints freeze before execution, and module traversal/cache order does not manufacture an earlier relationship.

#### Redundant shorter paths and intermediate method contracts

H-530 refines H-529's treatment of redundant paths: when the source and target already have an established indirect subtype relationship, a new shorter declaration is accepted with a warning. It records a redundant assertion of that existing relationship, not a new independent route or an enlarged exemption. The witness must already be established without the new declaration; a later relation cannot justify it retroactively.

```cod
type Resource;
type Reader <: Resource;
type disjoint Reader, Resource;
data File <: Reader { id:u64 }
data File <: Resource;           # Accept with warning: File → Reader → Resource.
```

H-531 explains the warning's purpose: the shorter declaration may reveal that the author has overlooked the intermediate abstraction's methods and believes only the higher parent's contract matters. The compiler must not assert that this was the author's intent or that an implementation is actually missing. It should show the existing path, identify the intermediate abstraction(s), and explain that the direct declaration does not bypass their method contracts or existing method-selection behavior. Suggested wording:

```text
warning: File already conforms to Resource through File → Reader → Resource.
note: declaring File <: Resource does not bypass Reader or its method contracts.
      Check the Reader requirements if the direct declaration was intended to replace that path.
```

Preserve the effective inheritance/conformance graph and all intermediate obligations. A shorter source path does not make the higher-parent method more specific: existing nominal specificity, not inheritance-path length, still governs dispatch. Retain the source declaration and its diagnostic/proof mapping; acceptance of redundant evidence is not permission to silently edit the author's text. Implementations may already come from visible generic or separately supplied methods; the warning does not demand that File redeclare them. H-216/H-218's demand-based checking remains: an unused missing implementation is not newly rejected just because this warning is emitted. When several witness paths exist, a compact diagnostic can show one established path and provide locations for additional evidence; it must not imply that unshown intermediate contracts disappear.

A checked Failure <: Exception acquiring Failure <: Error is not a redundant declaration: no prior Failure → Error relation exists. H-535's general disjoint rule rejects it, satisfying H-526's required checkedness stability. A new relation cannot retroactively turn the earlier declaration into a redundant assertion.

#### Authority to declare a constraint

H-532 requires the declaring module to have authority over at least one endpoint of **each unordered pair**: the endpoint is defined by that module, or explicitly selected through import with extension permission. Merely using a foreign type supplies no such grant. Resolve nominal identities and the applicable import binding at the declaration point; a local alias for a foreign type does not count as defining that type. Ordinary source-name/selection availability and extension permissions remain in force.

```cod
using "a.cod" A;
using "b.cod" B;
type disjoint A, B;          # Reject: neither endpoint supplies declaration authority.

# Alternative selection in a module that intends to declare the constraint:
import "a.cod" A;
using "b.cod" B;
type disjoint A, B;          # Authoring permission satisfied; paths still need validation.
```

For an n-ary declaration, the equivalent concise condition is that at most one distinct endpoint lacks declaration authority. Defining local C does not authorize the A/B pair in type disjoint A, B, C when both A and B were merely used. The diagnostic should identify an unauthorized pair and explain which import/definition grant is missing; it must not silently rewrite using to import, because the selections have their own contracts. An import grant permits declaring the constraint, not violating an existing one or enlarging another declaration's exemptions.

This check applies to authoring a **new** record. Consuming a public record through using/import, deduplicating the same originating record or re-exporting that unchanged record does not author it again and needs no new endpoint grant. The original authority/evidence travels with its provenance; consumers must still satisfy the constraint. Automatic type-carried evidence therefore remains compatible with H-527's using path and does not grant consumers new extension permission.

#### Public evidence travels with selected types

H-527 makes the disjoint record and its exempt paths public when any participating type is exported. Using/importing a participating type carries the corresponding constraint evidence automatically. Treat an n-ary declaration as one complete contract: selecting A from a declaration covering A/B/C carries its pair constraints and established endpoint ancestry, including the B/C constraint. Selecting a subtype also requires the applicable ancestor evidence; erasing it through a broad alias or an intermediate re-export must not bypass validation.

Publication is part of the completed static module interface. An export appearing textually before the disjoint declaration still publishes its applicable record; this does not backdate or newly establish an endpoint ancestry relation. Evidence must retain referenced type and relation identities, including intermediate path nodes needed for validation and diagnostics. It does not by itself introduce every referenced name into the receiver's explicit namespace, select every associated callable, expose private fields/bodies or grant extension permission. Ordinary source fallback/private-name rules continue for name lookup; the explicitly public relation/path facts themselves cannot be hidden in a way that prevents checking.

A receiver validates applicable local and selected-source constraints against the admitted type relations before freezing its world. Contradictory combinations reject with the declaration and relevant relationship evidence. Receiver traversal/cache discovery order cannot establish ancestry or choose a conflict winner. Keep stable record/group identities, selected-world meaning and dependencies; an anonymous pair without its meaning in the existing type graph is insufficient.

#### Shared information and remaining validation boundaries

[H-533's module-world pool candidate](ModuleWorlds.md#shared-disjoint-information-per-module-world) can share constraint records without duplicating them for each type. Defined/imported type information selects the receiving world's pool, while using retains its source-world association. That is a representation candidate under review, not a new nominal type identity, a complete constraint-applicability rule or a permanent pointer ABI. H-534 removes the need for a separate old-path snapshot catalogue; existing type relations supply endpoint ancestry.

- **Static evidence:** declaration-only module cycles remain allowed under D-15. Independently grounded type declarations may be established within an import cycle; self-dependent justification cannot supply an already existing relation. This is ordinary static relation/admission evidence, not a new exemption-history solver or runtime schedule. Future/self-dependent evidence cannot justify H-530's warning-only shorter declaration.
- **Selected worlds and publication:** a pool reference must preserve inherited public constraints, local constraints involving source-preserved using types and publication filtering. Source type information remains read-only; aliases must not evade applicable local contracts. Precise overlap consequences, not bare pool membership, govern coverage/overload/optimization.
- **Implementation scope:** reuse the frozen nominal graph and existing conformance evidence. Per-world indexes and shared record references are possible mechanisms; no copied path inventory, complexity guarantee or runtime inheritance update is selected. Generic/cyclic checking stays within D-26's finite evidence and resource-diagnostic boundaries; a missing proof is not a demonstrated contradiction.

**Acceptance:** n-ary pair symmetry without disjointness transitivity; existing ancestry between listed endpoints; descendants inheriting that relation; rejection of newly introduced endpoint ancestry or a subtype's second independent listed-parent relationship; unrelated old common conformers supplying no exemption; the X/Y order distinction above; redundant shorter declarations with prior-path/intermediate-method warnings; per-pair authoring grants; original complete-record publication/using/import/re-export; local/source constraint combination without private-record leakage or alias bypass; grounded static evidence and deterministic frozen-world conflicts; unchanged checkedness/demanded method checking; and no separate exemption-path store or runtime mutation. Physical pool representation and finite generic/cyclic proof procedures remain separately scoped; there is no source implementation evidence.

### Explicit publication and extension identities

H-231 makes module resources private unless declared with export. Using/import/mixin, symbol selection and receiver-based lookup must respect that boundary; an alias or selected type cannot bypass it. Public source bodies can use their own private dependencies without making them directly selectable. H-233 requires a receiving alias to have its own explicit export before it can be selected again. The confirmed shorthand export import performs the normal import and publishes everything that statement selects, including the public OO behavior of a selected type, within source privacy constraints. The proposed export list and outstanding conformance/conversion bundle details are in [D-07](DomainLanguageDesign.md#explicit-exports-and-private-module-resources); the prototype supports single-name export declarations and export import. H-491 selects export from with optional public renaming: publish the source object without creating an own local alias or extension target, allowing a distinct private local namesake. This new form, grouped lists and broader bundle support are outside current implementation.

H-230 requires distinct callable identities for extension modules. Different local aliases preserve their selected method sets; same-alias composition of versions of the same semantic callable creates a virtual union identity in the selecting module. The required base/extended/indirect example is1,7,1. The [helper-context example](DomainLanguageDesign.md#extension-module-callable-identities-and-local-unions) has a confirmed result under H-232: using base twice gives2, while import base twice gives14 through the receiving score implementation. A later using preserves the selected exported context. This adaptation does not change symbol identity, dynamic bindings, capture mode, source globals or general lexical body resolution; mixin remains body redefinition. H-253 requires conflicting inherited and receiver-selected overloads to reject during import adaptation; no alias/identity priority silently selects a winner. Explicit arbitration syntax remains future design.

### Implementation boundary and acceptance

The selected module contract uses using/import for existing definitions and mixin for receiver-local definitions. Source-preserving selections retain types, lexical resolution and captures; a kind-qualified procedure `using` or `import` introduces the published identity into a free name and reuses a matching identity. A distinct occupied identity conflicts. `symbol from` remains available for explicit identity selection. After startup, a scoped handler is installed by executing an effect expression. Resource selections spell the kind, for example `proc @step`. Direct named-callable extension requires import under the extended local alias. The module contract keeps semantic-family provenance separate from extension/local-union identities and checks exports for every cross-module selector. Original methods with no ordinary callable dependencies deduplicate across contexts; distinct observable contexts are not silently erased. Import stores a receiving implementation context, using preserves the selected context, and scope restoration prevents cross-alias leakage. Selecting a type establishes lower-priority lookup through the source's published namespace, making associated behavior available along with its other public names. A bare ordinary call uses a local or explicitly selected free family. Explicit callable imports retain their extension rules; symbol from establishes the same public-source fallback. The complete new surface is not established by this implementation evidence. Original methods deduplicate across paths. Cross-alias grants and extension of unrelated merged callable families remain separately scoped. These limits do not change the separate declaration rules for compiler operations.

A body mixin instantiates the template in the receiving context. Source initialization and the source definitions keep their own identities. The [deferred template design](../docs/DesignTopics.md#body-mixin-templates) covers mapping and eligible forms. Unit selection follows its own contract.

## Vocabulary modules and procedure reuse

Vocabulary modules publish common symbol/type identities and callable contracts/methods. Primarily abstract types and supporting ADTs allow independent worlds to agree on meaning. Selecting a symbol supplies no default TLS value. Export of a symbol-identified callable includes its whole method family; view compatibility is separate from privacy.

| Semantic selection | Body and non-callable lexical context | Callable interpretation |
| --- | --- | --- |
| `using` | Preserve the source definition. | Preserve its selected interpretation; no extension permission. |
| `import` | Preserve the source body and non-callable bindings. | Admit receiver-local extension and the selected receiving interpretation. |
| `mixin` | Redefine the body in the receiver. | Resolve under that receiving definition, with explicit symbol mapping where supplied. |

These compile-time operations neither install a TLS binding nor snapshot runtime values. Activating the symbolic definition selects its family and snapshots the required symbols. Source lexical slots and actual owners keep their defining identities.

When an installed definition activated with @x equal to 1 and the caller subsequently installs 7, perform replays 1 and behave sees 7. Both use the selected handler’s family and interpretation.

H-230’s base/extended/indirect `1,7,1` and H-232’s using/import interpretation remain acceptance constraints. Source body/non-callable bindings and independent identities persist. Equivalent definitions may share machine code, but merely removing the one-method guard or renaming an internal identity cannot implement family values.

## Functions and procedures

H-197/H-198 establishes functions as lexical callables that may operate on explicit memory and explicit-argument system intrinsics without reading or writing dynamic bindings. Procedures may additionally use dynamic context. An ordinary function may write through explicit writable inputs. The [pure contract](ConstFunctionsAndTailCalls.md#boundary-of-a-const-function) has additional restrictions.

A function definition binds a lexical name and cannot access dynamic effect variables. A procedure may have an ordinary lexical name or belong to a symbol-identified module family. A reached effect with local methods installs them as one anonymous handler. Both procedure forms may use effects; lexical naming does not make a procedure a function. Ordinary calls in a function require a function target. The [Reuse operations](#reuse-operations-in-functions) can enter a registered manager’s procedures. Under [H-603's generator boundary](RangedForAndGenerators.md#callable-kind-and-supplied-body-effects), yield transfers control to the caller's lexical loop body; that body is not an ordinary call made by the generator. A procedure caller may therefore use procedure operations in the body of a for invoking a func generator. The generator's own statements, ordinary callees, yield operands and cleanup retain the function restriction.

A lexical procedure keeps its definition context. A helper that reaches perform/behave can be invoked [by its definition](#definition-installed-effectful-procedures); invoking it through an ordinary callable value rejects. Assignment of a lexical procedure to an effect slot rejects. Procedure mixin redefines a source body in the receiving context.

H-185 specifies the call forms: `p(...)` resolves a lexical procedure; `perform @p(...)` and `behave @p(...)` resolve a procedure through its symbolic binding. H-189 makes direct lexical calls use the caller's current dynamic bindings. `perform` temporarily installs the selected handler’s saved bindings; `behave` uses current values. A [bottom-returning here symbol](../spec/Calls.md#bottom-returning-here-symbols) gives `behave` one additional case. For example, the game supplies a lexical return destination for the active `@endGame` binding. Direct `@p(...)` uses the lexical family for a procedure symbol and the installed function for a [function-valued symbol](#calling-a-function-valued-symbol). An ordinary function cannot invoke a procedure or read a dynamic binding.

For example, replaying a saved handler with `perform @p(...)` can observe a different binding from calling it with `behave @p(...)`. [Procedure call forms](../spec/Calls.md#procedure-call-forms)

### Forwarding a synchronous exit through a symbol

In the [game example](../docs/IdiomaticCoD.md#let-a-nested-input-handler-finish-the-right-loop),
suppose `runGame` calls `updateWorld`, which calls `handleInput`. With explicit
[`here` forwarding](CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable),
both helpers would take the two callbacks as arguments. With
[here symbols](../spec/Calls.md#bottom-returning-here-symbols), the current bindings supply
them implicitly. In both versions `return score` completes the particular invocation of
`runGame` that supplied the body. The bare `return` completes the supplying `runApp`.
A nested game shadows `@endGame` while continuing to use the same `@quitApp`.

The [incoming effect check](#family-wide-effect-requirements-before-20) accounts for both
symbols at `handleInput` and through `updateWorld`. The game supplies `@endGame` locally and
passes the requirement for `@quitApp` on to its caller. The application supplies `@quitApp`.
Independently check the lifetime of the selected body's lexical slots, actual owners and
failure boundary. A saved binding can be restored only while those dependencies remain live.

**Implementation approach.** Reuse the synchronous `here` descriptor and protected return
path. Install the checked entry with its live lexical context and destinations. At `behave`,
select that binding and invoke it under current dynamic bindings. Even a helper with no
explicit callback must propagate an outward return from a callee. Carry its destination and
payload through each helper's cleanup until the matching activation receives it. The installing
procedure itself must recognize that destination even when its local installation discharged
the incoming requirement. This also applies when the helper is compiled separately.

Check both routes with the same events and cleanup trace. An inner win delivers 42, the
restored outer game can deliver 43, and quitting from the nested game skips both pending
score updates. A successful return passes ordinary catches. A failure preparing the score
belongs to the invoking helper, while a failure escaping the body follows the installation's
lexical failure boundary. Use the same [cleanup rules](../spec/Iteration.md#effects-failures-and-cleanup)
on both routes. Only the explicit callback has a receiving call for a callback-level `break`.
The installed body's `⊥` contract rules out normal feedback to the helper.

### Lexical calls and shadowing

An inferred owner name in `where [owner o]` is a const lexical binding. Choose a different owner name if `o` already denotes a visible symbol. The owner’s ordinary access and allocation constraints still apply. [Owner bindings](RegionalOwnership.md#region-owners-with-root-policy-access)

A [symbol identity name](#the-bare-symbol-name-at-runtime) remains visible throughout its lexical scope. Check incompatible declarations when introducing their names. Symbol reads, effect destinations, touch, direct calls, perform/behave, deferred operations and type inspection use the resolved declaration identity. A separately defined callable retains its own definition-site lookup.

Ordinary call syntax resolves the nearest lexical binding (H-257). In `apply`, the parameter named `callback` shadows the module function. The argument supplies a capture-free function value with a statically known signature.

```cod
func callback(x:u64) -> u64 { x + 1u64 }
func selected(x:u64) -> u64 { x + 20u64 }
func apply(callback:func(u64)->u64, x:u64) -> u64 { callback(x) }
```

At module scope `callback(3u64)` returns 4. The call `apply(selected, 3u64)` returns 23 because the parameter supplies `selected`.

With a scalar parameter `callback:u64`, the same `callback(x)` expression rejects at the call site. Lookup has already selected the scalar. A synchronous `here` parameter also supports ordinary call syntax within its permitted lifetime. A named procedure can be called directly in a procedure context. Its name cannot initialize an ordinary callable variable, parameter or result. [Callable value kinds](CallableStorageAndHereAccess.md#callable-value-kinds)

A parameter or local declaration that shadows an outer local, module callable or module value/type binding emits `[-Wshadow]`. `-Werror=shadow` or the general warnings-as-errors option makes it an error. Same-scope duplicate declarations remain errors.

### Callable declarations and methods

A callable identity can exist without any executable methods. Its signature declarations and its methods are separate module-world information. Using/import, explicit exports, aliases and receiver-local merging apply to both; selecting or exporting an unimplemented declaration does not execute or fabricate a body. A demanded call requires an applicable implementation. A method family may contain both function and procedure methods. A bodyless declaration sets the maximum callable kind for the inputs it covers. A `func` declaration requires a function implementation. A `proc` declaration admits either kind. Each selected implementation must satisfy every applicable declaration, including its result, access and owner requirements.

Resolve overloads by the ordinary argument rules. Callable kind cannot distinguish otherwise identical signatures, break a tie or cause selection to fall back to a less specific method. In an ordinary call from a function, every possible selected target in the call’s interpretation must be a function. A procedure caller may enter either kind. For example, a bodyless `proc lookup` over `map[K,V]` can serve a function that calls the bundled dictionary method. If the actual map could also select an audited procedure, a procedure caller can perform the lookup. A function caller must have evidence that dispatch at its call can select only functions. Check the [family’s incoming effects](#family-wide-effect-requirements-before-20) in either case. [Catalog lookup](CollectionsAndBuiltinContainers.md#maps-and-dictionaries)

H-258 requires parameters and an explicit return type on a bodyless declaration; an untyped identity-only `function score;` is not supported. Generic declarations and methods use compile-time type parameters, including abstract upper bounds, and a final variadic parameter:

```text
function score(x:T) -> i64 where [T <: Metric];
function combine(first:T, rest:T...) -> T where [T];
proc dispatch(first:T, rest:T...) -> void where [T];
function pair(x:T, y:U) -> i64 where [T, U];
```

A named definition can also register a [group of methods](#grouped-method-definitions-and-value-dispatch) under one public header. Type parameters are inferred from argument type evidence at a demanded call. Repeated occurrences constrain those types to agree; bounds use the caller's selected conformance information. A type parameter that cannot be inferred from inputs is diagnosed. Unique-most-specific dispatch compares signature constraints, including concrete types, bounds and repeated-variable relationships, independently of declaration order. Equally specific candidates remain ambiguous. A family may include fixed methods and one variadic implementation. Its pack length is runtime data. This bounded prototype does not supply generic ADT constructors, explicit type-argument calls or a complete higher-rank type system.

#### Procedure families before the first method

Declaring a procedure symbol such as `symbol @p : proc() -> i64;` establishes its family immediately. It has zero methods until a definition contributes one. The written procedure type constrains handlers installed for that symbol. An ordinary header such as `proc p() -> i64;` likewise establishes a family with zero methods when it is the first declaration. The header records a callable signature promise. A later admissible header belongs to the existing family and preserves any methods already present. The ordinary name `p` identifies a lexical callable. The symbolic name `@p` also identifies a dynamic slot.

The explicit header also establishes the [family-wide checked-exception ceiling](ExceptionControl.md#checked-exception-ceiling-of-a-method-family), including an empty checked set when it omits `throws`. A method contributed through an import must satisfy that published bound even when it is the family’s first implementation.

An empty family participates in `export`, `import` and `using` under the ordinary rules for that kind of callable. A permitted receiver may contribute the first method. A direct call in an interpretation with zero applicable methods fails, as does a name-only installation whose family cannot satisfy the symbol’s declared procedure type. Dynamic invocation can still select a compatible handler installed by another scope for the same symbol. [Publication and extension example](ModuleWorlds.md#selecting-a-symbolic-procedure-family)

### Runtime-array expansion and one variadic parameter

A family may contain fixed methods and **one distinct variadic method**. Apply the limit in each visible family, including at module composition. Repeated selections of one defining method count once. Two distinct variadic methods in one view conflict even before a call.

For ordinary unexpanded arguments, a fixed method can bind a slot with a supplied argument, an explicitly requested default or an implicitly omitted default. All three preserve its membership in the fixed group. Use declared signatures and default presence for matching. Check and evaluate the selected defaults in their ordinary phases. Within a callable family, try applicable fixed methods before its variadic method. An ambiguity in the winning group is an error. Read the [receiver dispatch order](DomainLanguageDesign.md#how-receiver-dispatch-works) when multiple families are eligible. Selection preserves type, access, owner and unit constraints and the original failure path during argument preparation or execution.

A written expansion selects the variadic method and requires the expanded elements to fit its tail. Its fixed prefix still requires independent binding. This rule applies to a literal expansion, a runtime-sized array and an already received pack, including an empty expansion. A wrapper forwarding its pack with `...` preserves the pack call. A library can explicitly unpack two elements and make a fixed-arity call when its algorithm calls for that specialization.

```cod
func put(row:Int64, col:Int64) -> Int64 { 2 }
func put(idxs:Int64...) -> Int64 { 9 }
```

`put(3, 4)` returns 2. `put(Int64[3, 4]...)` expands two values from a static array and returns 9. `put(Int64[3, 4])` supplies one array argument, which neither signature accepts. Forwarding those two indices as `put(axes...)` also returns 9. `put(3, 4, 5)` also returns 9. These results distinguish the source call forms independently of optimization and declaration order.

A matching bodyless declaration and its implementation describe one method. An existing bodyless
variadic promise can still constrain a fixed implementation under ordinary contract checking.
The promise supplies no additional dispatch target.

For the variadic method the final `rest:T...` is one logical parameter after its fixed
prefix. Individual trailing arguments supply its elements. An ordinary runtime-sized array or
forwarded pack can supply that tail with `values...`. Its length never fills missing fixed slots
or changes the selected method.

```cod
func batch_id(id:UInt64, entries:UInt64...) -> UInt64 { id }

batch_id(7, 20, 30)
batch_id(7, entries...)  # entries is a runtime-sized UInt64 array.
batch_id(7, []...)       # The formal supplies the empty tail’s element type.
```

Several expanded arrays can supply the same final parameter in one call:

```cod
func invoice_total(base:UInt64, charges:UInt64...) -> UInt64;

invoice_total(1_000:UInt64, fees..., taxes...)
```

Prepare each argument expression once in source order. For each expansion, prepare its
elements in increasing index order before starting the next argument. If `fees` supplies
10 and 20 and `taxes` supplies 3, the callee receives one tail containing 10, 20, 3.
Preparing an empty expansion still evaluates its expression once. A later expression that
writes into the fees array cannot change independent values already prepared from it.
For an admitted borrowed element the preparation selects the actual target with its existing
access and owner. A later write to that target remains observable through the borrow.

If preparation fails, preserve earlier effects and ordinary cleanup, skip all later arguments
and propagate the failure before entering the callee. These are observable argument rules.
They permit an implementation to avoid allocating a concatenated array when it can preserve
the same observations.

A typed empty array such as `UInt64[]` supplies its element type. Borrowing an element slot from a nonempty static literal gives readonly access in `static`. A formal requiring writable element slots cannot take that loan. An explicit `[]...` needs its element type and
any required owner to follow from the signature or other inputs. It cannot infer either from
absent elements. Ordinary [native coverage](AheadOfTimeExecutionPreparation.md#generic-and-recursive-native-coverage)
and repeated-type constraints apply.

The selected parameter mode governs element passage. Supported value elements are independent values, so writes to callee value elements cannot modify the source array. Borrowed elements retain their actual targets, owners, access and initialization obligations. Expansion introduces no regional copy/move, lifetime extension or permission upgrade. Any dynamically selected borrowed element must retain a statically unique owner; treating the tail as one parameter does not make unrelated owners interchangeable. The same source-order preparation and failure rules apply when forwarding a pack.

No public pack type, heap allocation, permanent ABI or native specialization per length is selected. Arbitrary iterator expansion is outside this initial scope. Initial implementation may accept a conservative, sound subset and diagnose unsupported cases; it must not choose a different overload or discard owner/access/initialization constraints to make an unsupported call run.

**Acceptance.** Accept composed fixed-plus-variadic families in both declaration orders. Reject two distinct variadic methods at their first combination. Check the 2/9 direct and expanded pair, nested pack forwarding, a count match with incompatible fixed index types, fixed-tier ambiguity, and two import paths selecting one definition. For a valid variadic method check empty, singleton and longer array expansion, implicit trailing arguments, contextual `[]...`, and element-type, owner, access and initialization failures. Exercise multiple expansions with empty and nonempty arrays, a later operand mutating the first array, and an earlier failure that skips the later operand and the callee. Preserve independent value elements, borrowed target identities and the bounds policy whenever indexing is supported.

The call contract covers indexing and forwarding. Exposing the whole pack as a storable or escaping value, or introducing a callable conversion beyond the existing declaration/implementation matching rule, would require a separate contract. Ordinary pack indexing and forwarding do not establish the [container length interface](../spec/libraries/Collections.md#collection-operations). A library that offers its own free pack counter must define and publish it.

H-448 separately settles the builtin bounds policy through [D-17](ExceptionControl.md#unchecked-bounds-exceptions-and-optional-checks): out-of-range indexing raises unchecked IndexOutOfBoundsError under default runtime checks, with an explicit compiler opt-out at the programmer's risk. No throws annotation is required for this exception. It does not qualify broader pack operations or change argument evaluation, owners, initialization or the selected user-defined indexing method's contract.

#### Indexed by-value elements

Each by-value argument has storage in the callee's lexical scope. For a by-value variadic parameter,
`bids[i]` selects the corresponding local element. An ordinary read observes its current value.
A write updates it when the declared access permits, including when the caller supplied the element
by expanding an array.

```cod
func opening_bid(reserve:u64, bids:u64...) -> u64 {
    if (bids[0u64] < reserve) { bids[0u64] <- reserve }
    bids[0u64]
}
```

With `submitted[0u64]` equal to 7, `opening_bid(10u64, submitted...)` returns 10 and the caller
still reads 7. The same write through `bids:const u64...` is rejected. Apply the usual [binding
and target qualifiers](RegionalOwnership.md#independent-binding-and-target-qualifiers) and
the ordinary lexical lifetime to the selected storage. An implementation may elide physical
storage when it preserves these observations.

When a body calls another by-value variadic function with `bids...`, the new call prepares each
element from its current value in index order. For example, if the original caller supplied 7
and the first callee wrote 10, the second receives 10. If it writes 12, the first callee still
reads 10 after the call and the original caller still reads 7. This follows the ordinary
parameter rule at each call. A reference to a callee-local element has that invocation's
lexical lifetime.

#### Indexed borrowed elements

Each call prepares its own ordered sequence. For a borrowed formal, `items[i]` selects the target
prepared for that position, with its actual owner and access. Rebinding the caller's source slot
after preparation leaves the earlier selection intact. A write through any permitted reference
to the selected target is observable through every pack position that selected it.

```cod
func update_both(items:u64 in O...) -> u64 where [owner O] {
    items[0u64] <- 12u64;
    items[1u64]
}
```

Given a writable `bid` initially holding 7, `update_both(bid, bid)` returns 12 and the caller
reads 12. Changing just the formal to `items:u64...` gives two independent value slots. With
the same starting inputs the call returns 7 and the caller reads 7. With a readonly borrowed
target the write rejects. A nullable borrowed element retains its prepared presence or absence
and follows ordinary pointer checks.

Forwarding to another borrowed tail selects those same targets. Forwarding to a by-value tail
prepares the current values under the usual read and initialization checks. Returning a borrowed
target requires an admitted result tied to a live input owner. A callee-local value slot or
temporary pack backing has that call's lexical lifetime. The existing bounds rule applies to
either element mode.

### Expression type conversion and assertion

A postfix `:` applies to the immediately preceding operand before an infix operation. Thus `a + b:T` groups as `a + (b:T)`; use `(a + b):T` to apply the operation to the sum. The same grouping applies when `b` is a numeral. For an untyped numeral with a numeric target, the annotation specifies its initial type. A typed operand follows the conversion or assertion rules below. [Literal typing and range](NumericLiterals.md#postfix-type-annotations)

The parser consumes the written target type before resuming expression parsing. Thus `x:T[i]` annotates `x` with `T[i]`, even across a comment or newline. Write `(x:T)[i]` to index the annotated value. Type lookup checks the application after grouping. [Nominal type arguments](DomainLanguageDesign.md#brackets-in-generic-type-heads)

In an expression, a bare target type ends before `in` or `not in`. Thus `7:SheetRow in seen` groups as `(7:SheetRow) in seen`, and `7:SheetRow not in tally` uses the same typed key. The reader determines this grouping before name lookup. Write `x:ref Node in O` for a non-null reference assertion or `x:ptr Node in O` for a nullable pointer assertion. In both forms the owner clause belongs to the assertion. A declaration such as `ref key:K in O` uses the declaration grammar. [Collection membership operators](#collection-membership-operators)

H-453 selects `expression : Type` for explicit conversion/type assertion. It is not a named-argument separator; declaration annotations retain their own grammar. A void target requests [explicit discard](#void-inference-and-explicit-discard). For other targets H-468/H-471 chooses the operation from its concrete types at semantic specialization. An integer literal or backing value with a concrete enum target uses [checked code membership](TypedEnums.md#decoding-an-integer-into-an-enum). When the selected operand is a `raw` place, asserting its ordinary same-type view uses the [author’s readiness guarantee](ConstructionAndAcquisition.md#raw-places-and-explicit-readiness-assertions). A pure numeric value-to-value pair uses the [destination rule](ScalarUnitsAndIndexTypes.md#explicit-scalar-numeric-conversions). Floating conversions round directly. Integer conversions require an exact result and raise InexactError on failure. Ordinary membership assertions follow H-467/H-470: resolve provable success/failure at compile time and check unresolved membership at runtime, throwing an unchecked mismatch. Numeric warnings and bounds-check opt-out do not disable those checks. A numeric payload inside a ref/ptr, unit-bearing type or other nominal contract does not erase that contract or turn the whole operation into a pure numeric value conversion.

Conversion produces a value through an admitted conversion. A membership assertion checks whether an existing value or view satisfies the requested type. Once the assertion path is selected, it invokes no constructor, user conversion, payload copy, graph transfer or method-body probe to make the check pass. Its result retains the value or selected target, actual type identity, owner/locator and permitted lifetime/access. A narrowed reference view is not a new object. Ordinary initialization/passage rules still govern how the surrounding expression receives that result.

#### Void inference and explicit discard

A callable can declare or infer void. A bare return supplies [void inference evidence](CallableResultInference.md#completion-without-a-value). Natural completion of a proc, or a void tail in a func or full-scope here, also supplies that evidence when consistent with its result contract. A use can independently discard a typed result. For example, calling a u64 function for its effects leaves the function’s result contract u64. The surrounding callable can still infer void from its own exits. A throw or an outward return delivers no payload at the expression it leaves.

**Cleanup survives every discard.** Ordinary evaluation and ownership rules determine which obligations exist and who carries them on each path. Discarding a fresh owning result requires its ordinary cleanup exactly once. Discarding a borrowed view adds no referent read and leaves the owner’s release responsibility with its existing holder. Producer, partial-construction and cleanup failures follow their own contracts. This applies equally to implicit discard, omitted result fields and explicit `: void`. [Discarded compound outputs](ConstructionAndAcquisition.md#receiving-specifications)

**Explicit `expr : void`.** Establish the operand’s contract, evaluate it once on the ordinary execution path and discard its result. On success the whole expression has type void. This use of the colon requests discard and requires no runtime membership test, numeric conversion or user-defined conversion. The operation preserves effects, checked failures and the cleanup rule above. Applying it to an already void expression preserves that expression’s behavior.

```cod
func sample() -> u64 { return 7u64; }
proc tick() {
    sample() : void
}
```

Here sample returns u64. The call and its explicit discard execute before `tick` completes naturally with a void result. A receiver ignoring `sample()` likewise leaves sample’s signature intact. The operand must already be well typed: an outer discard cannot repair an unresolved overload, invalid owner or an incompatible normal-result join. Paths can explicitly discard at the point where their own results are established, as in `if (flag) { true : void } else { 17u64 : void }`. At a [loop body with no feedback](RangedForAndGenerators.md#loop-bodies-with-no-result-receiver), each terminal alternative can discard its own independently valid result. The loop therefore needs no common payload type for those alternatives.

#### Type membership and branch refinement

`x isa T` is a built-in `bool` predicate. Resolve T statically, including a bound type parameter. Evaluate x once. Test its actual type, or the selected target’s type for a ref or ptr, against T using the same nominal membership and visible conformance relations as a [nonnumeric assertion](#nonnumeric-assertion-contract) in the selected fused world. An abstract T accepts its conforming instances. Reject a concrete type match wherever the established type facts prove it impossible. For example, `7:UInt32 isa UInt64` rejects at the test. The same rule applies to a [typed case arm](DomainLanguageDesign.md#case-expressions-and-branch-local-variables) and a [typed return guard](ExceptionControl.md#return-state-inspection-and-replacement). A possible membership test yields false for an actual nonmember. Numeric membership uses the type identity and performs no conversion. Folding a known answer preserves operand effects and failures. An unresolved test requires sufficient runtime type evidence.

For `ptr p:Entity in O`, null matches no target type. **A successful `p isa Node` proves both that p is non-null and that its selected target is a Node.** The compiler makes both facts available wherever control flow establishes that result. With Entity and Node declared as in the assertion example below:

```cod
func count_or_zero(ptr p:Entity in O) -> u64 where [const owner O] {
    if (!(p isa Node)) { return 0u64; }
    return p.count;
}
```

A false result excludes Node for that selection. A nullable p might still be null or select another Entity. Inferring a particular alternative requires evidence that it is the only possibility on that path. At a join, a use requires the relevant facts on every reaching path.

**Rebinding a ref or ptr slot invalidates the old target proof for subsequent reads of that slot.** This also applies when an intervening operation can rebind it through a declared place alias. A write to an ordinary payload field leaves the selection intact. A separately bound reference to the tested target keeps its own evidence for as long as its owner is live:

```cod
func previous_count(ptr p:Entity in O, ptr other:Entity in O) -> u64 where [owner O] {
    if (p isa Node) {
        ref saved:Node in O = p;
        p = other;
        # p.count would reject here: other may be null or select a different type.
        return saved.count;
    }
    return 0u64;
}
```

The guard preserves owner, access, initialization obligations and the declared binding mode. It grants no ownership transfer or lifetime extension. The predicate takes a type operand; `p is q` and `p is null` remain target-identity tests. The examples specify source acceptance. Compiler and native support are tracked separately.

#### Nonnumeric assertion contract

In this design example, both concrete types conform to Entity, and the source form is not a claim of parser support:

```cod
type Entity;
data Node <: Entity { count:u64 }
data Edge <: Entity { weight:u64 }

proc node_count(x:Entity in O) -> u64 where [owner O] {
    ref n = x:ref Node in O
    return n.count;
}
```

If the selected target is a Node, the assertion succeeds and n refers to that same target. An Edge produces the unchecked assertion failure before `n.count` when the distinction is resolved only at runtime; a statically established impossible assertion rejects under H-470. Equal layout or field types do not establish nominal compatibility. Abstract targets use admitted nominal/conformance relations in the selected interpretation, including visible adapter declarations, rather than exact-concrete equality or structural method search. Aliases preserve identities; same-spelled independent declarations do not. Broader views retain the actual-type evidence used by later method selection.

The assertion evaluates its operand once on admitted execution. H-470 requires statically proven true checks to need no runtime validation and statically proven false assertions to reject compilation. Removing a redundant check preserves operand effects/failures. Check success and later use concern the selected target, not a second read of a mutable slot; preserve owner/locator and type/layout evidence across lexical relocation. A later reload does not inherit facts about an earlier target. Compile-time failure is not catchable by surrounding try/catch. Ordinary source/type-checking rules still govern unreachable or undemanded code; this decision introduces no blanket diagnostic waiver there.

The failure-category name is **TypeAssertionFailedError** under H-472; payload details remain engineering work. It requires no mandatory throws declaration or catch, but is catchable and follows D-17 propagation, defer/finally, explicit causes and cleanup. Operand evaluation may have its own checked failures; classifying the final assertion as unchecked does not erase them. A failed assertion is an expected outcome of a requested test, not D-26's UnsoundRuntimeTypingError soundness backstop. It does not undo prior writes or allocations. Call argument/default preparation keeps H-458's entry/ownership phase boundaries.

An ordinary membership assertion preserves the actual owner, lifetime, access and initialization obligations. The [explicit `raw` readiness assertion](ConstructionAndAcquisition.md#raw-places-and-explicit-readiness-assertions) relies on the author’s guarantee that initialization has already completed. Where available independent type evidence permits a check without reading payload, it still carries the original init obligation; payload-dependent checks require the payload's ordinary initialization proof. A type check itself does not authorize a new object-header or per-reference owner/type allocation. H-469 places non-null refinement in an explicit predicate assertion or an existing proven branch, rather than adding a null check to a type assertion.

D-26's distinction between known mismatch and unavailable interpretation remains. Sufficient actual identity/conformance evidence may establish success or failure without interpreting payload; being outside the fused catalog is not by itself a mismatch or checked exception. If an admitted operation genuinely requires interpretation that the prepared artifact cannot supply, existing checked StaticallyUnknownTypeException rules apply. Lack of compiler proof/evidence cannot simply be reported as a false assertion or successful cast. Runtime evidence transport and admission coverage retain their implementation/design boundaries.

Callable, generic and aggregate targets use their own admitted compatibility rules; this operator does not create new covariance or structural conformance. A callable-view check cannot invoke a target as a probe, discard required origin signatures, invent an adapter/default capture or bypass native coverage. Detailed callable-view/type-context admission remains separate from H-467's failure classification. Runtime type-valued expression grammar/staging is also not selected by this decision.

**Nullability boundary:** `p : ref Node in O` requires an already established non-null fact, for example from `assert p is not null` or a [successful target membership test](#type-membership-and-branch-refinement) on the same selection. The type assertion does not discharge that separate obligation by throwing on null. Without the fact, reject the requested ref view. For a nullable Entity selection `x`, write `ptr n:Node in O = x:ptr Node in O`. The actual owner must match O and access must permit the requested view, even when x is null. Null yields null without reading a payload. A present Node yields a pointer to that same target. A present Edge discovered by the runtime type check raises `TypeAssertionFailedError`. The result remains nullable, and later use as a ref requires non-null evidence. No form invents an owner for unqualified null.

**Acceptance:** success preserves target identity/owner/access; static mismatch rejects and unresolved runtime mismatch is catchable without throws before dependent access. Preserve operand effects, stable selections across mutation/relocation, actual-type dispatch, init obligations, cleanup and argument/default phases. Include abstract targets, aliases versus homonyms, concrete numeric specializations, explicit non-null proof and sufficient versus unavailable evidence. Invalid owner/access/type syntax remains statically rejected. No compiler or native support is claimed.

#### Julia reference and CoD specialization

Reference review: official Julia documentation and the v1.12.0 core implementation, consulted 2026-11-15. No local Julia interpreter was available; these are documentation/source checks, not executed experiments or CoD authority.

| Julia reference behavior | CoD relevance |
| --- | --- |
| `x::T` checks `isa`, throws TypeError on mismatch and returns x on success. The core validates that T is a type and calls no converter. [Core implementation](https://github.com/JuliaLang/julia/blob/v1.12.0/src/builtins.c#L588-L596) | Supports the selected test-and-preserve assertion model. CoD numeric `:` has its separately selected conversion policy. |
| Abstract targets accept conforming instances; parameterized composites are invariant. Union/UnionAll describe admitted alternatives; `nothing` has type Nothing. [Type manual](https://docs.julialang.org/en/v1/manual/types/) | Use CoD's own nominal/generic relations. Do not import a union/top type, blanket variance or a Nothing-based model of owner-bearing null. |
| `Type{T}` can select the type object T itself. [Type selectors](https://docs.julialang.org/en/v1/manual/types/#Type{T}-type-selectors) | Type-object identity and payload instance compatibility are distinct; CoD type/kind staging remains its own contract. |
| Typed assignment and typed return perform `convert`; expression assertion does not. [Conversion triggers](https://docs.julialang.org/en/v1/manual/conversion-and-promotion/#When-is-convert-called?) | CoD declaration initialization, return handling and expression assertion must retain their distinct rules. |
| Argument type annotations constrain method applicability. [Function arguments](https://docs.julialang.org/en/v1/manual/functions/#Argument-type-declarations) | Assertion cannot add implicit conversion routes to CoD dispatch or satisfy a missing callable method. |

**Concrete-type selection (H-468/H-471).** Resolve the operation using concrete type evidence within the semantic specialization; an unconstrained type-parameter spelling does not force the assertion path. For example:

```cod
func cast(x:T) -> UInt64 where [T] {
    return x : UInt64;
}
cast(7u32);     # Concrete UInt32 -> UInt64: lossless conversion, result 7.
cast(3.5f64);   # Raises InexactError at the conversion inside cast.
```

Pure numeric membership is semantic, not a representation-width or layout test. Bool, nominal ADTs, references/owners, callable contracts and unit identities do not become numeric because their representation contains bits. Existing unit routes and D-16 fraction rules retain their scope; this choice adds no bool conversion, unit erasure or fraction implementation. For nonnumeric assertions, concrete evidence determines admitted compatibility and H-470 applies before execution wherever the current call/specialization is provably impossible.

This fits [D-26's prepared implementation and local-dispatch model](AheadOfTimeExecutionPreparation.md#recursive-coverage-obligations). A statically known pair chooses its operation directly. If the concrete pair is determined only during execution, prepare the required local type-based selector and covered operation/failure paths. Preparing a possible failing branch does not prove the actual call will fail: an unchecked mismatch selected by runtime evidence remains a runtime failure. Conversely, an actually selected, statically impossible call cannot be hidden in a generic wrapper. Source checking and shared/specialized native emission must preserve that distinction rather than change the result through optional optimizer cloning.

No whole callable body per numeric pair, owner instance, argument value or recursion depth is required. The current primitive set is finite; numeric classification (planned `e-wrks/cod-seed`) and native widening (planned `e-wrks/cod-seed`) already provide reusable infrastructure. The explicit lossy paths, expression syntax, diagnostics, assertion evidence and predicate-flow integration still need implementation. Unknown concrete types retain D-26's existing prepared-interpretation boundary; no hidden JIT or universal runtime type converter is implied. This is a feasibility assessment, not measured implementation cost or a claim that the feature is already supported.

**Static resolution (H-470).** CoD rejects a provably false nonnumeric type assertion rather than retaining an executable unconditional failure as Julia permits. Proven success removes validation while preserving operand effects. A known inexact numeric conversion to an integer has an executable failure path that a caller can catch. A compile-time constant context requires a successful value.

Type grammar must distinguish `f(value : T)` from `f(value : T -> parameter)` and preserve callable arrows within types. Detailed type-valued expression staging, broader view/callable admission and proof algorithms remain under review; the generic operation direction and explicit non-null/static-resolution choices are selected. D-16 remains unchanged.

### Predicate assertions and flow refinement

H-469 selects the source form:

```cod
assert predicate;
assert predicate, "error text";
```

`assert` is a semantic checking construct, with a bool predicate and an optional quoted diagnostic literal. The initial message form needs no runtime string type, interpolation or message-producing call. Broader message expressions are not selected. It completes with void on success and creates no new lexical/effect scope. The parser must respect nested expression grammar before the optional top-level comma; `is` retains reference identity semantics and does not become a type-test operator.

Apply H-470's static-resolution principle: prove true and remove validation, prove false and report a compile-time error, otherwise evaluate the predicate once and throw an unchecked assertion failure if false. H-472 names the predicate failure **AssertionFailedError**, distinct from TypeAssertionFailedError for a type mismatch. A false author assertion is a program-author responsibility; throwing this error is correct language execution, not a CoD soundness defect. Predicate evaluation retains its ordinary effects and possible checked failures; the assertion's own unchecked category does not erase them. Even when the result is proven, observable evaluation cannot simply disappear. Optional literal text is diagnostic information, not a payload read or extra business effect.

Assertions remain semantically enforced in optimized builds. A debug-style flag must not erase a check whose successful continuation supplies type/nullability facts. H-448's bounds opt-out and numeric warning settings do not disable assertions. Ordinary exception propagation and defer/finally apply, with no rollback of earlier effects.

Successful normal continuation gains facts justified by the predicate, using the same sound flow reasoning as a true conditional branch. Initially support recognized predicates and common stable bindings rather than requiring a general theorem prover. Unknown proofs do not grant facts; the check may still run, while a later operation requiring an unproved property must follow its existing checking rules. In particular:

```cod
proc checked_node_count(ptr p:Entity in O) -> u64 where [owner O] {
    assert p is not null, "node required";
    ref n = p:ref Node in O   # The preceding assertion established non-nullness.
    return n.count;
}
```

The final `is not null` test reads reference identity without dereferencing its target. A successful check refines the stable selected binding; it does not change its declared ptr type, owner, access, lifetime or payload-initialization state. Rebinding p or a possible alias write invalidates the applicable fact. Testing a mutable field does not prove that a later reload after intervening mutation still has that property; retain a selected local view when needed. Existing proof of non-nullness, including a branch fact or ref input, also suffices without a redundant assertion.

A fact exists only on paths where the assertion succeeds. Catching its failure and continuing does not establish it; a join requires the fact on every reaching normal path. Cleanup that rebinds a relevant slot invalidates it normally. Assertions cannot initialize unread payload, recover expired owners or bypass readonly constraints. Operand dereferences before the final predicate still have ordinary NPE obligations; an assertion is not retrospective protection for them.

**Acceptance:** both spellings; bool-only predicates; static success/failure; unresolved false predicates with optional diagnostic text and ordinary cleanup; once-only evaluation and retained effects; non-null ref use after success; rejection without a fact or after rebinding; no fact after a handled failure; no assertion-elision flag; unchanged owner/access/init, checked operand failures and numeric policy. Source inspection finds no assert handling in the current parser/checker, so this section is a plan, not implemented support. Complete grammar, proof coverage and diagnostic representation remain engineering work within the stated boundary.

### Single-return guards

An ordinary `if (condition)` accepts a braced group or a single unbraced `return` with its ordinary optional operand. A guard used for control alone may omit the empty `else`. Evaluate the condition once. On true, execute the selected return or group. When the alternative is omitted, a false condition continues at the next expression. The spelling applies equally to an early value return and to a bare return from a void procedure.

```cod
func first_index(done:bool, index:u64, limit:u64) -> u64 {
    if (done) return index;
    return limit;
}
```

A single written semicolon suffices for the unbraced return and guard. The usual [semicolon omission rules](#semicolon-omission-and-syntax-ux) apply where the boundary is clear. An immediately following `else` still belongs to that `if`, as in `if (done) return index; else { limit }`. Without an `else`, the next expression starts normally. The ordinary block and separator rules admit a line break between the condition and the return. Only a single return receives the unbraced then-arm spelling. A nested conditional in a then arm still needs braces. A braced effect-only arm may omit its empty alternative under the same fallthrough rule. `if returning` keeps its separate deferred-execution grammar.

An omitted alternative completes normally with no payload. A context that requires a value on that path rejects, including a value-taking initializer or a non-void feedback tail. The ordinary return still contributes to its lexical destination's result checks and runs that destination's cleanup. Inside a single-brace loop body the guard can return from the supplying callable. Inside `{{ ... }}` it returns from that full-scope invocation. [Callable result rules](CallableResultInference.md#results-of-proc-func-and-here-bodies)

### Semicolon omission and syntax UX

**Between tokens, line comments and newlines count as whitespace.** Replacing a `#` line comment and its terminating newline, if present, with a single space preserves the surrounding tokens and their grouping. This applies wherever token grammar permits whitespace, including [before a type argument list](DomainLanguageDesign.md#brackets-in-generic-type-heads). A `#` within literal text belongs to the literal. Indentation and a physical line ending cannot end a statement, insert a semicolon, select an arm, or change a return operand or callback attachment. Design productions to work across lines wherever a token boundary permits whitespace. An identifier or a compound token such as `->` retains its lexical spelling. Newlines inside [triple-quoted text](Utf8Strings.md#multiline-string-literals) belong to the literal. Source locations still refer to the original file.

**In idiomatic CoD, omit semicolons by default.** Write one when the intended parse requires it or when it makes a boundary substantially easier for a reader to see. For example, the final expression in this function is already delimited by the closing brace.

```cod
func increment(n:u64) -> u64 {
    n + 1u64
}
```

**Design the grammar to minimize mandatory semicolons.** Prefer existing delimiters or a deterministic expression boundary when they distinguish the intended forms. When reviewing a proposed mandatory separator, identify the two readings it separates and whether the surrounding syntax already decides between them. Field, enum member and receiving lists use the [field and receiver list grammar](DomainLanguageDesign.md#comma-separated-fields-and-receivers). Bodyless declarations follow their own terminator rules. A semicolon delimits an expression. Result consumption and explicit discard follow the ordinary typing rules. [Callable results](CallableResultInference.md#results-of-proc-func-and-here-bodies)

The parser uses one interpretation independent of overload resolution or runtime results. A valid but misleading spelling can warrant a warning that explains the chosen parse and suggests a clearer spelling. Routine omission needs no warning. Detailed warning analysis follows the compiler-stage policy (planned `e-wrks/cod-seed`).

A current review case is the distinction between a trailing callback and a separate immediate full scope:

```cod
# Assume run has a defaulted niladic callback, so either intent is expressible.
run()
{{ work() }}

# The semicolon ends the call. The next block executes independently.
run();
{{ work() }}
```

Where the grammar attaches the first block as a callback, a suspicious presentation can warrant a warning that the block is passed to run and is invoked only under run's behavior; inserting `;` states the independent-scope intent. An intentionally formatted multiline callback must not warn merely because a newline precedes its block. Exact warning triggers and safe formatter output need focused examples and incremental refinement; indentation is not proof of intent.

[Method-list boundaries](#method-arm-boundaries) require a separator before an arm following a bare expression, or a braced body that ends the preceding arm. A parameterized trailing callback at the direct level of a bare method expression requires outer method braces. Both the parser and planned formatter respect this boundary independently of layout.

Other review cases include return/throw operands across lines, call/index/operator continuations, comments, blank lines and separators inside braced receiving specifications. Preserve D-16’s reserved fraction `//` and `#` line comments. A trailing callback header ends at `) =>`. The braces that follow determine its control destinations.

Acceptance of incremental grammar/diagnostic work should show both the admitted omission and its deterministic meaning, meaningful warnings with valid suggested rewrites for the targeted trap, and ordinary omission/multiline cases without unnecessary warnings. Preserve selected argument order, first-slot callback binding, local returns, captures and cleanup. Current compiler support must be reported separately; this source principle alone does not imply that every illustrated omission is already parsed or diagnosed.

### Trailing callback arguments

A generator declaration with `yields` introduces a first here parameter named `yield`. A `for` body or a trailing single-brace group supplies it. Apply the slot-one rules below to that protocol, keeping the written ordinary parameters, names and defaults in their original positions. A callback-first generator-compatible declaration exposes the same body to a `for` header. [Generalized for-loops](RangedForAndGenerators.md#generalized-for-loops)


A [single-brace here body](CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable) sends an outward return or escaping exception to its lexical supplier. Write the trailing group directly after the call. Within the group, `continue expr;` supplies feedback to the current body invocation. A `break expr;` supplies the whole originating call’s result, even if another function invoked the forwarded formal.

A first parameter declared as a [here callable](CallableStorageAndHereAccess.md#an-effect-in-a-here-callback) accepts either brace form. Forwarding to another synchronous here formal preserves the supplied body, its authority and its control destinations.

The parameter list precedes the arrow. In the double-brace body below, `return` supplies the callback result to `apply`. Header decision

```cod
proc apply(here body(x:u64) -> u64, value:u64) -> u64 {
    return body(value);
}
apply(7u64) (x) => {{
    return x + 1u64;
}};                                      # 8.
apply(7u64 -> value) (x) => {{
    return x + 1u64;
}};                                      # Same binding.

proc invoke(here body() -> u64) -> u64 { return body(); }
invoke() {{ return 9u64; }};               # Niladic shorthand, result 9.
```

The callback is the **first declared parameter**, as in [Julia's do-notation](https://docs.julialang.org/en/v1/manual/functions/#Do-Block-Syntax-for-Function-Arguments). CoD retains its own return, lexical access and lifetime rules. Bind the trailing callable to that first slot before binding the written argument list. Positional arguments then start at the second declared slot and follow the [ordinary argument rules](#named-arguments-defaults-and-complete-binding). The trailing body explicitly supplies that first here parameter. With a generator its declared name is `yield`. With `here pred(...)` it supplies `pred`. This identifies a parameter role during selection. A written label resolves against the actual declared name. The standalone argument `-> yield` requests a declared default for that name. A trailing body supplies a callback, even when that parameter has no default. The example's mapping is `apply(callback, 7u64)`; this describes parameter destinations, not a new evaluation order.

There is no search for a callback parameter later in the signature. A candidate without a first here parameter, with a duplicate value or default request for that parameter, or with another missing required argument is inapplicable. Multiple compatible here candidates still need a unique best match. A declared default on the first parameter is suppressed by this explicitly supplied callback. Defaults on remaining omitted slots retain their existing rules. Calls without a trailing block keep ordinary positional binding. A call may have one trailing body. Any `here` slot can also receive a forwarded callback or an inline literal in the written argument list.

#### Inline here arguments

Write `(parameters) => { ... }` or `(parameters) => {{ ... }}` directly as a call argument. An inline niladic literal uses `() =>`. Ordinary positional or named binding selects its slot. Write the label after the entire literal, as in `() => {{ return 7 }} -> second`. Several slots in one call may each receive their own literal. A trailing body still binds slot one before the written operands are mapped. Supplying that slot twice is a binding error.

```cod
proc use_second(here first() -> Int64, here second() -> Int64) -> Int64 {
    return second()
}

proc outward(here f() -> Int64) -> Int64 {
    return 100 + use_second(f, () => { return 7 })
}

proc local(here f() -> Int64) -> Int64 {
    return 100 + use_second(f, () => {{ return 7 }})
}
```

`outward` returns 7. Its single-brace `return` leaves the callable containing the literal. `local` returns 107 because the double-brace `return` delivers 7 to `second()` and the addition runs. Writing `continue 7` in the single-brace body also delivers 7 to that invocation. An unused literal executes no body. Through forwarding, each supplied value retains its own captures, lexical permissions, cleanup and control destinations. In particular a single-brace `break` targets the call to which that actual was supplied.

Recognize the parenthesized header and `=>` at the start of an argument. Resolve the expected `here` contract independently of the body’s returns and effects. Diagnose a literal bound to a non-`here` parameter or an unresolved contract at its supplying site. This syntax introduces a synchronous argument to the call. Bare grouped expressions, explicit full scopes and the established trailing niladic shorthand keep their grammar.

**Header and expected type.** `(x, index) => { ... }` binds fresh positional parameters of an ordered signature. `(x, index) => {{ ... }}` uses the same header with local callback return. Ordinary annotations can be written in either header. A trailing niladic body may omit the parameter list and arrow. Header parsing uses the closing parenthesis and arrow. The independently selected expected callable signature supplies each parameter's type, val/ref/ptr/init/place mode, owner/access constraints, func/proc kind, result contract and failure requirements. This is contextual declaration checking, not type assertion or a new operation on the callback's parameters. Any explicit ordinary parameter annotations must satisfy that contract; they cannot erase owner/access/init obligations. No default expressions are authored by this anonymous header. For a generator-compatible single-brace here call, the [shared receiving header](RangedForAndGenerators.md#one-receiving-header-for-both-call-forms) accepts the same fresh controls, existing destinations and labelled projections as the corresponding for loop.

For a double-brace body, the selected callable **parameter type** supplies the callback's `throws` contract. Every checked obligation that escapes that body must be covered by it. The body may handle additional failures locally or use fewer than the signature permits. An outer catch around the call, or the receiving procedure's own `throws`, cannot grant the callback a larger interface. The procedure that invokes the callback handles or declares the callback signature's checked obligations as for any ordinary call. For a single-brace group, the supplying call accounts for failures escaping the group after receiver cleanup. [Single-brace failure propagation](CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable)

```cod
using "std:exceptions" NullPointerException;

proc invoke(here body() -> void throws NullPointerException) -> void
    throws NullPointerException { body(); }
proc quiet(here body() -> void) -> void { body(); }

proc use(val e:NullPointerException) -> void throws NullPointerException {
    invoke() {{ throw e; }};   # Accepted by invoke's callback signature.
    quiet() {{ try { throw e; } catch (caught:const NullPointerException) {} }};
    # quiet() {{ throw e; }};  # Rejected even though use declares this failure.
}
```

A callback written at the call site therefore keeps its expected signature. Its body cannot widen that signature, rank overload candidates, or narrow the obligations of a call through that signature. Standalone double braces use the [inferred checked interface](ExceptionControl.md#checked-failures-of-standalone-full-scopes).

The initial shorthand covers a single established fixed-arity callback signature, with an ordered header naming its parameters or a braced receiving spec selecting fields from an established labelled protocol. It does not synthesize multiple methods for `typeof` a callable family, resolve a circular generic result, or reinterpret a pack as several fixed parameters. Richer signatures can use an ordinary explicitly declared callable where compatible; no new method-coverage, variance, pure or parameter-default policy follows. Structural callback results use the ordinary declared result schema and explicit named return form.

**Selection and evaluation.** Bind/check the candidate declaration shapes and independently available written-argument evidence before checking the callback body against one established expected signature. Header arity is syntactic evidence, but do not trial-check its return expressions, outer-slot uses or effects to choose between incompatible expected signatures. If that information leaves ambiguity, reject and require an explicit callable contract or named adapter. Body checking cannot retroactively repair overload selection. A literal written in a func retains func permissions. A proc-authored here body may do procedural work.

At runtime evaluate the callee and prepare the written arguments in source order, associating each inline or trailing body with its supplying activation at its written position. Then prepare caller-context defaults and enter the callee. The body runs only on invocation. It may run repeatedly or be forwarded synchronously. Deferred use must still fit the original activation and all required owner lifetimes.

Every return belonging to a double-brace callback is local. Each invocation has its own locals, cleanup, owner and return state. Ordinary callback-call propagation and catches apply. A successful local value tail or explicit value return supplies the required callback result. Both brace forms access the live enclosing slots with their actual owners.

**Parsing boundary and acceptance.** The attached block is part of one call expression, not an immediately executed expression after an incomplete call. A failed callback match is a source error, never a fallback to executing a separate scope. `apply(...); {{ ... }}` explicitly separates the call and an immediate full scope. Enclosing expression/control grammar determines attachment; overload lookup must not reclassify a control statement's body. Complete parser integration remains engineering work.

Accept niladic and parameterized examples, local typed returns, named remaining arguments, skipped defaults and ordinary borrowed-owner use; preserve written preparation order and zero/multiple callback invocation behavior. Reject duplicate first-slot bindings, misplaced callback parameters, arity/type/access/owner mismatches, unresolved overload expectations, forbidden effects and escaping borrows. This is a selected source direction and bounded derived contract; complete syntax/checker/native/value-path qualification remains pending, and D-18's qualification boundaries are preserved.

### Named arguments, defaults and complete binding

**Call-site intent.** If established binding and ranking rules leave more than one viable interpretation, require the caller to identify the intended parameter by name or use a call form that explicitly supplies its role. An already unique best match needs no label. A label shared by surviving candidates may still leave ambiguity. Candidate checking cannot execute operands or default expressions to settle a tie. The [functor example](DomainLanguageDesign.md#functor-receivers-and-callback-arguments) shows when one label suffices.

**Labels in declaration order.** A value may name the next positional parameter as `value -> name` and the following argument may still be positional. Check the label for each candidate even when it is in position. Once a label binds a parameter out of declaration order, all later arguments in that list must name their destinations. This preserves arbitrary reordering for a fully named suffix. Bind against the declaration signature. Every required parameter must be supplied; a missing parameter with a declared default is completed by that default. Omission does not mean partial application.

H-457 selects the expression-first named form `expression -> parameter`; H-475 adds `-> parameter` to request that parameter's declared default explicitly. The destination is a parameter name in the declaration, not an expression or caller variable; the arrow does not copy, rebind or transfer ownership. The declared parameter mode still controls initialization. A top-level argument-label arrow binds the complete preceding argument expression (and any explicit spread), independently of overload lookup. `=` and `<-` inside that expression retain their ordinary operations. `:` retains expression typing. Exact interaction with all compound expressions/types still needs parser acceptance; do not recognize labels by scanning raw text without respecting nested grammar.

```text
# Default-block placement follows the selected direction; full signature grammar is pending.
func adjust(value:u64, scale:u64 { 2u64 }, bias:u64 { 0u64 }) -> u64 {
    return value * scale + bias;
}
adjust(5u64, 3u64 -> bias);                  # value=5, scale defaults to 2, bias=3
adjust(3u64 -> bias, 5u64 -> value);          # same bindings, named order unrestricted
adjust(4u64 -> scale, 3u64 -> bias, 5u64 -> value);
adjust(3u64 -> bias);                       # reject: required value is missing
adjust(5u64 -> value, 3u64);                 # value=5, scale=3, bias defaults
adjust(3u64 -> bias, 5u64);                  # reject: bare argument after reordered bias
adjust(5u64, 6u64 -> value);                 # reject: value supplied twice
adjust(5u64, 3u64 -> unknown);               # reject: unknown parameter
```

Check arguments from left to right for each candidate. A positional argument fills the next declaration slot in order, including a slot with a default. An in-position label advances the same way. Never guess a destination from a value’s type or from the slots left over after an out-of-order label. The explicitly selected trailing-callback form above first fills slot one with its callback, so its written positional arguments start at slot two. Named arguments fill matching unfilled slots. Duplicate names, supplying a slot positionally and by name, unknown names and missing required slots reject that candidate binding. A call needs an applicable unambiguous declaration/method; do not run operands or defaults speculatively to try candidates. An explicitly supplied value suppresses its default; explicit null is still an argument with ordinary owner/nullability checks. An explicit default request instead uses the declared initializer as specified below. A required parameter may follow a default-bearing one because named binding can complete it. Ordinary omission needs no positional hole marker; `-> parameter` is an explicit named default request, not a positional placeholder. These rules apply to both functions and procedures.

**Selection precedes default analysis (H-477).** Public signature selection precedes default analysis. A [method group](#grouped-method-definitions-and-value-dispatch) can subsequently refine the selected contract using its prepared arguments. Select a unique overload using the declared signatures, typed arguments, untyped literal matches, binding forms, declared constraints, and default-presence/count metadata under H-474/H-475. An untyped numeric literal argument receives its type after selection under the [literal typing rule](NumericLiterals.md#dispatch-before-literal-typing). Do not analyze a default expression to infer candidate types, resolve its free names, check its effects or decide whether a competing candidate is applicable. An omitted slot or `-> parameter` needs a declared default; checking that the recipe exists is not analysis of its contents.

Parsing records default syntax and its definition/caller lookup context. H-456's definition-site symbolic identities remain tied to that context; deferred semantic analysis cannot rebind them to caller identities. Only after unique overload selection, analyze the defaults needed for that call and complete their type/owner/access/effect and generic obligations. This analysis precedes execution; H-458 separately governs when the checked defaults actually run.

A generic variable needed only by defaulted parameters may remain unresolved during selection when the declared signature and supplied evidence still establish a unique overload. H-476 can then infer it from the selected default. If selecting among competing signatures would require inspecting their defaults, reject the unresolved/ambiguous call instead of inspecting those expressions. Ordinary rejection from supplied-argument or declared-signature constraints remains; unknown default contents cannot supply an applicability filter or a ranking advantage.

#### Fixed-method conflicts from trailing defaults

A fixed method with trailing defaulted parameters offers its shorter positional signatures in the same method family. Compare each declared positional signature and each shorter signature offered by omitting trailing defaults. After applying any [explicit imported method override](ModuleWorlds.md#imported-method-overrides), if two distinct fixed methods still offer an identical signature, reject the family when the definitions first appear together. This applies in either declaration order and when composing contributions to the same family. Report the common signature and both definition sites, even in a module with no calls.

```cod
func pick(x:Int64) -> Int64 { 1 }
func pick(x:Int64, y:Int64 { 0 }) -> Int64 { 2 }
```

Both definitions offer `pick(Int64)`. The same conflict can arise entirely from omission:

```cod
func choose(x:Int64, y:Int64 { 0 }) -> Int64 { 1 }
func choose(x:Int64, flag:bool { false }) -> Int64 { 2 }
```

Both methods offer `choose(Int64)`. Their second parameters distinguish their full signatures. A module defining both fails even if every written call supplies two arguments. The check uses the declared parameter contracts and the presence of defaults. The default expressions themselves are checked and evaluated in their established phases.

Compare positional signatures under the ordinary method-identity rules. Distinct parameter types can accept the same argument by widening and remain valid overloads. Reaching one definition through two import paths contributes one method. Fixed and variadic methods can coexist under the [pack rules](#runtime-array-expansion-and-one-variadic-parameter).

**Default-count tie-break for a valid family (H-474).** After binding supplied values and explicit default requests to each applicable declaration, apply ordinary type matching and specificity first. Only otherwise tied candidates are compared by how many formal parameters would be supplied by declared defaults: fewer is preferred. Remaining equal candidates are ambiguous irrespective of declaration order. A better type match cannot lose merely because it needs defaults, and fewer defaults cannot make an inapplicable candidate applicable or resolve incomparable type constraints.

Count used default slots, not how many defaults the declaration offers. An explicitly supplied argument counts as supplied even if its value equals the default. An explicit `-> parameter` request still counts as one used default, exactly as omission does. Definition-environment and caller-context defaults each count once per defaulted parameter; named-argument order, expression cost and constant folding do not change the count. Implicit variadic collection is not a declared parameter-default expression. Evaluate defaults only after selecting the candidate; do not execute them, inspect their runtime results or speculate their effects to choose an overload. H-476 permits type evidence from the selected overload's used defaults as described below. H-477 forbids obtaining that evidence during overload selection, even without executing the default; post-selection errors are diagnostics, not fallback selection.

```cod
func exact(x:UInt64) -> UInt64 { 1 }
func exact(x:UInt32, y:UInt64 { 10 }) -> UInt64 { 2 }
exact(7u32)    # Exact UInt32 beats widening to UInt64, despite using one default.
```

**Explicit default and empty-pack requests (H-475).** These forms bind to the family's declared
slots. In the valid `exact` family above, `exact(7u32, -> y)` explicitly requests
the second method’s declared default and returns 2. In the standalone `batch_id` example, `batch_id(7u64, []...)`
supplies zero entries. Neither spelling can repair an invalid family.

**Explicit named default request.** `-> parameter` is allowed only as a call-argument form. It contributes no value expression and is not a standalone default value, null, callable-owner projection or type witness. The destination binds to the declaration/origin contract, including through `typeof origin`; a target implementation's private names/defaults cannot satisfy it. Require a declared default, not merely an implicitly empty variadic tail.

An explicit default request names and occupies its slot under the same order rule. If it names the next positional slot, the following value can still be positional. An out-of-order request starts the named-only suffix. Usual variadic expansion and duplicate-slot rules also apply. A slot may be occupied once: a repeated request, a request plus a supplied value, or a request for a positionally supplied parameter rejects. Unknown names and parameters without defaults reject that candidate. All remaining required slots still need bindings; a request is not partial application.

```cod
adjust(5u64, -> scale, 3u64 -> bias); # scale uses its declared default.
adjust(5u64, -> scale, -> bias);     # Both defaults run in their normal phases.
adjust(5u64, -> scale, 3u64);       # In order: request the scale default, then supply bias.
adjust(-> scale, 5u64);             # Reject: scale skipped value, so the rest needs names.
adjust(5u64, -> value);             # Reject: value already supplied/no default.
adjust(5u64, -> scale, 3u64 -> scale); # Reject: duplicate binding for scale.
```

Request position does not move or duplicate evaluation. Explicit value expressions retain written order. Requested caller-context defaults run with omitted caller-context defaults in declaration order before entry; requested definition-context defaults run in the callee preamble in declaration order. Existing ownership-transfer, checked-failure, deferred-call and cleanup boundaries remain unchanged. Count a requested default as used even when it folds to a constant; do not execute losing candidates' defaults.

**Generic inference from defaults (H-476/H-477).** After unique overload selection, a default used by omission or explicit `-> parameter` may supply its independently established expression type to complete generic parameter inference. This is the same parameter-initialization contract in both cases:

```cod
func seed(x:T { 0u64 }) -> T where [T] {
    return x;
}
seed();          # T = u64 from the used default's established type.
seed(-> x);      # Same evidence and result contract.
seed(7u32);      # T = u32 from the supplied value; the default is unused.
```

Declaration-directed binding determines which slots use defaults without analyzing the expressions. After selecting the overload, establish those default types and combine them with supplied-argument evidence under existing generic constraints and permitted conversions. A used default cannot override contradictory established evidence or invent a conversion, owner, access permission or common type. A skipped default contributes no call-specific inference evidence; ordinary declaration validity still applies. Inference does not cache a default value or add a default capture to an adapted callable.

Type evidence can come from a typed literal, an already typed binding or an independently established callable result contract; it need not be a constant expression. Inspect that evidence only after selection, without invoking helpers, reading mutable payload to discover its value, allocating default storage or performing effects. Defaults execute once only after selection, at H-458's caller-preparation or callee-preamble phase. A call with an effectful default still has that default's ordinary effect and checked-failure obligations when it is used.

Apply H-454–H-456's environments during type checking as well as evaluation. Definition-default names keep their definition bindings and permitted earlier-parameter evidence; caller-default names use the actual caller context with definition-resolved symbolic identities. Through `typeof origin`, use the origin contract's default evidence, not target-local defaults. Use only the selected overload's default evidence; a competing declaration's default cannot fill missing type information. The chosen method remains fixed: completing inference does not rerun type specificity or H-474/H-475's comparisons, and an error cannot cause another candidate to be tried.

Inference must have an independent basis. Assuming T in order to type a default and then citing that assumed type as proof of T is circular. Unresolved cycles or missing required type evidence reject; provide an independently typed input or declaration instead. [D-24](CallableResultInference.md)'s established result contracts and [D-26](AheadOfTimeExecutionPreparation.md#generic-and-recursive-native-coverage)'s prepared coverage remain dependencies; this decision neither executes a recursive search for values nor selects a new solver, runtime type fallback or native implementation per substitution. Empty packs and contextual null retain their own type/owner-evidence requirements; H-476 cannot manufacture an element or owner from absence.

**Ambiguity and selected-default errors (H-477).** Default contents cannot remove ambiguity. An unavailable name, invalid expression, type/owner/effect mismatch or failed generic constraint discovered while analyzing the selected default rejects that call; it does not discard the selected method and restart overload selection.

```cod
func choose(x:u64, y:u32 {{ return fallback; }}) -> u64 { return 1u64; }
func choose(x:u64, z:bool { false }) -> u64 { return 2u64; }
# Caller has no local named fallback.
choose(7u64);         # Ambiguous: equal supplied matches and one default each.
choose(7u64, -> y);   # Select first; then diagnose unavailable fallback.
choose(7u64, -> z);   # Select second; analyze its false default, result 2.
```

The ambiguous call does not analyze either default. The explicit z call does not inspect the excluded y default. A declared default's invalid contents are distinct from the absence of a default for a required slot, which declaration-directed binding can diagnose before selection. No silent fallback, default execution during checking or new diagnostic-severity option is introduced.

**Captured-owner projection.** [D-18](CallableViewsAndCaptures.md#owner-projection) uses `cb -> state` to borrow an associated owner. H-457 supplies the explicit grouped form when this is an argument value:

```text
use((cb -> state));          # positional borrowed region
use((cb -> state) -> arena); # same borrowed region, named parameter arena
use(cb -> state);            # named parameter state receives cb
```

The final line cannot fall back to owner projection when no parameter named state matches; it is a failed named binding. This is a deliberate call-argument grammar distinction, not a change to owner projection outside that position. Parentheses around the borrowed region do not apply the scalar grouping-to-val proposal: region identity, permissions, owner and lifetime remain intact; no owning result or retention is created. Scalar grouping elsewhere keeps its own category consequences. An explicit `values... -> rest` names the one variadic pack; it does not flatten elements into fixed slots or make runtime count a dispatch dimension. Broader pack composition stays under its existing review boundary.

**Named declaration origin.** H-459 permits parameter-default expressions only on named callable declarations with an identifiable declaration origin. Merely binding an anonymous callable value to a variable does not authorize a new default declaration. Inline callable types used as parameter annotations cannot introduce default expressions; neither can anonymous callable expressions introduce them independently. A type-position `typeof named_callable` may retain that named declaration's parameter names/default contract. It does not evaluate the callable, its body or a default, nor does it create a new default-definition site.

```text
# Design syntax; callable-contract typeof integration remains implementation work.
func original(n:u64 { 1u64 }) -> u64 { return n; }
proc run(f:typeof original) -> u64 { return f(); }
run(original); # inherits original's n/default contract, so the result is 1u64

# Rejected: an inline callable type invents a new default expression.
proc invalid(f:func(value:u64 { 9u64 })->u64) -> u64 { return f(); }
```

The named declaration remains the origin of the default expression and its definition-bound identities through typeof, imports and identity-preserving aliases. `{ ... }` keeps that original definition environment; the type annotation's lexical site does not replace it. `{{ ... }}` still evaluates in the caller context of the actual omitted-argument invocation, with H-456's symbolic identities resolved at the original named declaration. For `f()` inside run, run is that immediate caller; the outer call passing f is not the default's call site. The original default's capture/owner/access/effect requirements must remain satisfiable; typeof cannot manufacture a runtime environment or extend its lifetime.

A plain structural type such as `func(u64)->u64` supplies no default contract, so an omitted argument through that view rejects. The optimizer knowing a particular target does not restore erased defaults or names. Whether parameter names without default expressions may be written in an inline callable type is a separate surface question; H-459 restricts default authorship. The inferred conditional below settles erasure for compatible function values with different default origins. Other conversions retain their own review. H-462 retains a multi-method named origin as a complete callable contract rather than requiring typeof to select one overload. H-460's compatible-target direction and H-461's type-bound default-expression rule are stated below. A borrowed default from a different owner's environment cannot be made valid merely by matching the underlying parameter types.

**Compatible target identities.** H-460 permits the ordinary case where a different callable satisfies the inherited contract and the default's required environment is established. `typeof original` does not require that every target be original itself. The view retains original's public parameter names and defaults, while the supplied target provides the body. Map corresponding parameters by their declaration slots; a target's local names do not rename the view's inputs. Its own defaults are not used when the inherited contract supplies that argument. Do not invoke the original callable's body merely to obtain a default.

```text
func original(n:u64 { 1u64 }) -> u64 { return n; }
func other(x:u64 { 99u64 }) -> u64 { return x + 10u64; }
proc run(f:typeof original) -> u64 { return f(); }
run(other); # 11u64: original's default, other's body
other();   # 109u64: direct call uses other's own default
```

Compatibility must hold for the view's admitted calls, including explicitly supplied arguments, not just one default-filled example. Preserve callable kind, accepted parameter/result contracts, modes, owner/access/nullability/init obligations, checked exceptions and effects under existing compatibility rules. Inherited defaults retain their own failure and dependency obligations even if the target body is simpler; skipped target defaults cannot supply missing guarantees or add effects to this call. H-458's one logical invocation boundary governs preparation, preamble, body and cleanup; a physical adapter cannot duplicate initialization, default effects or ownership transfer. A target cannot borrow a default's owner or erase a requirement solely because scalar types match.

**Multi-method contract completeness.** H-462 requires an argument declared `f:typeof origin` to implement **all method signatures** of the selected origin family in its selected interpretation. The obligation is checked when admitting the argument under that contract; it is not reduced to the overloads currently called in the receiver's body, reachable after optimization or exercised by one test. A partial implementation rejects even when the present receiver only invokes a supported method.

```text
func origin(n:u64) -> u64 { return n; }
func origin(flag:bool) -> bool { return flag; }
proc consume(f:typeof origin) -> u64 { return f(7u64); }

proc caller() -> u64 {
    # Signature notation for one local family with two different result types.
    func adapted(n:u64) -> u64 { return n + 1u64; }
    func adapted(flag:bool) -> bool { return not flag; }
    return consume(adapted);
}
# Removing adapted(bool) leaves the required bool contract uncovered and rejects,
# even though consume currently calls only f(u64).
```

Each required signature includes its callable-kind, input/result, passing/access, owner, initialization, generic/variadic and exception obligations under the existing compatibility rules. Correspondence preserves the origin's named/default contract and maps target parameters by slot. Coverage concerns semantic behavior under ordinary applicability and specificity: a compatible generic implementation may cover multiple required signatures when that can be proved; it need not duplicate their source bodies. Existing origin overload selection determines the required contract for overlapping domains, rather than treating mutually overriding method signatures as simultaneously selected bodies.

A target may contain additional methods, but they do not widen the calls admitted through the origin view. Check the actual selected target method for each required call domain: an extra overload cannot introduce ambiguity or intercept a required case with an incompatible result, permission, owner or failure contract. A merely present compatible method is insufficient if ordinary dispatch would select an incompatible one. Unknown coverage remains an explicit proof/implementation gap; it cannot be silently accepted because the current caller happens not to exercise that case. Detailed generic/domain proofs remain under D-26's bounded coverage process.

The caller may define a local named callable to adapt available operations explicitly and pass that family. It can forward each required signature, perform already permitted conversions, or implement an appropriate generic method. Its bodies must satisfy the same owner, capture, effect and cleanup rules; an adapter does not waive incompatibilities. The example exercises distinct result types for the two required signatures. Methods sharing a result contract can use one [grouped definition](#grouped-method-definitions-and-value-dispatch). Source/target default expressions stay in their declared type contracts; adaptation does not duplicate them as value captures.

This whole-family compatibility obligation is distinct from [D-21's semantic-method/native-implementation hierarchy](AheadOfTimeExecutionPreparation.md#callable-method-and-native-implementation-hierarchy). It does not demand one native body per origin signature, forbid code sharing or require emitting dead code. Code elimination cannot weaken source compatibility. Defaults and named arguments still need an applicable unambiguous origin signature at each call. Apply H-474's default-count rule to that origin contract; whole-family completeness supplies no extra ambiguity tie-break. The target's own unused defaults cannot change the origin-view choice. The selected family/world defines the contract, without promising coverage of future unrelated extensions or interpretations.

<a id="inferred-function-values-with-different-defaults"></a>

**Inferred function values with different defaults.**

When an inferred conditional selects functions with different named default origins, expose the
call signature both branches satisfy with explicit arguments. Drop the branch-specific defaults
from the inferred contract.

```cod
func urgent_delay(seconds:u64 { 2u64 }) -> u64 { seconds }
func normal_delay(seconds:u64 { 30u64 }) -> u64 { seconds + 1u64 }

func delay = if (urgent) { urgent_delay } else { normal_delay }
delay(5u64)  # 5 when urgent, 6 otherwise
delay()      # Reject: seconds is required through delay.
```

The condition selects the implementation once. Both branches must support every call admitted
through the inferred signature, including input and result modes, actual owner relationships,
access and checked failures. A default on only one branch is erased too. Even if two independent
declarations both spell the default as `{ 2u64 }`, the compiler need not compare expressions,
evaluate either default or retain its definition environment. Knowing the condition during
optimization cannot make omission legal. An explicit default request also requires a default in
the common contract.

Direct calls to either named declaration retain its defaults. A caller can choose a named
contract explicitly, for example `func scheduled:typeof urgent_delay = normal_delay`.
Under the existing compatibility and lifetime rules, `scheduled()` supplies 2 from
`urgent_delay` and executes `normal_delay`, producing 3. Selecting an implementation needs
no runtime choice of a default provider. This inference rule specifies the common single
signature in the example. General overload-family intersections and inline callable label syntax
remain separately scoped.

**Type-bound default expressions.** H-461 places the expression that evaluates a default in its originating definition context in the callable type contract. `typeof origin` retains that expression, its resolved declaration identities and its context/dependency association. It does not evaluate fallback early or turn its current bits into a saved default value. The supplied callable value still supplies its selected implementation; adapting it to the contract does not independently capture fallback into that value.

```text
# values is a live regional i64 array; i selects a target in that array.
val var fallback -> values[i];
func origin(n:i64 { fallback }) -> i64 { return n; }
func target(n:i64) -> i64 { return n + 1i64; }
func adapted:typeof origin = target;
# On omission: the type's default expression reads fallback in origin's context;
# the selected function adds one to that argument.
```

The declared place alias selects fallback's target once. Later evaluation of the type-bound expression reads that target's current contents; it does not rerun `values[i]` with a changed index or resolve fallback as an unrelated caller local. Changing the target's contents before a later omitted call is observable. Explicitly supplying n skips this default expression entirely. Different admitted callable type contracts can give compatible targets different named/default interfaces without adding the defaults to those targets' body capture sets. No call to origin's body is implied.

[Semantic level and evaluation stage](TypeLevelProgramming.md#semantic-levels-and-evaluation-stages) are independent. Retaining a default recipe and its context association does not require analyzing it before overload selection, eagerly reading runtime contents, adding body captures to each typed callable value or declaring a permanent runtime type ABI. Where the definition context has runtime owner/locator bindings, the compiler must establish the corresponding context evidence when it evaluates the default. That evidence may be shared or supplied through the type/evaluation context; this contract does not require copying a default-provider environment into each adapted value. A descriptor containing only syntax cannot be treated as proof that an expired or unavailable context is valid.

The ordinary owner/access/initialization and lifetime rules therefore apply to the type-bound default dependency and every explicit argument. Returning or forwarding a typed callable cannot silently detach the default from its definition context, keep an expired lexical alias cell, or extend a regional owner's lifetime. Unsupported context transport is an implementation gap and invalid lifetime/access evidence rejects. Physical representation, dependent context instantiation/sharing, exact callable-type equality/erasure and complete proof coverage for the selected call/default rules remain engineering/review work; no per-value default capture or precomputed default snapshot is selected. H-454–H-458 still fixes lookup and execution phases.

**Default environments.** H-454/H-455 distinguishes two parameter-default forms. Each used default runs once when omitted or explicitly requested with `-> parameter`, not once when the callable is defined. Supplying a value skips the default entirely.

See [Argument binding, default environments and evaluation order](../spec/Calls.md#argument-binding-and-defaults).

H-456 recommends that caller-context defaults depend on **symbolic variables rather than ordinary caller-local names**. This is guidance, not a prohibition of H-455's caller-local lookup. Resolve a symbolic reference's identity at the callee definition site; read that identity's current binding in the caller context. A caller's unrelated same-spelled symbol or local cannot retarget that symbolic reference. Ordinary symbol availability, owner/access/readiness and effect permissions still apply; there is no fallback to another identity or captured value.

```text
symbol @step:u64;
proc next(n:u64 {{ return @step; }}) -> u64 { return n + 1u64; }
# The default retains this definition's @step identity.
# If its active caller binding holds 4u64, next() receives n=4u64.
# Another symbol also spelled @step is a different identity.
```

These environments are specific to parameter defaults. A caller-default return is local to the double-brace invocation. Its accesses use the caller’s current slots. A type query checks the dependency without executing the default.

**Parameter initialization and phase order.** H-452's callable preamble initializes parameter bindings in declaration order in the callable's inherent lifetime. Each explicit expression/conversion runs once in call-site written order before entry, irrespective of its named destination. Value/ref/ptr/owned parameter modes and ordinary initializer-before-binding lookup remain; initializing an init-reference binding does not discharge its referent's write obligation. H-458 selects the following execution phases:

1. Prepare explicit value arguments in written order, then omitted or explicitly requested caller-context defaults in declaration order within that subset.
2. Enter the selected callable, transferring all supplied owning inputs under D-17. Initialize parameters in declaration order; use prepared inputs or evaluate an omitted or explicitly requested definition-environment default in that parameter's preamble initializer.
3. Start the body only when parameter binding initialization succeeds. Apply ordinary effects, readiness and cleanup rules throughout.

This order preserves earlier-parameter visibility for definition-environment initializers and gives caller-defaults a pre-entry preparation boundary. In `proc f(a:u64 { mark(1u64) }, b:u64 {{ return mark(2u64); }})`, `f()` evaluates b's caller-default before a's callee-default: the observed order is 2, then 1. Declaration order applies within each phase; there is no single declaration-order evaluation across the caller/callee boundary. Caller-context free names keep H-455/H-456 lookup rather than becoming callee parameter bindings.

Caller-default failure precedes input ownership transfer; callee-default failure follows entry and cleans all transferred owned inputs, even those not yet installed in their named bindings. No rollback of earlier valid effects/allocation or ownership restoration is implied. Under existing D-17 prepared-call rules, plain deferred calls prepare caller-defaults at registration and run callee-defaults at invocation. A preparation failure registers no partial call; borrowed prepared results must remain valid until invocation. Owning-input responsibility still transfers only at actual callee entry. Complete implementation and proof integration remain outstanding.

**Further review:** complete block grammar; helper/type-name hygiene and dependency checks in caller-defaults; public declaration versus implementing-method parameter names; conflicting defaults across declarations; type-bound default context transport and explicit contract erasure; and broader named pack composition. H-474 covers type-first comparison and fewer defaults for fixed overloads. H-475 covers explicit default requests and empty-pack binding. H-476/H-477 admits established type evidence from used defaults only after unique overload selection, with circular/unresolved inference rejected; default analysis never filters competing candidates and a selected-default error never retries selection. The declaration is the public naming/default contract; implementation-local names cannot change it. Default effects and checked failures stay visible through the selected contract. D-16 remains unchanged.

**Acceptance:** complete reordered bindings and default omission; accept positional arguments after an in-position label and reject them after a reordered label; reject duplicate, unknown and missing-required bindings; preserve written explicit evaluation/conversion order and mode/owner/access/init checks; distinguish named arrows from grouped borrowed-owner projection; evaluate defaults once per omission; observe definition-versus-caller locals and fixed symbolic identity with caller-current values; reject escaping default-local views and invalid effect use. Acceptance also requires mixed defaults observing caller-before-callee order, pre-entry versus post-entry failure/ownership cleanup, and registration-versus-invocation defaults in deferred calls. Acceptance also requires named-only default authorship, rejection of defaults in inline callable types/anonymous declarations, unevaluated typeof with retained declaration origin, unchanged definition-site symbolic identities, actual-invocation caller lookup, and rejection of omission through a plain structural view. Acceptance includes compatible targets with different local names/defaults, original-default versus direct-target behavior, full-signature obligations and rejection of missing default-context evidence. Acceptance also requires live reads through the original alias without precomputing its value or retargeting it after index changes, unchanged target-body captures, and preserved context/lifetime obligations on forwarding. Acceptance further requires complete multi-method coverage independent of the receiver's current uses, rejection of a missing signature or an incompatible/ambiguous intercepting overload, preservation of origin defaults/names, and valid caller-local adapters. Acceptance also covers definition-site conflicts for both `pick` and `choose` without a call present, in either declaration order or at first composition, exact matching with a default beating widening without one, ambiguity among distinct equally ranked candidates, named binding before counting, and no evaluation of losing defaults. H-475 acceptance adds explicit default and empty-pack binding, default-count/phase preservation for requests, and rejection of unknown/required/duplicate requests, positional values after reordered requests and unresolved empty-pack type/owner evidence. H-476/H-477 acceptance includes unique selection before omitted/requested-default inference, supplied-value inference with skipped defaults, established helper-result evidence without execution, preserved context/origin and phases, and rejection of contradictory or unanchored evidence. It also requires ambiguity without analyzing competing defaults, a missing-name diagnostic only for the selected needed default, no inspection of an excluded default, and no retry after selected-default failure. Physical type-context transport and detailed inference procedures remain under review; selected behavior still requires implementation and proof coverage. Seed implementation coverage is recorded in the language capability reference (planned `e-wrks/cod-seed`).

### Evaluated bits and storage places

H-257 directs the compiler model toward LLVM register optimization. An evaluated bits value is an SSA value; a storage place denotes a typed address in a tracked owner. Reading a place produces the value at that point. Writing the place does not retroactively change that SSA value. A retained regional reference permits a subsequent read to observe intervening writes. Const non-bits access therefore does not imply immutable underlying memory.

LLVM lowering uses typed places for referent, field and element access, with common read/write operations. Regional aggregate views retain their offsets and owners; relative reference fields keep their existing encoding. Bits operations and variadic argument selection do not require artificial memory cells. This internal separation does not introduce `own`/`const`/`make` source syntax, change the assignment-result contract, extend owner lifetime or select RTTI. The complete ordinary-region lifecycle is the separately deferred fourth work package.

### Direct symbolic procedure declaration

```text
proc @p(arg:T) -> RT { ... }
effect proc @p;
perform @p(argument);
behave @p(argument);
```

The method declaration defines or extends the symbol’s module-world family without a runtime binding. If no symbol exists, its explicit signature can introduce the nominal identity and declared contract under the existing declaration rules; an existing/imported symbol retains its identity and permissions. Declaration promises and compatible view checks remain distinct from method addition.

Bare p names the registered symbol. A procedure context can call the selected family with `@p(...)`, install it with `effect proc @p;`, or supply a temporary implementation with a body-bearing effect. [Lexical and dynamic calls](#lexical-selection-installation-and-invocation)

A symbolic declaration’s `proc(T1, T2) -> RT` signature constrains handler invocation. Dispatch selects among the family’s methods by actual argument types in its module interpretation. [AOT execution preparation](AheadOfTimeExecutionPreparation.md) covers the required dispatch evidence.

### Callable context and memory access

The procedure’s name binding, its body’s lexical environment and its use of dynamic effects are separate facts. Registering a body during scanning does not perform captures; its runtime definition semantics still follow the existing scan/incorporation boundary. Nested-definition placement, arbitrary lexical captures and ordinary-name overload collision policy require their own bounded design. No hidden shared capture cell or new capture lifetime follows merely from adding lexical procedure names.

A function uses explicit inputs and may read/edit their reachable memory. It may call functions and use permitted lexical definitions/constants, but cannot read or rebind an ambient @symbol, invoke a procedure through another spelling, or obtain hidden dynamic context. The designated [Reuse operations](#reuse-operations-in-functions) can enter a procedural policy with the effective bindings at the operation. Explicit-argument intrinsics can have external consequences under H-197. No referential-transparency or read-only guarantee follows from the function keyword. Lexical captures must not smuggle dynamic access or an invalid storage lifetime into a function.

Procedure signatures may have explicit arguments and results as well as effect requirements. “Procedure” does not imply a void return. Function-valued arguments require functions; passing a procedure there cannot bypass the effect restriction. Methods need the same callable-kind distinction.

The checker should retain each procedure's required symbol identities and read/write/binding use through calls. This is a proposed implementation of the user's distinction, not a commitment to a general row-polymorphic effect calculus. A small finite requirement set is sufficient for the first examples. Foreign calls need a trusted declaration of their effects; an opaque native call is not presumed pure.

Constructing a description and executing its requested operation remain distinct. A function may construct/edit regional data through explicit resources once the source allocation contract exists. Looking up @region, or activating a handler definition that snapshots current effects, accesses dynamic context and therefore cannot occur inside a function. Ordinary helpers and foreign intrinsics preserve this restriction. A [Reuse operation](#reuse-operations-in-functions) carries the selected policy’s own incoming requirements. The generator yield handoff retains separate lexical caller eligibility, rather than admitting a procedure-valued ordinary callback. Symbolic values still follow active dynamic bindings; yield supplies no implicit capture or TLS snapshot/replay. Nested forwarding and native outlining must preserve the distinct source sites.

The SNN support layer may use functions for numerical work and explicit array edits, with procedures supplying ambient target/frame resources. This callable boundary selects no neural transition or learning algorithm. H-200/H-201's borrowing, local-bits and const-value contract needs its own source implementation; K-311 validates the existing explicit-reference memory subset only.

## Captured values and call behavior

[D-18’s definition-mention contract](CallableViewsAndCaptures.md#definition-mentions-and-runtime-view-construction) separates named definitions from eligible stored callable values. For an installed handler only definition activation captures its required symbolic bindings. Direct calls and type-only queries do not construct views merely by naming a definition. See the [direct-call rule](#definition-installed-effectful-procedures) for ordinary procedures.

At handler activation, take the [family union](#family-wide-effect-requirements-before-20) of outstanding symbol identities for the installed family in its selected module interpretation. A name-only activation uses the selected lexical family. A body-bearing installation uses its own local family. Capture the then-current binding once for every identity in that set, including identities required only by another overload. A missing member makes activation invalid for a checking compiler. If preparation fails, the previous handler stays installed. The scoped record supplies the family, its lexical access `L` and those saved bindings `C`.

```text
perform @p:
    select the installed handler, then prepare arguments in the caller environment
    on entry save the caller bindings for every identity in C
    install C in the procedure's execution scope
    select the method using actual arguments in the retained family/interpretation
    evaluate that method under L and those temporary bindings
    restore those same caller bindings on every normal or exceptional exit

behave @p:
    select the method using actual arguments in the retained family/interpretation
    evaluate that method under L and the current dynamic bindings
```

Argument effects precede replay. If an argument fails, the body is never entered and no replay bindings have been installed. Nested calls restore the environment they actually entered from. Replay covers every identity in the activation’s set regardless of which overload wins. `behave` preserves the handler’s direct access to its defining lexical slots. The callee can establish further `effect` bindings normally in either call mode.

For a scalar example, evaluate `effect @x <- 1`, activate a handler definition under `@p` whose selected method reads `@x`, then evaluate `effect @x <- 2` in the caller scope:

| Observation | Result |
| --- | --- |
| `perform @p` | 1 |
| `@x` after that call | 2 |
| `behave @p` | 2 |

If the body evaluates `effect @x <- @x + 1` and then reads `@x`, its local binding is restored on exit in **both** call modes. With capture 1 and caller value 7, two `perform @p` calls each observe 2; two `behave @p` calls each observe 8. The caller remains 7 after every call. `behave` omits capture installation; it does not make the body's own scoped writes permanent. Installing a captured scalar does not mutate the stored capture itself.

Scope exit includes the selected language's structured returns and failure/unwind paths. Lowering must arrange restoration on each such path. It does not promise to run cleanup after process termination, or roll back effects performed through referenced objects.

### Regional resource capture preserves owners

Three different facts must remain distinct: the symbol identity used for lookup, the binding saved at handler activation, and the region’s ownership/lifetime. An activating handler saves the then-current value of each required dynamic variable under its resolved identity. It does not reread an old variable’s later value as a substitute for that snapshot. For a region-backed resource, the captured value identifies the existing resource; it is not a copy of the object graph or a new independent owner.

Suppose `@work` denotes R1 when the handler definition for `@p` activates. The caller subsequently shadows `@work` with R2 while both owning scopes remain alive:

| Point | Region reached through `@work` | Ownership and lifetime |
| --- | --- | --- |
| Before `perform @p` | R2 | R1 and R2 retain their respective owners. |
| Inside `perform @p` | Captured R1 | R2 is hidden through this variable only. Its ownership and cleanup responsibility are untouched. R1 also retains its existing owner. |
| After `perform @p` | R2 | The caller binding is restored. Neither region was released by capture replay or shadow removal. |
| Inside `behave @p` from that caller | R2 | The procedure uses current values; its saved R1 is not installed. |

A previous reference or another valid binding to R2 is not invalidated merely because `@work` is shadowed. Mutating R1 through the captured resource changes the live graph; leaving the call restores lookup, not graph contents. Removing the temporary shadow does not free R1 either. Only actual ownership/scope events release resources, and a region newly acquired within the call follows its own owning scope.

Captured/current symbolic lookup must preserve the selected reference value’s established interface facts. Rebinding cannot accumulate the previous value’s guarantees. Evidence propagation adds no runtime tag, reference permission, graph snapshot or lifetime extension.

Captured resources must be valid for their uses. H-180 supplies owner preservation during temporary shadowing; it does not choose a reference-counting system, an implicit lifetime extension for a captured target, or a region-copying snapshot. Definition-time snapshots, temporary replay and explicit ownership transfer must have different checking/lowering paths. H-181’s restriction on moving a resource out of a dynamic owner must not reject legitimate captured replay.

### What “uses” includes

Capturing only the symbol spellings appearing directly in a body is insufficient. If `p` executes `behave @q` and `q` reads `@gain`, then `@gain` can be a dynamic dependency of `p` even when the name never appears in `p`'s source. Conversely, a `perform` call can supply a callee's dependencies from that callee's own captures.

The required-symbol analysis must account for dispatch, transitive calls, higher-order arguments, reads/writes and bindings that already supply a value inside the procedure. Native regional snapshot demand follows those same checked uses through copies and recursive results; an unused definition-time binding alone does not force a distinct native context. Final sharing retains every discovered read/touch dependency, including uses propagated through a reused native body. A current-context helper called under perform receives the active captured overlay and its actual invocation bases; equivalence must preserve owner aliases and the effective shared-region groups. Replayed handler dependencies require proof of the relevant image schemas, retained owners and returned-image independence. Captures are taken before later control-flow branches are known; a conditional read is still a potential use unless checking proves it unreachable. A procedure that provides its own binding before every access need not capture an irrelevant outer value.

CoD checks the demanded whole-program execution with its caller paths available, rather than compiling a module against an unknowable future caller. A finite summary or fixed-point analysis is a candidate way to handle recursion and branches; the semantic requirement is not to enumerate an unbounded runtime stack. Missing requirements cannot be hidden behind an empty summary or deferred to an ordinary runtime lookup failure.

### Reuse operations in functions

A function may acquire through a registered Reuse manager with `make … by manager`, acquire through the current manager inherited for the same actual owner, or submit eligible storage with the Reuse `spare` operation. These operations can invoke procedure implementations. For example, the deque’s `func push_back` can claim a link through its captured manager. On retirement, `spare` can enter the item’s defining `@reuse` procedure. Ordinary calls and written operands in the function retain their lexical permissions. Naming an unrelated procedure `spare` grants it no such entry. [Managed construction](ConstructionAndAcquisition.md#managed-backing-construction) · [Item policies](RegionalOwnership.md#intrinsic-field-selection-for-reuse)

The policy enters with the effective dynamic bindings at the operation, including caller-supplied tracing. Procedure calls made inside it obey ordinary invocation, capture and restoration rules. A function calling through this protocol carries the policy’s outstanding symbol requirements to its own callers. Apply the existing [family-wide requirement](#family-wide-effect-requirements-before-20) to each reachable policy family. The trusted seed emits the binding behavior and the checking compiler diagnoses missing supply. The function’s callable kind alone cannot justify skipping this dependency, discarding a call or reordering it around another observable effect.

For instance, a procedural manager invoked by a deque push can record a claim under the caller’s scoped `@trace_alloc`. With an outer and then an inner binding, each claim uses the binding active at that push, and the next push after restoration uses the outer one. The entry must cover any requirement that reaches it from the push. Allocation access, once-only preparation, cleanup and the declared checked-exception ceilings still apply. A `noreuse` path with no observable policy work can reduce to one fresh owner reservation.

### Family-wide effect requirements before 2.0

Before 2.0, the CoD booter and the production compiler in `e-wrks/cod` check one set of required dynamic symbol identities per visible method family in its selected module interpretation. Take the union of all incoming symbol requirements across that family’s methods and paths, including requirements reached through calls and explicit `touch`. At each ordinary call, the caller adds the callee family’s requirements to its own, after subtracting the bindings definitely supplied in scope at that call. Both function and procedure callers carry outstanding requirements this way. The checker rejects a compiled entry if its effective context leaves a requirement unsatisfied, even when dispatch would execute a method that never reads that symbol. Revisit path-sensitive admission after 2.0, when a sufficiently efficient algorithm would justify its cost. The trusted C++ seed assumes valid input and drops static checks that the caller supplies every required binding. It still emits binding selection, capture and restoration.

Suppose a stock report calls `lookup` on a known dictionary. Its visible family also includes an audited inventory method that needs `@audit`. The report therefore carries `@audit` to its caller even though only the dictionary method runs. A procedure that installs `@audit` around the report call discharges that requirement there. If it forwards the call without an installation, its own family carries the requirement on to the entry. In the bundled-only view, the audit requirement does not arise. A function caller still needs function targets for its ordinary call.

**Discharge each use on its own branch before taking the union.** For a read, touch or call, subtract the symbols supplied there by a successfully published local `effect`. Union the remaining requirements across uses, paths and methods. An installation covers uses in its dynamic extent, including transitive uses by a helper called there. At a use after a join, every reaching path needs a supplier. Installation operands see the prior bindings. Thus `effect @n <- @n + 1u64` can itself require `@n`. A failed installation supplies nothing, and leaving its scope restores the earlier binding.

For example, one arm installs `@audit` and then calls a helper that needs it. If the other arm does nothing, neither arm contributes `@audit`. If the other arm instead calls the same helper without supplying it, that arm contributes `@audit` and the family requires it. This accounts for local supply even though pre-2.0 callers cannot waive a family requirement by predicting which branch will execute.

A bare symbol identity has no installation requirement of its own. Renamed selections of one symbol count once. A family extension contributes to the receiving view that includes it. Other modules’ independent extensions do not enlarge that view. An installed anonymous handler has its own method family.

For example, suppose the `u64` method of `report` needs `@log` and its `bool` method needs `@audit`. The check for `report(7u64)` requires **both** in a view containing both methods. An installation of `@log` alone gives a missing-`@audit` diagnostic even though dispatch selects the `u64` method. Supplying both admits the call and executes only that method. A source view containing only the first method requires only `@log`. The same union applies when the two uses occur in opposite arms of a single method.

The [invocation rules](#captured-values-and-call-behavior) determine what supplies a requirement. Direct procedure calls and `behave` use current bindings. For `perform`, the installed handler supplies its captured bindings at invocation, with availability established at activation. Deferred current-context calls observe their scope at drain. Preserve dispatch, the values observed, owner and lifetime requirements, and restoration on every exit. This admission rule concerns availability of dynamic symbols. The same completed union also supplies the capture and restoration set for `perform`. Checked exceptions, borrow permissions and initialization keep their own contracts.

For a two-method `@quote` handler over `Shipment`, suppose its general method reads `@base` and its `Refrigerated` method reads `@cold`. Activate it with those bits bindings at 7 and 11, then rebind them to 9 and 13. Separate `perform` calls select the respective methods and return 7 and 11. The corresponding `behave` calls return 9 and 13. Both caller bindings are 9 and 13 after a normal return or a caught failure from the handler. Activation with only `@base` available fails the checking rule even if every later argument is an ordinary shipment. If the specialized method instead installs a literal `@cold` locally before its only read, the family captures just `@base`.

### Call-path binding checks

H-102 locates availability checking at the entries being compiled, including module initialization. The booter and production compiler separate two operations.

1. **Complete the family’s incoming requirements.** A resolved read or `touch` records a canonical symbol use. An entered call records the visible family it can invoke and the bindings definitely supplied at that site. Subtract those supplies at each use or call, then union the outstanding needs across the family. Resolve transitive and recursive dependencies on the recorded edges. A reusable interface can publish the completed set for its callers. Only a completed set can establish that a family requires zero incoming symbols.
2. **Check each compiled entry against the completed requirements.** For every family called from the entry, compare its completed set with the bindings available at that call in startup and execution order. Account for the entry’s own symbol uses in the same way. A later installation cannot cover an earlier call. An independently callable entry uses its own incoming context. If a requirement remains unsupplied, diagnose it using the recorded call and use locations. A covered edge needs no further availability check inside the callee.

Encountering `@sout` in a text writer is an instance of the first operation. The second consumes the same kind of completed set for every symbol. A symbol’s availability answers whether a binding exists. Where a writer requires a particular receiver, its selected type, access and actual owner must also satisfy the call’s contract.

- For `behave @p`, required effects must be available in the current effective dynamic scope along each reachable path to their use, accounting for bindings established inside the body.
- For `perform @p`, the values it must install must have been obtainable at the applicable definition event. Missing required capture values are compilation errors, with no fallback to the caller's values.
- A binding supplied on one possible path cannot excuse its absence on another. Both pre-2.0 semantic checkers use the [family-wide requirement](#family-wide-effect-requirements-before-20) even when a caller knows which method or branch will execute.

Deferred current-context invocation uses the bindings present when its owning full scope drains. A conditional registration requires those bindings on every path reaching that action, including failures after registration; a path that never registered it supplies no invocation obligation. Binding and owner proofs share the queue's branch choices. Later rebinding remains observable, iteration effects restore at their own boundary, and temporary effects inside an explicit cleanup scope restore before later actions. These guarantees do not make a missing binding available to an independent callable or create a definition-time capture.

The reusable-operation case is therefore checked through its complete definition/call paths and chosen mode. This does not select a runtime missing-value sentinel, implicit zero value, or a separate-module rejection policy. By-value captures keep their definition-time values. Before 2.0, the family union can require availability of symbols that a particular call will never read.

### Module scanning and execution composition

H-492 permits declaration-only module dependency cycles: establish declared identities, exports and independently known signatures before body checking, without executing user code. H-493–H-498 fixes ordered top-level postpon suffixes and a single static initialization plan. H-499/H-500 selects a containing namespace's `__main__` as the entry, with multiple entry namespaces allowed within one dependency package. Ordinary modules cannot select/re-export an entry. [D-15](ModuleWorlds.md#module-dependency-cycles-and-initialization) owns the complete startup ordering, entry boundaries and acceptance.

H-502 makes initialization-block boundaries determine available binding versions. A block containing both x=1 and x=2 finishes before another scheduled block can observe that source state; separate blocks allow a consumer between them to see 1. There is no extra final-source-write barrier. Existing explicit resource selection, retained receiver values, complete captures and actual module contexts determine which binding an operation reads. [D-15](ModuleWorlds.md#binding-visibility-at-block-boundaries) owns examples and proof boundaries.

H-106 separates registration of the dependency set from execution compilation. The module top level admits symbol/function definitions and bits globals initialized by literals or function calls, plus effect/perform/behave expressions under H-107. Procedure bodies are registered during scanning; executable expressions and initializers are retained without invoking them or materializing captures.

| Phase | Required work | Declaration/value distinction |
| --- | --- | --- |
| 1. Static preparation | Resolve the selected entry's incorporated closure and prepare the static definitions in runtime module namespaces before initialization. | Identities, signatures and method bodies are available; no dynamic binding installation, arbitrary initializer evaluation or capture follows from registration alone. |
| 2. Fixed initialization | Compile one legal order of implicit dependency-prefix blocks and all explicit postpon blocks. Execute the emitted native instruction/call sequence with each block's module context. | Dependency prefix precedes its own suffix; each explicit suffix retains source order. The entry's explicit suffix joins this sequence before its ordinary prefix. Runtime binding/capture readiness must be proved. |
| 3. Entry execution | Execute the selected `__main__` module's ordinary executable prefix after successful initialization. | An initialization block cannot use a value supplied only by this later prefix. Uncaught initialization failure prevents this phase. |

Any admitted cross-module reference triggers H-109 incorporation, including vocabulary symbols, using/import, mixin and function/global references. H-140 incorporates each selected module only once. Scan order and first encounter are provenance, not authority to override the proved initialization order. Scanning an otherwise unincorporated module does not create an execution root. A diamond or repeated alias reuses the same context and initialization nodes; an unselected sibling `__main__` is not incorporated merely because its package is present.

An exported symbolic procedure preserves its original capture through aliases and diamond-shaped module incorporation. Each shared initializer runs once; checking emits no user-program effects. Local declaration order does not alter encounter availability when selected type/conformance visibility is unchanged.

“Compile execution semantics” means constructing the resulting program, not running user initialization effects in the compiler. Symbolic snapshots belong to runtime handler activation in that program; they are not snapshots of the scanner's state. Required bindings are still checked at compile time over the resulting caller/initialization paths. Declaration availability therefore does not prove that a required dynamic value is available.

The entry module and every incorporated dependency retain their top-level scopes until process exit under H-166. Finishing a dependency’s initialization body does not end that scope or release its still-held regions. Ordinary nested procedure/block scopes keep their own exit boundaries. A region explicitly transferred out of a top-level holder need not remain allocated until process exit.

Scope lifetime and active binding lookup must be distinguished. H-110’s resource-selection boundary remains: `using`/`import` selects the source-defined procedure/resources and `mixin` defines the selected body in the receiving context. Merely selecting a vocabulary identity does not select its bound resource. H-166 changes lifetime; it does not explicitly replace these selection rules with automatic ambient exposure of every dependency binding. The implementation must retain module contexts without treating initialization return as their destruction. H-501 orders module-level deferred actions across contexts by application-wide reverse successful registration, including entry registrations and established work on startup failure. H-503/H-505/H-507–H-509/H-541 distinguishes local attached catches from bodyless handlers processing incoming deferred errors FIFO at their list position. Outgoing failures join the tail for later entries; optional finally runs once and ordinary body/startup errors are excluded. A handler may run its catch for several errors while retaining its selected context and actual owners. Ordinary nested scopes keep their own exits. [D-15](ModuleWorlds.md#cross-module-shutdown-order)/[D-17](ExceptionControl.md#remaining-deferred-queue-design-scope) owns the remaining queue/completion policies; retained-context representation and intrinsic owner/effect restoration remain integration work.

A source-defined procedure can therefore refer to a region still held by its module top level after initialization completes. Its captured references remain subject to the owning region’s lifetime, and a capture itself does not retain an independently ended nested region. Source versus receiving contexts, capture-by-value and current-binding `behave` remain distinct.

**Implemented boundary:** module-owned regions remain live after initialization and are released at normal program exit. Returning to the incorporating module restores its active binding lookup; the retained source context and its owners remain available through explicitly selected resources. Ordinary nested blocks and calls still release their local owners on exit. The source-module capture fixture reads its region after initialization; the nested-region escape fixture remains rejected. records the implementation and native evidence. This synchronous prototype has no user shutdown hooks or Actor lifecycle policy.

Unscoped conditional rebinding is rejected. Short-circuiting preserves captured/current lookup and nested-owner lifetime; a skipped operand performs no acquisition. Expression control flow does not establish conditional module incorporation.

Any admitted cross-module reference encountered during execution compilation triggers incorporation, including import and mixin; definition reuse does not exempt source initialization. H-140's once-only incorporation preserves selected resources without duplicate effects or recapture under another caller. H-495–H-498 governs executable order: dependency prefixes and explicit postpon blocks share the compile-time graph, followed by entry execution. Module contexts are shared evolving environments, not pre-initialization value snapshots, and another module's bindings do not become ambient through scheduling. Declaration-only cycles remain allowed; unproved/cyclic runtime readiness rejects. General dependency/cancellation proofs and physical context transport remain work. The source compiler still diagnoses cyclic discovery and does not implement postpon or namespace-selected entry routing.

For a bits global, a bits literal and a function call producing the required bits value are permitted initializer forms. A procedure invocation is not thereby a function-call initializer; top-level `perform`/`behave` remains a separate allowed expression form. Function initializers retain the no-dynamic-context contract, even though their evaluation belongs to module execution. This permits computed model constants without introducing scan-time user execution.

Top-level `effect` establishes bindings in the module's execution scope, while `perform` and `behave` follow their ordinary capture/current-binding semantics there. Compiling these expressions places their behavior into the resulting program; it does not run them during dependency discovery. Bare symbolic method declarations contribute to their module family. A top-level effect with local methods installs their anonymous family when module execution reaches it. The registration/execution distinction applies to expressions as well as procedure declarations.

The exact literal grammar, global mutability/sharing and physical realization remain to be specified alongside H-99's storage boundary and H-197/H-198's function boundary. Permitting bits globals or effectful module execution does not by itself introduce native-heap user objects or ambient mutable global reads in functions.

### Whole-region owning bindings

H-190 confines intrinsic ownership to whole regions. Intra-region free lists, object pools and slot reuse are user-library policies under ordinary typed access; they do not introduce per-object language owners or change region release/transfer. A still-live region does not by itself validate a reused slot's business identity. [D-14](RegionalOwnership.md#remaining-syntax-semantics-and-idiom-validation) records the missing whole-region lifecycle and library-sufficiency validation.

The following lifetime constraints are confirmed; the source-language meaning of an ordinary owner is still incomplete under H-183. [D-14](RegionalOwnership.md) designs the required declaration, access, construction, optionality and transfer forms together. H-262 confirms that an ordinary named owning source becomes statically unavailable after transfer; it need not use optional storage. H-182’s optional-source extraction remains a separate proposal. H-263 preserves borrowed views while the new local owner remains alive and permits access; ending that scope or sending the region out revokes access. H-264 selects the first typed let/make form. H-265 selects unchecked ultimate OOM and requests try/catch/finally planning. D-17 fixes consuming call/result boundaries and exception control; K-414 records the completed bounded local lifecycle. General qualifiers, owner reassignment and transport remain separate.

H-177 permits ordinary owners, and H-179 requires an ordinary variable to relinquish ownership when it installs a region-backed dynamic resource. H-181 prohibits consuming ownership out of a region-valued symbolic binding. Such a binding cannot be moved into an empty state; permitted shadowing and H-180 captured replay preserve its existing owner. The prohibition also applies when an explicitly optional dynamic value contains a region: matching or accessing the present case must not become a hidden ownership extraction.

This is distinct from ordinary packet ownership. An ordinary owner may be consumed by its separate move/send/result protocol. A dynamic resource remains held for its owning scope, including while hidden by another value. Ending an actual owning scope releases its own resource; removing a perform shadow does not release either pre-existing resource.

**Implemented boundary:** `effect @b <- @a` and `effect @a <- @a` reject whole-region values already held by a dynamic binding. Captured replay uses its own non-consuming path and preserves both captured and shadowed owners. The compiler no longer clears source owner slots during effect installation.

The executable supports typed make, ordinary owning locals/calls/results and consuming installation into a dynamic resource under D-17. Its checks reject escaped resources and incompatible borrowed-owner joins. The language-wide ptr/region-declaration migration, optional extraction and packet send/result paths remain separate work.

### Exceptional control and scoped effects

[Exception control](ExceptionControl.md) supplies H-267/H-269's accepted try/catch/finally, unchecked failures and retained explicit causes. Leaving an effect scope exceptionally must restore its preceding binding and release only resources owned by that exiting scope. Perform replay must preserve pre-existing captured and hidden owners. Neither catching an exception nor restoring an environment snapshot can resurrect a consumed ordinary owner. H-510–H-515's omitted rethrow cause is a lexical caught-value dependency under ordinary capture rules, not a new dynamic exception binding. Helpers without that binding require an explicit from cause; root-typed values retain actual exception classification. Functions retain their exclusion from dynamic bindings/procedure calls; explicit-memory failure propagation does not grant new effect access. K-414 supplies focused exceptional-path evidence, including captured/hidden resource preservation; it does not qualify wider callable-view or concurrency contracts.

### Binding availability and optional resource values

The declaration’s value type and the availability of its dynamic binding are separate facts. H-181 permits a direct region-reference declaration and an explicitly optional one:

```text
symbol @required : ResRegion;
symbol @optional : Maybe<SomeRegion>;
```

These show the user’s desired typed-symbol form; typed symbol annotations are implemented, while general `Maybe` construction/matching and domain-specific resource types remain design work. The names denote domain resource types, not a selected generic region layout.

| State at a demanded read | Meaning |
| --- | --- |
| No supplying binding for `@required` or `@optional` | Compilation error. A symbol declaration, even with a Maybe type, is not an initial value. |
| `@required` has a valid supplied region | Read the direct region-reference value. No implicit optional wrapper or moved-out empty state is needed. |
| `@optional` is explicitly bound to the absent alternative | A valid bound business value. The program handles that alternative under its sum-type rules. |
| `@optional` is explicitly bound to the present alternative | A valid bound resource value; accessing that alternative does not permit taking ownership out of the dynamic binding. |

WPO checks the effective definition/call paths. Behave uses the active caller bindings; perform can supply captured values by its temporary shadows, whose origin and resource lifetime must also be valid. Required bindings cannot appear merely because their identities/types were declared, or because some different runtime path supplies them. The type system need not encode this lookup availability by rewriting every `T` to `Maybe<T>`, and no runtime presence bit or null sentinel follows from the rule.

For an explicitly optional resource, shadowing a present value with the absent alternative does not destroy the hidden region. Leaving that shadow restores the preceding value and its preserved ownership. This is the same H-180 resource-lifetime rule, not optionality-driven mutation or extraction of the underlying owner. Exact sum syntax/layout remains independent implementation work.

### Expressions and `void`

A symbolic read is `@var_name`; a symbolic binding write requires `effect @var_name = rhs` for rebinding or `effect @var_name <- rhs` for bits, ownership or an independent function selection according to its declared kind. Plain assignment, compound assignment and increment syntax must not provide alternate symbolic binding writes. H-282/H-283 separately proposes a transfer expression `@object <- rhs` that mutates the referent rather than the binding. Reads and writes participate in expression evaluation; procedures may also return meaningful results. `void` explicitly indicates no meaningful result, rather than a missing required binding, an implicit nullable value or another allocation carrier.

H-280 admits `=` for scoped rebinding alongside `<-` for scoped transfer; bare symbolic binding assignment remains invalid. H-281 requires `<-` for bits and `=` for object references, as specified in [the storage contract](#symbolic-storage-and-regional-provenance). H-204/H-205 additionally develops an ordinary ownership/bits transfer operator with the same glyph. Prefix effect retains scoped installation/restoration and its typed procedure-binding case; ordinary bits stores persist, and ordinary owner moves require a separate admitted owning destination. Captured replay remains non-consuming. The prototype supports `<-` in effect bindings, fresh owning declarations and make root initializers; parameter conversion-route arrows retain their independent grammar. General transfer overloads, owner reassignment and reference-assignment migration remain unimplemented.

Every effect expression evaluates to void. Read `@x` explicitly after `effect @x <- 3` when the value is needed. This applies equally to one binding, a grouped binding and body-bearing handler installation; it supplies no implicit tuple, last-value result or chain of transfers. Binding lifetime follows the enclosing scope, not merely evaluation of the effect expression. Ordinary assignment/transfer overloads retain their separate destination-view result contract.

H-148 specifies callable argument order: evaluate an argument exactly once and finish its selected automatic conversions before evaluating the next argument. A failed conversion prevents later argument effects. Functions, procedures and overloaded operator spellings share this rule; compile-time method/route selection does not execute those effects. The callable body begins after all arguments and conversions finish. [D-11](ScalarUnitsAndIndexTypes.md#argument-evaluation-and-automatic-conversions) records the conversion-specific scope. Other open expression conventions are not settled by this decision.

### Local value shadowing

H-149 permits a nested lexical scope to shadow an outer local value, while duplicate declarations within one scope are compilation errors. The initializer is evaluated before the new binding becomes visible. Under H-271, a `ptr` declaration fixes its own target owner at initialization; rebinding that variable cannot select another owner. A nested declaration introduces a distinct binding, so this owner restriction is not a prohibition on shadowing. Leaving the scope restores lexical lookup of the outer name. Local names remain distinct from symbol variables written through `effect`. Ref/ptr/val declarations require initializer-before-binding lookup and fixed-owner checks.

Function parameters belong to the callable's inherent scope. Ordinary braces and conditional grouping do not create lexical scopes; explicit `{{ ... }}` does through its ordinary implicit callable invocation. Its returns are local to that invocation. It accesses enclosing lexical slots directly under D-18. A range index belongs to the loop. A library fold owns its accumulator and supplies the step parameters at each invocation. Body and zero-iteration else declarations require a nested explicit scope, while iteration effects and enclosing-scope deferred work follow [D-17's loop scoping rules](ExceptionControl.md#loop-scoping-rules). Scope-local name tracking is compiler metadata; no runtime lexical binding table or new regional representation is implied.

Acceptance covers an initializer reading the outer value, restoration after explicit scopes and loop iterations, parameter and loop binding uniqueness, and rejection of repeated declarations in one scope before program output. H-149 resolves K-253's naming alternatives; global declaration, function/type namespaces, dynamic symbols and broader scope-result rules retain their existing boundaries.

### Pointer reads and parameter owners

For a fresh bits ptr initializer with no contextual owner, H-292’s materialization is equivalent to `make T { expression }` in the enclosing full lexical scope; existing views retain their actual owners. H-293 preserves read-only access through aliases and requires an explicit external owner on assignment-overload destinations, with a diagnostic for omission. [D-14](RegionalOwnership.md#local-bits-storage-and-initialization) records the source contract, comma-separated group initialization, transfer shorthand and deferred definite-initialization checks. These decisions do not change dynamic-symbol storage or authorize reading TLS effects from functions.

H-271 makes a variable read implicitly dereference its target. `ptr` names do not expose raw addresses or pointer arithmetic. The compiler retains referent provenance for assignment and explicit external borrowing even when the same name supplies loaded bits to an arithmetic expression. `=` rebinds only within the initializer-fixed owner; `<-` performs the admitted bits/ownership transfer. H-270/H-302 makes assignment-family results destination views: builtin `=` preserves access, while `<-` is read-only.

H-272 makes a default parameter's target local to the callee scope. Default bits arguments are evaluated/copied, so editing the parameter leaves the caller's storage unchanged. The implemented ordinary-pointer subset is described in [D-14](RegionalOwnership.md#pointer-and-initialization-obligations). External borrowing requires the H-273-confirmed owner-generic annotation in D-14; a shared owner variable constrains the actual owner instance, not just its root type. Non-bits regional objects cannot be copied into the local scope. Whole-region consuming calls retain their single-owner and exceptional-cleanup obligations while their ptr declaration mapping is coordinated separately. For ordinary [owner-qualified reference arguments](RegionalOwnership.md#owner-qualified-reference-arguments), `x:T in O` and `ref x:T in O` receive the same non-null target. Explicit `ptr x:T in O` permits nullable forwarding. The caller can select a possibly null reference with `not null p`, assuming its checked NPE obligation. These rules do not broaden a function's access to dynamic bindings.

H-274 additionally requires region-specific owner parameters constrained by a root type, with the actual borrowed region available to the body. Such a function can invoke explicit-memory root-policy methods without reading a dynamic symbol. A generic owner parameter still accepts either a region or a lexical scope and does not by itself supply a region reference. H-275 confirms the region binder spelling and extends region-as-declaration to the whole language. [D-14](RegionalOwnership.md#region-as-a-declaration-keyword-throughout-the-language) keeps actual region references distinct from root-object ptr values, with result/symbol spelling proposals separately marked.

### Lexical declaration keywords

H-150 rejects reserved expression names in lexical value declarations: function/procedure parameters, ref/ptr/val declarations and loop indices. A bare name that the expression parser treats as a literal or control/declaration form cannot introduce a local binding. For example, `function identity(true:bool) -> bool { true }` is a compilation error rather than a function with an inaccessible parameter.

The bounded grammar reserves `true`, `false`, `null`, `for`, `ptr`, `ref`, `val`, `const`, `typeof`, `intrinsic`, `effect`, `perform`, `behave`, `if`, `procedure`, `function`, `global` and `symbol` in those declaration positions. Contextual names with ordinary value lookup, such as `in` and `else`, remain available. This aligns accepted declarations with their subsequent lexical lookup, serving C-37/C-41’s readable composition through the existing candidate P-86/P-97 value paths. It does not change H-149’s visibility/uniqueness rule or dynamic symbol identity.

Field selectors retain contextual identifier meaning: `record.true` selects the field, and `record.true <- value` writes a writable bits field. In an ordinary call `setfield(record, flag, value)`, `flag` is a value expression. Symbol names, module resource aliases, callable names, module globals, a general reserved-word policy and escaped identifiers retain their separate boundaries; this local decision supplies no escaping syntax or wider namespace rule.

Acceptance checks inaccessible parameter/local/loop names before execution, including during dependency scanning, while preserving ordinary contextual names and field selectors. Rejection names the offending spelling and its source location. P-130 records the confirmed local constraint; the complete language contract remains pending-human.

### Clause words and lexical variable names

In an owner position, `in handle` always selects the read-only [native C virtual owner](NativeInterop.md#native-c-as-a-virtual-owner). Reserve `handle` as an owner name. Diagnose an owner declaration such as `where [const owner handle]` at the declared name. A named owner role can use `where [const owner S]` and `in S`. An ordinary value parameter such as `handle:UInt64` is valid. The word `native` follows ordinary name lookup.

`from` and `throws` are ordinary identifiers wherever a name is expected. Recognize them as clause words in the grammatical positions for a module source, an exception cause or a callable's checked-failure declaration. Name visibility does not choose the parse. An explicit `rethrow from (cause);` keeps its cause-clause meaning even when a callable or type named from is in scope. An exception type actually named from can be constructed unambiguously with `make exception from(...)`.

```cod
func distance(from:u64, to:u64) -> u64 { to - from }

proc wrap(exception from:SaveException) throws SaveException {
    throw SaveException from from { code <- 7u64; };
}

func extent(data:u64, unit:u64) -> u64 {
    val type <- data * unit;
    val array <- type;
    array
}
```

In `from from`, the clause introduces a cause and its operand names the existing holder. In `extent`, `data`, `type`, `unit` and `array` are lexical variable names. These four spellings are allowed wherever a lexical value variable is bound or used, including parameters, loop bindings and named argument labels for such parameters. Ordinary lookup also applies to a call through a variable of callable type. Their module declaration, named callable, named type and import-selector positions keep the [module-form restrictions](#primary-module-form-keywords). Thus `data Packet { ... }` introduces a type, while a parameter named data used as `data.field` selects a field. A field name such as `record.type` already belongs to its field namespace.

Acceptance covers each spelling in a binding and as an operand, ordinary shadowing and missing-name errors, a checked signature followed by a body, a repeated spelling at a clause boundary, call labels, field access and valid module declarations. An explicit semicolon can end a complete expression before the following construct. These word rules leave `true`, `false`, `null`, the word operators `is` and `not`, and `touch @symbol` with their established meanings.

### Contextual ownership qualifier

`own` is contextual. Before a resource kind it qualifies an ownership form. A declaration can say `own region` or `own handle`. A consuming region parameter or an owning region result uses `own region`. A go process entry procedure can declare both `own region` and `own handle` parameters, and a native handle constructor uses `make own handle`. The same spelling applies to the existing explicit `own exception` form. Bare `exception` already carries ownership. Ordinary region construction uses `make region`.

```cod
proc deliver(own region owned:Packet) -> own region :Packet {
    return owned;
}

func own(owned:u64) -> u64 { owned }
```

In `deliver`, `own` introduces a qualifier and `owned` names the parameter. In the second declaration, both words undergo ordinary name lookup. A parser recognizes the qualifier from its grammatical position. On a named ownerless method declaration, `own func` or `own proc` opts its callable family into forwarding receivers. `export own func` and `export own proc` also publish the family. [Named callable wrappers](CallableStorageAndHereAccess.md#forwarding-receivers-for-named-callables) Names such as `own(...)`, `owned(...)`, `record.own`, or `own` before a colon retain their usual interpretation. There is no compatibility qualifier spelled `owned`. The `owner O` binder continues to identify the actual owner. All transfer, borrowing, access and cleanup checks follow the corresponding resource contract.

### Ordinary names for traversal and storage

`fold`, `let`, `regional`, `alloc`, `len`, `used_bytes`, `capacity_bytes`, `store`, `ref_at` and `setfield` are ordinary identifiers. The same rules resolve them during dependency analysis, declaration, module selection and execution. A visible library or user callable can supply one of these names. Without a binding, a call fails normal lookup. A local identifier can shadow an imported one. Competing families follow the ordinary ambiguity rules.

| Source intent | CoD spelling |
| --- | --- |
| Reduce a range or compatible producer | Call the visible `fold` with a first `here` step. [Range and empty-input examples](CollectionsAndBuiltinContainers.md#fold-and-array-access) |
| Declare a binding or a concrete type | `val`, `ref`, `ptr` or `data` as appropriate. A declared place uses `var name -> place`. Releasing `let` and `regional` as names adds no declaration forms. |
| Place an object or a named array in an owner | `make T(args) in owner`. [Construction](ConstructionAndAcquisition.md) |
| Query element count, occupied bytes or capacity | Read a builtin array’s readonly `array.size` or a sized collection’s `.len()`. Explicitly selected storage queries `used_bytes(region)` and `capacity_bytes(region)` measure the owner’s backing in bytes. |
| Write a bits target or element | `slot <- value` or `array[i] <- value`. The latter selects the indexed transfer family. |
| Borrow an addressable array element | `ref cell = array[i]`, subject to the array's actual owner, access and index checks. An indexed read obeys its declared result. |
| Write a field | `record.field <- value` transfers payload. `record.field = target` rebinds a ref/ptr edge under its owner and access constraints. In each spelling the field token is a label. |

Migrate user-defined parenthesized named overloads and their imports together as ordinary callable families, preserving method bodies, results and module selection. For example, a contributing `func (store)(...)` becomes `func store(...)` and the selecting module uses `using "library.cod" store;`. A domain function called `store` can return its own business result. Replacing such a call with `<-` would change its dispatch and possibly its result. The three storage helpers have no dedicated source intrinsic or implicit fallback. Operator authors can delegate to the [preceding family view](#delegating-to-the-preceding-operator-family). The bracket write selects its destination once before evaluating the source and preserves it across RHS effects. An explicitly written operator call prepares its actuals in written order. Check the result contract wherever a former helper’s result is consumed. For example, `store(xs, i, v)` used as a builtin array write becomes `xs[i] <- v`. Inside an indexed transfer overload, `default ([]<-)(xs, v, i)` selects the applicable preceding method for those arguments.

`touch @symbol` explicitly declares a dependency for the runtime binding even when the procedure never reads the referent. The dependency participates in the definition-activation snapshot even if the compiler emits no instruction for the touch itself. [Explicit capture dependencies with touch](#explicit-capture-dependencies-with-touch)

### Primary module-form keywords

At module scope, `type`, `data`, `unit`, `array`, `using`, `import`, `mixin`, `export` and `conversion` introduce forms and remain reserved as declared names and names in explicit import selections. Named type and callable declarations retain these reservations, including `function type(...)`. The [lexical variable rule](#clause-words-and-lexical-variable-names) admits the first four in value-variable positions. The other five remain reserved there. Field selectors such as `record.type` and symbolic names such as `@using` have their own grammar. Use `data` to declare a concrete representation. The identifier `regional` is available to programs.

### Parenthesized value expressions and operator idioms

H-PARENTHESIZED-VALUES-20261118 selects expression parentheses as producing an rvalue-like result, rather than transparently forwarding the original expression's place category. This is CoD value-category terminology, not C++ object copying/moving. A parenthesized result is not automatically an owner-free `val T` for every T: its admitted typed result still follows the ordinary bits, borrowed-reference, complete-callable or ownership contract. Parentheses themselves neither acquire ownership nor perform graph transfer.

For readable scalar bits, `(expr)` evaluates expr once and projects its completed result to independent bits of the same type. If expr returns a target view, read its initialized payload at this boundary while its owner is live. The independent bits carry no source owner or target identity. A later receiving declaration may materialize them in its own permitted storage. Nested parentheses are idempotent for this category; numeric type, units and validity are unchanged. Future fractions remain pure bits under D-16, without implicit reduction/conversion or authorization to implement them. Complete bits-ADT representation and transport remain under their own contracts.

```cod
ref n:u64 = 1u64;
ref live:const u64 = n <- 2u64;     # Retain the operator's readonly target view.
ref snapshot:u64 = (n <- 3u64);     # Explicit bits projection, then fresh storage.
n <- 4u64;
assert live == 4u64;
assert snapshot == 3u64;
assert live is n;
assert snapshot is not n;
```

An operator still produces its declared result before the surrounding expression consumes it. Builtin bits `<-` returns its readonly destination view; a parenthesized use projects that view to bits, while an unparenthesized use retains the reference contract. Overload bodies cannot evade owner/access/initialization checks. In particular, a readonly returned view cannot initialize a writable ref unless an explicit value-producing operation supplies independent bits; receiver mutability is never a materialization heuristic.

`(n) is n` rejects when n denotes scalar bits: the left operand is now an independent value without target identity. `(n) <- value` likewise cannot use the projected result as n's storage. `n is n` and `n <- value` retain their ordinary meanings. No temporary target is allocated merely to make `is` valid. An expression that selects a new place from an admitted computed view is checked by its ordinary field/index rules; parentheses grant no access escalation.

Only expression-level parentheses perform this projection. Call/signature parameter delimiters, type/pattern grammar and operator-name syntax do not implicitly wrap every enclosed item in a value expression. Thus `f(n)` preserves the ordinary argument expression, while `f((n))` explicitly projects n's bits. A parenthesized callable-owner projection such as `(cb -> O)` still supplies the existing computed borrowed-region result, with its owner/access and no ownership transfer; it is not an independent region object. Nullable pointer results retain their absence and fixed owner rather than implicitly reading their pointee. Complete callable values use D-18's dedicated value rules. Exact owning-carrier and non-bits result/place combinations need their corresponding typing/transport review; the compiler must not silently restore original place semantics as a fallback.

**Operator-design default.** Design reference-result overloads for useful unparenthesized chains. Prefer precedence/associativity that makes the intended common idiom readable without parentheses inserted just to override precedence. This is a default design and UX principle, not a prohibition on parentheses or a blanket rewrite of the existing precedence table. A concrete operator may justify a specifically recorded exception. Do not choose meaning from guessed user intent or retry failed overload selection under another grouping interpretation.

The parser and source tools must preserve the parenthesized expression boundary until its typed effect is established. A formatter cannot add/remove parentheses as a cosmetic precedence edit without proving that value category, identity, overload selection and evaluation remain the same. Parentheses alter neither the established once-only operand/conversion order nor callable cleanup order; a returned view is projected only after its call completes. No new lexical scope is introduced.

**Acceptance and remaining work:** distinguish bare/parenthesized scalar places and returned readonly/writable views; preserve snapshots across later writes; retain operator-result views for unparenthesized chains; reject scalar projected destinations/identity operands; distinguish nested grouping from call/type/operator-name delimiters. Preserve target-read readiness, actual owners, numeric/UoM/fraction validity, callable value rules and D-17 cleanup. Source policy is selected; typed group representation, complete generic/non-bits carrier integration and checker/native migration are not established by older parser evidence that erases parentheses.

### Symbolic operator tokens

See [Symbolic tokens and operation families](../spec/Source.md#symbolic-tokens-and-operations).

The selected library vocabulary (planned julia.cod repository) supplies precedence and associativity for its expression operators. Grouping precedes method selection and is stable across changes in operand types. The production compiler applies the selected rules to recorded tokens. The existing bootstrap reader covers its working vocabulary. [User-defined infix fixity](../spec/Source.md#user-defined-infix-fixity) · [Selecting an operator vocabulary](../spec/Modules.md#selecting-user-defined-infix-operators)

At the start of a symbolic token, the lexer consumes the longest contiguous run of operator characters. Its spelling and source span are fixed before grammar, module lookup or type checking. The [symbolic-token alphabet](../spec/Source.md#symbolic-tokens-and-operations) includes `\` outside literals and `·` (U+00B7 MIDDLE DOT). Whitespace (including a newline), identifiers and structural delimiters `()[]{};,` end a run. Symbol names beginning with `@`, comments beginning with `#`, quoted text and numeric literals follow their own lexical rules. In particular, `1e-3` has an exponent sign, `1.5` has a decimal point, and `1..3` has a range token between two integers. In `1..=3`, the inclusive range token is the whole `..=` run. [Bounds and contextual step](RangedForAndGenerators.md)

Classify the exact spelling. For example, `->`, `=>`, `<:`, `:=`, `..` and the five augmented transfers are each one token. Grammar still determines where each can occur. Exact `//` is reserved for fraction types and fraction construction and exact `::` selects a [type-qualified method](../spec/Calls.md#type-qualified-methods). A longer run beginning with either spelling is still a single token. An unsupported spelling such as `<+>` retains its whole span for an error at its use. [Fraction construction and comments](FixedWidthFractions.md#construction-comments-and-output)

Write `n <- -1` to store negative one, `! !flag` or `not not flag` to negate twice, and `a && !b` for a conjunction with a negated operand. The joined forms contain the single spellings `<--`, `!!` and `&&!` respectively, each currently unsupported. A single known operator may touch an identifier or literal, as in `n+1`. The same boundaries apply in operator names and in source emitted by tools.

### Function composition

The archive uses `g · f` to apply a filing policy and then a shelf policy. The monad library defines and exports `(·)` alongside `(<$>)` and `(>>=)`. Its overloaded factories construct members of the library's `data (·)` family. Both operands must select initialized receivers in the same actual owner O. The factory returns the new receiver in O and requires allocation authority there. O can be lexical or regional. Both `g·f` and `g · f` name the same operator. The middle dot occupies one operator position and two UTF-8 bytes. [Bundled module scope](ModuleWorlds.md#scope-of-the-bundled-codlang-module)

Two bound shelf policies can compose into a callable accepted by a function caller. Following a procedural report with the same shelf policy gives a procedural workflow that retains the report’s incoming requirements. [Function and procedure layouts of composition](../spec/libraries/Monad.md#function-and-procedure-layouts-of-composition)

The function layout declares `inner:func(A)->B in O` and `outer:func(B)->C in O` with their respective checked ceilings. Both are checked same-owner receiver fields. The procedural layout uses typed action fields. Either stage can receive a compatible bound function when the other stage requires the procedural layout. Thus `mapper · report` directly composes a bound archive function with the reporting procedure, and `report · book` composes two procedures. Check the presented operand contracts during factory selection. Two compatible function contracts select the function layout. An operand presented through a general action contract requires the procedural layout, even when its current receiver happens to select a function.

In the archive, let `g` and `f` be bound functions for `shelf_for_batch` and `filing_batch` in `desk`. Both of these constructions select the function member:

```cod
func locate in desk = make (·)(g, f) in desk
action lookup in desk = make (·)(g, f) in desk
```

The second binding offers an action view of the resulting receiver. In a helper receiving that same f through an `action` parameter, the operands select the procedural member. A function-only destination there fails its receiving check. Keep the expression’s reservation order observable when comparing a direct `make` with the infix factory. [Family head, field declarations and call methods](../spec/libraries/Monad.md#function-and-procedure-layouts-of-composition)

The resulting receiver member type distinguishes the two call methods, so the later call is unambiguous. An action with empty checked and incoming sets still admits a procedure. Callable kind alone cannot break a tie between otherwise identical method heads. Apply ordinary overload selection, receiver access and borrowing rules at each stage. The intermediate must satisfy the outer parameter's declared type, mode, access and owner. [Operator overloads](#operator-and-intrinsic-overloads) · [Typed action fields](CallableViewsAndCaptures.md#typed-action-fields)

Prepare g and then f, once each, as written. If preparing g exits abruptly, f is skipped. Construction records the selections for later invocation. The call method computes `return self.outer(self.inner(x))`. An abrupt exit from the inner call skips the outer call. The outer call's own departures propagate normally. For example, `report · book` takes a `Quote`, passes the resulting `BookingOutcome` to the reporting action, and returns its `ReportId`. Its action view requires `@print` and `@report_base` at invocation. [Booking](https://github.com/e-wrks/cod-effects/blob/ea231e43ff94428545d9e97834e9942f8a3bfe5b/applications/monad/surface/freight.cod#L15-L17) · [Reporting](https://github.com/e-wrks/cod-effects/blob/ea231e43ff94428545d9e97834e9942f8a3bfe5b/applications/monad/surface/audit.cod#L8-L10)

For a direct archive lookup, `shelf_for_batch(filing_batch(id))` calls the two ownerless functions. To retain the same policy for a ready, zero-argument shipment action `workflow`, `(shelf_for_batch · filing_batch) <$> workflow` constructs forwarding receivers in the workflow's owner when each named function's family has an `own` method. The library factories consume the resulting receiver selections. An unmarked function can be wrapped with an explicitly authored data receiver. Formation, reservation failure and lifetime follow ordinary construction. The library defines the receiver fields and call methods for both operators. [Guide and archive example](../docs/IdiomaticCoD.md#retain-an-archive-policy-in-its-owner) · [Owner-qualified construction](RegionalAndLexicalStorageRefactor.md#owner-qualified-construction)

### Augmented transfer

The five augmented transfer tokens are `<-:+`, `<-:-`, `<-:*`, `<-:/` and `<-:%`. They apply `+`, `-`, `*`, `/` and `%` respectively, then transfer the result back through the selected place. Each token consists of four adjacent characters. Write spaces around the whole token in idiomatic source. Line breaks may occur at the same boundaries as spaces.

For `n <-:+ rhs`, the source meaning is the following expansion. Here `place` stands for a fresh compiler binding invisible to the surrounding program, and `rhs` stands for the entire written right-hand expression in the original lexical context.

```cod
var place -> n;
place <- place + rhs
```

The expansion introduces no full scope. Its result is the result of the final transfer and retains that result’s access and actual owner. The binary operation receives the two original operand categories under its ordinary preparation rules. For multiplication, `n <-:* a + b` uses the sum as its complete right operand. Grouping the syntax for expansion adds no source-level parentheses or value conversion.

For `bins[next_bin()] <-:+ incoming()`, first select the place designated by the indexed expression, calling `next_bin()` once. Then the ordinary transfer selects its destination and the addition prepares its left operand before `incoming()` runs. For a ref or ptr variable, the declared place is its binding slot. Reads and writes through it follow ordinary target selection, including the destination selected before the RHS. A container that offers only an indexed value transfer supplies no place for this expansion. A writable field or array element still requires valid storage, readability for the operation and write access for the transfer. The ordinary overload families, type and unit checks, ownership, failures and cleanup apply. A failed binary operation skips the final transfer. Effects already performed retain their usual semantics. [Place selection](CallableViewsAndCaptures.md#declared-place-aliases) · [Indexed transfer](RegionalOwnership.md#logical-indexed-transfer)

Augmented transfer has ordinary transfer precedence and consumes the complete expression to its right. Each component operation uses its usual overload selection. The five spellings introduce no independent overload families. Starting with signed `n` equal to 10, `n <-:- 1` produces 9 in the destination. Write `n <- -1` for ordinary transfer of −1 and `n <-:- -1` to subtract −1. The same expansion with `/` uses ordinary division, including its existing type and unit rules. [Fraction construction](FixedWidthFractions.md#construction-comments-and-output) has separate syntax.

### Operator and intrinsic overloads

`const ptr` fixes each declaration-group binding while preserving the referent's independent access permissions. The `<=>` reference-swap and `<->` bits-swap operations yield void, evaluate both destinations left-to-right once, and admit function/procedure overloads with explicit external owners. Reference-swap methods receive both actual caller bindings. [D-14](RegionalOwnership.md#reference-and-bits-swap-operators) defines their checks and interaction with fixed bindings and loop invariants.

<a id="delegating-to-the-preceding-method-family"></a>

**Delegating to the preceding method family.** Inside an extending named method, `default same_name(args)` resolves the written arguments against the view of that same family immediately before the extension. A free method writes all its arguments. An OO body supplies its current `self` implicitly. Apply ordinary access, owner, call-kind and unique-best selection rules. Diagnose a missing or ambiguous match at the delegation. A selected upstream body binds its own delegations in its own predecessor view. [Imported method overrides](ModuleWorlds.md#imported-method-overrides) · [Receiver and storage-parent example](DomainLanguageDesign.md#how-receiver-dispatch-works)

For example, a tariff module exports `func postage(weight:UInt64) -> UInt64 { return weight + 2:UInt64 }`. An application grants free postage on a zero-weight sample and delegates every other weight.

```cod
import "./tariff.cod" postage;

func postage(weight:UInt64) -> UInt64 {
    if (weight == 0:UInt64) { return 0:UInt64 }
    return default postage(weight)
}
```

The application returns 0 for the sample and 7 for weight 5. A source-preserving selection of the original tariff returns 2 and 7.

<a id="delegating-to-the-preceding-operator-family"></a>
**Delegating to the preceding operator family.** Inside an operator overload, `default (+)(a, b)` selects from the view of that operator immediately before the current definition extends it. Match the actual arguments written in the delegation by ordinary overload resolution. The first extension can reach a checked builtin when it applies. Each subsequent extension can reach an upstream user method. No applicable method or an ambiguous best match is a compile-time error at the delegation. The operator and its arguments retain their ordinary type, access, owner, evaluation and callable-kind rules.

For example, a rewards scheme accepts two account balances between 0 and 100 and caps their sum at 100. In the defining module the written operands of the delegation are `UInt64`:

```cod
export data Points { count:UInt64, }

export func (+)(a:Points, b:Points) -> val Points {
    val n <- default (+)(a.count, b.count)
    return make Points { count <- if (n > 100) { 100 } else { n } }
}
```

An application module can override the same signature and handle a zero adjustment locally. The explicit operator import identifies the preceding view:

```cod
using "points.cod" Points
import "points.cod" (+)

func (+)(a:Points, b:Points) -> val Points {
    if (b.count == 0) { return a }
    return default (+)(a, b)
}
```

Here the delegated arguments are `Points`. Adding 80 and 40 delivers 100 through the upstream cap. Adding zero returns the original balance directly. A further explicit extension can delegate to the application version. A source-preserving selection of the base operator continues to use the base version. [Extension identity and diagnostics](ModuleWorlds.md#imported-method-overrides)

`default` has this meaning in a method-delegation expression. The old `intrinsic (op)(args)` syntax is retired. The spelling `intrinsic` is available as an ordinary identifier. Builtin operations keep their checked semantics when selected. Read a builtin array’s element count as [`xs.size`](CollectionsAndBuiltinContainers.md#builtin-array-size). [Delegation for storage operators](RegionalOwnership.md#delegating-from-a-storage-operator)

Range `for ... else` executes its else block only when the body runs zero times. Bounds are evaluated once; exceptional exits do not enter else. Both blocks have separate local/dynamic scopes, and the index belongs only to the body. The expression yields void. [D-14](RegionalOwnership.md#loop-initialization-and-optional-empty-range-branch) defines the normal-path initialization join.

H-153 reserves a set of keywords against ordinary-name declarations and uses parenthesized operation names to declare overloads. H-439/H-441 adds word operators is and is not with fixed owner-plus-locator identity and exact-negation semantics; it is not a payload-equality overload point. It uses equality precedence and reference selection rather than default value-parameter copying. Any explicit invocation through the operator surface must preserve the same behavior. H-440/H-441 uses is null and is not null for absence/non-null testing. H-442 also reserves not as the unary word spelling of ! under the existing keyword/field-selector rules. After is, the pair is not is parsed as the identity comparison; prefix not otherwise follows the unary rules below. Ordinary named operations use lexical and module lookup. Parenthesized operator names such as `(+)` retain H-131’s operator naming rules. The prototype reference (planned `e-wrks/cod-seed`) lists its reserved expression, intrinsic and built-in type names. H-150's usable contextual names and field selectors retain their grammar; parentheses do not turn arbitrary control forms into eager calls. The complete future grammar remains open.

<a id="collection-membership-operators"></a>
**Collection membership.** In infix position, `key in collection` and `key not in collection` have the precedence and associativity of `is`. After a left operand, the two tokens `not` and `in` together spell negative membership. Prefix `not` keeps its unary precedence. Thus `key not in seen && ready` groups as `(key not in seen) && ready`, and `not key in seen` groups as `(not key) in seen`. In `for (i in first .. past)` the first `in` separates the loop index from its range. The owner clauses of `null in O`, `make T(args) in O` and the declaration `ref key:K in O` retain their grammatical positions. In a value position `in` can name a local or a field such as `record.in`. The explicit membership call is `collection.contains(key)`. [Set and map membership](CollectionsAndBuiltinContainers.md#collection-membership)

Evaluate `next_key() in choose_set()` by preparing `next_key()` once, then `choose_set()` once, then calling the selected membership method with the prepared collection and key. Both spellings use that same method and propagate its failures. On normal return `not in` complements the Boolean result directly. The complement requires no second query or dispatch to a negation method.

<a id="unary-logical-negation"></a>
**Unary logical negation.** H-442 selects not and ! as two spellings of one semantic operation. Both use the same tight unary precedence, nesting, operand admission, conversions, once-only evaluation, result contract and failures. The builtin takes bool and returns independent val bool; neither spelling adds truthiness or treats a pointer as a nullness test. If operand evaluation dereferences a nullable bool, both retain its ordinary NPE obligation. Existing operator-method rules apply identically: (not) and (!) normalize to the same operation for definitions, explicit calls, aliases and predecessor-family selection. Different spellings cannot define competing implementations of the same signature; ordinary duplicate-definition rules apply.

```text
not flag;              # Same as !flag.
not not flag;          # Same as ! !flag.
not (p is null);       # Same as !(p is null), and p is not null.
not flag && ready;     # Same grouping as (!flag) && ready.
```

The call argument `not null p` uses the [owner-qualified reference arguments](RegionalOwnership.md#owner-qualified-reference-arguments) grammar. It produces the argument reference or raises checked NPE. Boolean negation continues to use its ordinary operand grammar.

Unary not binds as tightly as !, so not a is b groups as (not a) is b; it does not mean not (a is b). The two-word a is not b remains a single identity comparison, equivalent to either parenthesized negation of a is b. Nullability refinement recognizes equivalent negated null tests without re-evaluating operands or retaining facts across invalidating writes. Acceptance covers both builtin spellings, nesting, shared method identity, explicit and delegated calls, mixed precedence, once-only side effects, null access and branch refinement.

<a id="short-circuit-conjunction-and-disjunction"></a>
**Short-circuit conjunction and disjunction.** In infix position, `and` spells `&&` and `or` spells `||`. Each accepts Boolean operands and produces independent `val bool` on normal completion. Evaluate the left operand once. Conjunction evaluates the right operand once when the left is true. Disjunction evaluates it once when the left is false. On a skipped path the right operand performs no read, call or cleanup registration. Either spelling uses the same static checks, branch refinements, failure propagation and cleanup.

```cod
func may_ship(paid:bool, held:bool, override_ok:bool) -> bool {
    paid and not held or override_ok
}
```

This groups as `(paid && (!held)) || override_ok`. Comparisons bind more tightly than conjunction, and conjunction binds more tightly than disjunction. Operators of the same level associate left, including mixed spellings. CoD's unary `not` keeps the precedence of `!`. In `p is not null and ready(p)`, the right operand has the same non-null evidence as with `&&`.

Match each word as a complete identifier token where the grammar accepts a binary operator. In a name or operand position it keeps ordinary lookup. For example, `func and(or:bool) -> bool { or }` declares an ordinary function, and `and(false)` calls it. A field such as `policy.or` and a label such as `value -> and` keep their meanings. A newline is whitespace. An explicit separator can end one expression before a call to a function named `and` or `or`. Both infix spellings denote built-in control expressions and introduce no callable overload.

Operation spelling is separate from callable kind. H-155 permits function and procedure overloads under one operation, distinguished by parameter types. Under H-197/H-198, a function overload may write explicitly supplied regional storage; an overload accessing dynamic resources must be a procedure. Selected procedure overloads remain forbidden within functions. Conversion formulas are functions without dynamic-context access; the keyword itself supplies no automatic read-only guarantee.

The bounded implementation selects methods by argument types across both kinds, then checks whether the selected callable is legal in the caller. In a function, selecting a procedure would be an error rather than silently selecting a different pure overload. Two equally applicable definitions remain ambiguous; callable kind is not a proposed tie-breaker. Argument effects and automatic conversions must still obey H-148's left-to-right order and execute once.

H-158 separates intrinsic operation identities from symbolic bindings. A `proc (+)(...)` overload belongs to the operator family. It introduces no `@` symbol. Parentheses in `(@len)` group a symbolic read. An ordinary `len(values)` call uses the selected library or user family. The selected method’s callable kind governs its body operations.

H-159 specifies current-binding invocation for an operation-selected procedure, like `behave`. Its body sees the caller's dynamic context. An enclosing ordinary `perform @p` still establishes its own captured context; an intrinsic procedure invoked within that body sees that context. For pre-2.0 symbol requirements and replay, the selected operator family contributes its [family union](#family-wide-effect-requirements-before-20), including outstanding symbols used by another overload in that view. Argument types still select the method that executes. Ordinary procedure definitions still resolve directly referenced symbol identities at their definition point; an alias requires its introducing module encounter first. This identity check does not require the corresponding dynamic value to be bound yet. No runtime method registry or user heap follows from operation syntax.

The implementation uses the compile-time method table and exact-before-conversion selection. Broader method replacement, explicit `perform` syntax for intrinsic operations and extensions to body-mixin syntax are separate work; none is implied by assigning intrinsics CoD symbol identities. H-160 defers new design decisions to a consolidated review at the end of the current work period, while already confirmed implementation work continues.

H-162 selects a distinct assignment operation `(=)`. Explicit `function (=)(...)` and `procedure (=)(...)` definitions, `using "module" (=);` and `(=)(...)` calls follow the same type dispatch, callable-context and current-binding rules as other eager operation methods. Under the [indexed writer order](CollectionsAndBuiltinContainers.md#multidimensional-subscript-overloads), `a[i] = value` selects `([]=)(a, value, i)`, a separate family receiving the original container/index/value types. The receiver and index are evaluated once without loading the destination element; argument conversions finish before the next argument. The RHS is a full expression, and the result is the selected method’s result. Explicit `([]=)` declarations, source selections and calls use the same method rules. A visible method supplies behavior; an ordinary function named `store` is independent. Field writes use the declared field mode; no first-class lvalue object or pointer-to-pointer representation is introduced.

Reference assignment is right-associative. H-302 makes parameter const qualifiers distinguish methods and makes builtin `=` preserve the destination view's access. Overload lookup precedes builtin access rejection; a writable-lhs/const-rhs method is callable if its body proves the required owner/access/result conditions. The lhs qualifier must match exactly; input views may weaken writable access to const without copying. Numerical/UoM conversion is not reference-rebinding adaptation. Types, owner constraints and qualifiers must yield one uniquely best method, without declaration-order or result-type tie breaking. Infix, explicit operator calls and selected callable aliases retain the same rules. [D-14's contract](RegionalOwnership.md#const-qualified-reference-assignment-methods) specifies caller-visible lhs binding and result proof. Transfer `<-` still returns a readonly destination view. General indexed destinations and graph-overload algorithms remain separately bounded.

H-206/H-208 extends transfer selection with both owner/root types and actual owner-reference arguments. The result is a const destination view, including when a user function/procedure supplies the graph algorithm; H-207 prevents consuming that view in a second owning move. Methods can use explicit source/destination region-policy interfaces without ambient lookup. Abstract root matching must retain concrete type/owner identity and reject unauthorized object/owner pairings. The two-operand source expansion and method header/result grammar remain proposed in D-14; this does not silently extend the existing exact-before-UoM-conversion matcher.

H-209 fixes <- as right associative and requires a unique most-specific applicable method regardless of declaration order. H-210 gives declarations the subtype relation <:; type names denote abstractions and data names concrete product/sum definitions. The keyword split changes scan/type-registration rules as well as constructor and method checking; it is not a backward-compatible alias for the current product parser. Detailed subtype/interface grammar is tracked in D-07. Operator association does not alter the existing argument-evaluation or function/procedure permission rules.

Field selection and resource ownership retain their own boundaries. In `record.field` the selector is a compile-time field name; assignment must identify a valid regional storage location without inventing an extra pointer layer. Returning a region created inside an overload cannot bypass its existing scope lifetime. Symbol-variable rebinding requires `effect @x = value`; transfer uses `effect @x <- value`. Regional assignment does not authorize bare `@x = value`.

The value rationale is readable operation syntax with inspectable type, effect and environment dependencies: C-41/P-97 and C-50/P-121 support readable typed composition, while C-37/P-86 and C-36/P-85 preserve explicit-input versus dynamic-context boundaries and contextual interpretation. These candidate value paths do not qualify the complete contract. Acceptance must distinguish function and procedure overloads of one spelling, reject a selected procedure in a function call tree, preserve current versus captured values and argument order, and diagnose ordinary keyword declarations. Existing intrinsic behavior and contextual field names must remain covered. Current implementation availability is maintained in the source capability reference; unresolved elaboration and composition choices retain their individual review scope.

### Storage carriers, capture types and lifetime

A `func` value has no lexical captures. A synchronous `here` body can access the defining activation’s live slots directly. An ordinary reference binding selects a target, while declared place aliasing retains the selected slot and observes permitted rebinding. Each use requires a live actual owner. The table describes the symbolic bindings saved at handler definition activation. [Callable storage and direct access](CallableStorageAndHereAccess.md#callable-value-kinds)

Ordinary user-program storage has lexical and regional carriers; symbolic bits payloads use the dedicated TLS storage specified above. H-177 permits ordinary variables to own region handles; H-179 permits consuming installation into a dynamic resource owner. Neither copies a regional object onto the stack. Ordinary code may explicitly select the process-lifetime native heap via `make T in crt`. The author accepts [manual allocation and release](ConstructionAndAcquisition.md#manual-heap-placement-in-crt). Existing captures and implicit placements keep their actual owners and lifetimes. A native borrow captured by an otherwise permitted callable must stay live for every use.

| Captured value | Meaning and current boundary |
| --- | --- |
| Bits | Preserve the value at handler definition activation. Later scalar bindings do not change it. |
| Whole-region effect resource | Preserve the selected resource value and its owner/lifetime dependency. Replay does not move ownership, copy the graph or freeze its contents. |
| Borrowed target reference | H-482 retains installation-selected regional owners; H-561 admits lexical and ordinary regional owners through an owner parameter. Captures preserve the selected target/actual-owner dependency; the compiler proves validity without extending the owner lifetime. |

Reinterpreting an address as an integer must not bypass carrier/lifetime checks. A native heap pointer, stack pointer or arbitrary handle is not implicitly an admitted capture. System-resolved addresses are execution artifacts, not independently owned user objects.

Mutation through a valid resource reference changes its referent. Restoring a symbol binding does not undo that mutation. A read-only view prevents mutation through that view but still requires valid lifetime. Capturing a regional object by C++ copy/move is forbidden.

An initial SNN step can use non-escaping stack values and region-backed effect resources. Captured whole-resource values and region-backed interior references retain their respective ownership and lifetime dependencies. A regional pointer's owning-region association must remain valid; a saved offset cannot silently be interpreted relative to the caller's different `@region`. A retained handler dependency must remain live through frame reuse, region release or remapping. No lexical variable or invocation frame is automatically promoted to a longer-lived native heap allocation. The concrete procedure descriptor and compiler-generated stack temporaries remain representation questions. H-193 makes user-defined data objects regional. Scalar UoM identities retain scalar bits representations; they do not provide arbitrary record storage on the stack.

TLS directly stores symbolic bits payloads under H-277; it is not an allocation arena for non-bits user objects. Symbolic object references and captures must respect their region-symbol resource lifetime. Saved values and environment storage cannot extend that lifetime. `@region` allocation is available to procedures, while functions use their declared inputs/outputs and legal stack temporaries.

#### Function region-state access

H-197/H-198 permits functions to read and edit explicitly supplied memory and, once their source contracts exist, create regions, return ownership and send through an explicit chan. Functions cannot obtain regions through dynamic-variable lookup or call procedures to bypass that restriction. A procedure can supply a valid explicit view to a function while retaining its dynamic owner; the function does not acquire or rebind that owner's symbol.

References preserve the actual input-region association through fields, nested calls and returned values. A function may return a view into a still-live caller region. A view into a local region released at function exit is rejected; returning an intrinsic whole-region owner would instead transfer cleanup responsibility. Regional objects are never copied onto the stack, and function return does not itself end an input region.

There is no automatic read-only snapshot spanning nested functions. An inner function's writes are observable by subsequent reads in its caller and through aliased parameters. Native lowering must preserve source sequencing and actual memory dependencies, without inferring referential transparency from the keyword. No copied snapshot, version counter or per-object ownership system is introduced. Caller-visible edits are not automatically rolled back when local storage is released.

Functions may mutate explicit regional inputs through field or indexed writes and applicable user methods. A bare region local, parameter or result borrows an already held resource and retains its owner provenance. `make T(...) in arena` accepts that named lexical borrow, so a function can construct objects and arrays in a caller-supplied region without reading a dynamic symbol. Functions still reject direct symbolic reads and writes, `perform` and `behave`. Ordinary calls require a permitted function target. [Reuse operations](#reuse-operations-in-functions) have their own policy entry. A borrow cannot be installed as a new owning effect or escape the region's acquiring scope. records typed roots, make, ordinary owned locals/calls/results and preserved dynamic captures. Scalar-slot borrowing, general const propagation and chan operations remain unimplemented. Concrete data uses regional allocation; implicit object-field borrowing and qualifier syntax remain separate migration work.

Acceptance uses repeated mutating calls, alias-sensitive reads, returned views, cross-region store rejection, transitive dynamic-access rejection and the CoD free-list functions. The existing record/cycle and capture-owner native checks preserve their lifetime/relocation role. Historical snapshot reports identify earlier source scopes; they do not restore a read-only guarantee. Future const-function syntax, reachable-data restrictions and external-effect rules require their own business-driven design.

Persistent code identity, captured regional values and transient native access paths remain separate. Existing C++ pointer layouts do not settle their language representation. A TLS offset or native procedure address is not a portable stored program reference.

<a id="accepted-temporary-self-reference-limitation"></a>
### Graph self-reference

A backed graph’s first pointer field can refer to its enclosing object. The stored value is the object’s positive offset from its backing base. A cleared nullable field stores zero. A symbol or local that temporarily borrows a target continues to carry that target’s actual owner and lifetime. [Graph layout](RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout)

### Logical relationships between regions

H-156 identifies each region with one graph of directly linked objects. H-157 confines relationships between regions to logical business associations. A CoD physical pointer edge must stay inside its region. A business ID or key can describe an association with an entity in another region. Its resolution, identity and version policy, permissions and behavior under reload belong to the business protocol.

The runtime can resolve a native address for a region whose lifetime is established. Each language-level reference still belongs to one region, including when a procedure uses bindings or arguments from several regions. [Regional memory vision and implementation tracker](GraphGrainedMemoryManagement.md)

## Whole-program layout and specialization

The compilation input is the demanded program composition: package/module identities, module initialization, typed definitions and reachable caller/callee paths. Modules supply definitions and are not independently compiled. Foreign entries must establish a CoD entry context whose binding requirements can be checked; this does not choose an FFI ABI.

A proposed lowering sequence is:

1. Scan/load the complete entry dependency set; register allowed declarations and retain initializers, procedure bodies and executable top-level expressions without running their semantics. Resolve symbol identities and preserve module origins.
2. Compile execution semantics from the namespace-selected entry, incorporating each dependency once. Prove the fixed block order under D-15, with static namespaces ready first and entry execution last. Follow initialization/caller paths and check symbols, types, owners and captured/current bindings for each call mode. Compute reusable summaries where useful; insufficient proof rejects without runtime scheduling.
3. Assign typed locations in each Actor's dynamic context on its dedicated OS thread, then lower known accesses to a base plus a constant offset.
4. Lower `effect` and `perform` to scoped save/install/restore operations; `behave` retains the current context.
5. Establish the admissible actual-type combinations for each selected family/context and emit their implementations and dispatch before execution. Share equivalent targets and prune only proved-impossible alternatives; callable-view and concrete-evidence mechanisms require the D-21 contract.
6. Specialize/in-line proven calls and promote bindings to ordinary values where their observations, addresses and foreign uses permit it. Retain the context representation where it remains observable.

A simple evaluator of the same whole-program-checked representation can validate semantics before optimized lowering. This is a validation candidate, not a separate-compilation execution model. Collection and layout make accesses direct; optimization can then remove accesses or save/restore work. Neither guarantees every access becomes a register or a single instruction. [LLVM's TLS reference](https://llvm.org/docs/LangRef.html#thread-local-storage-models) distinguishes platform/linkage-dependent access models. [LLVM's LTO design](https://llvm.org/docs/LinkTimeOptimization.html) explains the importance of definitions, uses and visibility for intermodule optimization; it supplies no automatic implementation of CoD's scope semantics.

Each Actor enters its dedicated OS thread with [fresh initial TLS](#go-process-launch). A foreign call that calls back into CoD on the same Actor preserves its binding context and live owners. Native TLS layout, foreign-entry ABI and module initialization and shutdown responsibilities remain separate design questions.

An on-demand compilation that changes the program's symbol set needs a compatible layout or a new layout/version with the affected code and contexts rebuilt/rebound at an appropriate boundary. Old code cannot keep using offsets whose meaning has changed. Cache identity must include the relevant program/type/layout dependencies; semantic symbol identity must remain independent of the current offset. This does not choose JIT or replace the existing build-and-run driver.

## Actor concurrency direction

**CoD concurrency uses Actors communicating through statically typed chans.** A *go process* is the independently running execution started by `go`. It gives an Actor its own stack, TLS and one dedicated OS thread for its lifetime. Several can run within one OS process. The target swarm can place work on a thread, in a local worker process or in a recruited process on another machine. The [charter](Manifesto.md#核心原则) excludes a traditional coroutine mechanism.

 supplies this scoped contract under D-10-ACTOR-CHAN, continuing H-151/H-152's Actor direction and message type parameter. A chan has a statically checked message type. Its sending and receiving ends can be modeled independently. Their formal producer/transformer/consumer types will follow support for higher-kinded type synonyms. The concrete signatures, receiver count and ownership of endpoint references remain open. An unchecked wire representation or native address is not a well-typed CoD message.

**Sending is fire-and-forget unless a systemic communication fault makes subsequent sends likely to fail.** Such a fault must be reported to the sender. Ordinary message loss supplies no delivery receipt, acknowledgement or remote-completion report. The planned network path uses a gap-tolerant AKCP stream over UDP with queuing and backpressure. The receiving Actor sees a complete, validated region or no region from that transfer. Applications supply any stronger delivery, reply or settlement protocol they need. See the [region publication and capacity contract](ActorChannels.md#regional-transport-over-akcp). Fault classification, detection, reporting point and error representation remain open.

An application reply is another message, with its own delivery risk. Local acceptance, remote reception, execution and durable settlement are different events. A chan send cannot silently promise any of the latter. Packet disposal still requires a responsible owner even when no delivery result is reported.

H-180 separates message transfer from constructing a region-backed effect resource and exposing it throughout a dynamic scope. They share regional storage, not an ownership transition or captured execution context. Packet construction and sending need no dynamic-resource installation; resource shadowing is not packet transfer.

A candidate regional message carries a user-defined root, inputs and a typed description of computation. The receiver supplies its admitted interpretation and dynamic resources. Two Actors could handle the same request type under simulation or live-service bindings. The [execution model](ComprehendOnDemand.md#program-execution) separates the program, per-invocation state, domain mappings and handlers. The wire packet/entry protocol in H-06/C-08 retains its separate scope. [Network and cluster workloads](ActorChannels.md) examine nedh and sedh without adopting their dynamic typing or source-evaluation protocol.

### Go process launch

See [Go process launch and completion](../spec/Concurrency.md#launch-and-completion).

`go` starts concurrent execution and the launcher can continue independently. Go's `go` statement is the inspiration for this reading. Every launch requires an actual target resource pool, including a niladic entry with no owners to hand off. An expression with no target pool cannot launch a go process. The established local execution uses one dedicated OS thread and fresh initial TLS. A thread or process reused by the swarm starts each entry with fresh initial TLS. Worker selection and recruitment protocols remain open. [Go language specification](https://go.dev/ref/spec#Go_statements)

Both entry forms can transfer ownership to the child. The examples use the **proposed spelling** `go on(p)` to select the target pool. The main process holds the owning swarm binding. A library can borrow the swarm, and a launched child holds a borrow of its target swarm. In the named form, *entry procedure* names the role of the ordinary procedure where the child starts. Its declared signature specifies which arguments it consumes. For example, assume `r` owns a `Partition` region and `h` owns an `IndexOutput` handle whose provider permits use and release on the child thread.

The following handoffs assume that the launcher, its owned resources and the receiving child satisfy the same-pool requirement for `p`. If `p` is a distinct pool from the source of an owner, the ownership handoff is invalid. Only an ordinary region may travel through a typed chan. A swarm region is ineligible even if both endpoints are in its swarm. An ordinary packet can travel between distinct swarms. The final target-selection syntax remains open. [Resource pools and ownership handoff](ActorChannels.md#resource-pools-and-ownership-handoff)

```cod
proc build_index(own region part:Partition, own handle sink:IndexOutput, id:UInt64) -> void {
    index_partition(part, sink, id)
}

go on(p) build_index(r, h, partition_id)
```

On successful launch, the child receives the actual region as `part`, the actual handle as `sink`, and the scalar value as `id`. The launcher can no longer use `r` or `h`. The call uses ordinary argument spelling. A borrow alone cannot supply an owning parameter.

The block form names its incoming owners directly. The same handoff can be written as follows.

```cod
go on(p) { own region r <-, own handle h <- } {{
    index_region(r, h)
}}
```

In either form the child can receive the region binding and use the region through the admitted handoff. The same live swarm releases a region declared `within(p)`, including when child cleanup is triggered by an exception. A transferred handle declared [within a swarm](ActorChannels.md#swarm-bound-handle-types) carries the same live swarm through cleanup. A swarm-independent native handle follows its existing provider contract at the selected placement. The child borrows `p` and cannot destroy it. [Swarm ownership and region release](ActorChannels.md#swarm-ownership-and-region-release) In the block form the double braces belong to the child entry. The launch does not retain the launcher's lexical frame as a synchronous `here` callback.

**The effects boundary is at `go`.** The worker thread starts this invocation with initial CoD TLS. None of the launcher's active dynamically scoped bindings cross, including installed proc handlers and their replay bindings. A symbol has the same identity on either side. A child use needs a binding valid in the child. Eligible [entry procedure family defaults](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults) activate against the child’s own default TLS. Giving the child a region or handle makes that owner available by name and does not install an effect binding for it.

For example, let the launcher install `@amount` with value 7, read it into a scalar `n`, and execute `go on(p) build_index(r, h, n)`. The entry receives 7 as its third argument. The launcher's installation cannot satisfy a read of `@amount` in the child. If the child independently installs 29, its read sees 29 and the launcher's read still sees 7 while its own installation is active. The same boundary applies to the block form.

If preparing a later actual argument fails, the procedure body is never entered and the call has not consumed its earlier owning arguments. Transfers already performed by argument expressions retain their effects. [Consuming calls](ExceptionControl.md#e4--consuming-calls-and-results)

OS thread creation can also fail. Its failure channel and the exact point at which each owner is consumed on that path remain open for both forms. Any eventual rule must account for each owner's release responsibility. Joining, cancellation, and module startup and shutdown have separate contracts to settle. The selected launch belongs to `e-wrks/cod`. Booter source does not use the Actor model and the seed does not implement it. Bootstrap scope (planned `e-wrks/cod-seed`)

### Region holding and transfer

The chan message type constrains admissible payloads. The region contract determines who holds the storage, who may access it and who releases it through construction, sending, retention, receipt and disposal. The exact send-consumption boundary and the ownership outcome of a reported systemic fault remain undecided. An old returned-packet proposal is not a default per-message receipt or a promise that ordinary loss returns ownership.

Exclusive whole-region handoff could avoid payload copying within one address space. It must revoke stale sender access through lexical views, dynamic bindings and captured references while preserving internal graph sharing. Readonly sharing instead needs a shared lifetime and stable-content contract. Receiver-owned copying needs explicit graph reconstruction and incurs a payload cost. None of these alternatives is selected merely by choosing Actor/chan terminology, static typing or a dedicated execution thread.

Every admitted mode must preserve actual owners, intra-region edges, allocator symmetry and one release responsibility. After a completed ownership transfer, H-262 makes the ordinary source statically unavailable; H-263's local-view rule does not revive outbound sender access. Later loss or disposal cannot silently restore a consumed source. [Regional holding](GraphGrainedMemoryManagement.md#actor-holding-and-transfer-review) and [post-send state](RegionalOwnership.md#post-send-state-without-implicit-null-dereferences) own those dependencies.

Acceptance must reject a payload incompatible with the chan's static type, demonstrate isolated bindings in two Actors on two dedicated OS threads, preserve fire-and-forget behavior on deliberate loss, and report a qualifying systemic communication fault under a defined policy. For an admitted regional handoff, account for a graph after sender scope exit, its preserved sharing/cycles and its eventual release or onward transfer. Endpoint identity, receiving ownership, queue resources, ordering, close/drain, Actor termination, native failure containment and wire compatibility require their separate contracts.

## Initial language features and their purpose

| Feature | Immediate purpose | Initial boundary to validate |
| --- | --- | --- |
| Two-phase module processing | Make declarations available before composing demanded execution | No scan-time captures/effects; dependency execution incorporation follows entry compilation encounters |
| Nominal modules and vocabulary symbols | Compose model modules and multiple versions without binding collisions | Alias identity and distinct-origin cases |
| Procedure source selection versus `mixin` | Reuse a source definition or instantiate its body in a new lexical/dynamic context | Four combinations with `perform`/`behave`, checked against their actual binding paths |
| Scalar types, products, sums and exhaustive matching | Describe parameters, state alternatives and explicit outcomes | Type-correct construction and rejected invalid cases |
| A small checked GADT program core | Keep input/output/effect relationships in inspectable program data | Correct type indexes through pure and effectful operations; no full theorem solver required |
| Typed DBMR data and programs | Let a CoD program consume data or another program and produce data or an executable program | Check the root type and dependencies of each published region, and check a program revision before execution |
| Functions versus procedures | Separate explicit-input computation/memory access from dynamically bound operations | Lexical/symbolic procedure naming, preserved captures on installation and transitive effect checking |
| Expressions and `void` | Compose value-producing and effectful computation consistently | Explicit scope results, sequencing, effect-only writes and no meaningful-result use of `void` |
| `effect`, `perform`, `behave` | Supply current execution context or replay captured values deliberately | Nested scopes, capture, mutation and restoration traces |
| Regional ownership plus bounded read/write views | Keep state relocatable and distinguish source-frame reads from destination writes | Borrow lifetime and mutation checks; no copy/move of regional objects |
| Typed arrays, loops and reductions | Execute incoming sparse gathers and frame computations | Bounds, reduction/numeric semantics and complete-frame publication |
| Native primitive boundary | Reuse runtime facilities and eventually compile numerical kernels | Same contract under reference and native interpretations |

The SNN owns the neuron equations, AP/rate interpretation, training rules and data layout choices. The language owns identity, callable/effect semantics, types, lifetimes and execution meaning. An application-specific neuron or slot class does not need to become a built-in language construct.

### Typed DBMR programs and domain vocabularies

Source data, a domain-specific language (DSL) application, and its result can each be a typed disk-backed memory region (DBMR). A CoD program can take a checked program graph as input and construct an executable successor as output. The output must satisfy its program type and publication checks. Execution also needs the matching executor and authority to use its effects. [Program input and output example](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md#1-a-program-that-takes-a-program-as-its-input)

Long-lived data-definition packages define the input and result roots used by independent readers and writers. A moderately stable native executor and its generation tools share a typed DSL vocabulary. A business change expressed by that vocabulary, such as a new warehouse preference, typically changes only the application DBMR. A new operation can require executor and generator updates. A change to a published result type follows its package compatibility rules. [Executor and package example](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md#2-one-executor-one-dsl)

A DSL designer can use the constructors of a persistent sum type to rule out an inconsistent combination of fields. This constrains the programs that a builder or editor can construct. The external service still needs to fulfill its contract. [Example in the paper](https://github.com/e-wrks/cod-effects/blob/9fd44b29ef74f49d4d81ed367882aeb04cb4f38f/papers/AlgebraicEffectsIsAllYouNeed.md#making-invalid-states-unrepresentable-in-the-stored-program)

Effect handlers supply the environment-specific interpretation of operations such as reservation. The same published application can run with a live handler or a test handler under the applicable effect contract. Regional relocatability lets compatible processes map the same graph at different addresses while preserving its internal references. The [CoD editor](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md#a-cod-program-that-changes-one-edge) changes a stored edge. The [worked cases](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md#what-the-planner-can-check) specify the observable decisions and service requests, including what a reporting client with read-only results can check. The compiler roadmap (planned `e-wrks/cod-seed`) records the CoD acceptance work and measurements still to do.

#### Resuming an order

Opening a route for another order is different from resuming an interrupted execution. The **continuation** describes the work still to do with the current order’s state after receiving a reply. A durable handoff needs the program version and position, live values, relevant scopes and bindings, and the identity of any outstanding operation. An ordinary call stack works within one running segment. A stack frame, native code address, connection or device handle alone cannot restore that state. External resources need a recovery or rebinding protocol.

If the reply was lost, the continuation cannot tell us whether the inventory service already reserved the stock. Resolving that uncertainty requires the service to identify and reconcile the original operation. Treating silence as refusal could reserve the same goods twice. [Application, commit and retry](DomainLanguageDesign.md#dl-05)

**Open design:** which continuations may be saved, how often and under which handlers they can resume, how cancellation, concurrent resumption and failures discharge cleanup, and when an in-flight order may migrate to a different program version or environment. Running a graph under two handlers in separate invocations grants none of these permissions. A synchronous [`here` callback](../spec/Calls.md#direct-lexical-access) still requires its live supplier.

### Generalized for-loops

A library can provide one traversal and let each caller use either `for val n <- ascending() { ... }` or `ascending() (n) => { ... };`. Both select the same generator, enter the caller’s live lexical scope in the same order and deliver the same feedback. In the declaration, `yields` introduces a first here parameter named `yield`; `yield(item)` calls it. A written first here parameter such as `step` carries the same protocol. There is one method for the two call spellings. Changing the selected generator can change the visit order or membership effects under either spelling. [Ascending and descending in both call forms](RangedForAndGenerators.md#generalized-for-loops)

For the proposed container interface, `xs.visit() (index, item) => { ... };` exposes a readonly item for each visit. In a void visit, `continue;` finishes the current observation and `break;` ends the whole visit. The collection stays intact in both cases. A library function with a non-void result can also let the caller supply that result with `break value;`. [Collection examples](CollectionsAndBuiltinContainers.md#observation-and-owner-scope)

### Callable containers and enumerative nondeterminism

A callable container is one possible source. The [producer and transformer design](ProducersAndTransformers.md) considers a filter whose input is any compatible producer, including the output of another transformer. It covers preparation, pipeline syntax and the lifetime of a reusable rule description.

A container can model a choice among zero or more answers by offering each candidate to a caller-supplied body. The producer controls which candidates it offers and in what order. The caller decides what to do with each one. This models *enumerative nondeterminism*. Several answers can be possible even when their visit order is completely predictable. Repeated handoffs remain observable.

For example, a container of two station IDs can offer both through its call operator. The two definitions below are alternative spellings of one traversal. They use the [functor receiver head](DomainLanguageDesign.md#functor-receivers-and-callback-arguments).

```cod
data Stops { first:u64, second:u64 }

func (const Stops in O).(())() yields u64 where [const owner O] {
    yield(self.first);
    yield(self.second);
}

# Equivalently, write this definition in place of the one above.
func (const Stops in O).(())(here emit(id:u64) -> void)
    -> void where [const owner O] {
    emit(self.first);
    emit(self.second);
}
```

In `starts()`, the expression `starts` supplies `self`. Count the caller-visible parameters after binding that receiver. The first is the `here` parameter for the consumer. Both `for val id <- starts() { record_stop(id); }` and `starts() (id) => { record_stop(id); };` record the same two stops in order. A container author can also expose the same generator protocol through a named operation. [Generator declaration and call equivalence](RangedForAndGenerators.md#generalized-for-loops)

Suppose `starts` offers 10 and 20, and `ends` offers 20 and 30. This procedure body enumerates candidate routes and records each one whose endpoints differ.

```cod
for val origin <- starts() {
    for val destination <- ends() {
        if (origin == destination) { continue; }
        record_route(origin, destination);
    }
}
return;
```

The recorded routes are `(10, 20)`, `(10, 30)` and `(20, 30)`, in that order. Each outer candidate starts a fresh inner traversal. An empty inner traversal contributes zero routes. In a search procedure, `return true;` at the first accepted route exits both loops through their required cleanup. A bare `break;` at the same site ends only the current inner traversal. Completed writes and calls such as `record_route` keep their effects when search continues. A search that needs to undo a speculative update must arrange that explicitly.

The example yields independent scalar values. For a borrowed yield, each component has one statically established owner throughout the traversal. A collection of independently owned objects can expose an ordinary visitor with an owner bound separately for each callback invocation, as in the proposed container interface. [Fixed yield owners](RangedForAndGenerators.md#one-fixed-owner-per-borrowed-yield-component) · [Per-member visitation](CollectionsAndBuiltinContainers.md#observation-and-owner-scope)

#### Comparison with Haskell lists

Haskell represents an enumeration of alternatives as a list. The list comprehension and the CoD traversal agree on the route order for these inputs.

```haskell
routes starts ends = [(a, b) | a <- starts, b <- ends, a /= b]

routes [10, 20] [20, 30]  -- [(10,20), (10,30), (20,30)]
```

The list monad explains how choices compose. Given `next :: a -> [b]`, `xs >>= next` enumerates the answers of `next x` for each successive `x` in `xs`. The corresponding CoD pattern is to call the next producer inside the current consumer. The inner traversal can depend on the outer candidate, for example by visiting only the destinations reachable from the current station. [Haskell 2010 Report, §3.11 on list comprehensions](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html) · [Standard Prelude, list monad instance](https://www.haskell.org/onlinereport/haskell2010/haskellch9.html)

| Choice operation | Haskell list | CoD traversal |
| --- | --- | --- |
| Offer zero or one answer | `[]` or `[x]` | Finish without a handoff, or call `yield(x)` once. |
| Compose and filter | Nested generators and a Boolean guard | Nested producer calls and a conditional in the consumer. |
| Observe a prefix | `take 1 (routes starts ends)` demands at most the first answer. | The body can act on the first answer and exit with its lexical `break` or `return`. |
| Keep the answers | A lazy list is a value its caller can retain and consume later. | Each handoff invokes the live body synchronously. A caller that wants a retained collection builds it explicitly under the usual ownership rules. |

For the finite, ordered producers above, collecting the CoD handoffs reproduces the Haskell list, including duplicate routes if the inputs repeat. For an unbounded inner enumeration, depth-first traversal in either example can spend all its time on the first origin. In CoD the consumer can also perform observable work at each handoff, such as booking a seat. Skipping a later candidate leaves an earlier booking in effect.

Within the Haskell list monad, `return x` gives `[x]`. In the CoD producer, `yield(x)` offers that single candidate and resumes when the consumer finishes normally. Haskell’s `Functor []` supplies `fmap` for mapping elements, its `Monad []` supplies choice composition, and a CoD functor supplies an overloaded call operation. [List instances in the Standard Prelude](https://www.haskell.org/onlinereport/haskell2010/haskellch9.html)

## Validation and unresolved contract scope

The case records (planned steady-snn repository) contain expected semantic traces and proposed checking cases. They remain specifications, with a link to selected native fixture evidence; the complete catalog has not been executed. They cover alias/version identity, scoped restoration, by-value capture, both invocation modes, transitive dependencies, function restrictions, thread/program isolation, scan-only registration, entry-driven dependency incorporation and the SNN's immutable-A gather.

For declaration and lookup semantics, see [procedure families before the first method](#procedure-families-before-the-first-method), [lexical calls and shadowing](#lexical-calls-and-shadowing) and [module initialization](ModuleWorlds.md#static-namespaces-and-the-startup-sequence). A demanded dynamic read requires a proved binding. The compiler reference (planned `e-wrks/cod-seed`) records bootstrap coverage separately.

[Racket's parameter reference](https://docs.racket-lang.org/reference/parameters.html) is a useful primary comparison for scoped bindings, restoration and thread-sensitive behavior. Its continuation/thread-cell model is not CoD's capture-by-value rule. No continuation system, general dynamic dictionary or scheduler follows from that comparison.


## Complex composition and initial lowering

H-139 requires deliberate multi-module, complex-dependency and deep-call validation. Acceptance includes diamond graphs, repeated selections, shared vocabulary and nominal-type aliases, capture restoration across long call chains, and source initialization order without scan-time execution. H-140 requires each module to be incorporated once; emitted initialization is part of the resulting program. H-166 keeps module top-level scopes alive until process exit; initialization return restores active lookup.

H-141 accepts procedure expansion/inlining for the initial WPO implementation while program size remains reasonable. LLVM artifact size, native size and compile/run cost must be measured on representative deep and branching graphs. Reusing machine-code fragments is a medium/long-term optimization rather than an immediate architecture requirement. WPO call-path checking remains mandatory whether the eventual native lowering inlines or shares code.

H-144/H-145 require keeping the implementation and validation lean. Coverage is assessed by whether module incorporation, identity, capture/restoration, dynamic-context exclusion, typed conversion, control flow and regional lifetime/relocation behave as specified. Named numeric boundaries and an independent SoA gather reference address the relevant arithmetic risks. Duplicate syntax variants and large sample counts do not establish additional semantic coverage. The prototype introduces no backend abstraction, custom optimizer or code-sharing layer merely to support this validation.
