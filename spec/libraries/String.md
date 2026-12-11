# Strings and ASCII

## Immutable text

Builtin `String` is immutable, length-delimited UTF-8. It admits U+0000. Equality compares the complete text, including bytes after an interior zero, and preserves differences between distinct Unicode sequences. A literal borrows immutable text from the image’s static owner. A runtime borrow retains its actual backing owner. A `name:String` field is a required, non-null selection of immutable text in the containing object’s actual owner. A region-backed representation must survive relocation. [Source text](../Source.md#numeric-inference-and-text-literals) · [Direct String fields](../Storage.md#stored-fields)

`CString` is the NUL-free refinement. Its encoded length excludes a native terminator. A NUL-free literal may initialize a `CString` argument directly. A value declared `String` needs an explicit `:CString` assertion for that argument. Known failure rejects statically. A failed runtime check raises `TypeAssertionFailedError` before provider entry. A synchronous C adapter must supply stable bytes with an accessible trailing zero for the duration of the call. [Borrowing for C](../NativeInterop.md#borrowed-locations)

A text receiver supplies `.iter()` over Unicode scalars in source order. For `"a界"` the traversal yields two runes at UTF-8 offsets 0 and 1 and finishes at byte 4. A byte-oriented consumer uses the encoded size (`utf8_size` at the bootstrap storage boundary). A rune count counts successful scalar handoffs. Widening a `CString` preserves the source owner and excludes the native terminator from both counts. [Independent cursors](Collections.md#traversal-capabilities)

## Building and rendering

The bundled `string` namespace defaults to `str`, `repr` and `(++)`. Its public interface is listed below.

| Public entry | Contract |
| --- | --- |
| `StringBuilder` | Mutable text workspace and a `Utf8StreamOut`. A builder result belongs to the full lexical scope of the operator use. |
| `Utf8StreamOut` | Output protocol. The installer supplies a concrete writer and retains responsibility for flush and close. |
| `Utf8WriteError` | Unchecked library error with a `code:UInt64` payload for terminal output failure. Bytes already written can remain visible. |
| `var @sout` | Borrowed current writer in its actual owner. A nested installation restores its predecessor on normal or exceptional exit. |
| `(++)` | Four function overloads accept each ordered pair of `String` and `StringBuilder`. The general procedural overload renders each other operand using `emitStr`. |
| `target.append(piece)` | Append text or builder contents to the target. Self-append adds its entry contents once. |
| `out.writeUtf8(piece)` | Public member of the explicit writer, selected under ordinary receiver and piece dispatch. |
| `emit(piece)` | Write text or builder bytes via `(@sout).writeUtf8(piece)`. Requires a live installation. |
| `emitStr(x)` | Write the display form to the current writer. A String contributes its complete bytes. |
| `emitRepr(x)` | Write the diagnostic form to the current writer. A String is quoted and control characters are escaped. |
| `str(x)` | Collect `emitStr(x)` into immutable text in the caller’s full lexical scope. |
| `repr(x)` | Collect `emitRepr(x)` under the same ownership and restoration rules. |

Selecting `StringBuilder` or `Utf8StreamOut` carries its public members. Move the old free `append` and `writeUtf8` calls and definitions to those receivers, including custom writer implementations. Keep the ordinary free formatting hooks: another module can extend them for a type it does not own. For example, `os/path/diagnostics` uses `export import "string" emitRepr` to contribute a formatter for `InvalidPathComponentException` and selects the string formatter as `emit_spelling` to quote the original input. Selecting that child’s interpretation admits the exception formatter. Its re-export introduces no second family and its local alias introduces no new method. `str`, `repr` and `(++)` remain the default selection. [Writer and rendering examples](../../design/StringBuilding.md)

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
