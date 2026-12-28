# Strings and ASCII

## Immutable text

Builtin `String` is immutable, length-delimited UTF-8. It admits U+0000. Equality compares the complete text, including bytes after an interior zero, and preserves differences between distinct Unicode sequences. A literal borrows immutable text from the image’s static owner. A runtime borrow retains its actual backing owner. A `name:String` field is a required, non-null selection of immutable text in the containing object’s actual owner. A region-backed representation must survive relocation. [Source text](../Source.md#numeric-inference-and-text-literals) · [Direct String fields](../Storage.md#stored-fields)

Either kind of [String-backed brand](../Storage.md#string-backed-brands) preserves the complete spelling and its owner. To obtain independent immutable text, `make String(input) in D` constructs the full sequence in the destination owner D. This requires allocation authority in D. The input loan remains usable for its own lifetime. Resolve a same-owner input across any backing movement during construction. A failure publishes no partial result.

```cod
# key is an AsciiBinCode in the scanner owner. D owns the destination field.
const ref copy = make String(key:String) in D
entry.code = copy:AsciiBinCode
```

The original text can expire after this installation. Binding `entry.code = key` directly requires the same actual owner. Builtin String also participates directly in [hash-based collections](Collections.md#hashable-keys) under its ordinary exact equality.

`CString` is the NUL-free refinement. Its encoded length excludes a native terminator. A NUL-free literal may initialize a `CString` argument directly. A value declared `String` needs an explicit `:CString` assertion for that argument. Known failure rejects statically. A failed runtime check raises `TypeAssertionFailedError` before provider entry. A synchronous C adapter must supply stable bytes with an accessible trailing zero for the duration of the call. [Borrowing for C](../NativeInterop.md#borrowed-locations)

The bundled `string` module publishes the canonical builtin type with `export String;`. Replacing this package can change the selected library members, builder and rendering operations. Literals, `String`, `CString`, `Rune` and the intrinsic storage and lifetime rules remain [builtin](../BuiltinModules.md#intrinsic-dependencies). A client can select its public member view with `using "string" String` and call `text.iter()`. The intrinsic type name remains available for annotations and literals in every module. The ordinary module selection rules govern visibility of library members. An explicit selection or a re-export carries the same type identity. A generic consumer uses the public members on the selected argument type view. [Module visibility](../Modules.md#visibility-and-family-identity)

The iterator yields Unicode scalars in source order. For `"a界"` the traversal yields two runes at UTF-8 offsets 0 and 1 and finishes at byte 4. A byte-oriented consumer uses the encoded size (`utf8_size` at the bootstrap storage boundary). A rune count counts successful scalar handoffs. Widening a `CString` preserves the source owner and excludes the native terminator from both counts. [Independent cursors](Collections.md#traversal-capabilities)

## Building and rendering

The bundled `string` namespace defaults to the free collectors `str` and `repr` and the concatenation family `(++)`. It publishes three independent nominal abstract types. The two renderers borrow their input readonly. The writer receives a writable destination and a synchronous readonly loan of the piece in its own actual owner.

```cod
export type DisplayRenderable;
export const proc DisplayRenderable.emitStr() -> void;

export type DiagnosticRenderable;
export const proc DiagnosticRenderable.emitRepr() -> void;

export type Utf8StreamOut;
export proc (Utf8StreamOut in D).writeUtf8(piece:const String in S) -> void
    ∀[owner D, const owner S];
export proc (Utf8StreamOut in D).writeUtf8(piece:const StringBuilder in S) -> void
    ∀[owner D, const owner S];
```

The bodyless `proc` declarations set the callable-kind ceiling. Streaming a representation through the current `@sout` needs procedural permission and a live writable writer binding. A writer that uses only its explicit operands can supply a compatible function. Ordinary owner, access, checked-failure and incoming-symbol rules apply to each demanded method. A type may implement either rendering capability, both, or just the writer capability. A same-spelled member permits a direct call under ordinary lookup. Passing the value to a collector also requires visible nominal conformance to that collector’s abstraction. [Named library capabilities](../Storage.md#named-library-capabilities)

| Public entry | Contract |
| --- | --- |
| `StringBuilder` | Mutable text workspace conforming to `Utf8StreamOut`. A builder returned by concatenation belongs to the full lexical scope of the operator use. |
| `Utf8WriteError` | Unchecked library error with a `code:UInt64` payload for terminal output failure. An accepted prefix remains visible. |
| `var @sout` | Borrowed current writer in its actual owner. Its installer retains responsibility for flush and close. |
| `(++)` | Four function overloads accept each ordered pair of `String` and `StringBuilder`. The general procedure requires `DisplayRenderable` for each other operand. |
| `target.append(piece)` | Append text or builder contents to the target. Self-append adds its entry contents once. |
| `out.writeUtf8(piece)` | Write the complete piece to the explicit destination. On successful return the writer has consumed the bytes or buffered them with a sufficient lifetime. |
| `emit(piece)` | Free procedure for writing a String or builder through `(@sout).writeUtf8(piece)`. |
| `x.emitStr()`, `x.emitRepr()` | Write the receiver’s display or diagnostic form to the current writer and complete with void. |
| `str(x)`, `repr(x)` | Free procedures requiring `DisplayRenderable` and `DiagnosticRenderable`, respectively. Deliver immutable text in the caller’s full lexical scope. |

A collector evaluates its argument once, creates a private lexical builder and installs it as `@sout` around the call to `x.emitStr()` or `x.emitRepr()`. Use the receiver’s selected public type view for conformance and member selection. Discharge this installation inside the collector. Restore the prior binding (including absence) on every exit. Only successful rendering and final text construction deliver a String. For example, a renderer calling `repr(child)` receives text privately; calling `child.emitRepr()` contributes to the current stream. A failed nested call restores the enclosing destination. Direct streaming can leave an accepted prefix on writer failure. The collector publishes no partial result.

The standard library supplies the following nominal conformances and their concrete members on the canonical builtin types.

| Builtin type | Conformance used by `str` | Conformance used by `repr` |
| --- | --- | --- |
| `UInt64` | `UInt64 <: DisplayRenderable` | `UInt64 <: DiagnosticRenderable` |
| `String` | `String <: DisplayRenderable` | `String <: DiagnosticRenderable` |

Selecting the collector suffices. For example, `using "string" repr` makes `repr(7:UInt64)` an ordinary constrained call. The relation `UInt64 <: DiagnosticRenderable` satisfies its constraint and the concrete `UInt64.emitRepr` member writes the decimal digits to the collector’s builder.

Decimal rendering uses ASCII digits independently of locale. Both `repr(7:UInt64)` and `str(7:UInt64)` deliver the one-character text `7`. String display writes every original byte, including an interior zero. Diagnostic rendering surrounds the contents with double quotes. Escape double quote, backslash, LF, CR, tab and U+0000 as `\"`, `\\`, `\n`, `\r`, `\t` and `\0`. Use `\u{HEX}` with minimal uppercase digits for other C0 and U+007F–U+009F controls. Preserve other scalars. For a String containing a quote and a newline, the six output bytes of `repr` are `22 5C 22 5C 6E 22` in hex. A `CString` can use the String implementations through ordinary widening.

A [nominal brand](../Storage.md#nominal-and-opaque-brands) of String derives the selected rendering conformances and members. For `type Bin =: String`, `str("A1":Bin)` gives `"A1"` with the standard renderer. The existing general `++` procedure can concatenate a Bin with `"!"` through `DisplayRenderable`. Its result is a `StringBuilder`. The four function overloads keep their original operand types. In a function, `(key:String) ++ "!"` explicitly selects the spelling for the String overload. An opaque brand needs its own rendering conformance and member to use the general procedure.

### Publishing and migrating a renderer

Select a type with its public conformance and members. For example, `using "os/path" InvalidPathComponentException` and `using "string" repr` suffice for `repr(error)`. Making the standard renderer available performs no write and requires no formatter-specific selection or warning. A diagnostic-only type suffices for `repr`. Demanding `str` for it fails without a display conformance and implementation. Conversely, suppose `Note` has its own public `.emitRepr()` and no declared rendering conformance. Under a live writer, `note.emitRepr()` may succeed. The standard `repr(note)` must reject at the nominal constraint.

Migrate the [v0.3.0 free rendering families](https://github.com/e-wrks/cod-lang/blob/v0.3.0/spec/libraries/String.md#building-and-rendering) by declaring the appropriate conformances, moving bodies to the concrete receiver and publishing its type view. Move explicit builder and writer operations to their receivers as well. An adapter needs extension authority on a foreign type. A re-export of the resulting view can give consumers the standard implementation through the type’s public façade. Competing incompatible contributions to the same member in one world diagnose the ordinary conflict. A redacted report and a developer diagnostic in the same caller can use separately named formatting operations or distinct application types. Import aliases of one type do not choose between conflicting methods. [Module-world publication](../Modules.md#visibility-and-family-identity) · [Path exception example](Paths.md#standard-path-diagnostic)

`left ++ right` associates left and prepares each operand once in written order under the caller’s existing effects. The general method then renders each contribution in the same order into a private builder. A throwing operand prevents rendering for that call. A throwing renderer skips subsequent contributions and restores the prior output binding. A completed builder retains the bytes observed even after mutation or expiry of an input.

`make String(builder) in D` materializes the current contents as immutable text in D, including the empty string. The builder remains usable. Transfer to a field with `<-` selects that destination’s ordinary transfer method. [Formatter and destination examples](../../design/StringBuilding.md#one-formatter-and-two-destinations)

## Byte-oriented ASCII names

`ASCII` is a bundled enum with unsigned eight-bit codes. The default selection includes `HT`, `LF`, `CR`, `SPACE` and `HASH` alongside the type. A scanner can compare a byte with `LF` by the member’s backing code. A client can name a member outside that selection as `ESC:ASCII`. Integer-to-enum decoding requires a declared code. A UTF-8 string can contain scalars outside ASCII. [ASCII scanner](../../docs/IdiomaticCoD.md#ascii-members-in-a-byte-scanner) · [Enum decoding](../Source.md#typed-enum-domains)

The table gives the decimal backing code of every member of `ASCII:UInt8`.

| Code | Member | Code | Member | Code | Member | Code | Member |
| ---: | --- | ---: | --- | ---: | --- | ---: | --- |
| 0 | `NUL` | 32 | `SPACE` | 64 | `AT` | 96 | `BACKTICK` |
| 1 | `SOH` | 33 | `EXCLAMATION` | 65 | `UPPER_A` | 97 | `LOWER_A` |
| 2 | `STX` | 34 | `DOUBLE_QUOTE` | 66 | `UPPER_B` | 98 | `LOWER_B` |
| 3 | `ETX` | 35 | `HASH` | 67 | `UPPER_C` | 99 | `LOWER_C` |
| 4 | `EOT` | 36 | `DOLLAR` | 68 | `UPPER_D` | 100 | `LOWER_D` |
| 5 | `ENQ` | 37 | `PERCENT` | 69 | `UPPER_E` | 101 | `LOWER_E` |
| 6 | `ACK` | 38 | `AMPERSAND` | 70 | `UPPER_F` | 102 | `LOWER_F` |
| 7 | `BEL` | 39 | `APOSTROPHE` | 71 | `UPPER_G` | 103 | `LOWER_G` |
| 8 | `BS` | 40 | `LEFT_PAREN` | 72 | `UPPER_H` | 104 | `LOWER_H` |
| 9 | `HT` | 41 | `RIGHT_PAREN` | 73 | `UPPER_I` | 105 | `LOWER_I` |
| 10 | `LF` | 42 | `ASTERISK` | 74 | `UPPER_J` | 106 | `LOWER_J` |
| 11 | `VT` | 43 | `PLUS` | 75 | `UPPER_K` | 107 | `LOWER_K` |
| 12 | `FF` | 44 | `COMMA` | 76 | `UPPER_L` | 108 | `LOWER_L` |
| 13 | `CR` | 45 | `MINUS` | 77 | `UPPER_M` | 109 | `LOWER_M` |
| 14 | `SO` | 46 | `PERIOD` | 78 | `UPPER_N` | 110 | `LOWER_N` |
| 15 | `SI` | 47 | `SLASH` | 79 | `UPPER_O` | 111 | `LOWER_O` |
| 16 | `DLE` | 48 | `DIGIT_0` | 80 | `UPPER_P` | 112 | `LOWER_P` |
| 17 | `DC1` | 49 | `DIGIT_1` | 81 | `UPPER_Q` | 113 | `LOWER_Q` |
| 18 | `DC2` | 50 | `DIGIT_2` | 82 | `UPPER_R` | 114 | `LOWER_R` |
| 19 | `DC3` | 51 | `DIGIT_3` | 83 | `UPPER_S` | 115 | `LOWER_S` |
| 20 | `DC4` | 52 | `DIGIT_4` | 84 | `UPPER_T` | 116 | `LOWER_T` |
| 21 | `NAK` | 53 | `DIGIT_5` | 85 | `UPPER_U` | 117 | `LOWER_U` |
| 22 | `SYN` | 54 | `DIGIT_6` | 86 | `UPPER_V` | 118 | `LOWER_V` |
| 23 | `ETB` | 55 | `DIGIT_7` | 87 | `UPPER_W` | 119 | `LOWER_W` |
| 24 | `CAN` | 56 | `DIGIT_8` | 88 | `UPPER_X` | 120 | `LOWER_X` |
| 25 | `EM` | 57 | `DIGIT_9` | 89 | `UPPER_Y` | 121 | `LOWER_Y` |
| 26 | `SUB` | 58 | `COLON` | 90 | `UPPER_Z` | 122 | `LOWER_Z` |
| 27 | `ESC` | 59 | `SEMICOLON` | 91 | `LEFT_BRACKET` | 123 | `LEFT_BRACE` |
| 28 | `FS` | 60 | `LESS_THAN` | 92 | `BACKSLASH` | 124 | `PIPE` |
| 29 | `GS` | 61 | `EQUAL` | 93 | `RIGHT_BRACKET` | 125 | `RIGHT_BRACE` |
| 30 | `RS` | 62 | `GREATER_THAN` | 94 | `CARET` | 126 | `TILDE` |
| 31 | `US` | 63 | `QUESTION` | 95 | `UNDERSCORE` | 127 | `DEL` |
