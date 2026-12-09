# Strings and ASCII

## Immutable text

Builtin `String` is immutable, length-delimited UTF-8. It admits U+0000. Equality compares the complete text, including bytes after an interior zero, and preserves differences between distinct Unicode sequences. A literal borrows immutable text from the image’s static owner. A runtime borrow retains its actual backing owner. A `name:String` field is a required, non-null selection of immutable text in the containing object’s actual owner. A region-backed representation must survive relocation. [Source text](../../design/Utf8Strings.md#source-text) · [Direct String fields](../../design/Utf8Strings.md#direct-string-fields)

`CString` is the NUL-free refinement. Its encoded length excludes a native terminator. A NUL-free literal may initialize a `CString` argument directly. A value declared `String` needs an explicit `:CString` assertion for that argument. Known failure rejects statically. A failed runtime check raises `TypeAssertionFailedError` before provider entry. A synchronous C adapter must supply stable bytes with an accessible trailing zero for the duration of the call. [Borrowing for C](../../design/Utf8Strings.md#borrowing-text-for-a-c-call)

## Building and rendering

The bundled `string` namespace supplies `str`, `repr` and `(++)` in its default selection. A client can select other public operations explicitly. `left ++ right` evaluates left, then right, once each. For text or builder operands it produces a distinct builder in the full lexical scope of the use. It contains the bytes that the operation observed. Subsequent appends to either operand leave that result intact. `append(b, b)` appends the entry contents once. [Text construction](../../design/StringBuilding.md#building-a-piece-of-text) · [Default selections](../../design/ModuleWorlds.md#default-and-complete-public-selections)

```cod
# D is the destination owner of a manifest entry.
using "string" { (++), append }

ref title = "report " ++ "17"
ref ready = make String(title) in D
append(title, " revised")
```

Here `ready` still reads `"report 17"`. Finishing the builder materializes immutable text in D. The builder remains usable in its lexical workspace. A transfer to an existing field selects the ordinary transfer operation and its allocation policy. [Finishing a builder](../../design/StringBuilding.md#building-a-piece-of-text) · [String transfer](../../design/Utf8Strings.md#storage-and-transfer-policies)

| Operation | Observable result |
| --- | --- |
| `emitStr(x)`, `emitRepr(x)` | Write display or diagnostic text to the current `@sout`. A defining module may implement ordinary methods for a user type. |
| `str(x)`, `repr(x)` | Return a reference to the completed immutable text in the caller’s full lexical scope. The collecting adapter restores the previous output binding on departure. |
| `emit(piece)` | Write text through the selected `writeUtf8(@sout, piece)` method. A terminal UTF-8 output failure raises the library’s unchecked `Utf8WriteError`. |

Text-only concatenation can run in a `func`. The general display overload invokes rendering hooks and is a `proc`. A plain `String` writes its bytes in display form. Its diagnostic form quotes it and escapes control characters, so the zero in `"a\0b"` remains distinguishable from end of text. [Rendering hooks](../../design/StringBuilding.md#user-defined-display-and-diagnostic-representations) · [Writer failure](../../design/StringBuilding.md#failure-cleanup-and-acceptance)

## Byte-oriented ASCII names

`ASCII` is a bundled enum with unsigned eight-bit codes. The default selection includes `HT`, `LF`, `CR`, `SPACE` and `HASH` alongside the type. A scanner can compare a byte with `LF` by the member’s backing code. A client can name a member outside that selection as `ESC:ASCII`. Integer-to-enum decoding requires a declared code. A UTF-8 string can contain scalars outside ASCII. [ASCII scanner](../../docs/IdiomaticCoD.md#ascii-members-in-a-byte-scanner) · [Enum decoding](../../design/TypedEnums.md#decoding-an-integer-into-an-enum)
