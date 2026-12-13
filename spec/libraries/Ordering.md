# Ordering

## Public module

The bundled module `ordering` publishes the following default selection. A client can write `using "ordering"` or select individual entries. Importing `containers` alone does not bring these spellings into lexical scope. The enum and its codes are fixed.

```cod
"""Compare values of one type or pairs of independently authored types."""
default { Ordering {..}, Comparable, cmp, CrossComparable, cross_cmp }

default export enum Ordering:Int8 { LT = -1, EQ = 0, GT = 1 }

default export knowhow Comparable[T] {
    default export proc cmp(a:const T in L, b:const T in R) -> Ordering
        where {const owner L, const owner R}
}

default export knowhow CrossComparable[A,B] {
    default export proc cross_cmp(a:const A in L, b:const B in R) -> Ordering
        where {const owner L, const owner R}
}
```

The default entries above are public. Each bodyless signature admits compatible function and procedure implementations. A client receiving `Ordering` can branch on its three members. A use of `cmp` or `cross_cmp` additionally needs a selected implementation. The two families have independent identities even when their operand types coincide.

## Natural and cross-type order

`Comparable[T]` gives T an explicitly chosen natural order. Return `LT`, `EQ` or `GT` according to the order of the first operand relative to the second. A natural order is total and transitive, reverses on exchange of operands, and is stable for unchanged values. For a sorted collection, `EQ` must agree with key equality regardless of the keys' owners, and the key's order must remain stable while stored. The standard Rune interpretation implements functional `cmp` by Unicode scalar value. An iterable type's author must separately choose its natural order if it has one. A set's incidental visitation order, for example, is insufficient evidence of a natural sequence order. [Sorted keys](Collections.md#keys-and-traversal-order)

`CrossComparable[A,B]` describes comparison in the written direction for an ordered pair of types. A separately selected adapter can compare String with a function-traversable `R <: Iterable[Rune]` lexicographically. Compare successive Runes in scalar order. The first unequal pair decides; when all common pairs are equal, compare the remaining lengths by exhaustion. This gives `LT` for both `"--ru"` and `"--pu"` against `Rune["--run"]`. Only the former matches the start of the spelling. A reverse implementation can be published explicitly by exchanging the operands and interchanging `LT` and `GT`, preserving `EQ`. The forward block supplies only its declared direction.

A generic author can write `where {A, B, CrossComparable[A,B]}` and invoke `cross_cmp(a,b)` on the two independently owned operands. Calls need a unique applicable implementation in the selected world. Selecting a renamed re-export of the adapter preserves its contract and contribution. Selecting only the vocabulary, or an unrelated family also named `cross_cmp`, leaves this particular text comparison unsatisfied. Two distinct equally applicable adapters in the same interpretation make the demand ambiguous. The current callable-kind and effect checks apply after selection. A procedure implementation can support a transaction-backed cursor in a procedural caller. The functional text adapter requires function-callable cursor operations at its actual specialization. [Knowhow constraints](../Calls.md#knowhow-constraints-and-free-operations) · [Worked module example](../../docs/IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types)
