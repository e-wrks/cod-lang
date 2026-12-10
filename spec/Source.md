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

Group operators before recognizing a numeral’s sign. A prefix minus adjacent to the first digit of its complete numeral operand is part of the literal. Spaced `- 1` and `-(1)` invoke negation, while `x-1` is infix subtraction. Preserve the sign of floating `-0.0`. A postfix annotation types its immediate operand. An explicitly typed numeral is read directly in its requested representation. Converting an already typed value checks the conversion when evaluated.

An ordinary double-quoted String literal accepts UTF-8 characters and the escapes `\"`, `\\`, `\n`, `\r`, `\t`, `\0`, `\u{HEX}`. A Unicode scalar escape must denote a scalar at or below U+10FFFF outside the surrogate range. Unknown escapes, malformed UTF-8 and unescaped newlines reject. Three double quotes delimit a multiline runtime String. The first unescaped triple closes it. The same escapes apply. Spaces, tabs and physical LF or CRLF inside the delimiters are content. Source locations retain the original byte offsets. A leading documentation position and a module path have their own grammar.

## Symbolic tokens and operations

A symbolic token is the longest contiguous run of characters from `! $ % & * + - . / : < = > | ·`. Whitespace, identifiers and structural delimiters end the run. Numeric literals keep their own decimal point and exponent sign. Thus `1..=3` has two integer operands and a single `..=` token. Classify the whole spelling, keeping its source span for diagnostics. Exact `//` is reserved for fractions. Exact `::` is rejected. The selected vocabulary establishes precedence and associativity before operand types participate in method selection.

