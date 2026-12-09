# Typed enums

Design revision: 11 · 2026-12-08


## Declaration and value identity

See [Enum declarations, codes and conversions](../spec/Source.md#typed-enum-domains).

```cod
export enum NativeError:u8 {
    Complete = 0,
    Rejected = 1,
    OldRejected = Rejected,
    FormUnsupported,
    OpenFailed,
    LoweringFailed,
    FinishFailed,
    ScratchFailed,
    SourceOpenFailed,
}
```

This declares eight distinct values with codes 0 through 7. `OldRejected` is a **name/identity alias** for `Rejected`. Either spelling produces the same nominal value and backing code. A different enum with the same backing type and codes has a different type identity. A name ending in `Error` has no bearing on the exception hierarchy.

- An enum declaration has a name, an explicit fixed-width integer backing type and at least one value. Use a supported signed or unsigned integral bits type. The first native workload requires `u8`. Recognize `enum` contextually at a declaration head, preserving ordinary identifiers in other positions.
- A canonical member can specify an integer literal representable in the backing type, including a negative literal where admissible. With no explicit code, the first canonical member gets zero and each subsequent one gets the previous canonical member’s code plus one. Compute that successor exactly, then check the backing range and uniqueness. For example, `A = 2, B = 1, C` rejects because C would also be 2. Explicit gaps and out-of-order explicit codes are valid. Overflow rejects at declaration time.
- The RHS of a name/identity alias must name an earlier member of this declaration. A chain resolves to one canonical member. It consumes no code and leaves the next automatic number unchanged. Reject duplicate spellings, independently declared equal codes, self/forward/cyclic references and names from another enum. A full enum can still add another spelling for an existing value.
- The first declaring name identifies the canonical member in declaration metadata. Runtime values do not remember which spelling supplied them. Adding a spelling preserves codes and coverage. Removing a spelling can break source imports. Adding a distinct member can invalidate an exhaustive case. Published codes that must survive reordering should be explicit. These rules supply no default textual format, serialization policy or cross-version binary guarantee.

An enum value has ordinary scalar `val` semantics and the size/alignment of its backing type on the current target. A stored slot, ref or ptr to an enum follows the usual owner, access and initialization rules. Enums can be bits fields and array elements in CoD lexical or regional storage. Ordinary typed initialization must establish a declared member before a read. Zero-filled storage does not initialize a variable, and zero need not denote any member. A nominal sum with payloads retains its own allocation, constructors and tag matching.

## Using an enum as its backing value

Given `enum E:B`, a value of `E` implicitly supplies its declared integer code wherever
a by-value `B` is required. This applies to runtime values and to constants. Assigning to a
`B` value slot, returning from a function with result `B`, or passing an argument to a
parameter of type `B` each supplies that code. In `byte == LF`, an existing `u8` operand
and an `ASCII:u8` member can therefore be compared as bytes. Aliases yield the same code.
A call with an exact enum overload uses ordinary exact-match priority. Given only the
backing-typed overload, its body receives the prepared integer.

The source enum retains its nominal type. Same-enum equality uses member identity,
including aliases. Direct equality between unrelated enum domains retains its existing
rejection. A caller can compare encodings by supplying the values to explicitly
backing-typed slots. Integer values enter an enum through explicit checked decoding.
The value coercion grants no writable view of enum storage through a backing-typed reference.
See the [byte-oriented lexer example](../docs/IdiomaticCoD.md#ascii-members-in-a-byte-scanner).

### Decoding an integer into an enum

Use `10:ASCII` to obtain the member declared with code 10. A parameter or result expecting
`ASCII` requires the caller or producer to write the conversion when supplying an integer.
For an integer literal or a value of the backing type, compare its integer value to the
declared codes. A sparse domain requires an exact member. Check before narrowing: with
`LF = 10` in a `u8`-backed enum, `266:ASCII` is invalid. Aliases for 10 yield one member.

Use the [existing assertion failure rules](SymbolicDynamicScope.md#nonnumeric-assertion-contract).
A provably invalid code rejects statically. For a runtime byte, `byte:ASCII` evaluates
the operand once, returns the matching member or raises the unchecked
`TypeAssertionFailedError`. Preserve operand effects even when a proof removes the check.
A native caller passing an invalid code follows the [generated C boundary](#generated-c-exchange).

## Names and case matching

```cod
using "./errors.cod" NativeError { Rejected, OpenFailed };
val result1 <- Complete:NativeError;
val result2 <- Rejected;

func exit_status(ne:NativeError) -> u8 {
    return case ne : NativeError of {
        OldRejected -> 1u8;
        FormUnsupported -> 2u8;
        _ -> throw;
    };
}
```

Exporting the type publishes its complete member table. `using` and `import` may select individual spellings or `{..}` for all, following the existing [type selector grammar](DomainLanguageDesign.md#publishing-and-selecting-data-constructors). A selector is checked against that type, including old spellings. It introduces the selected names for ordinary expression lookup. Selecting the type alone still supplies its full definition for typed access and coverage. Unselected members do not become ordinary module names merely through publication of the type. Re-export preserves type and member identities. Multiple paths to the same definition retain one domain. Neither imports, adapters nor parallel module worlds may add codes or further member names to that definition. Ordinary method selection has its existing permissions.

In either member-pattern spelling, `OldRejected -> expr` or `(OldRejected) -> { expr }`, the static enum type of the subject supplies the member table. The token names a constant pattern and refers to the member regardless of a shadowing local. A misspelling rejects. In `OldRejected | retryable() -> retry()`, the member test precedes the guard. If the guard declines, scanning continues. The guard and body use the expression lookup rules below with their own expected types. A member has no variant payload to receive. `isa` remains a type test. [Case semantics](DomainLanguageDesign.md#case-expressions-and-branch-local-variables) govern subject evaluation, source-order effects, guards, fallthrough and result completion. The explicit wildcard `_ -> throw;` raises `UnexpectedCaseError` when reached.

Coverage counts distinct canonical members of the complete declaration, independently of the selected names. For `enum Decision:u8 { Yes, OldYes = Yes, No }`, unguarded completing arms for OldYes and No cover the entire domain. Arms for Yes and OldYes leave No uncovered. A guard that can decline or a matching arm that always falls through supplies no independent proof of completion. Repeated spellings may still have different guards or lead to later observable work. A void case may be partial. Value cases follow the existing static completion/fallback rule. A nullable subject also needs the usual null handling. Coverage must respect possible changes to a borrowed subject during matching.

### Enum member expressions from an expected type

Use ordinary name lookup first for a bare identifier in an expression. If the name has no ordinary binding and the expression has a single independently established concrete enum value type E, look up the spelling in E's member table. A matching spelling supplies the canonical member as an ordinary enum value, including through aliases of the enum type or of the member. An ordinary binding takes precedence and must pass the usual compatibility checks. Keep ambiguous or inaccessible ordinary lookup results as errors. If E has no such member, report the spelling and the canonical enum at the use. When diagnosing a resolved alias, show the written spelling and the fully qualified canonical name.

The expected value type can come from an established callable result, a typed initialization or value store, or an independently established parameter type for an argument or default. Propagate the expected type to the expressions that supply that value, including the result arms of `if` and `case`, a case-completing `break e`, and an eligible value tail. Use the contract of the actual return destination to check `e` in `return e`. Each subject, guard and independent callable uses its own typing context. [Callable result contracts](CallableResultInference.md#establishing-a-result-contract)

For every position that supplies an expected member type, see [Expected enum members](../spec/Source.md#expected-enum-members). The booter's command-line mappings illustrate two independent enum domains in each case. The pattern uses the subject type and each result expression uses the declared result type. Only the types need to be selected.

```cod
using "./options.cod" { ArgumentKind, LimitOption, CommandLineResult }

func limit_option(argument:ArgumentKind) -> LimitOption {
    return case argument of {
        DiagnosticsFlag -> DiagnosticLimitOption;
        GraphCapacityFlag -> GraphCapacityOption;
        StringCapacityFlag -> StringCapacityOption;
        PointerWidthFlag -> PointerWidthOption;
        _ -> NoLimitOption
    }
}

func option_error(option:LimitOption) -> CommandLineResult {
    return case option of {
        DiagnosticLimitOption -> DiagnosticLimitArgument;
        GraphCapacityOption -> GraphCapacityArgument;
        StringCapacityOption -> StringCapacityArgument;
        PointerWidthOption -> PointerWidthArgument;
        NoLimitOption -> CommandUsage
    }
}

val option:LimitOption <- GraphCapacityOption;
val status <- option_error(GraphCapacityOption);
```

Unresolved result inference or competing enum parameter types require independent type evidence. A bare member spelling supplies no evidence for inferring its own enum, choosing an overload or selecting a generic argument. Where a single expected enum is unavailable, select the member for ordinary lookup or write `name:E` to supply the domain. Resolve E and use ordinary operand lookup first in that explicit form as well. With a local `Complete:u8` equal to 1, `Complete:NativeError` decodes the byte and yields `Rejected`. With no ordinary binding, it denotes the member `Complete`. Integer operands still require [explicit checked decoding](#decoding-an-integer-into-an-enum).

## Enum members in method heads

In a [grouped method definition](SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch) a parameter declared `ne:NativeError` gives the pattern `(Rejected)` its enum domain. It matches the prepared argument whether the caller used `Rejected`, used `OldRejected`, or obtained the value at runtime. A local variable of either name cannot change the pattern's meaning. Two otherwise identical methods for the two spellings are duplicate definitions of one domain. The integer `1u8` and a member with code 1 in a different enum do not denote that domain. When complete coverage is required, count distinct members of the full enum. `case` continues to try its arms in source order. Method selection uses the unique most-specific applicable method across the selected family.

When the public slot is instead the backing integer type, a lexically selected member in
`=name` supplies its code in that slot. With `LF` selected from `ASCII:u8`, `(=LF)` and
`(10u8)` denote the same singleton in a `u8` slot. Defining both with otherwise identical
heads is a duplicate. An `ASCII` slot uses `(LF)` for its nominal member pattern.

## Generated C exchange

Use a checked CoD signature to generate a current-target C typedef of the exact backing width and signedness when a matching C type exists. For `u8`, use `uint8_t`. Generate collision-free module/type-scoped integer constants for **every published spelling**, including two constants of value 1 in the example. Keep each nominal enum in checked callable signatures even when the C typedefs have the same underlying type. Avoid relying on the implementation-defined representation of a C enum. A missing exact mapping rejects that boundary declaration.

- Encode a valid CoD value using its declared code. When C supplies an ordinary argument, result or normal callback feedback, check exact membership before calling CoD with it or publishing it to a CoD destination. Sparse domains need membership, not a min/max test. Preserve the full backing range, including valid extreme values. Multiple names for one code decode to one value.
- An undeclared incoming code is a native boundary failure. The first generated profile reports `COD_NATIVE_BOUNDARY_ERROR` through its existing invalid-provider/entry path. An invalid C argument prevents entry and an invalid normal result leaves the receiving output unpublished. On the CoD side use the same failure/cleanup path as a malformed native provider response. The invalid byte cannot reach a case fallback or become a domain rejection status.
- Inspect completion **before** reading a normal result or feedback slot. A checked constructor failure and a protected here return or throw follow their own carriers and preserve the original failure/control transfer and cleanup. Their normal payload storage may be uninitialized. For a valid normal status, including a nonzero failure reported *as a value*, the native transport itself succeeds.
- The first native profile covers by-value arguments, ordinary results and the normal feedback/result forwarding required by the CLI. CoD-owned bits storage stays eligible under its ordinary rules. A writable foreign view, foreign pointer, record containing an enum, or file-backed input from another producer would require validation for all observable reads and writes. By-value admission alone cannot authorize such a crossing. Keep those shared-storage interfaces outside this slice, including zero-copy validation and permanent ABI/versioning.

## First workload and acceptance

CompilerStatus (planned `e-wrks/cod-seed`) defines `Complete=0`, `Rejected=1`, `FormUnsupported=2`, `OpenFailed=3`, `LoweringFailed=4`, `FinishFailed=5`, `ScratchFailed=6` and `SourceOpenFailed=7`. ObjectCompiler.cod (planned `e-wrks/cod-seed`) returns `SourceOpenFailed` for a caught source-open exception. The CLI entry (planned `e-wrks/cod-seed`) carries this type through ordinary results and normal `source_use`, `scratch_use` and `catalog_use` feedback. Preserve all eight CLI exit codes, diagnostic fields and resource cleanup. Raw LLVM operation statuses, OS errors, diagnostic subcodes, launcher-only exit codes and existing arbitrary-`u8` callbacks have separate domains.

Acceptance for the seed and seed-built booter includes the following observations.

1. Parse, publish and select the enum across modules. Preserve nominal signatures, lexical shadowing, sparse and signed codes where supported, checked numbering and name/identity aliases. Reject duplicate codes, overflow, cross-enum equality and invalid selections. A normal initialized regional bits field retains its typed value.
2. Demonstrate a complete case using either old or new spelling. Two spellings cannot stand in for a missing member. Exercise a guard that declines, fallthrough and the throwing fallback. Preserve the established static completion rule for value cases, including with a partial member selection.
3. Generate the header and exercise both directions through real linked stubs. Round-trip every code 0–7. On a sparse test enum reject an interior hole as well as an out-of-domain upper byte. Reject invalid inbound arguments before the body runs and invalid provider results before delivery. Preserve protected callback completion and checked acquisition failure with the correct cleanup count. Preserve arbitrary ordinary byte feedback on interfaces still declared `u8`.
4. Run actual CLI success, rejected source and source-open failure and verify their distinct ordinary outcomes and diagnostics. Stub-only fixtures establish the other codes without fabricating a production failure. Builds and unsupported implementation paths follow the existing bootstrap acceptance policy (planned `e-wrks/cod-seed`). The generated membership check is small. The larger implementation work is preserving nominal types through selection, stored signatures and callback feedback in both compilers, and implementing the admitted case control flow. Check a sound subset explicitly while coverage grows. A numeric switch that skips guard effects or treats fallthrough as an unconditional body jump cannot implement those arms. Full diagnostics, general reflection and a portable binary ABI are separate work.
5. Use the expected-type rule in `limit_option` and `option_error` case results and in direct enum returns from `argument_kind`. Check an enum imported without member selection, alias spellings, an ordinary binding with the same name, competing enum parameter types, and a missing member in the expected enum. Compare typed initialization, a fixed-signature argument and explicit integer decoding.
