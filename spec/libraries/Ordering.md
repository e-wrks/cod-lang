# Ordering

## Public module

The bundled module `ordering` publishes the following default selection. A client can write `using "ordering"` or select individual entries. Importing `containers` alone does not bring these spellings into lexical scope. The enum and its codes are fixed. The [builtin](../BuiltinModules.md#builtin-facilities) `ordering/Scalar.cod` defines `Ordering`, `Comparable` and `cmp` because the equality fallback in `cod/operators` uses them. The replaceable library re-exports these same identities and contributes the cross-type heads and ordinary implementations.

```cod
# ordering/Scalar.cod
default export enum Ordering:Int8 { LT = -1, EQ = 0, GT = 1 }

default export knowhow Comparable[T] {
    default export proc cmp(a:const T in L, b:const T in R) -> Ordering
        ∀[const owner L, const owner R]
}
```

The library entry publishes the scalar vocabulary under the existing names.

```cod
"""Compare values of one type or pairs of independently authored types."""
default { Ordering {..}, Comparable, cmp, CrossComparable, cross_cmp, CrossEq, cross_eq }

using "ordering/Scalar.cod" { Ordering {..}, Comparable, cmp }
export Ordering
export Comparable
export cmp

default export knowhow CrossComparable[A,B] {
    default export proc cross_cmp(a:const A in L, b:const B in R) -> Ordering
        ∀[const owner L, const owner R]
}

default export knowhow CrossEq[A,B] {
    default export proc cross_eq(a:const A in L, b:const B in R) -> bool
        ∀[const owner L, const owner R]
}
```

The default entries above are public. Each bodyless signature admits compatible function and procedure implementations. A client receiving `Ordering` can branch on its three members. The selected names `cmp`, `cross_cmp` and `cross_eq` denote `Comparable::cmp`, `CrossComparable::cross_cmp` and `CrossEq::cross_eq` respectively under the [operation identity rules](../Calls.md#knowhow-operation-identity-and-calls). The [relations below](#relations-between-the-four-heads) determine which operation supplies a call when the operand types coincide.

## Same-type equality

`cod/operators` publishes the standard `Eq` head and its operation. The requirement uses the existing `(==)` family and fixity. Selecting `ordering` alone introduces no `Eq` name.

[Share the existing family and require a same-type comparison](../Calls.md#required-overloads-of-a-shared-family) in one declaration. Omitting `using` would declare an independent `Eq::(==)` family. A fixity declaration alone cannot establish the sharing.

```cod
infix left 1200 (==)

export knowhow Eq[T] {
    export using proc (==)(a:const T in L, b:const T in R) -> bool
        ∀[const owner L, const owner R]
}
```

The two readonly loans have independent owners, which can coincide. A `proc` requirement admits either callable kind. Standard function implementations compare the complete spelling for `String` and the integer value for `UInt32` and `UInt64`. The constraint carries these implementations for its own demands. Existing builtin comparisons retain their operand and promotion rules. A visible mixed-type overload remains available through the shared family. It cannot by itself establish `Eq[T]`, and a proof of `Eq[T]` alone promises no mixed comparison.

Resolve `Eq[T]` in the selected interpretation.

1. Select an applicable implementation by the [knowhow rules](../Calls.md#knowhow-constraints-and-free-operations). Include [implementations derived for a nominal brand](../Calls.md#deriving-knowhow-for-a-nominal-brand). For the same head, a visible implementation written for the brand takes precedence over one inherited from its backing. For example, `Eq[AsciiBinCode]` can replace the exact spelling comparison from `Eq[String]`. An ambiguity or failed check on the selection is an error.
2. Only in the absence of an applicable implementation, use the selected `Comparable[T]`. Require a unique comparison. Prepare the operands once in written order and call that `cmp` once. Return true exactly for the `EQ` member of `Ordering`. Propagate any departure without producing a Boolean or trying another method.

For a direct same-type `a == b`, first resolve the applicable overloads of the selected `cod/operators` family. Use the comparison rule only if none applies. An ambiguous choice, a failed check or a departure never triggers derivation.

In a generic body, use a resolved `Eq[T]` constraint when available. When the fallback applies, reuse any comparison already selected for `Comparable[T]`. Keep the same implementation through further constrained calls, including the comparison identity for derived equality. The body binds the operator family in its definition world. [Worked example](../../design/CollectionsAndBuiltinContainers.md#equality-from-a-comparison)

Derived equality has the comparison's actual callable kind, owner requirements and effects. A function comparison can support a function caller. A procedure-only comparison can support a procedure caller but cannot satisfy the [hash collections' function requirement](Collections.md#selecting-key-operations). A comparison that calls equality on its own operands needs an independent implementation of that equality. A circular derivation cannot satisfy the requirement.

`a != b` is the Boolean negation of the same `a == b` call. Negate only a successful result. Neither spelling uses `cross_eq`. An explicit equality and a natural order for the same interpretation must agree on `EQ`. This law is the author's responsibility. Testing equality does not also run a comparison to check the law.

## Relations between the four heads

The following [knowhow relations](../Calls.md#knowhow-relations) each belong with their left head. The `Eq` default belongs to `cod/operators`. The `CrossComparable` and `CrossEq` relations belong to the replaceable library. The examples use the original names of the required operations and the `EQ` member of `Ordering`. The two public modules keep the selections listed above.

```cod
knowhow CrossComparable[T,T] reduces to Comparable[T] ∀[T] {
    cross_cmp = cmp
}

knowhow CrossEq[T,T] reduces to Eq[T] ∀[T] {
    cross_eq = (==)
}

knowhow Eq[T] defaults via Comparable[T] ∀[T] {
    proc (==)(a:const T in L, b:const T in R) -> bool
        ∀[const owner L, const owner R] {
        return cmp(a,b) == EQ
    }
}

knowhow CrossEq[A,B] defaults via CrossComparable[A,B] ∀[A,B] {
    proc cross_eq(a:const A in L, b:const B in R) -> bool
        ∀[const owner L, const owner R] {
        return cross_cmp(a,b) == EQ
    }
}
```

| Demand after substitution | Operation used | Fallback if needed |
| --- | --- | --- |
| `CrossComparable[T,T]` | `Comparable[T]` through `cmp` | None |
| `CrossEq[T,T]` | `Eq[T]` through `(==)` | `Comparable[T]` through `cmp` |
| `CrossComparable[A,B]` for distinct types | `cross_cmp` for that ordered pair | None |
| `CrossEq[A,B]` for distinct types | `cross_eq` for that ordered pair | `CrossComparable[A,B]` through `cross_cmp` |

For example, if a caller supplies both `Eq[Label]` and `Comparable[Label]`, `cross_eq` on two labels calls the selected equality. The general derivation from `CrossComparable` never runs for that pair. Both operands can be borrowed from different owners. A synonym for Label makes the same choice.

Each rule follows the [declared head through renamed re-exports](../Modules.md#publishing-knowhow-relations). An independently declared head with the same spelling has only its own rules. None of these rules supplies hashing, a reverse comparison or an order from equality.

## Cross-type equality

`CrossEq[A,B]` asks whether a value of `A` and a value of `B` match under the selected relation. Each operand is a readonly loan. The actual owners may coincide or differ. An implementation can answer equality alone. For example, a scanned seal can match the seal on a manifest without either type defining an order.

For a direct `cross_eq(a,b)` or a constraint `CrossEq[A,B]`, first test the actual type identities. If they coincide, require [same-type equality](#same-type-equality) through the reduction. For distinct types use the written order of the pair.

1. Select among applicable ordinary `CrossEq` implementations, including brand-derived candidates, by the [ordinary knowhow rules](../Calls.md#knowhow-constraints-and-free-operations). A unique selection supplies the answer without requiring an order. An ambiguity or a failed check on the selected operation is an error, even if a comparison is available.
2. Only when no ordinary implementation applies, use the selected `CrossComparable[A,B]` for that pair. A missing or ambiguous comparison is an error at this demand. The derived operation prepares both operands once in written order, invokes the selected `cross_cmp` once and returns true exactly for `EQ`. Propagate a departure without producing a Boolean or trying another implementation.

The derived operation preserves the comparison's callable kind, owner requirements and effects. A `func` caller can use a function comparison. A procedure comparison requires a context that admits procedure calls.

A generic body with a resolved `CrossEq[A,B]` constraint uses and forwards that choice, including the particular comparison when derived. Otherwise apply the [resolution order](../Calls.md#knowhow-relations) after substitution. For distinct types, the fallback reuses any comparison already selected for `CrossComparable[A,B]`. When both arguments denote T, the two constraints reduce to `Eq[T]` and `Comparable[T]` respectively. An applicable ordinary `Eq[T]` implementation still takes priority over the fallback. Nested calls do not search again for an implementation already supplied. A bare `cross_eq` call still needs the selected operation family in the body's definition world. [Selecting the head and operation](../Modules.md#selecting-knowhow-implementations)

A nominal brand can inherit implementations for mixed pairs by [brand substitution](../Calls.md#deriving-knowhow-for-a-nominal-brand). For `type Code =: String`, a selected `CrossEq[Code,String]` can compare a Code to raw text. Two Code operands always request `Eq[Code]`. A generic text adapter with second parameter `R <: Iterable[Rune]` still works for Code and a Rune array.

Explicit equality for the same relation must agree with the comparison's `EQ` result. This is an obligation on the author. An equality call runs only the chosen operation. The [key laws](Collections.md#keys-and-traversal-order) still apply when the same-type operation serves a hash collection.

### Migrating same-type uses

The [v0.4.0 ordering contract](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/libraries/Ordering.md#cross-type-equality) allowed an independent implementation for coincident types. Move a standard `CrossEq[T,T]` implementation to `Eq[T]` and a standard `CrossComparable[T,T]` implementation to `Comparable[T]` when they express the type's equality and natural order. A different question, such as whether two spellings have equal byte lengths, can use a separate library head. Retain the generic `CrossEq[A,B]` requirement for a matcher that accepts both forms. [Example](../../docs/IdiomaticCoD.md#one-matcher-for-both-cases)

## Natural and cross-type order

`Comparable[T]` gives T an explicitly chosen natural order. Return `LT`, `EQ` or `GT` according to the order of the first operand relative to the second. A natural order is total and transitive, reverses on exchange of operands, and is stable for unchanged values. For a sorted collection, `EQ` must agree with key equality regardless of the keys' owners, and the key's order must remain stable while stored. The standard `Comparable[Rune]` implementation is a function. It orders the [scalar values](../Storage.md#rune-scalar-values) of the two Runes and can therefore supply `Eq[Rune]` independently of any Rune equality operation. [Worked implementation](../../design/Utf8Strings.md#comparing-runes) An iterable type's author must separately choose its natural order if it has one. A set's incidental visitation order, for example, is insufficient evidence of a natural sequence order. [Sorted keys](Collections.md#keys-and-traversal-order)

`CrossComparable[A,B]` reduces to `Comparable[A]` when the types coincide. For distinct types it describes comparison in the written direction. A separately selected adapter can compare String with a function-traversable `R <: Iterable[Rune]` lexicographically. Compare successive Runes in scalar order. The first unequal pair decides. When all common pairs are equal, compare the remaining lengths by exhaustion. This gives `LT` for both `"--ru"` and `"--pu"` against `Rune["--run"]`. Only the former matches the start of the spelling. A reverse implementation can be published explicitly by exchanging the operands and interchanging `LT` and `GT`, preserving `EQ`. The forward block supplies only its declared direction.

A generic author can write `∀[A, B, CrossComparable[A,B]]` and invoke `cross_cmp(a,b)` on the two independently owned operands. Calls need a unique applicable implementation in the selected world. Selecting a renamed re-export of the adapter preserves its contract and contribution. Selecting only the vocabulary, or an unrelated family also named `cross_cmp`, leaves this particular text comparison unsatisfied. Two distinct equally applicable adapters in the same interpretation make the demand ambiguous. The current callable-kind and effect checks apply after selection. A procedure implementation can support a transaction-backed cursor in a procedural caller. The functional text adapter requires function-callable cursor operations at its actual specialization. [Knowhow constraints](../Calls.md#knowhow-constraints-and-free-operations) · [Worked module example](../../docs/IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types)
