# Reading CoD source

## Cap declarations and binders

To declare a [cap](Calls.md#cap-declarations-and-parameters), write an optional publication prefix, `cap Name` and a braced member list. Before the braces, `extends` can introduce a nonempty comma-separated list of super-caps. Separate entries with commas and allow a trailing comma. Retain `export cap Ordinary;` as the short empty declaration. This replaces the [earlier list spelling](https://github.com/e-wrks/cod-lang/blob/dc86a2ea51a29f21f511ec8969068680b7b6f226/spec/Calls.md#cap-declarations-and-parameters).

```cod
export val @requestId:UInt64;
export cap Clock { export val @now:UInt64 }
export cap Logging { export proc @log(message:String) }
export cap Service extends Clock, Logging {
    using @requestId,
    val @sequence:UInt64,
    export here @abort() -> ⊥,
}
export cap Monitor {
    using @requestId,
    using Clock::@now,
    using Logging::@log,
    using Service::@sequence,
    using Service::@abort,
}
```

**[Member visibility decision](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7874481085).** A direct cap member uses the same [kind and contract](Calls.md#declaring-a-symbol-by-kind-or-by-type) as a free symbol. The member is private to the defining module by default. Put `export` before each declaration to publish through the cap. For a procedure choose the [public entries](Modules.md#selecting-cap-members) with the declaration head. Write `export proc @quote(n:UInt64) -> UInt64` for the symbol and family or `export symbol @quote:proc(n:UInt64) -> UInt64` for the symbol alone. Each is a single member declaration. The colon in the second form introduces its type. In Service, clients can name `Service::@abort` but cannot name `Service::@sequence`. Both belong to the capability.

An entry `using @s` includes a visible free symbol and `using C::@s` includes an existing member. These entries preserve the original identity and visibility of the symbol and any published family. In a symbol position read `C::@s` as one qualified reference. In a module selector read `C { @s, @t }` or `C {..}` as a [cap member selection](Modules.md#selecting-cap-members). A selection introduces names. It installs no binding.

Monitor can include `Service::@sequence` because both declarations are in the same module. Clients of Monitor still cannot name that symbol. Moving Monitor to a client module would make that inclusion fail.

In a knowhow head parameter list or a generic declaration clause, `cap M` binds one cap parameter. Use `∀[cap M]` or `forall [cap M]` on the generic declaration. Applications use the established name without a kind introducer, as in `Parser[TextParser]` or `where [TextParser -> M]`.

Use `cap` for the grammatical kind. Rename an ordinary binding such as `val cap <- limit` to `val capacity <- limit`. An action's `with M` or `with Parser[M]` is an assertion. Neither form declares M. The earlier symbol list after a knowhow implementation head is outside this grammar.

## Reading a symbol declaration

In a declaration by kind, read `val`, `ref`, `ptr`, `view`, `func`, `proc`, `here` or `region` followed by the symbol token and the [contract for that kind](Calls.md#declaring-a-symbol-by-kind-or-by-type). Reject an intervening `symbol`. The marker in `@found` distinguishes `here @found(cert:Certificate) -> ⊥` from a lexical `here` parameter. Neither `here proc` nor `here func` is a symbol kind. A type-led head retains `symbol`, as in `symbol @found:here (cert:Certificate) -> ⊥`. Keep comma-separated declarations such as `symbol @low:UInt64, @high:UInt64`. Publish their names individually.

At module level distinguish the following forms by the tokens after the name. Line breaks have no effect.

| Source | Reading |
| --- | --- |
| `export symbol @quote` | Publish an existing typed symbol. |
| `export symbol @quote:proc(n:UInt64) -> UInt64` | The colon introduces the type. Declare the symbol and family, and publish the typed symbol alone. |
| `export proc @quote` | Publish an existing procedure symbol and its lexical family. |
| `export proc @quote(n:UInt64) -> UInt64` | The parameter list begins a signature. Declare and publish both entities. |
| `export proc @quote(n:UInt64) -> UInt64 { return n * 2 }` | The body also defines a method in the family. |

Even `()` starts a signature. Use a semicolon to end a selector before an otherwise ambiguous continuation. A [publication](Modules.md#publishing-a-symbol-and-its-family) creates no installation. In a procedure, `effect @quote(n:UInt64) -> UInt64 { return n + 1 }` installs a handler for the scope.

## Direct initialization of a bits symbol

Write `effect init @s { ... }` for an executable initializer or `effect init @s(args)` for a constructor. In either form the target can be a qualified symbol such as `Grammar::@diag_progress_state`. The declaration supplies the type. There is no placement clause.

After `effect init`, require a symbol target. For installation under a cap name use an ordinary name such as `effect Setup::@s <- value`. A block follows [statement boundaries](#delimiters-and-literals). Parentheses take the ordinary [argument list](#comma-separated-lists), including `()` for a zero-argument constructor. [Installation and field writes](Calls.md#initializing-a-bits-symbol)

## Cap-qualified local actions

At a local declaration, read the complete head `M::action x =` followed by an initializer. M names a cap or a cap parameter, `action` introduces the callable kind and x is the new local name. Resolve M under the [cap assertion rules](Calls.md#asserting-and-forwarding-a-cap). Determine the form from the tokens, independently of capitalization or line breaks.

```cod
Parsing::action frameLength = make InlineFrame(limit) in g
Parsing::action payload = make Body(false) in g
action countedFrame = frameLength >>= payload
```

Keep `::` together as [one token](#symbolic-tokens-and-operations). Ordinary whitespace and comments may separate the tokens. A [qualified call](Calls.md#type-qualified-methods) can name a method such as `T::run()`. Reject `T::action()` because `action` cannot be a method name. In `Parsing::@reject` the right side names a member symbol. In `M::action x = …` there is no member lookup for `action`.

## Owned callable declarations

**[Decision for v0.5.2](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7874863424).** `functor` is an intrinsic declaration kind. It introduces a stateless type whose declared operation is available directly and through its read-only call operator. Its [callable kind](../docs/Glossary.md#functions-and-procedures) is `func` for the plain form and `proc` for the cap-qualified form.

```cod
functor isEmpty(n:UInt64) -> bool { return n == 0 }

Parsing::functor readCopyKeyword() -> bool {
    keyword("copy")
    return true
}
```

After an optional [publication prefix](Modules.md#publication-prefixes-and-module-defaults), read `functor Name(` or `M::functor Name(`. Use the ordinary formals, result, checked departures, invocation binders and body of the corresponding function or procedure. Resolve M as a cap. The name binds one nominal type in the enclosing module. Its receiver has no fields. A second declaration of that type is a duplicate. A declaration introduces neither a member of M nor a separate free family. Apply the [direct and owned invocation rules](Calls.md#owned-callables).

Reject the [v0.5.1 family markers](https://github.com/e-wrks/cod-lang/blob/v0.5.1/spec/Calls.md#callable-selection-and-storage) `own func` and `own proc` at `own`, including after a publication prefix. Keep the resource qualifier in `own region`, `own handle` and `own exception`. Ordinary identifiers such as `own(n)` retain their meaning.

Recognize the head by tokens, independently of whitespace and line breaks. The name between `functor` and `(` distinguishes a declaration from a call such as `T::functor()`. Keep `functor` available as an ordinary identifier elsewhere. In a type position use the declared name. In a call position `Name(args)` invokes its operation. Ordinary construction still requires `make`. See [construction and invocation](Calls.md#owned-callables) and the [manifest grammar](../design/ParserCombinatorLibSupport.md#stateless-rules-as-operands).

### Singleton construction

**[Decision for v0.5.2](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7874291511).** Write `make ℩ T in O` to obtain the [read-only singleton](Storage.md#read-only-singleton-results) of a stateless owned callable in a particular owner. T must resolve to a type declared by `functor` or `M::functor`, including through a renamed selection. The explicit form requires `in O`. It takes no constructor arguments or initializer.

```cod
const ref a = make ℩ readCopy in g
const ref b = make ℩ readCopy in g
assert a is b
```

Normally use the [bare name](Calls.md#owned-callables) in a composition. For example, when frame establishes g, `frame <|> readCopy` selects the same right operand as `frame <|> (make ℩ readCopy in g)`.

## View and argument contract binders

**Unreleased result syntax.** Immediately after the result arrow,
read `view` followed by a type as a result form. Permit it on a
[bodyless declaration](ResultsAndCleanup.md#bodyless-view-result-requirements),
a [generic function or procedure with a body](ResultsAndCleanup.md#forwarding-a-view-result),
a [synchronous `here` formal](Calls.md#view-results-of-here-producers)
or an [action invocation signature](Calls.md#view-results-of-action-invocations).
In `action read:[-> view E] with Parsing in G` the result is inside
the brackets. The cap and receiver placement follow the signature.
In `-> view E ∀[E]` the declaration clause binds the ordinary type
parameter `E`. The result introduces no additional parameter.
Keep this use separate from a binder inside the declaration clause.

**[Passability](Calls.md#passability-at-an-action-parameter).** In a generic declaration clause, `view A` binds one result contract admitting [fresh lexical reception](ResultsAndCleanup.md#reception-under-a-view-binder). A declaration still requires `∀[…]` or `forall […]`. The prefix on an individual action parameter has a different scope.

```cod
proc apply(action x:[-> A] with M in G,
           ∃[arg P, A -> P] action k:[P -> B] with M in G)
    -> B ∀[cap M, view A, view B, const owner G] {
    view a:A := x()
    return k(a)
}
```

Accept `[arg P, A -> P] action k:…` and `∃[arg P, A -> P] action k:…` with the same meaning. Read `arg` contextually at the binder. Preserve ordinary identifier uses. The prefix qualifies this parameter only. The enclosing declaration supplies A, including when its clause follows the result. P binds the one formal contract in k's signature and is local to this qualification. It adds no explicit argument slot.

In the prefix, `A -> P` requires passability. Inside the action signature, `P -> B` separates the input from the result. At a call, `where [UInt64 -> A]` supplies a named generic actual. Keep these readings determined by the enclosing syntax. [Formatter guidance](../docs/IdiomaticsGuideline.md#formatting-an-argument-contract)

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
- Use commas in field, enum member and receiving lists. In executable blocks, statement boundaries may be inferred where the grammar admits a single grouping. A written semicolon can disambiguate adjacent expressions. See [a grouped operand or a separate call](#a-grouped-operand-or-a-separate-call) and [a call clause or an indexed read](#a-call-clause-or-an-indexed-read).
- Brackets in a type apply its ordered arguments, as in `array[Int64, SheetRow]`. In `x:T[i]` the bracket group belongs to the type annotation. Write `(x:T)[i]` to index the annotated value. For an operand, resolve the head as described under [type literals](#type-literals).
- Use `forall […]` or `∀[…]` for a declaration's binders and requirements. Use `where […]` for an invocation's explicit generic arguments. Each clause requires its own introducer and a nonempty bracketed list. [Declaration and call clauses](Calls.md#declaration-and-call-clauses)
- **Result owner prefix.** Immediately after a result arrow, `[const owner N within (X,Y)]` binds a [bounded existential owner](ResultsAndCleanup.md#bounded-existential-owners) for the following result. Read `within` contextually here. It remains available as an identifier elsewhere.
- **Owner set parameters.** Write `[owner set S] proc` or `∃[owner set S] proc`, and likewise for `func`. The [operation prefix](Calls.md#owner-set-parameters) contains a nonempty comma-separated list of `owner set` declarations. Read `set` contextually. Keep any publication prefix before this group. The group adds no call arguments. In an owner bound, `within S` uses a set and `within (S | U)` uses a union. The result prefix after `->` still binds actual owners.
- A numeric literal uses its established numeric context. Writing `1:SheetRow` supplies the explicit strict brand for an index. A bare numeral cannot acquire that brand implicitly. Runtime double-quoted strings are UTF-8 and can contain escapes. In a module selection, the quoted operand follows the separate module-path grammar.

### Adjacent opening braces

At a site admitting both a group and a full scope, **two physically adjacent opening braces commit to the full scope**. The second `{` must immediately follow the first in the source. A space, tab, line break or comment between them leaves a single opener. Whitespace before the first brace or after the pair does not affect this choice. Once committed, diagnose any error in that form. Never retry it as a different body.

| Body at this site | Outer form | First item |
| --- | --- | --- |
| `{{ work() }}` | Full scope | Call |
| `{ { work() } }` | Group | Group |
| `{{{ work() }}}` | Full scope | Group |
| `{ {{ work() }} }` | Group | Full scope |

Match each `}` to its opening brace in nesting order. The two closes of a full scope may have whitespace or comments between them. In `{{ work() } }` the invocation ends at the last brace. In `{ { work() }}` adjacent closes still end two groups. Ignore braces in comments and literal contents.

**Respect the enclosing grammar.** Determine which braces belong to a structural form before applying the body rule. Keep each brace separately available to the grammar.

* A fixed outer delimiter consumes its own brace. In `if (p) { { k } } else { u }` as a conditional expression the first branch contains a group. Removing the space between those two opens keeps the branch delimiter and its operand.
* In [named returns](ResultsAndCleanup.md#lexical-record-results), `return {{ k } -> x }` delivers a group and `return { {{ k }} -> x }` delivers an immediate full scope. The first opener belongs to the result list. In `return {{ k }}` the entire full scope supplies the return operand.
* Keep [receiving lists](ResultsAndCleanup.md#receiving-destinations-and-overlap) with their `:=`. In `visit() { { x <- value } := pair() }`, the supplied group begins with a receiving statement. In `{{ x <- value }} := pair()` the adjacent pair marks temporary reception.
* At a [formal default](Calls.md#argument-binding-and-defaults), adjacency selects the caller-context form. After [`defer`](ResultsAndCleanup.md#deferred-registration-and-execution), the first brace selects delayed work.

The outer form determines the [callback's return and failure destinations](Calls.md#direct-lexical-access). In particular, changing the gap between braces can change which handler runs even if both programs parse. [Decision and retry example](https://github.com/e-wrks/cod-lang/issues/145#issuecomment-8218132953)

### Reserved words

These 41 spellings are reserved in **every ordinary identifier position**. [Decision and migration](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8217627467)

```text
while knowhow
make init
and or not is in isa
if else for case of return assert
try catch finally throw rethrow defer
where forall
true false null
val ref ptr const owner view action func proc cap by as from
```

First scan the complete [Unicode name](#unicode-names-and-operator-characters). Compare the exact, case-sensitive sequence of scalars. `while_more`, `while界`, `界while`, `aś` (ending in U+0301) and `Ref` remain identifiers. A separating comment or a line break ends a token. Quoted text, module path strings and comments keep their contents.

Reject a reserved spelling at the written token before name lookup. This applies to declarations and uses, including local and loop bindings, types, formals, owner roles, pattern bindings, labels, fields, enum members, methods, qualified names, selectors, aliases and published names. For example, reject `val from <- start`, `data Step { action:UInt64 }`, `step.action`, `send(x -> to, y -> from)` and `using "billing" price as by`. Neither grouping nor a statement separator makes a word available as an ordinary name. Report the whole offending token.

Keep each word's grammatical uses, including [conditional loops](Iteration.md#conditional-loops), [knowhow heads](Calls.md#knowhow-constraints-and-free-operations), `M::action`, `by noreuse`, `effect init @s`, `make (·)(g, f) in O` and [in-place construction](#recognizing-an-in-place-construction). A symbol token such as `@return` or `@not` is distinct from an ordinary identifier. An explicit operator name such as [`(not)`](#naming-unary-negation) keeps its operator role. Parentheses do not escape identifiers. Words outside this list retain their existing grammatical restrictions.

After the closing bracket of a knowhow head, `reduces to` and `defaults via` introduce [knowhow relations](Calls.md#knowhow-relations). Each phrase consists of two separate words. This use reserves no additional identifiers elsewhere.

### Type names

Apply the [reserved word list](#reserved-words) to type declarations, families, parameters, aliases and type references. In `ref const T in O`, the words `ref`, `const` and `in` specify the result mode, access and owner relation. T and O are names. The same list applies when a type or another declaration is [selected or re-exported](Modules.md#public-selectors).

### Generic clause introducers

Read the complete word `forall` before `[` in a declaration clause as the introducer. The token `∀` (U+2200) introduces the same clause and has no operator family or precedence. Write `func identity(x:T) -> T forall [T] { return x }` and call it with `identity(42) where [UInt64]`. Reject a declaration of a routine or value named `forall`. [Canonical formatting](../docs/IdiomaticsGuideline.md#formatting-generic-clauses)

Reject `func f(x:T) -> val forall[T] { return x }`. Neither `val` as the result type nor `forall` as the result type family is a legal [type name](#type-names). A value result can be written `-> val T forall[T]`. A result with a type application can be written `-> Box[T] forall[T]`. Comments and line breaks between tokens leave these readings unchanged.

A bare bracket group never declares parameters in a generic clause position. Consume the result type with its own type arguments first. In `export const func dict[K,V].len() -> UInt64 [K,V]`, the result is written as `UInt64[K,V]`. Diagnose the invalid type application there. Replacing the space with a newline or comment preserves that parse. Never retry a failed type application as a declaration. Write `-> UInt64 ∀[K,V]` to declare the parameters. [Dictionary example](../design/DomainLanguageDesign.md#brackets-in-generic-type-heads)

Reject `where` introducing a declaration and `forall` or `∀` introducing call arguments. Point to the misplaced introducer and suggest the correct form. Reject a missing introducer even where the brackets cannot extend a type. Retain later independent diagnostics. An empty, unbracketed or braced list is invalid. Braces around the body and default expressions retain their roles.

### A call clause or an indexed read

In `return build() where [N](x)`, supply N to the factory and invoke its result with x. The return includes both calls.

Immediately after an invocation's parenthesized argument list, `where […]` introduces a [call clause](Calls.md#declaration-and-call-clauses). Apply the same rule to [in-place construction](#recognizing-an-in-place-construction). Each invocation admits at most one clause. In `build() where [N](x) where [T]`, N belongs to the first invocation and T to the second. In `init candi(x) where[i].next()`, the result of constructing `candi` with generic argument i supplies the receiver.

Reject `build() where [N] where[i]` at the second introducer and `build() forall[i]` at the declaration introducer, even at the end of a function. Neither word can name a table. For a separate indexed read give the table an ordinary name, as in `build(); table[i]`. A line break alone behaves like a space. A failed generic argument check cannot turn a clause into an indexed read.

## Borrowed nested regions

```cod
region child:const Module = pkg <- source
region alias = child
data Entry { region tree:const Module, ptr next:Entry }
transfer Entry { tree, next }
```

In a borrowed region declaration, `=` introduces the selected region. Infer the schema and access when omitted. An optional `in O` after the schema can check the immediate container of an embedded region. A [stored child](Storage.md#borrowed-region-fields) uses `[const] region name:const Schema [in O]`. Keep `region` contextual. A field named `region` followed by `:` still has its ordinary field reading.

The [region transfer](Transfer.md#transfer-into-a-borrowed-region) uses the existing `<-` token and [right grouping](#standard-operator-vocabulary). For a borrowed destination, `entry.tree = pkg <- source` binds the child returned by `pkg <- source`. The binding contributes no additional copy. Retain the source sites of the region declaration, target access, container if written, binding and transfer separately.

## Transfer declarations

```cod
data Tree { key:UInt64, ptr left:Tree, ptr right:Tree }
transfer Tree { left, right }
```

At module level, `transfer` followed by a local product name and a braced list of one or more field names declares a [graph transfer policy](Transfer.md#mapping-selected-edges). Read `transfer` contextually. A call `transfer(tree)` and an ordinary name such as `val transfer <- 1` keep their usual meanings. Line breaks do not distinguish the forms.

The defining module may supply one list for the product. Name the declaration directly, including for a type family. Apply the list after substitution to each demanded member. Each entry must uniquely identify a distinct stored `ref`, `ptr` or borrowed `region` field of that product. Reject an unknown, repeated, inaccessible, ambiguous or ineligible field at its written name. An empty list, a qualified path, a second declaration and a declaration for an imported type are invalid. A field list and a handwritten implementation of the same policy are alternatives.

The list travels with the type, including through a renamed import or re-export. It has no separate export or selection name. Explicit implementations use ordinary `(<-)` declarations and visibility. A [reuse declaration](BuiltinModules.md#manager-selection-and-field-policy) independently selects children for retirement.

## Type literals

For a [`functor` declaration](#owned-callable-declarations), a formal expecting `Type[readCopy]` selects the literal. A compatible callable position can select a function value or a receiver in its required owner. Apply the [selection rules](Calls.md#owned-callables) to each candidate independently.

In an ordinary type-literal operand position, a name resolving to a type T denotes the sole value of the intrinsic type `Type[T]`. A type parameter denotes its actual type after substitution. A type family must select a member, including any declared defaults. An unapplied family with required arguments is invalid. For example, `vector[UInt8]` as an operand denotes the literal for the same member as `vector[UInt8,UInt32]`. All ordinary requirements for a valid, visible type still apply. A knowhow constraint is ineligible.

Resolve the name in ordinary scope before interpreting the operand. A nearer value binding keeps its meaning. A resolved type takes precedence over [expected enum member lookup](#expected-enum-members). A type annotation, a construction head, a case pattern and the qualifier in `T::m()` retain their own grammars.

| Head and following brackets in an expression | Reading |
| --- | --- |
| Type family, e.g. `Choice[L,R]` | Apply the family. Check arity, modes and arguments as for the corresponding type. |
| Element type, e.g. `Int64[3, -2]` | Form a typed static array, including the [Rune literal rule](#static-rune-arrays). |
| Value, e.g. `rules[Identifier]` | Perform an indexed read. The index can itself be a type literal. |

Keep the head and bracket contents available until the applicable form is known. Failure of the selected form gives an error there. Following parentheses invoke the result. In particular `parser[T](input)` on a value indexes first, even if the receiver also has a generic call operator. To supply a call argument for its type binder use `parser(input) where [T]`.

`Type` in `Type[T]` denotes the intrinsic singleton family. Its member identity follows T, including the arguments and modes of a member type. A renamed selection preserves the canonical identity and its selected interpretation. Literals of distinct types remain distinct even when the types have the same representation. The literal can be bound by value, passed, returned and matched against a formal such as `Type[K]`, which provides K for ordinary inference. It has no instance payload, lends no authority over an owner mentioned in T and requires no runtime type descriptor. No conversion to or from an instance of T is implicit.

Evaluating a type literal performs no construction or user call. A library can require and explicitly call [a type-qualified operation](Calls.md#type-qualified-methods) such as `K::value()`. The name `value` has no intrinsic meaning. Passing the same literal to another operation imposes only that operation's own requirements.

## Module and definition doclets

When the first tokens of a module are `"""…"""` followed by `default { ... }`, the
triple-quoted text is a **module doclet**. It documents the containing module, including
when the group is empty. A leading doclet before `default export func` or `export knowhow`
documents that definition.

A **definition doclet** is triple-quoted text in documentation position immediately before
a named definition, including its declaration prefixes. It attaches to that definition in
the same declaration list, including an individual overload or data constructor. Inside
a knowhow block the same rule attaches a doclet to the following operation. A field or
enum member can have its own doclet after the opening delimiter or the preceding comma.

Whitespace and `#` comments may intervene. A statement separator, another item or the end
of the declaration list breaks attachment. Never carry documentation across a malformed
declaration to the next one. A triple-quoted token in expression position, including a return
operand, remains a String literal. Doclets have no evaluation, storage, effects or public name.
See [module defaults](Modules.md#publication-prefixes-and-module-defaults) and
[documentation examples](../design/DomainLanguageDesign.md#definition-doclets).

## Comma-separated lists

Every comma-separated list in CoD permits one optional comma after its last entry. The list must be nonempty to use this comma. It adds no entry, omitted argument or default. Within the same list form, removing it preserves the list's arity, order and meaning. Apply the rule to each nested list independently.

Use a comma between successive entries. Reject a leading comma, an empty entry between commas, a doubled trailing comma or a semicolon in place of a list separator. Each construct still determines where its list ends, whether it may be empty and which arities it accepts. An empty receiving specification is valid and an empty enum is invalid. A newline has the same role as horizontal whitespace.

The following examples illustrate the rule.

| List | Example |
| --- | --- |
| Ordinary routine parameters | `func score(a:UInt64, b:UInt64, c:UInt64,) -> UInt64 { return b }` |
| Ordinary call arguments | `score(2, 3, 4,)` |
| [Static array elements](#type-literals) with an explicit or inferred element type | `UInt8[63, 10,]` or `[63, 10,]` in a suitable context |
| [Index arguments](libraries/Collections.md#indexed-storage-and-traversal) | `m[r, c,]` |
| Action inputs before the result arrow | `action f:[I, R..., -> A] in O` |
| Type parameters and type arguments | `data Pair[A, B,] { left:A, right:B, }` and `Pair[Int32, Int64,]` |
| [Declaration binders and explicit call arguments](Calls.md#declaration-and-call-clauses) | `∀[T,]`, `forall [T,]` and `where [UInt64,]` |
| [Module selectors](Modules.md#public-selectors) and nested member lists | `using "ASCII" { ASCII { LF, HASH, }, }` |
| Product fields, including generic products and CoD `data "C"` records | `data SourceSpan { first:ByteOffset, past:ByteOffset }` |
| Transfer fields | `transfer Tree { left, right }` |
| Lexical record components | `view RuneIter[owner O] { const ref source:const String in O, val utf8_offset:UInt64 }` |
| Positional or labeled sum payload fields | `data Limits = Both { Int64, Int64 } \| Bounds { low:Int64, high:Int64 }` |
| Intrinsic structural region roots | `region State { count:UInt64, ptr next:Node }` |
| Enum members | `enum Mode:UInt8 { Read = 1, Write = 2, }` |
| Structural result fields and labeled protocol offers or feedback | `{ count:UInt64, ready:bool }` |
| Positional or labeled reception, including case, standalone, here and generator headers | `Both { val lo, _ }` or `Bounds { val lo <- low, val hi <- high }` |
| Positional make by init | A comma separates successive positional field initializers. |
| Named return list | `return { n -> count, ok -> ready }` |

An empty parameter or argument list is `()`. A final comma adds no parameter or argument. `score(2, 3, 4,)` has the same [argument binding](Calls.md#argument-binding-and-defaults) as `score(2, 3, 4)`. Reject `f(,)`, `f(1,,2)` and `f(1,,)` and the corresponding malformed parameter lists.

`UInt8[63, 10,]` has two elements. Reject `[,]`, `[1,,2]` and `[1,,]`. A comma cannot fill a missing item in a required list such as `where [,]`. The comma alone never selects a [reading of a bracket group](#type-literals).

Apply the rule only to positions that take a comma-separated list. The inputs in `[I, -> A]` end before the arrow. With no inputs write `[-> A]`. Reject `[, -> A]`. A grouped operand `(x)` takes one expression, so `(x,)` cannot group it. In `array Bytes[UInt64]:UInt8` the axis is a single type. In `array[UInt8,]` the brackets enclose a type argument list.

Decide whether the parentheses enclose a list before disregarding a trailing comma. Both `lo .. limit(k,)` and `lo .. limit(k)` call `limit` for the stop. In `lo .. /+ (k)`, the parentheses group the step operand and cannot contain a trailing comma.

In a labeled receiving item the omitted source label selects its same-named field. Executable initialization blocks follow statement boundaries. A vertical bar separates sum alternatives.

## Numeric inference and text literals

1. Match call candidates with bare numerals still untyped. Compare the mathematical value under the integer or floating literal matching rule and apply ordinary specificity. A tie is ambiguous.
2. Infer a literal’s type from the uniquely selected parameter or other established value context. An integer spelling must fit its chosen type exactly. A decimal spelling can round to its floating type.
3. For an undetermined literal, apply the numeric `default` list in effect at its written position, in declared order. Without a directive or other type evidence, the baseline integer and decimal types are `Int64` and `Float64`.

Group operators before recognizing a numeral’s sign. A prefix minus adjacent to the first digit of its complete numeral operand is part of the literal. Spaced `- 1` and `-(1)` invoke negation, while `x-1` is infix subtraction. Preserve the sign of floating `-0.0`. A postfix annotation types its immediate operand. An explicitly typed numeral is read directly in its requested representation. A [numeric brand](Storage.md#numeric-brands) requires the written annotation even with an expected type. A bare numeral cannot supply that brand. Converting an already typed value checks the conversion when evaluated.

An ordinary double-quoted String literal accepts UTF-8 characters and the escapes `\"`, `\\`, `\n`, `\r`, `\t`, `\0`, `\u{HEX}`. A Unicode scalar escape must denote a scalar at or below U+10FFFF outside the surrogate range. Unknown escapes, malformed UTF-8 and unescaped newlines reject. Three double quotes delimit a multiline runtime String. The first unescaped triple closes it. The same escapes apply. Spaces, tabs and physical LF or CRLF inside the delimiters are content. Source locations retain the original byte offsets. A leading documentation position and a module path have their own grammar.

For either kind of [String-backed brand](Storage.md#string-backed-brands) B, `"A1":B` applies the explicit conversion to the decoded String literal in its static owner. Empty text and interior zero are valid. The literal alone supplies no implicit brand, even under an expected B. The same conversion applies to a runtime String with its own actual owner.

A double-quoted literal explicitly annotated with `Rune` denotes its single decoded Unicode scalar. Apply ordinary escape processing first. `"a":Rune`, `"界":Rune` and `"\u{1F680}":Rune` are valid. `"":Rune`, `"ab":Rune` and `"e\u{301}":Rune` reject at the literal. The last example has two scalars even when displayed as one character. The unannotated literal keeps its ordinary text interpretation. An explicit [conversion to UInt32](Storage.md#rune-scalar-values) extracts the scalar value of a Rune. Single quotes retain their [type-level code meaning](Modules.md#compile-time-selection-of-ordinary-statements).

## Unicode names and operator characters

Use the **Unicode 18.0.0** character data for this release. Apply these tests to decoded [Rune](Storage.md#rune-scalar-values) values on every plane. A host locale, host identifier routine or change of editor cannot change the token stream. The [pcl predicates](libraries/Parser.md#rune-predicates-and-lexemes) implement the same tests. [Design and cases](../design/ParserCombinatorLibSupport.md#one-spelling-in-two-places) · [Decision #108](https://github.com/e-wrks/cod-lang/issues/108)

The identifier profile follows [UAX #31, revision 45](https://www.unicode.org/reports/tr31/tr31-45.html) with the adjustments below. Take `XID_Start`, `XID_Continue` and `Default_Ignorable_Code_Point` from [DerivedCoreProperties](https://www.unicode.org/Public/18.0.0/ucd/DerivedCoreProperties.txt) and `General_Category` from [DerivedGeneralCategory](https://www.unicode.org/Public/18.0.0/ucd/extracted/DerivedGeneralCategory.txt).

1. Exclude default-ignorable code points and the separate grammar tokens `∀`, `∃`, `℩` and `⊥` from all three predicates. U+00B7 MIDDLE DOT (`·`) is always an operator character and never part of a name.
2. **Initial** accepts underscore or `XID_Start`. **Following** accepts an initial character or `XID_Continue`. There is no additional medial class.
3. **Symbol** accepts exactly `! $ % & * + - / : < = > \ |` in ASCII. Outside ASCII it accepts `·` and characters in categories `Sm`, `Sc`, `Sk`, `So`, `Pd` and `Po`, excluding every following character. Thus `℘` can start a name even though it is a mathematical symbol. Opening, closing and quotation punctuation acquire no operator role from their categories.

An identifier has one initial followed by zero or more following characters. Take the longest match. Use the same rule for the name after `@`. Compare complete spellings by exact scalar sequence, case sensitive, with no normalization or folding. Preserve the original UTF-8 byte span. For example, `总价2`, `Δείγμα`, `किरण` and `𐐀x` are identifiers. In `总价₂`, subscript two is outside the continuation set. Precomposed `é` and `e` followed by U+0301 are distinct spellings. A combining mark admitted only as a continuation cannot begin a name.

Classify reserved and contextual words after finding the whole identifier. `while变量` is one name, `@价格` is one symbol name, and `金额·税率` has two names separated by composition. A standalone underscore keeps its role at the relevant grammar site. Numeric literal syntax, module path strings, whitespace, comments, escapes and literal contents retain their own rules. Never discard an excluded character to join adjacent tokens. Report malformed UTF-8 or an unexpected scalar at its original byte position.

## Dot tokens

ASCII full stop (`.`, U+002E) ends an operator spelling. A decimal numeral can contain one decimal point before its exponent. The point must have a decimal digit immediately on each side. Keep an exponent sign with the numeral. Thus `1.25e-3` is one numeral, `1.field` begins with the integer `1`, and neither `.5` nor `1.` is a single numeral. Write `0.5` or `1.0` for those values.

At any other dot in ordinary source, take the **longest matching prefix** in this table. Resume at the first unconsumed byte. Only contiguous characters participate. Comments, quoted text and module paths keep their own rules.

| Token | Uses |
| --- | --- |
| `.` | [Member selection](Calls.md#member-selection-and-receiver-access) and receiver declarations |
| `..` | [Exclusive bound](Iteration.md#range-and-slice-values), open slice or [selection wildcard](Modules.md#public-selectors) |
| `..=` | Inclusive bound |
| `...` | Variadic parameters, [formal parameter packs and expansion](Calls.md#formal-parameter-packs) |

For example, `1.5..=2.5` gives `1.5`, `..=`, `2.5`. In `1..=-3` the `-` starts a new token. In `..==` the last `=` starts a new token. Both `....` and `...=` start with `...`. The fragments `.+` and `+.` each contain two tokens. The middle dot `·` (U+00B7) remains an operator character.

Decide the grammatical role only after fixing the token and its original byte span. Neither a different selection of operators nor a retry in another production can shorten or join tokens. A wildcard requires exactly `..`. In `{..=}`, reject the whole `..=` at bytes `[1,4)`. The `=` belongs to that token. [Decision and counterexamples](../design/ParserCombinatorLibSupport.md#where-a-dot-ends-a-token)

## Symbolic tokens and operations

Recognize `℩` (U+2129, turned Greek small letter iota) as a separate token. Use it only after `make` in [singleton construction](#singleton-construction). It has no operator family, precedence or word alias. Keep it distinct from the letter `ι` (U+03B9). The identifier `singleton` keeps its ordinary meaning.

Recognize `∃` (U+2203) as a separate token before the [argument contract binder](#view-and-argument-contract-binders) or the [owner set prefix](#delimiters-and-literals). Its presence leaves the bindings unchanged. It has no operator family or precedence. The identifier `exists` keeps its ordinary meaning. The planned [formatter](../docs/IdiomaticsGuideline.md#formatting-owner-set-declarations) supplies the marker when omitted.

A symbolic token is the longest contiguous run satisfying [Symbol](#unicode-names-and-operator-characters). Whitespace, identifiers, separate grammar tokens and structural delimiters end the run. [Dot tokens](#dot-tokens) have their own boundaries. Classify the whole spelling, keeping its source span for diagnostics. Exact `//` is reserved for fractions.

Reserve exact `/+` and `/-` for [slice steps](Iteration.md#choosing-the-step-marker) and their [mirrored fields](Iteration.md#matching-a-stored-step). Neither spelling names an operator family or admits a fixity declaration. In `lo..hi/-2` the marker is one token. In `x / -y` the slash is division and the minus begins the next operand. `/--` is a single longer spelling. Write `/- -d` to put a prefix minus after the marker.

In `甲⊗+乙`, the token `⊗+` is one candidate spelling. If only `⊗` and `+` are visible, report the unavailable whole spelling. Never split a token to match the current vocabulary. Character membership alone gives no fixity, operation or implementation. ASCII `#` still begins a comment outside literals, `@` introduces a symbol name and `()[]{};,` remain structural. The grammar still recognizes the result type `⊥` even in `->⊥`.

Exact `::` is the grammatical marker for a [type-qualified method](Calls.md#type-qualified-methods) in a declaration or selection. It also selects a [knowhow operation](Calls.md#knowhow-operation-identity-and-calls), as in `Monad::(>>=)`. Read `K::m(a,b)` or `K::(op)(a,b)` as a qualified call, and `using K[T]::m` inside a head as a shared requirement. Resolve the qualifier by its declaration. Action contracts use `::` for [cap member symbols](#cap-declarations-and-binders) and [local action declarations](#cap-qualified-local-actions). Reject `::` as an infix declaration, module separator or value-receiver selector. Scan a longer symbolic run such as `::+` as a single token. The selected vocabulary establishes precedence and associativity before operand types participate in [overload resolution](Calls.md#overload-resolution).

| Operation | Selection and evaluation |
| --- | --- |
| `+`, `-`, `*`, `/`, `%` | Each has an ordinary overload family. Prefix, infix and explicitly named calls prepare reached operands once in written order. |
| `not`, `!` | Two spellings of [unary logical negation](#naming-unary-negation). Evaluate the operand once. |
| `&&` or `and`, `\|\|` or `or` | Fixed short-circuit Boolean control. The left operand determines whether the right runs and the branch facts there. |
| `==` | Ordinary equality family in `cod/operators`. The [Eq requirement](libraries/Ordering.md#same-type-equality) uses this family. A same-type comparison can supply equality when no applicable equality is available. |
| `!=` | Negate the result of the corresponding `==` call. Evaluate each operand once and propagate a departure unchanged. |
| `is`, `is not` | [Reference identity](#reference-identity). Require static proof of one actual owner, then compare selected targets or absence. |
| `N1 is N2`, `N1 is not N2` | With two owner names, compare the actual owners alone. The result supplies [branch facts](ResultsAndCleanup.md#receiving-and-testing-an-owner) under the same precedence and negation rules as reference identity. |
| `<-` and the augmented forms `<-:+`, `<-:-`, `<-:*`, `<-:/`, `<-:%` | Select the [transfer operation](Transfer.md#selecting-the-operation) for the destination and source. An augmented transfer selects the destination once, applies its arithmetic family to the current value and the right operand, then transfers the result to that destination. |
| `<=>`, `<->` | Swap reference bindings or bits payloads under the [swap contracts](Storage.md#reference-assignment-and-swap). |
| `in`, `not in` | Prepare the key before the collection. Invoke the [membership member](libraries/Collections.md#collection-operations) once. |
| `[]`, `[]<-`, `[]=` | Select an indexed read, value transfer or reference binding under the [bracket rules](libraries/Collections.md#indexed-storage-and-traversal). |
| `..`, `..=`, `/+`, `/-` | Construct a [range or slice](Iteration.md#range-and-slice-values). The optional step supplies the written advance or its negation. |
| `·`, `$`, `\`, `<$>`, `<&>` | Ordinary [monad library families](libraries/Monad.md#operation-families). |
| `>>=`, `<\|>` | [Monad and Alternative operations](libraries/Monad.md#capabilities-for-composition) selected from `monad`. |

Outside literals, `x\y` reads as identifier x, the one-character operator `\`, and identifier y. In `x\+y` the middle token is the single spelling `\+`. Diagnose that complete span when unavailable. The exact tokens `$>`, `<$` and `<$>` keep their separate meanings. Inside a string, `"a\\b"` contains one literal backslash and `"\n"` contains LF. The ordinary operator scanner starts again after the closing quote. A `#` comment consumes the rest of its line. In type-level expressions the existing right-associative `$` applies the type-level function. It selects no value-level family. [Type-level selection](Modules.md#compile-time-selection-of-ordinary-statements)

### Naming unary negation

`not flag` and `!flag` apply the same prefix operation. The builtin takes a `bool` and returns its complement as an independent `val bool`. Neither spelling converts a pointer to a presence test. Both use the same operand conversions and propagate the same failures.

In operand position, `(not)(flag)` and `(!)(flag)` explicitly name and call that operation. The argument list has [postfix call precedence](#standard-operator-vocabulary). Treat `(not)` and `(!)` as the same operator name in definitions, explicit calls, aliases and predecessor selection. Defining the same signature under both spellings is a duplicate definition.

A prefix `not` needs its operand. Reject `f(not)` and `f(not)(flag)`. In `f((not))`, the inner pair cannot group an ordinary name. Only a context admitting an explicit operator name can use that spelling. See [unary logical negation](../design/SymbolicDynamicScope.md#unary-logical-negation).

After the left operand of an identity comparison, `is not` is one operation written with two tokens. Preserve both sites. In `x is not other`, compare x and other for distinct identity. In `f(x is not)`, report a missing right operand at the close. In `x is not [i]`, the right operand starts with the bracket, with no indexed read on a name `not`. Apply the ordinary type and owner checks after grouping.

### Reference identity

For reference operands, admit `a is b` and `a is not b` **only when the checker can prove at the comparison that both operands have the same actual owner**. Reject both a known mismatch and insufficient proof. The compiler must not insert an owner test or fold the comparison to a constant to accept either case. Use the owners of the selected targets, including the owner of a nullable selection, even when the binding slots themselves share storage.

A [shared owner parameter](Storage.md#binding-access-and-placement) suffices. Independent parameters, identical sets of possible owners and equal offsets alone do not. With two owner names, `L is R` and `L is not R` remain [owner tests](ResultsAndCleanup.md#receiving-and-testing-an-owner). They require no prior proof of equality and can establish it on a particular path.

For example, let a and b be references with independently bound owners L and R.

| Expression | Check |
| --- | --- |
| `a is b` or `a is not b` | Reject without proof of a shared owner. |
| `L is R && a is b` | The right operand runs only under the required equality. |
| `L is not R \|\| a is not b` | The false outcome of the owner test establishes equality on the right. |
| `a is b && L is R` | Reject. The later test cannot justify the first operand. |

**Targets.** Each operand must designate storage or a permitted null selection. Named value storage and stored fields can supply targets. An independent value result supplies none. Evaluate the operands once each, left to right, retaining the first selection across rebinding or backing movement. Compare without reading either target's payload. In the proven owner, `is` yields `true` for the same target or two absent selections and `false` otherwise. Distinct subobjects remain distinct even at coincident addresses. `is not` negates exactly that result. The ordinary `==` family retains its own operand requirements.

**Null.** A bare `null` takes its reference context and owner from the other operand in either order. Thus `p is null` and `p is not null` remain absence and presence tests. A successful presence check can refine a stable selection. Two bare nulls without an established context are invalid. A typed pointer retains its owner even when absent. An explicit `null in R` retains R, so `p is null in R` also requires proof that p's owner is R.

[Decision and counterexample](../design/RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator)

### User-defined infix fixity

An operator family’s *fixity* consists of its precedence and associativity. CoD accepts only **absolute numeric precedence**. The defining vocabulary declares the rank and left, right or nonassociative behavior. A higher number binds more tightly. Participating package authors follow the scheme published by their agreed vocabulary module. They coordinate revisions to the scheme and update the vocabulary and affected packages together.

The production compiler distribution (`e-wrks/cod`) includes the [standard operator vocabulary](#standard-operator-vocabulary). It assigns multiples of 100 to its precedence levels, leaving intermediate ranks available to community vocabularies. For example, between production levels 100 and 200 a community operator can use 150. Operators at the same level follow the ordinary associativity rules. [Module selection](Modules.md#selecting-user-defined-infix-operators)

Group each written expression using the fixities visible in its module before resolving overloads by operand type. Renaming, re-exporting or adding an overload preserves the family’s fixity. Importing a helper can adapt its callable interpretation while preserving the grouping of its source body. [Selecting user-defined infix operators](Modules.md#selecting-user-defined-infix-operators)

For an unparenthesized chain `a op1 b op2 c`, higher precedence groups first. At equal precedence, the following cases apply to repeated and distinct operator spellings alike.

| Associativity of `op1` and `op2` | Grouping |
| --- | --- |
| Both left-associative | Group `a op1 b` first. |
| Both right-associative | Group `b op2 c` first. |
| Opposite directions, or either operator is nonassociative | Reject the ambiguous chain and require explicit parentheses. |

When an infix operator and a [prefix or postfix form](#standard-operator-vocabulary) compete for an operand, group the higher rank first. **At equal rank, group the infix first.** Its declared associativity governs ties with other infix operators only.

| Written expression | Lower infix rank | Equal infix rank | Higher infix rank |
| --- | --- | --- | --- |
| `-a ⊗ b` | 1799 gives `(-a) ⊗ b` | 1800 gives `-(a ⊗ b)` | 1801 gives `-(a ⊗ b)` |
| `a ⊗ b(1)` | 1899 gives `a ⊗ (b(1))` | 1900 gives `(a ⊗ b)(1)` | 1901 gives `(a ⊗ b)(1)` |

Explicit expression parentheses select the intended grouping and retain their ordinary expression semantics.

An effective declaration has the module-level form `infix left rank (op)`, `infix right rank (op)` or `infix nonassoc rank (op)`. Write the rank as a nonnegative decimal integer literal. Compare the numeric values exactly. The declaration associates one fixity with the family defined in that module, including when its methods appear later. Its export follows ordinary module selection. A second fixity for the same family, a fixity declaration for an imported family, or a declaration with no corresponding local family is an error. A caller’s selection or rename supplies the defining fixity. The declared spelling must be one complete symbolic token available as an infix family. A spelling containing ASCII dot cannot name a user-defined operator. Fixed delimiters, exact reserved spellings and grammatical markers cannot be redeclared as community infix operators.

The following declarations belong to `monad`. For an operation defined in a child and re-exported through the entry, the defining child declares its fixity once.

```cod
infix left 1700 (\)
infix right 900 (·)
infix right 800 ($)
infix left 700 (<$>)
infix left 600 (<|>)
infix left 500 (<&>)
infix left 500 (>>=)
```

### Standard operator vocabulary

`cod/operators` declares and defines builtin operators, the families with an intrinsic implementation. A library can supply an ordinary method for such a family, as `os/path` does for `/`. A bundled family whose own implementation is ordinary CoD declares its effective fixity in its defining library. In `cod/operators` its slot is a documentation comment, for example `# 800 right ($) — monad`. Comments create no name, fixity, import or re-export. Fixed grammar forms appear in the table so an author can read a mixed expression. Their listing creates no overload point. [Builtin identities](BuiltinModules.md) · [Module selection](Modules.md#selecting-user-defined-infix-operators)

| Rank | Standard forms | Grouping |
| ---: | --- | --- |
| 100 | `=`, `<-`, `<-:+`, `<-:-`, `<-:*`, `<-:/`, `<-:%`, `<=>`, `<->` | Assignment and transfer group right. Swaps cannot chain. |
| 200 | `!>`, `<!`, `$>`, `<$` | One source and one consumer can attach to the same middle. [Pipeline endpoints](../design/ProducersAndTransformers.md#processor-composition-and-source-attachment) |
| 300 | `\|>`, `<\|` | Forward groups left and reverse groups right. Parenthesize mixed directions. |
| 500 | `>>=`, `<&>` | Left. `p >>= k <&> f` maps the result of the bind. |
| 600 | `<\|>` | Left. [Alternative choice](libraries/Monad.md#capabilities-for-composition). Use `either(p, q)` for Boolean disjunction. |
| 700 | `<$>` | Left. Mapper first. |
| 800 | `$` | Right. Bind the next formal to a value. |
| 900 | `·` | Right. Compose unary stages. |
| 1000, 1100 | `\|\|`, `or` (1000), `&&`, `and` (1100) | Left within each level. Fixed short circuit. |
| 1200, 1300 | `==`, `!=`, `is`, `is not`, `in`, `not in`, `isa` (1200), `<`, `<=`, `>`, `>=` (1300) | Compare left within each level, subject to the operand grammar of the operation, including the type operand for `isa`. A chain supplies no implicit pairwise tests. |
| 1400 | `..`, `..=`, `/+`, `/-` | One nonassociative interval with an optional [step](Iteration.md#choosing-the-step-marker). |
| 1500, 1600 | `+`, `-`, `++` (1500), `*`, `/`, `%` (1600) | Left within each level. `string` owns concatenation. |
| 1700 | `\` | Left. Tightest standard infix. A community family may declare a higher rank. |
| 1800, 1900 | Prefix `+`, `-`, `!`, `not` (1800), postfix call, index, field selection and `:T` (1900) | Prefix nests inward. In `f \ rows[i]`, indexing groups first because 1900 exceeds 1700. See [ties with an infix](#user-defined-infix-fixity). |

The postfix form `E:void` requests [discard](ResultsAndCleanup.md#normal-tails-in-a-void-context). A standalone group or full scope can take the suffix directly, including across lines. A trailing callback belongs to its call before a following suffix is applied. In `visit() { work() }:void` and `visit() {{ work() }}:void`, the operand is the complete call.

Owner projection and an argument’s `value -> label` use their respective grammatical contexts. A callback header ends in `=>`. Bracket reads, transfers and bindings select `([])`, `([]<-)` and `([]=)` through the [bracket rules](libraries/Collections.md#bounds-and-indexed-destinations). The table introduces no power operator and keeps exact `//` reserved.

**Compiler scope.** Production interprets the effective declarations in the selected module world. A client selecting only `cod/operators` cannot use a `monad` infix through that selection. A client also selecting `using "monad" { ($) }` obtains loose binding. The booter uses a fixed *standard subset*. For each family in that subset, check the canonical identity, rank and associativity against the effective declaration in its owning module. For example, if the subset includes `monad`’s `($)`, an owning declaration of `infix left 800 ($)` fails there. Diagnose a missing declaration in the defining module. The seed must read the bundled source reached during bootstrap. These are delivery requirements for the new declarations.

The booter silently skips a custom fixity declaration and continues to the following module item. An unrelated family with a familiar spelling cannot acquire a standard interpretation. An unsupported infix use is diagnosed at its complete token, even when its declaration was skipped. [Independent vocabulary example](../docs/DesignTopics.md#4-用户定义中缀操作符的优先级与结合性)

### Recognizing an in-place construction

In `return init candi(n, raw)`, the whole [in-place construction](Storage.md#nominal-declarations-and-construction) supplies the return value. At the start of a statement or an operand, `init` introduces construction with a destination and a parenthesized input list. In `init target(cb -> state)` deliver cb to the parameter named state. In `init target((cb -> state))` supply the [projected owner](#grouping-an-owner-projection) positionally.

Reject `return init; candi(n, raw)`. Neither a routine named `init` nor a destination named `is` is valid. A failed lookup cannot split a construction into two statements. The [effect initializer](#direct-initialization-of-a-bits-symbol) keeps its own target syntax.

### A grouped operand or a separate call

In `val found <- 7:SheetRow in(seen)`, the initializer tests [membership](libraries/Collections.md#collection-operations). The parentheses group the collection. The same rule applies to the right operand after `not in`, `and`, `or`, `is` and `is not`. A comma in `key in(choose(a, b))` belongs to the nested call. Reject `key in(seen,)` because an operand group cannot have a trailing comma. For an independent call write an ordinary callee, as in `val row <- key; visit(seen)`.

A range may omit its stop before a word infix. Group by the [standard ranks](#standard-operator-vocabulary). In `val ok <- x == lo .. and q()`, the initializer is `(x == (lo ..)) and q()`. A false comparison skips q. In `x == lo .. or q()` a true comparison skips q. In `f(lo .. not in xs)` the open range supplies the key. Where a stop is present, `lo .. not flag` uses prefix negation in the stop. A required step after `/+` or `/-` cannot be omitted. Whitespace and comments between tokens do not select a different reading. [Checklist example](../design/CollectionsAndBuiltinContainers.md#parentheses-around-the-checklist)

### Grouping an owner projection

In an expression group, `(cb -> O)` projects the [associated owner](../design/CallableViewsAndCaptures.md#owner-projection) of `cb`. The result borrows the same owner with the same permissions and lifetime. Further grouping preserves that result. In a call's argument list `use(cb -> O)` instead delivers `cb` to the parameter named `O`. Write `use((cb -> O))` for a positional projection or `use((cb -> O) -> arena)` to deliver the projection to `arena`. A missing parameter cannot turn a label into a projection.

In `key in(cb -> O)` and `key in((cb -> O))` the [word operator](#a-grouped-operand-or-a-separate-call) takes a grouped projection. Reject `key in(cb -> O,)`. To call a routine with a labelled argument write, for example, `visit(cb -> O)`. See [the delivery examples](../design/SymbolicDynamicScope.md#named-arguments-defaults-and-complete-binding).

## Static Rune arrays

In an expression, the builtin element type `Rune` followed by brackets containing exactly one double-quoted text literal, as in `Rune["--run"]`, constructs a readonly static array. `Rune["--run",]` has the same single literal and expands to the same five elements. Decode the literal using the ordinary source UTF-8 and escape rules, then emit one Rune per Unicode scalar in order. `Rune[""]` has zero elements, `Rune["--run"]` has five, `Rune["a界\u{1F680}"]` has three, and `Rune["\0"]` has one. Combining marks count separately. Malformed encoding, a surrogate or an out-of-range scalar is a located literal error.

The annotation `"界":Rune` requires exactly one decoded scalar. Both `"":Rune` and `"ab":Rune` fail that requirement. An ordinary typed element list such as `Rune["a":Rune, "界":Rune]` still checks each element as a Rune. In `Rune[s]`, a runtime String `s` cannot supply a static Rune element or trigger text expansion. A value receiver `r[i]` uses ordinary indexing, and `array[Rune]` in a type position applies a type family. The array's owner is `static`. Its index domain comes from independently established array context, defaulting to `UInt32`; its elements contain no encoded-byte offsets. [Static array literals](../design/CollectionsAndBuiltinContainers.md#static-array-literals)

## Typed enum domains

Declare at least one value with a fixed-width integral backing. A canonical member can give a representable integer literal, including a negative code for a suitable backing type. An omitted first code is zero. Each subsequent omitted code is the previous canonical code plus one, checked for overflow and uniqueness. Explicit gaps and out-of-order explicit codes are permitted. An alias names an earlier member of the same enum. It consumes no code and contributes no distinct case. Reject duplicate spellings, independently declared duplicate codes, and forward, foreign or cyclic aliases.

A member supplies its backing value in a by-value backing context. Integer-to-enum conversion tests the integer before narrowing. A provably invalid code rejects statically. Evaluate a runtime input once and raise unchecked `TypeAssertionFailedError` if it has no member. A case pattern or grouped method pattern naming a member denotes its canonical value, including aliases. Exhaustive member coverage counts distinct values. A distinct enum with the same codes remains a distinct type. At a by-value C boundary validate the backing code before admitting the value or publishing a normal result. [Native declarations and scalar results](NativeInterop.md#declarations-and-scalar-results)

## Case heads and control

### Choosing the subject

Each `case` that introduces a match requires its own subject, `of` and arm list. In `case (p) of { _ -> u }`, the pair groups p. In `case [i] of { _ -> u }`, the subject is the array literal. In `case case (p) of { _ -> u } of { _ -> v }`, the complete inner match supplies the outer subject. Reject `case case(p) of { _ -> u }` because the outer match lacks its arm list. For a call subject use a distinct name such as `case classify(p) of { _ -> u }`. See [nested matches and short-circuit evaluation](../design/DomainLanguageDesign.md#which-case-owns-the-first-arm-list).

### Matching and control

Evaluate the subject once. In `case subject of { (pattern) | guard -> { body } }` the guard is optional. Scan direct arms in order. A matching arm introduces its bindings for the guard and body. A false guard resumes the scan. These direct heads may omit the outer parentheses.

| Short head | What it matches or receives |
| --- | --- |
| `null`, `true`, `false` | Absence for a nullable subject, or the corresponding Boolean value. Recognize these literals before ordinary name lookup. |
| `0`, `1:UInt8`, `-1` | An existing fixed-width integer literal pattern. Use the subject's context or the written numeric type and the usual range and type checks. Sign adjacency follows the [numeric literal grammar](#numeric-inference-and-text-literals). |
| `Vacant`, `OldRejected`, `Accepted { val n <- id }` | A visible sum constructor or a member of the subject enum, with the same identity and field reception as the full head. A constructor may ignore its fields. Enum aliases use the subject's member table. A bare name introduces no local. |
| `TypeId { val hi <- high, val lo <- low }` | A [nominal brand of a bits product](Storage.md#nominal-brands-of-bits-products) with its public field pattern. Resolve the brand name, check the subject's nominal type and receive the named fields under the ordinary access rules. No conversion or constructor call takes place. |
| `_` | Any remaining subject, including null. The author takes responsibility for future alternatives covered by the wildcard. Using a wildcard alone calls for no diagnostic. `()` and `(_)` remain available. |
| `ref count`, `val n:UInt8`, `ref node:Node in O`, `raw ptr candi` | One explicit receiver, with the mode, owner, access, readiness and any type test of the equivalent parenthesized head. Its name is in scope for this guard and body. |

At the boundary after `..` or `..=`, `val` and `ref` can introduce a short receiver. In `A -> lo .. val n -> y` and `A -> lo ..= ref count -> y`, the stop is omitted and the receiver belongs to the next arm. In `A -> lo .. limit; n -> y`, the stop is `limit` and `n` is a bare pattern. A [step marker](Iteration.md#choosing-the-step-marker) requires its operand. Reject `A -> lo .. /+ val n -> y`. Write `A -> lo .. /+ stride; val n -> y` for a supplied step followed by a receiver.

An empty head `()` and wildcard `(_)` accept the subject without binding it. A [mirrored slice pattern](Iteration.md#matching-a-stored-step) retains its parentheses. A single-brace arm groups statements in the enclosing callable. A `break` at that case boundary completes the case. A value-producing `break e` contributes its result to the join of the arms. A direct `continue` in an arm is invalid. A nested loop has its own control boundary. A double-braced arm establishes its own invocation. A permitted `fallthrough` resumes the arm scan. [Result contracts and joins](ResultsAndCleanup.md#establishing-a-callable-result)
