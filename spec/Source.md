# Reading CoD source

## Expected enum members

Resolve a bare expression name in ordinary lexical scope first. An existing binding must type-check. Ambiguity or inaccessibility is an error. If the name has no binding, a single independently established concrete enum value type E supplies its member table. A missing member is an error at the spelling in E. Aliases preserve the canonical member identity.

| Position | Source of the enum type |
| --- | --- |
| Case pattern | The subject being matched. |
| `return e` | The established result contract of the actual return destination. |
| Typed initialization or value store | The destination’s established value type. |
| Call argument or parameter default | The independently established parameter type. |
| Result arms of `if` and `case`, a case-completing `break e`, or an eligible value tail | The expected type of the value supplied by that expression. Subjects, guards and nested callables have their own typing context. |

A missing expected type leaves an unbound expression name unresolved. Expected-member lookup cannot select an overload by its result. [Command-line mapping example](../design/TypedEnums.md#enum-member-expressions-from-an-expected-type)

## Delimiters and literals

- `#` begins a line comment outside a literal. `//` is reserved for the fixed-width fraction syntax. A line break between tokens has the same grammatical role as horizontal whitespace. Inside a multiline string the line break is content.
- Use commas in field, enum member and receiving lists. In executable blocks, statement boundaries may be inferred where the grammar admits a single grouping. A written semicolon can disambiguate adjacent expressions.
- Brackets on a type name apply its ordered arguments, as in `array[Int64, SheetRow]`. In an expression, `adjustments[row]` is an indexed operation. In `x:T[i]` the bracket group belongs to the type annotation. Write `(x:T)[i]` to index the annotated value.
- A numeric literal uses its established numeric context. Writing `1:SheetRow` supplies the explicit strict brand for an index. A bare numeral cannot acquire that brand implicitly. Runtime double-quoted strings are UTF-8 and can contain escapes. In a module selection, the quoted operand follows the separate module-path grammar.

## Comma-separated lists

These lists require commas between entries and allow one trailing comma in a nonempty list. Leading commas, empty interior entries, a second trailing comma and semicolons are syntax errors. Each construct retains its minimum number of entries. An empty receiving specification is valid and an empty enum is invalid. A newline has the same role as horizontal whitespace.

| List | Example |
| --- | --- |
| Product fields, including generic products and CoD `data "C"` records | `data SourceSpan { first:UInt64, past:UInt64 }` |
| Positional or labeled sum payload fields | `data Limits = Both { Int64, Int64 } \| Bounds { low:Int64, high:Int64 }` |
| Intrinsic structural region roots | `region State { count:UInt64, ptr next:Node }` |
| Enum members | `enum Mode:UInt8 { Read = 1, Write = 2, }` |
| Structural result fields and labeled protocol offers or feedback | `{ count:UInt64, ready:bool }` |
| Positional or labeled reception, including case, standalone, here and generator headers | `Both { val lo, _ }` or `Bounds { val lo <- low, val hi <- high }` |
| Positional make by init | A comma separates successive positional field initializers. |
| Named return list | `return { n -> count, ok -> ready }` |

In a labeled receiving item the omitted source label selects its same-named field. Executable initialization blocks follow statement boundaries. A vertical bar separates sum alternatives.

## Numeric inference and text literals

1. Match call candidates with bare numerals still untyped. Compare the mathematical value under the integer or floating literal matching rule and apply ordinary specificity. A tie is ambiguous.
2. Infer a literal’s type from the uniquely selected parameter or other established value context. An integer spelling must fit its chosen type exactly. A decimal spelling can round to its floating type.
3. For an undetermined literal, apply the numeric `default` list in effect at its written position, in declared order. Without a directive or other type evidence, the baseline integer and decimal types are `Int64` and `Float64`.

A postfix annotation types its immediate operand. An explicitly typed numeral is read directly in its requested representation. Converting an already typed value checks the conversion when evaluated.

An ordinary double-quoted String literal accepts UTF-8 characters and the escapes `\"`, `\\`, `\n`, `\r`, `\t`, `\0`, `\u{HEX}`. A Unicode scalar escape must denote a scalar at or below U+10FFFF outside the surrogate range. Unknown escapes, malformed UTF-8 and unescaped newlines reject. Three double quotes delimit a multiline runtime String. The first unescaped triple closes it. The same escapes apply. Spaces, tabs and physical LF or CRLF inside the delimiters are content. Source locations retain the original byte offsets. A leading documentation position and a module path have their own grammar.