| Operation | Selection and evaluation |
| --- | --- |
| `+`, `-`, `*`, `/`, `%` | Each has an ordinary overload family. Prefix, infix and explicitly named calls prepare reached operands once in written order. |
| `&&` or `and`, `\|\|` or `or` | Fixed short-circuit Boolean control. The left operand determines whether the right runs and the branch facts there. |
| `is`, `is not` | Fixed reference identity. Compare actual owners and selected targets, including absence. A null test can establish presence. |
| `<-` and the augmented forms `<-:+`, `<-:-`, `<-:*`, `<-:/`, `<-:%` | An augmented transfer selects the destination once, applies its arithmetic family to the current value and the right operand, then transfers the result to that destination. |
| `<=>`, `<->` | Swap reference bindings or bits payloads under the [swap contracts](Storage.md#reference-assignment-and-swap). |
| `in`, `not in` | Prepare the key before the collection. Apply the selected membership contract. |
| `[]`, `[]<-`, `[]=` | Select an indexed read, value transfer or reference binding under the [bracket rules](libraries/Collections.md#indexed-storage-and-traversal). |
| `..`, `..=`, contextual `by` | Construct a [range or slice](Iteration.md#range-and-slice-values). |
| `·`, `<$>`, `>>=` | Ordinary [monad library families](libraries/Monad.md#operation-families). |

### User-defined infix fixity

An operator family’s *fixity* consists of its precedence and associativity. CoD accepts only **absolute numeric precedence**. The defining vocabulary declares the rank and left, right or nonassociative behavior. A higher number binds more tightly. Participating package authors follow the scheme published by their agreed vocabulary module. They coordinate revisions to the scheme and update the vocabulary and affected packages together.

The production compiler distribution (`e-wrks/cod`) includes its own operator vocabulary module. It assigns multiples of 100 to its precedence levels, leaving intermediate ranks available to community vocabularies. For example, between production levels 100 and 200 a community operator can use 150. Operators at the same level follow the ordinary associativity rules. [Module selection](Modules.md#selecting-user-defined-infix-operators)

Group each written expression using the fixities visible in its module before selecting methods by operand type. Renaming, re-exporting or adding an overload preserves the family’s fixity. Importing a helper can adapt its callable interpretation while preserving the grouping of its source body. [Selecting user-defined infix operators](Modules.md#selecting-user-defined-infix-operators)

For an unparenthesized chain `a op1 b op2 c`, higher precedence groups first. At equal precedence, the following cases apply to repeated and distinct operator spellings alike.

| Associativity of `op1` and `op2` | Grouping |
| --- | --- |
| Both left-associative | Group `a op1 b` first. |
| Both right-associative | Group `b op2 c` first. |
| Opposite directions, or either operator is nonassociative | Reject the ambiguous chain and require explicit parentheses. |

Explicit expression parentheses select the intended grouping and retain their ordinary expression semantics. The production compiler interprets custom infix declarations. The booter silently skips each such declaration and continues at the next module item. Its own source parser keeps its existing operator vocabulary and grouping. An infix use outside that vocabulary is diagnosed at the use, with the full operator token span. Declaration spelling and the numeric representation of ranks remain open. [Worked examples](../docs/DesignTopics.md#4-用户定义中缀操作符的优先级与结合性)

## Typed enum domains

Declare at least one value with a fixed-width integral backing. A canonical member can give a representable integer literal, including a negative code for a suitable backing type. An omitted first code is zero. Each subsequent omitted code is the previous canonical code plus one, checked for overflow and uniqueness. Explicit gaps and out-of-order explicit codes are permitted. An alias names an earlier member of the same enum. It consumes no code and contributes no distinct case. Reject duplicate spellings, independently declared duplicate codes, and forward, foreign or cyclic aliases.

A member supplies its backing value in a by-value backing context. Integer-to-enum conversion tests the integer before narrowing. A provably invalid code rejects statically. Evaluate a runtime input once and raise unchecked `TypeAssertionFailedError` if it has no member. A case pattern or grouped method pattern naming a member denotes its canonical value, including aliases. Exhaustive member coverage counts distinct values. A distinct enum with the same codes remains a distinct type. At a by-value C boundary validate the backing code before admitting the value or publishing a normal result. [Native declarations and scalar results](NativeInterop.md#declarations-and-scalar-results)

## Case heads and control

Evaluate the subject once. In `case subject of { (pattern) | guard -> { body } }` the guard is optional. Scan direct arms in order. A matching arm introduces its bindings for the guard and body. A false guard resumes the scan. These direct heads may omit the outer parentheses.

| Short head | What it matches or receives |
| --- | --- |
| `null`, `true`, `false` | Absence for a nullable subject, or the corresponding Boolean value. Recognize these literals before ordinary name lookup. |
| `0`, `1:UInt8`, `-1` | An existing fixed-width integer literal pattern. Use the subject's context or the written numeric type and the usual range and type checks. Sign adjacency follows the [numeric literal grammar](#numeric-inference-and-text-literals). |
| `Vacant`, `OldRejected`, `Accepted { val n <- id }` | A visible sum constructor or a member of the subject enum, with the same identity and field reception as the full head. A constructor may ignore its fields. Enum aliases use the subject's member table. A bare name introduces no local. |
| `_` | Any remaining subject, including null. The author takes responsibility for future alternatives covered by the wildcard. Using a wildcard alone calls for no diagnostic. `()` and `(_)` remain available. |
| `ref count`, `val n:UInt8`, `ref node:Node in O`, `raw ptr candi` | One explicit receiver, with the mode, owner, access, readiness and any type test of the equivalent parenthesized head. Its name is in scope for this guard and body. |

An empty head `()` and wildcard `(_)` accept the subject without binding it. A mirrored slice pattern retains its parentheses. A single-brace arm groups statements in the enclosing callable. A `break` at that case boundary completes the case. A value-producing `break e` contributes its result to the join of the arms. A direct `continue` in an arm is invalid. A nested loop has its own control boundary. A double-braced arm establishes its own invocation. A permitted `fallthrough` resumes the arm scan. [Result contracts and joins](ResultsAndCleanup.md#establishing-a-callable-result)
