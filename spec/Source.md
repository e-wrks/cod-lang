# Reading CoD source

A source module can contain selections, type and callable declarations, and executable forms. The following command-line mapping takes an argument kind and returns the corresponding limit option. Both enum types are selected explicitly. The case patterns use the subject’s type. The result arms obtain their enum type from the declared return.

```cod
using "./options.cod" { ArgumentKind, LimitOption }

func limit_option(argument:ArgumentKind) -> LimitOption {
    return case argument of {
        DiagnosticsFlag -> DiagnosticLimitOption;
        GraphCapacityFlag -> GraphCapacityOption;
        StringCapacityFlag -> StringCapacityOption;
        PointerWidthFlag -> PointerWidthOption;
        _ -> NoLimitOption
    }
}
```

If an ordinary lexical binding for `NoLimitOption` exists, it takes precedence and must pass the usual type check. An unrelated, unbound identifier cannot acquire an enum type merely by appearing in an expression with no established result. [Expected enum members](../design/TypedEnums.md#enum-member-expressions-from-an-expected-type)

## Delimiters and literals

- `#` begins a line comment outside a literal. `//` is reserved for the fixed-width fraction syntax. A line break between tokens has the same grammatical role as horizontal whitespace. Inside a multiline string the line break is content.
- Use commas in field, enum member and receiving lists. In executable blocks, statement boundaries may be inferred where the grammar admits a single grouping. A written semicolon can disambiguate adjacent expressions. The arm separators in the example delimit alternatives.
- Brackets on a type name apply its ordered arguments, as in `array[Int64, SheetRow]`. In an expression, `adjustments[row]` is an indexed operation. In `x:T[i]` the bracket group belongs to the type annotation. Write `(x:T)[i]` to index the annotated value.
- A numeric literal uses its established numeric context. Writing `1:SheetRow` supplies the explicit strict brand for an index. A bare numeral cannot acquire that brand implicitly. Runtime double-quoted strings are UTF-8 and can contain escapes. In a module selection, the quoted operand follows the separate module-path grammar.

[Statement boundaries](../design/SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux) · [Field and receiver lists](../design/DomainLanguageDesign.md#comma-separated-fields-and-receivers) · [Type applications](../design/DomainLanguageDesign.md#brackets-in-type-family-heads) · [Numeric literals](../design/NumericLiterals.md) · [Fraction reservation](../design/FixedWidthFractions.md)
