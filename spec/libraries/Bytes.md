# Byte offsets and lengths

In the UTF-8 encoding of `a界!`, the spelling `界` starts at byte 1 and ends just before byte 4. Its length is 3. Use `ByteOffset` for either endpoint and `ByteLength` for the distance between them.

## Public names

The bundled `bytes` namespace publishes the following declarations from `bytes/Storage.cod` and the [operations below](#moving-between-endpoints). Its entry `bytes/__modu__.cod` has an empty default selection.

```cod
export type ByteOffset =: UInt64
export type ByteLength =: UInt64
export array Bytes[ByteOffset]:UInt8
```

These are two distinct [numeric brands](../Storage.md#numeric-brands). Their values range from zero through 2⁶⁴ − 1. A literal needs its brand, for example `0:ByteOffset` or `3:ByteLength`. Passing a length as an offset, passing a plain UInt64 in either position or using an independently declared brand with the same spelling fails type checking.

The [pcl entry](Parser.md#byte-positions-in-a-revision) republishes both brands. `SourceBytes` in `pcl/SourceStorage.cod` and `FileBytes` in `os/file/Storage.cod` are synonyms of the same named array `Bytes`. A caller can lend the file bytes to a reader with the original owner, access and lifetime. Preserve [declaration identity](../Modules.md#declaration-identities) through a rename or another selection path.

## Size and length

For `b:Bytes` the [builtin size rule](Collections.md#array-size-and-index-type) gives `b.size` type `ByteOffset`. Its value is the exact element count and the exclusive end of the zero-based index domain. The domain of `b[i]` is `0:ByteOffset <= i && i < b.size`. An empty array has a valid end and no valid index.

The public [readonly accessor](../Calls.md#short-and-explicit-instance-receivers) `const func Bytes.@byte_length() -> ByteLength` gives the same count as a length. Reading either value requires only the established array shape. Use `b.size` to bound a scan and `b.byte_length` to request that many bytes. For a length `n`, the corresponding array bound is `0:ByteOffset + n`. All [array capacity and layout checks](Collections.md#array-size-and-index-type) still apply.

## Moving between endpoints

Select the operations used at the call site, for example `using "bytes" { byte_distance, (+), (-) }`. The two operator methods extend the [existing families](../Source.md#standard-operator-vocabulary) from `cod/operators` and keep their fixities. Selecting the types alone brings no free operation into scope.

| Public signature | Result | Required condition |
| --- | --- | --- |
| `func byte_distance(first:ByteOffset, past:ByteOffset) -> ByteLength` | Number of bytes in `[first,past)` | `first <= past` |
| `func (+)(first:ByteOffset, count:ByteLength) -> ByteOffset` | Exclusive end after advancing by count | The sum fits in UInt64 |
| `func (-)(past:ByteOffset, count:ByteLength) -> ByteOffset` | Start after moving back by count | The difference is nonnegative |

The result is exact. Failure of a required condition raises [`AssertionFailedError`](../BuiltinModules.md#standard-exceptions-and-output) before delivering a result. These operations have no buffer operand. The caller establishes that both offsets belong to the intended input and that the endpoints are in bounds. For ordered offsets, `first + byte_distance(first, past) == past`.

Same-brand arithmetic retains its ordinary result type. In particular, `past - first` on two offsets yields a `ByteOffset`. Use `byte_distance(first, past)` when a caller requires a length. No result context can change the selected operation.
