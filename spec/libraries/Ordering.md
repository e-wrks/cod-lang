# Ordering

## Public module

The bundled module `ordering` publishes the following default selection. A client can write `using "ordering"` or select individual entries. Importing `containers` alone does not bring these spellings into lexical scope. The enum and its codes are fixed.

```cod
"""Compare values of one type or pairs of independently authored types."""
default { Ordering {..}, Comparable, cmp, CrossComparable, cross_cmp, CrossEq, cross_eq }

default export enum Ordering:Int8 { LT = -1, EQ = 0, GT = 1 }

default export knowhow Comparable[T] {
    default export proc cmp(a:const T in L, b:const T in R) -> Ordering
        where [const owner L, const owner R]
}

default export knowhow CrossComparable[A,B] {
    default export proc cross_cmp(a:const A in L, b:const B in R) -> Ordering
        where [const owner L, const owner R]
}

default export knowhow CrossEq[A,B] {
    default export proc cross_eq(a:const A in L, b:const B in R) -> bool
        where [const owner L, const owner R]
}
```

The default entries above are public. Each bodyless signature admits compatible function and procedure implementations. A client receiving `Ordering` can branch on its three members. The free families `cmp`, `cross_cmp` and `cross_eq` have distinct identities, even when the operand types coincide. A call needs an implementation in the selected interpretation.

The [nominal brand rules](../Calls.md#deriving-knowhow-for-a-nominal-brand) apply to implementations of all three heads. A derived `Comparable[B]` supplies `cmp` for B. Its ordering must still agree with the selected key equality when used in a [sorted collection](Collections.md#keys-and-traversal-order).

## Cross-type equality

`CrossEq[A,B]` asks whether a value of `A` and a value of `B` match under the selected relation. Each operand is a readonly loan. The actual owners may coincide or differ. An implementation can answer equality alone. For example, a scanned seal can match the seal on a manifest without either type defining an order.

Resolve a direct `cross_eq(a,b)` or a constraint `CrossEq[A,B]` for the ordered pair of actual types as follows.

1. Select among applicable explicit `CrossEq` implementations by the [ordinary knowhow rules](../Calls.md#knowhow-constraints-and-free-operations). A unique selection supplies the answer without requiring an order. An ambiguity or a failed check on the selected operation is an error, even if a comparison is available.
2. Only when no explicit implementation applies, use the selected `CrossComparable[A,B]` for that pair. A missing or ambiguous comparison is an error at this demand. The derived operation prepares both operands once in written order, invokes the selected `cross_cmp` once and returns true exactly for `EQ`. Propagate a departure without producing a Boolean or trying another implementation.

The derived operation preserves the comparison's callable kind, owner requirements and effects. A `func` caller can use a function comparison. A procedure comparison requires a context that admits procedure calls.

A generic body can discharge a `CrossEq[A,B]` requirement from its own `CrossComparable[A,B]` constraint. Use the comparison already selected for that constraint. If the body has a resolved `CrossEq[A,B]` constraint, use and forward that choice, including the particular comparison when derived. Nested calls do not search again for the implementation. A bare `cross_eq` call still needs the free family in the body's definition world. [Selecting the head and operation](../Modules.md#selecting-knowhow-implementations)

The implication is specific to the `CrossComparable` and `CrossEq` identities declared by `ordering`. Renaming them preserves it. An unrelated head with the same spelling has no such rule. Equality alone supplies no order or reverse direction. Ordinary `==`, hashing and the [key laws](Collections.md#keys-and-traversal-order) remain independent. Explicit equality for the same relation must agree with the comparison's `EQ` result. This is an obligation on the author. An equality call runs only the chosen operation.

## Natural and cross-type order

`Comparable[T]` gives T an explicitly chosen natural order. Return `LT`, `EQ` or `GT` according to the order of the first operand relative to the second. A natural order is total and transitive, reverses on exchange of operands, and is stable for unchanged values. For a sorted collection, `EQ` must agree with key equality regardless of the keys' owners, and the key's order must remain stable while stored. The standard Rune interpretation implements functional `cmp` by Unicode scalar value. An iterable type's author must separately choose its natural order if it has one. A set's incidental visitation order, for example, is insufficient evidence of a natural sequence order. [Sorted keys](Collections.md#keys-and-traversal-order)

`CrossComparable[A,B]` describes comparison in the written direction for an ordered pair of types. A separately selected adapter can compare String with a function-traversable `R <: Iterable[Rune]` lexicographically. Compare successive Runes in scalar order. The first unequal pair decides; when all common pairs are equal, compare the remaining lengths by exhaustion. This gives `LT` for both `"--ru"` and `"--pu"` against `Rune["--run"]`. Only the former matches the start of the spelling. A reverse implementation can be published explicitly by exchanging the operands and interchanging `LT` and `GT`, preserving `EQ`. The forward block supplies only its declared direction.

A generic author can write `where [A, B, CrossComparable[A,B]]` and invoke `cross_cmp(a,b)` on the two independently owned operands. Calls need a unique applicable implementation in the selected world. Selecting a renamed re-export of the adapter preserves its contract and contribution. Selecting only the vocabulary, or an unrelated family also named `cross_cmp`, leaves this particular text comparison unsatisfied. Two distinct equally applicable adapters in the same interpretation make the demand ambiguous. The current callable-kind and effect checks apply after selection. A procedure implementation can support a transaction-backed cursor in a procedural caller. The functional text adapter requires function-callable cursor operations at its actual specialization. [Knowhow constraints](../Calls.md#knowhow-constraints-and-free-operations) · [Worked module example](../../docs/IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types)
