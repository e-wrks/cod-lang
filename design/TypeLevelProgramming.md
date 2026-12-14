# Type-level programming in CoD

During on-demand compilation, a type-level program can work with types already known in an ordinary module and contribute to the module world being formed. For example, given a container type, a receiving module can use its element type for a field.

## Semantic levels and evaluation stages

A running service can select order and inventory models and ask the compiler to compose them. That choice happens at service runtime. Type evaluation and signature checking happen **before the resulting image runs**. Another request may supply only a [new route in an existing vocabulary](SymbolicDynamicScope.md#typed-dbmr-programs-and-domain-vocabularies). A compatible interpreter can check and run that graph without compiling a new image. A stage is relative to the computation, not a property of the whole process.

A separate question is **what the computation operates on**. In this illustrative notation, the kind of `Prog` constrains its arguments. Applying it to the effect requirements `OrderFx` and result type `Receipt` forms a type. The checkout program is a value of that type.

```text
Prog     : EffectRow -> Type -> Type
OrderFx  : EffectRow
Receipt  : Type
checkout : Prog OrderFx Receipt
```

The platform design allows regions to hold representations of kinds, types and values. A compiler can compute ordinary values, and a running program can use retained type and kind information under its contract. A metaprogram can inspect a type description as a value without changing the formation rules of the type it describes. The notation does not select an effect-row syntax, a limit on semantic levels or rules for self-classification. The scope of indexed GADTs, kind inference, dependent types and universes remains [open](DomainLanguageDesign.md#dl-01).

### Checking proposed definitions

Metaprograms working on regional graphs could construct types, try mappings between domain signatures and translate a selected program to a lower-level representation. Acceptance needs independent rules for formation and equivalence: replacing an effect handler cannot make two types equal.

Keep tentative bindings in the solver’s workspace. Publish the checked definitions, versions, mappings and effect contracts needed to interpret the result, together with the premises used by any proof. An unresolved obligation stays visible as such. A change to what counts as a declined reservation needs a new definition revision. It can invalidate a proof even when the route graph is byte-for-byte unchanged. [Rechecking a business decision](ComprehendOnDemand.md#何时重新理解)

## Selecting ordinary statements with an option

See [Compile-time selection of ordinary statements](../spec/Modules.md#compile-time-selection-of-ordinary-statements).

The module graph can hold two backing slots while its vector exposes only the first visit. The method must check the public logical length before lending a slot when bounds checking is enabled. In this example `id` is a `VisitId` backed by `UInt64`. The key supplied to the backing array retains its declared index type. [Bounds failure contract](ExceptionControl.md#unchecked-bounds-exceptions-and-optional-checks)

```cod
'unless (opt "no-bounds-checks") {'
    val index <- id:UInt64
    val length <- table.length
    if (index >= length) { throw IndexOutOfBoundsError(index, length) }
'}'
return table.cells[id]
```

In the production language the braced ordinary statements form one type-level `CodeBlock` value. In the written source the opening `{'` leaves the type-level expression for ordinary CoD, and `'}` resumes the type-level expression after the block. The braced block occupies one operand position, just as a name bound to that block would. Forming the value parses its contents and preserves their source locations. Only its selection at this statement position contributes those statements to the ordinary program.

At the type level, juxtaposition applies a function and associates to the left. `f x y` means `(f x) y`. An individual `$` is low-precedence, right-associative application. `f $ g $ x` means `f (g x)`. Ordinary CoD keeps its existing operator tokens, including `$>`. [Haskell application grammar](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html) · [Application fixity](https://www.haskell.org/onlinereport/haskell2010/haskellch9.html) · [CoD operator tokens](SymbolicDynamicScope.md#symbolic-operator-tokens)

Let `B` denote the block in the example. Both `unless (opt "no-bounds-checks") B` and `unless (opt "no-bounds-checks") $ B` group as `(unless (opt "no-bounds-checks")) B`. The latter opens with `'unless (opt "no-bounds-checks") $ {'`. Parentheses around the partial application give the same result in `(unless $ opt "no-bounds-checks") B`. The form `unless $ opt "no-bounds-checks" B` groups as `unless ((opt "no-bounds-checks") B)`. The option query yields a Boolean, so applying its result to a block is a type-level error.

`opt "no-bounds-checks"` reads the effective Boolean option for the artifact being compiled. By default it is false and `unless` selects the body. Its statements are checked in their surrounding CoD context. Their reads and throw occur when execution reaches them. With the option enabled, the body is omitted before ordinary name resolution and type checking. An unknown name used only there is diagnosed in the default build and accepted in the opted-out build. A syntax error is diagnosed in both. An omitted statement contributes no call demand, failure path, cleanup registration or executable instruction. Every statement following the guard has its ordinary meaning.

Use the same effective option in an imported library and its generic method specializations. Where a semantic result or an executable entry depends on this selection, its reuse across builds must respect the option. The configured artifact supplies the option during compilation, so a vector read needs no runtime flag lookup. These evaluation and reuse rules apply in `e-wrks/cod`. The bootstrap readers use the simpler rule below.

## Bootstrap and production compilers

For the vector’s statement guard, the seed and booter readers skip the quoted type-level text. In the example above they skip the opening fragment `'unless (opt "no-bounds-checks") {'` and the closing fragment `'}'`. They retain the intervening ordinary CoD statements once, in source order and at their original locations. This requires recognizing the delimiters in their source context. The readers need no application grammar, option lookup or functor execution for the wrapper.

Under either option setting, the bootstrap vector checks its logical length. With length 1 and two live backing slots, `table[1:VisitId]` raises `IndexOutOfBoundsError(1, 1)` before lending a slot. The retained body goes through the ordinary compiler path, so an unknown name there cannot be hidden by the option and malformed ordinary syntax is still diagnosed. Builtin indexing inside or after the guard follows the compiler’s existing bounds policy. This bootstrap rule covers statement guards whose ordinary body can always be included. A quoted expression needed to supply a type or value remains outside the bootstrap profile. [Option guard](#selecting-ordinary-statements-with-an-option)

`e-wrks/cod` owns the systematic design and implementation of the type-level HLVM. Its compiler parses quoted `'...'` programs into executable CoD functors and the HLVM runs them during compilation. For the same vector source, evaluating the guard determines which statements enter the method. The selected statements check the index against the logical length and can raise the bounds error when the method runs. Compiler roadmap (planned `e-wrks/cod-seed`)

## Type evaluation engine

Before the engine runs, ordinary module checking and analysis have already formed a **directed graph admitting cycles (DCG)**. The graph includes type definitions processed so far and serves as the environment for type-level evaluation. The production **type evaluation engine** executes the CoD functors against that environment. For example, with the `elem` mapping below, evaluating `'elem deque[UInt64]'` yields the existing type `UInt64`. Results can contribute to ordinary module worlds and thereby to the final fused world. [DCG and HLVM terminology](../docs/Glossary.md#regions-and-graphs) · [Checking proposed definitions](#checking-proposed-definitions)

A CoD functor value keeps its bound receiver’s actual owner and checked access. A `here` callable used during evaluation follows its ordinary synchronous lifetime. The quoted source determines expression grouping. How parsed forms are grouped into functors, shared and invoked belongs to the production design. Callable granularity · [Here callables](CallableViewsAndCaptures.md#forms-of-here-callable) · [Functor values](CallableStorageAndHereAccess.md#function-value-and-functor-value)

## Product kinds and prefix projections

Suppose ordinary analysis has already established the `deque` type family. The following three forms express the agreed projection example.

```text
'type Container [elem: Type]'
'deque[T] : Container { T -> elem }'
'elem deque[UInt64]'
```

The first form declares a product kind with a field `elem`. Its projection has signature `elem : Container -> Type`. The second form says how members of this particular `deque` family supply the field. In `T -> elem`, the expression on the left supplies the field on the right. The last form groups as `elem (deque[UInt64])` and evaluates to the existing type `UInt64`. A rename of the same family preserves the mapping. A separately declared family named `deque` needs its own mapping. [Type family identity](DomainLanguageDesign.md#type-families-and-member-types)

A template with a parameter `C : Container` can write `'elem C'`. With `C = deque[UInt64]`, a receiving module that uses the result for a field has a field of type `UInt64` in the fused world. With `C = deque[deque[UInt64]]`, the same expression yields `deque[UInt64]`. The projection uses prefix application and works entirely on types.

## Module parameters and nominal identity

The preferred direction is to supply type or kind arguments at a `mixin` site. The selected definition is checked as if written in the receiving module. The examples below use mathematical notation for parameters. [Body mixin contract](SymbolicDynamicScope.md#import-time-alias-translation)

- Given `A : Type` and `F : Type → Type`, supplying `A = UInt64` and `F = deque` makes `F[A]` denote the existing member type `deque[UInt64]`. Supplying `UInt64` for `F` would fail the kind check.
- A template could take a kind `K` and a parameter `X : K`. One choice is `K = Type → Type` and `X = deque`. Here the first argument determines what can be supplied for the second.

If `orders.cod` and `billing.cod` each mix in a declaration of a nominal type `Ticket`, each module defines its own type, even with the same arguments. To share tickets, define and export `Ticket` once in a vocabulary module and select it in both clients. One template can use that shared type and also introduce a receiver-local type. [Receiving declarations and shared identities](ModuleWorlds.md#vocabulary-modules-establish-shared-identities)

## Quoted expressions and proposed equation blocks

Outside the option guard above, the quoted-source proposal uses single apostrophes around one type-level form and triple apostrophes to group declarations. In a parameter declaration `t : K` could bind `t` at kind `K`. In an expression it could check the kind of a term already in scope, as in `'F[A] : Type'`. A possible block gives a type-level function a signature and equations.

```text
'''
widen : Type -> Type;
widen UInt8 = UInt32;
widen UInt32 = UInt64
'''
```

In this sketch `'widen UInt32 : Type'` yields `UInt64`. The argument in `widen UInt64` has the right kind, but neither equation covers it. A located error when that result is needed is one option. The semicolons in the sketch separate declarations independently of line breaks. Ordinary text uses double quotes. [Operator tokens](SymbolicDynamicScope.md#symbolic-operator-tokens) · [Haskell signatures and equations](https://www.haskell.org/onlinereport/haskell2010/haskellch4.html)

The form of a module parameter declaration, argument supply at the mixin site, block grammar and visibility of computed results remain open. Two vocabularies can each declare a projection named `elem`. How projections are exported and selected, who may contribute mappings, and how conflicts are diagnosed remain open. A fallback equation such as `widen t = t` would require an overlap rule. Recursive equations would require a decision about termination. [Deferred mixin questions](../docs/DesignTopics.md#body-mixin-templates)

## When type reductions disagree

Suppose a receiving module uses `widen (elem deque[UInt8])` for a field type. Add `widen t = t` to the proposed equations above and allow any matching equation to fire. Even with the same definitions and the same nominal `deque` family, two reductions give different field types.

| First step | Intermediate expression | Result |
| --- | --- | --- |
| Project the element type | `widen UInt8` | `UInt32` by the specific equation |
| Apply the general equation | `elem deque[UInt8]` | `UInt8` by projection |

These results cannot be joined under the proposed rules. Even the shorter term `widen UInt8` matches both equations. Evaluating arguments first therefore leaves the overlap unresolved.

Compare two policies when a template needs a fallback. Rejecting overlaps makes the conflict visible at definition time. Giving specific equations priority lets the author express a default. The evaluator can use that default only after ruling out every specific case. Try this policy with `widen (elem C)` while `C` is unknown, then supply `deque[UInt8]` through an alias. The result should still be `UInt32`. Check termination of recursive equations separately.

For a pure fragment in a fixed module world, investigate [Takahashi’s confluence proof](ComprehendOnDemand.md#哪些改写可以交换次序). Jun Inoue and Walid Taha adapt the method to staging in [*Reasoning About Multi-Stage Programs*, Lemma 10](https://repository.rice.edu/server/api/core/bitstreams/d93c34b1-f247-4ebd-9251-a19639e6786f/content#page=7). Their work also shows why equations involving free variables need fresh justification across stages.

For CoD, check that a rewrite preserves the binding of each free name in a selected block and introduces no ordinary call demand from an omitted block. The [v0.3.0 option guard and projection rules](https://github.com/e-wrks/cod-lang/blob/v0.3.0/spec/Modules.md#compile-time-selection-of-ordinary-statements) remain in force. Both overlap policies are research alternatives.
