# Modules and program execution

A package is the unit of dependency resolution. A namespace locates modules inside a package. Each module has its own declarations, interpretations of callable families and explicit exports. A name selected under an alias keeps its defining identity. An ordinary selection does not install a dynamic binding. [Declaration identities](#declaration-identities) · [Publication](#visibility-and-family-identity)

## Git package identity and local worktree dependencies

A Git package's identity is the pair **(Git repository URL, stable branch)**. The branch is the author's compatibility line. A checkout path, staging label or selected revision can change while the package identity stays the same. A declaration keeps its original package-relative filename through selection, aliasing and re-export.

Use the [package UUID](#stable-uuid-derivation) for that pair. The resolver supplies the canonical repository URL recorded for the package and the exact stable branch name. A mirror, a fetch URL, a temporary checkout branch or a detached revision cannot replace either input. Two URL spellings agree only if resolution gives the same identity URL. Never infer equivalence from a common checkout, commit or repository contents.

A local project can select a Git worktree as the source of a dependency. For a package retained after [replacement](#package-replacement), a build with that selection reads the package inputs present in the worktree, including local commits and uncommitted changes. The worktree or its commits may exist only locally. Dependency resolution must honor that selection even when a different revision is published or cached. A worktree's location identifies where to read those sources for this build. The dependency retains its Git URL and stable branch for package identity.

### Dependency aliases for coexisting branches

One entry may select modules from different stable branches of the same Git repository. A **dependency alias** is a local name for one resolved package. A migration project can make its current branch available to ordinary lookup and expose the legacy branch only through an alias such as `legacy`. Here *current* means the branch selected by the project for this build.

Both `using` and `import` can select a module through a dependency alias. Resolve the alias to its package after [replacement](#package-replacement), then resolve the module path within that package and select its published names under the ordinary rules of the written verb. If the module is absent there, report the miss at that selection. In the entry’s unqualified lookup, only dependencies exposed for ordinary lookup compete. Multiple eligible definitions of the same path remain ambiguous. Resolve imports made by the selected module in its own dependency context, so the entry’s alias cannot redirect the legacy module’s internal dependencies to the current branch.

A published name may separately be renamed at the use site. Both alias operations preserve the defining package, nominal type and callable identities, including those used in persisted tags. Each remaining branch retains its own module initialization. Repeated selections of the same resolved module initialize it once. Production worktree bindings and dependency aliases belong to `e-wrks/cod`. The metadata and source spelling for selecting a module through a dependency alias remain open.

## Package replacement

Billing and Reports both use `containers/dict`. To switch both to FastDict, the author of FastDict declares replacement of the bundled dictionary in FastDict’s **project manifest**. The top-level application selects FastDict as a direct dependency. The two libraries can keep their source selections.

### Declaration and activation

An ordinary package can declare replacement of one or more distinct package identities in its own manifest. Identify a bundled target by its [stable package key](#bundled-package-identities) and a community Git target by its canonical repository URL and stable branch. Each declaration identifies the whole target. A namespace, shared module path, dependency alias or local directory name cannot by itself identify a replacement. The manifest encoding belongs to the package tools.

Only a provider selected **directly by the top-level project** activates its declarations for this build. Apply all its declared replacements. Direct selection remains effective if the same provider is also reached transitively. Repeated selections of the same identity count once. A transitive selection alone, a module selection in source, a staged directory, an installed package or a cached image gives no such authority. A library's own direct dependencies are transitive when that library is consumed by another project.

A worktree selection chooses the source of the same identity. It requires no replacement declaration and cannot restore an excluded package. [Builtin facilities](BuiltinModules.md#intrinsic-dependencies) cannot be replaced.

### Resolution and conflicts

1. Establish the direct selections and their active declarations together. Reject a builtin target, self-replacement, a replacement cycle or different active providers for the same target. Reject a chain in which an active provider is itself replaced.
2. Resolve every dependency on a replaced identity to its provider **before** expanding the target's dependencies. Apply the same decision to direct and transitive requests, requests in other packages, re-exports and dependency aliases. Use the provider's own dependencies. Exclude the displaced package's sources, native contributions, initializers and cached results. Drop dependencies reachable only through it. A dependency of the provider on its target that resolves back to the provider itself is an error.
3. Preserve each context's ordinary and alias-only exposure. An alias for the target reaches the replacement. Another stable branch remains a distinct package. Reaching the provider by several routes grants no extra visibility, extension permission or intrinsic authority. Check for conflicts in the resulting graph before [module lookup](#selecting-a-module). Reject competing eligible providers of the same logical module, including a project file competing with a bundled file. A package cannot take over a builtin module path. Distinct modules may share a namespace.
4. Check each use against the selected declarations and their interpretations. A manifest claim supplies no proof of type, API, behavior or layout compatibility. A requested target module missing in the replacement is an error there. Never fill a gap from the displaced package or retry it after a read, checking or linkage failure.

For example, if B replaces A and C replaces B, selecting both providers directly is an error. To replace both, C declares both targets and the project selects C without activating B. If C declares only B, selecting C alone leaves A unaffected.

Successful explicit replacement emits **no shadowing warning**. Implicit package shadowing is an error. Report the conflicting identities and the target or module path, with the routes making the candidates eligible. A transitive-only claim cannot settle a conflict. Identify that cause when it applies. Manifest order, dependency depth, download order, installed copies and cache hits give no priority. [Examples and rationale](../design/CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports)

### Bundled package identities

Each key below names a separate replaceable default. Keys are stable, case-sensitive text. The shared repository or toolchain shipping the defaults supplies no common package identity. The listed paths describe the standard distribution. A directory prefix does not reserve a namespace, and an ordinary source module belongs to just one package. A replacement may supply several packages' public paths under its own identity.

| Package key | Standard contribution |
| --- | --- |
| `bytes` | [Bytes, offsets and lengths](libraries/Bytes.md) |
| `ASCII` | [ASCII names](libraries/String.md#byte-oriented-ascii-names) |
| `string` | [Builder, output, rendering and collectors](libraries/String.md#building-and-rendering) |
| `uuid` | [UUID publication, parsing, generation, formatting and ordinary implementations](libraries/UUID.md#public-module) |
| `ordering` | [Comparison library](libraries/Ordering.md), including publication of the common comparison vocabulary |
| `monad` | [Operation contracts and ordinary composition](libraries/Monad.md) |
| `pcl` | [Parser library](libraries/Parser.md) including its entry and constituent modules |
| `os/path`, `os/file` | [Path operations](libraries/Paths.md) and file I/O respectively, each with its own providers |
| `containers/interfaces` | [Shared interfaces](libraries/Collections.md#public-modules) and publication of builtin `Iterable` |
| `containers/vector`, `containers/deque`, `containers/dict`, `containers/hash_set`, `containers/tree_map`, `containers/tree_set` | One package per [collection implementation](libraries/Collections.md#public-modules) |
| `containers/maybe` | The tagged optional |
| `containers/storage` | Shared ordinary backing, reuse and index helpers for implementations that select them |
| `containers` | Aggregate publications and free algorithms, including `fold` and `zip` |

Preserve the [defining identity](#declaration-identities) when publishing a builtin or another package's definition. In particular the aggregate and direct selections of `dict` reach the same selected definition. Use dependency selections across package boundaries. A source-relative path cannot select another package.

## Selecting a module

| Module operand | What it selects |
| --- | --- |
| `./` followed by a file ending in `.cod` | That file relative to the selecting source. |
| `./` followed by an extensionless namespace | Its `__modu__.cod` relative to the selecting source. |
| Logical path ending in `.cod`, including a bare filename | The exact file among eligible providers after package replacement. |
| Extensionless logical path | The namespace’s `__modu__.cod` under the same resolution rules. |
| Module path qualified by a dependency alias | The specified module within that one resolved package. |
| Catalog resource such as `std:exceptions` | The published intrinsic declarations. |
| Leading `../` or an absolute host path | Ineligible as an implicit source-relative or host-file dependency. |

Classify the written path before normalizing it. A leading `./` requests lookup relative to the selecting source within its package. A miss there is an error. For unqualified logical paths consider the roots exposed for ordinary lookup in the selecting context, including the project and eligible bundled packages, after [package replacement](#package-replacement). Require a unique resolved source. Report a missing path or competing definitions. A read or checking error in the chosen source propagates. Two paths to the same resolved source share its declarations and initialize it once.

### Public selectors

| Selector | Entries brought into scope |
| --- | --- |
| Omitted | The publisher’s default entries. A module without defaults requires an explicit selection. |
| Module `{..}` | Every explicitly published entry, including named re-exports. |
| Named selection or group | The specified public entries under their selected spellings, including the public members carried by a selected type. |
| Type selection with a member list or `{..}` | The named members or all members of the selected type. |
| [Method family selection](#selecting-method-families) on an abstract type or knowhow | The type or head together with the requested method families, each in its own call form. |

In a module or member wildcard, require the complete [dot token](Source.md#dot-tokens) `..`. Neither `..=` nor `...` can supply it.

The [comma rule](Source.md#comma-separated-lists) applies independently to an enumerated group and each member list. For example, `using "ASCII" { ASCII { LF, HASH, }, }` selects the type and two members.

`using` retains the source interpretation. `import` selects the receiving interpretation with extension permission for the explicitly selected family. A body `mixin` requires a body and obeys its destination rules. After default or complete expansion the written verb still governs the interpretation of each entry. Preserve which families the client named explicitly for [symbolic procedure extension](#publishing-a-symbol-and-its-family). In a selector, `var @name` requests a symbolic variable and `proc @name` a symbolic procedure family. A kind or identity conflict is an error. `symbol from` selects the symbol identity.

Use `var @name` to select a published symbolic variable, including a bits value, a reference, a pointer, a lexical record or a function-valued symbol. A standalone `export var @name` publishes that existing variable. Preserve its storage mode, access and owner requirements. Use `proc @name` to select a published procedure family together with its typed symbol. These selectors can name individual entries from a grouped declaration.

A parent’s `__modu__.cod` can select private definitions through explicit relative paths and
publish chosen names. An exported alias preserves the defining identity. Check every [ordinary name](Source.md#reserved-words) in a selector, including each member, local alias and published spelling. Reject `using "ASCII" ASCII as val` at `val` and `using "billing" price as by` at `by`. Renaming a reserved source name at the receiving end cannot repair its declaration. Quoted module paths, symbol tokens and explicit operator names keep their own syntax.

### Publishing a symbol and its family

A [procedure declaration under a symbol name](Calls.md#declaring-a-symbol-by-kind-or-by-type) establishes two identities. S is the UUID of the typed symbol with its full handler contract. F is the [UUID derived from S](#stable-uuid-derivation) for its named lexical procedure family. Both exist even when F has no methods. Publication controls which entries clients may select.

| Publication of a free name | Public entries |
| --- | --- |
| `export symbol @quote` | The existing S alone. |
| `export proc @quote` | The existing S and F. Require access to the family. |
| `export symbol @quote:proc(n:UInt64) -> UInt64` | S alone. F remains local unless published separately. |
| `export proc @quote(n:UInt64) -> UInt64` | S and F, including an empty F. |
| `export proc @quote(n:UInt64) -> UInt64 { return n * 2 }` | S and F with the contributed method. |

The two [bodyless signatures](Source.md#reading-a-symbol-declaration) produce the same defining keys at the same site. Publishing S more than once adds no identity. A symbol-only publication never removes a separate publication of F. For a symbol without a named lexical family, `export symbol @name` publishes its identity and contract. An attached export on a single variable declaration publishes that variable. In a [declaring cap](#selecting-cap-members), the type-led signature likewise publishes S alone and the kind-led signature publishes S and F.

* `symbol from "./tariff.cod" @quote` selects S under either public interface. The client may install a compatible local handler with a body. With a suitable binding, it may [invoke the handler](Calls.md#procedure-call-forms) through `behave` or `perform`. It confers no lexical access to F. In particular it cannot supply a direct `@quote(7)` call, the family for `effect proc @quote`, permission to add methods, or an [entry default](#entry-and-lifetime).
* `using "./tariff.cod" proc @quote` requires public F and selects S and F in the source interpretation. `import "./tariff.cod" proc @quote` also requires public F and admits the family to the receiving interpretation with extension permission. An empty published family admits its first method through that import. An existing selection of the same S is compatible. Reject a conflicting identity under the selected spelling.
* Apply the same limits to default selections and `{..}`. Expand only the entries actually published. A default requesting an unpublished family fails. An alias or re-export preserves the selected identity, contract and access. A module with both entries may re-export S alone. An identity-only alias such as `symbol from "./tariff.cod" @quote as @price` can be published with `export symbol @price`. One with only S cannot re-export F. Inclusion by `using` in a cap preserves the original symbol's identity and visibility and grants no additional family access.

To extend a symbolic procedure family from another module, require an `import` that explicitly names the published family. A named item in a group qualifies, including a renamed item. For a free name write `import "./tariff.cod" proc @quote`. For a cap member use the [named member selector](#selecting-cap-members). A wildcard or default can bring F into scope for use, but expansion alone never grants this permission. Check it at the spelling used for the contribution. A separate explicit import can supply it.

See [the private tariff and the empty vocabulary](../design/ModuleWorlds.md#selecting-a-symbolic-procedure-family).

### Selecting method families

In a selection, an [abstract type](Storage.md#nominal-declarations-and-construction) or [knowhow head](Calls.md#knowhow-constraints-and-free-operations) can qualify a method list. Select the qualifier and the named families together. Use one or more comma-separated names, with an optional trailing comma, or `{..}` alone for all eligible families. Use the ordinary parenthesized spelling of a named operator, as in `Eq { (==) }`. A selector names a family as a whole. It cannot name an overload, an implementation for particular type arguments or one method body.

| Form | Meaning |
| --- | --- |
| `export CrossComparable { cross_cmp }` | Publish the locally bound head and its associated operation family. Existing declaration prefixes still apply independently. |
| `default { Utf8StreamOut { writeUtf8 }, CrossComparable {..} }` | Select the public type and named member, the public head and all its publicly selectable operations by default. |
| `using "string" Utf8StreamOut { writeUtf8 }` | Use the published type view and check that it supplies the named family. Retain the source interpretation. |
| `import "./text_order.cod" CrossComparable { cross_cmp }` | Import both entries with the permissions of an explicit import of each. |
| `export import "./text_order.cod" CrossComparable {..}` | Import and publish that selection in the receiving interpretation. |
| `export from "./text_order.cod" CrossComparable { cross_cmp }` | Publish that source selection directly. Introduce no local binding or extension permission. |

The same forms apply to either qualifier, including a nested selection in a group. Resolve the qualifier first. For a local `export`, use its associated families eligible for publication there. At a source boundary and in a default group, use the corresponding public table and its public spellings. An exported head can describe a requirement whose operation name was never published. Omit such a name from a public wildcard and reject a request for it by name. An unrelated public homonym cannot fill that slot. A wildcard selects only entries of the qualifier. Module `{..}` still ranges over the module.

* **Abstract type.** Check the public named instance and type-qualified families carried by its view, including inherited members. Selecting a name retains the corresponding families with their original call forms. Keep all behavior already carried by the type. A list cannot hide another required member, turn a bodyless requirement into a definition or create a bare free function. Renaming the type changes its qualifier spelling. Selecting a family leaves the declared member names intact. [Named instance calls](Calls.md#named-instance-calls) · [Type-qualified calls](Calls.md#type-qualified-methods)
* **Knowhow.** Use the [canonical operation family](Calls.md#knowhow-operation-identity-and-calls) under its declaring head or the original identity of an explicitly shared family. Bind selected short names for bare calls. A client can write `CrossComparable { cross_cmp as compare_text }`. Importing a head and importing an operation grant [different permissions](#selecting-knowhow-implementations).

Preserve [family identity](#visibility-and-family-identity) and the verb's ordinary permissions through expansion. A repeated path to the same family in an equivalent interpretation contributes once. Distinct declarations keep their identities. Apply ordinary collision rules to the names actually bound. Report a missing, inaccessible or unrelated member at its selector, identify the qualifier and show the canonical origin alongside a renamed spelling. Continue checking independent entries and calls. [Two clients and a façade](../design/ModuleWorlds.md#selecting-a-writer-and-a-comparison)

### Publication prefixes and module defaults

On a definition with one publishable name, `export` has the effect of the corresponding standalone publication. For a [symbol](#publishing-a-symbol-and-its-family), match the written head. The combined prefix `default export` also selects exactly those entries by default. For example, `default export symbol @quote:proc(n:UInt64) -> UInt64` adds S alone to the defaults, even if a separate `export proc @quote` publishes F. A client of the default selection still needs a family selection for a lexical call.
Both prefixes precede the complete `functor` or `M::functor` head and the leading `const` of a
[short readonly instance head](Calls.md#short-and-explicit-instance-receivers).
A mark on a method applies to its published family.
Repeated marks for the same entry are idempotent. A plain definition adds no publication mark.
The [knowhow rules](#selecting-knowhow-implementations) apply these choices separately to the
head and to each operation family.

Resolve a `default { ... }` group against the module's complete public table. It can precede
the definitions or re-exports it names. Use their public spellings. An unknown or private
entry is an error. A group alone cannot publish a name. Take the union of all groups and
`default export` marks. For example, the [`ordering` module](libraries/Ordering.md#public-module)
lists `Ordering {..}` using the re-exported enum. A caller receives the type once
and also receives its three members. An empty `default {}` contributes no entries. If the union
is empty, callers must write a selector.

A [module doclet](Source.md#module-and-definition-doclets) can precede the initial group.
The [guide's placement rule](../docs/IdiomaticsGuideline.md#publication-and-module-documentation)
does not restrict other legal positions for exports or default groups.

Read `export data default {}` as one declaration of a public empty product
named `default`, even when a binding named `data` is in scope. The declaration
adds no default entry. To publish the binding named `data` and then write
an empty defaults group, use `export data; default {}`. Whitespace, line
breaks and comments between tokens preserve this distinction.
[Example with a renamed selection](../design/ModuleWorlds.md#public-definitions-and-grouped-selections)

### Selecting user-defined infix operators

To use another module’s user-defined operator in infix notation, the consumer must write a `using` or `import` whose expanded selection includes that operator. A named selection, a published default or an all-public selection can supply it. For example, if `digits` publishes `(<+>)` in `default { (<+>) }`, then `using "digits"` brings `<+>` into infix scope. Selecting only a type leaves `<+>` unavailable in infix notation. Report the unavailable operator at its complete token span.

Independent operator declarations in different modules have distinct identities. Either selection verb can rename an operator. Both the original operator spelling and a symbolic alias must each be one complete [symbolic token](Source.md#symbolic-tokens-and-operations). Neither can contain ASCII dot. A selected symbolic alias carries the family’s declared fixity, including through a re-export. Reject an explicit selection that would bind two distinct operator identities to one local spelling, even if the spelling is unused, the fixities agree or the method signatures are disjoint. Identify both origins. Selecting the operators under distinct local spellings admits both. The ordinary rule for repeated paths to the same identity with an equivalent interpretation applies. [Visibility and family identity](#visibility-and-family-identity) · [Infix grouping](Source.md#user-defined-infix-fixity)

Selecting `cod/operators` makes only the selected entries available, including the `Eq` head when requested. Its documentation comments reserve no names in the consumer. Select `($)`, `(\)` or a mapping family from `monad` or an explicit re-export. Each carries its defining fixity. [Standard vocabulary](Source.md#standard-operator-vocabulary)

## Entry and lifetime

The project directory and each immediate dependency directory under `.cod/packages/` are package roots in the bootstrap layout. A command selects one namespace’s `__main__.cod`. Reusable declarations belong in an ordinary module or a namespace’s `__modu__.cod`. Selecting or re-exporting an entry as a library is an error. A package can provide several commands, a library alone, or both. [Project layout](#project-roots-and-entry-files)

The selected entry and its incorporated dependencies start in this order.

1. Populate the static namespaces of each module world with identities, types, signatures, methods and public-name relationships. A global’s name is available wherever the ordinary visibility rules admit it, even before its value is ready. Check readiness separately before reading the value.
2. Make host facilities available before any CoD initializer. Against fresh default TLS, install eligible symbolic procedure families selected by the entry’s `using` or `import`. Selecting only the typed symbol, even through a default or wildcard, supplies no family for this step. A family must implement the symbol’s contract and be able to capture all outstanding incoming bindings. An empty family or unavailable capture leaves the existing binding in place. A later installation of a missing input does not retry startup selection.
3. Execute a ready ordering of the dependency prefixes and all explicit `postpon` blocks, including the entry’s. Each dependency’s ordinary prefix precedes its own blocks, which keep their written order. A ready block of another module may run between them.
4. Execute the selected entry’s ordinary top-level body after successful initialization. A procedure named `main` runs when called.

On normal shutdown, drain registered module defers in reverse registration order across modules. [Host termination operations](BuiltinModules.md#host-modules)

## Project roots and entry files

The project directory is the source and namespace root. Stage bootstrap dependencies, including transitives, as immediate directories under `.cod/packages/`. The directory label is outside the dependency's logical name. An empty `.cod/packages/` marks a project with no staged dependencies. Starting at the original entry file, find the nearest enclosing project with this marker. The seed’s explicit `--project DIR` selects that root, using only its own sources if it has no dependency directory. All edges in the invocation use one resolved root set. Staging all transitive dependencies at the same directory depth does not confer direct selection. Outside a marked project a source entry can still use relative imports and the active toolchain library.

| Selected namespace file | Role |
| --- | --- |
| `__main__.cod` | Entry of the selected command namespace, including a project-root command. Its ordinary executable prefix runs after initialization. |
| `__modu__.cod` | Public interface of that namespace. A command can coexist with that reusable interface. Extensionless library selection resolves this file. |
| An explicitly named `.cod` file | Ordinary file module. A relative selection by the parent interface can reach its private definitions for deliberate publication. |

### Parser-combinator library namespace

The bundled parser-combinator library is known as *pcl.cod*. Its public CoD namespace is `pcl`, with an entry at `pcl/__modu__.cod` and constituent modules under `pcl/`. The entry explicitly publishes the declarations clients may select. Library clients use the namespace or a published child module. The project name `pcl.cod` in prose denotes the library as a whole. See the [parser API and child-module migration](libraries/Parser.md). [Packaged parser and stored-rule workload](../design/ParserCombinatorLibSupport.md#packaged-production-parser)

## Declaration identities

**A module has no identity.** Its module world determines which declarations and interpretations are available. Do not assign a module UUID or use a filename, visit number or namespace as an identity. A filename participates in deriving a declaration UUID at the definition.

Give each independently declared entity its own identity. The compiler represents each such identity by an opaque [UUID](libraries/UUID.md). This applies to nominal types and type families, knowhow heads, method families, individual method definitions, caps, symbols and globals, including their builtin counterparts. The ID belongs to the entity. A declaration that contributes to an existing family retains that family’s UUID for the contribution and has a separate identity for any new method it defines.

Derive the UUID once from the [defining key](#stable-uuid-derivation). Resolve a spelling in its scope to find that identity. **Never derive an identity from export or import spellings, aliases or qualification at a use.** A public name can be absent, and the same entity can have many names. Show the written spelling and the canonical qualified origin in diagnostics for aliases. An opaque UUID alone cannot explain a failed selection.

* Compare concrete nominal types solely by their type UUIDs. Neither a use-site spelling nor a package, filename, position or layout supplies an additional equality test.
* Carry the defining UUID through publication, selection, renaming, re-export and use in another module world. All paths to one definition must agree. Separate declarations introducing distinct entities have distinct UUIDs even when their text is identical. Reject inconsistent identity records before combining them.
* Keep the selected interpretation and permissions alongside the identity. Two views of one family can expose different implementations. A repeated path through an equivalent interpretation contributes once. Identity alone grants no access, evidence or extension permission.
* Preserve the existing equality rules for [member types](Storage.md#values-and-member-types), structural types and binder correspondence. A fresh local spelling or a repeated type application cannot create a new nominal type. A dynamic installation changes the active binding of a [symbol](Calls.md#symbol-declarations-and-installations) while retaining its identity.

The compiler may use compact local references to UUID records. A local index has meaning only in its own table. A receiving compiler must recover the defining identity when combining separately produced inputs. Keep the [defining package and filename](#git-package-identity-and-local-worktree-dependencies) intact. The language requires no UUID literal, extra field in a value or runtime lookup per call. [Examples and implementation choices](../design/ModuleWorlds.md#carrying-declaration-identities)

Recording a UUID creates no path to the declaration in another [module world](../docs/Glossary.md#module-world-and-tls-world). Resolve each use through the bindings and [views available in that world](#visibility-and-family-identity). The same UUID can participate in different interpretations. [One type and two prices](../design/ModuleWorlds.md#global-registration-anti-pattern)

### Stable UUID derivation

The fixed CoD namespace UUID is `2dc9d982-6c87-4666-9b48-170605f0bf3f`. Every producer uses that same constant. The notation `D(parent, fields…)` describes the following compiler operation and adds no source syntax or public generator.

1. Encode the parent as its 16 [canonical octets](libraries/UUID.md#text-and-word-order). Append `K(fields…)`. K concatenates the fields in order, prefixing **each** with its unsigned 32-bit big-endian byte length. Encode text as exact UTF-8, UUIDs as their 16 octets and nested K results as bytes. Include no padding, terminator or field count. Reject a field whose length cannot be represented.
2. Compute SHA-256 over those bytes and take the first 16 octets. Number octets from zero. Set the high four bits of octet 6 to `1000` and the high two bits of octet 8 to `10`. Preserve all other bits. This is the [RFC 9562 UUIDv8 construction with SHA-256](https://www.rfc-editor.org/rfc/rfc9562.html#appendix-B.2).

Use exactly the tags and field order below. P denotes the package UUID, S the UUID of the immediately enclosing declaration and F the original method family UUID. For a top-level declaration, include the original package-relative filename directly as a text field. Do not derive an intermediate UUID for the file.

| Entity | Derivation |
| --- | --- |
| Git package | `D(CoD, "package", repositoryURL, stableBranch)` |
| Builtin catalog | `D(CoD, "catalog", "builtin")` in place of P |
| Bundled package | `D(CoD, "bundled-package", key)` with the exact [bundled package key](#bundled-package-identities) |
| Top-level nominal type or type family, including a region type | `D(P, "type", filename, name)` |
| Top-level knowhow head, cap, symbol or global | `D(P, kind, filename, name)` with `"knowhow"`, `"cap"`, `"symbol"` or `"global"` respectively |
| Top-level named method family, including an operator | `D(P, "family", filename, name)` |
| New named declaration under S | `D(S, kind, name)` with the same kind tag as above |
| Lexical procedure family named by a symbol with UUID S | `D(S, "family")` |
| Declared constructor family | `D(S, "constructor", name)` under the constructed type, with the type name for its ordinary constructor. A [derived constructor](Calls.md#methods-of-a-nominal-brand) retains the defining family. |
| Individual method definition | `D(P, "method", filename, F, context, inputs)` using the [contributing definition’s package and file](#method-definition-keys) |

Use the bundled derivation for a distributed default even if the distribution was built from a Git checkout. For a community replacement use the actual provider’s package UUID. A Git provider replacing two packages still has one Git identity. Its own definitions have that origin. Re-exporting an existing declaration retains the original key. Replacing a package changes neither the identity rules for type checking nor the independent [compatibility checks](#compatibility-checksums).

**Migration from v0.10.0.** The [former common bundled catalog](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#stable-uuid-derivation) cannot stand in for a bundled package key. Regenerate artifacts that depend on superseded keys, changed routes or displaced inputs, including dependent results whose own source is unchanged. Recheck stored identities and layouts before reuse. An old nominal tag cannot silently acquire the new meaning. The Git and builtin catalog derivations are unchanged.

Use the file containing the original defining declaration. The first file a compiler happens to visit has no priority. For source files, `filename` is the logical path from the root of the defining package, with `/` separators, no leading `./` or redundant components, and the full filename including `.cod`. Keep directory names. For example, `sales/Row.cod` and `stock/Row.cod` are distinct. A namespace entry and a direct selection of its `__modu__.cod` use the same filename. Exclude checkout paths, dependency aliases and selection spellings. For a catalog resource use its canonical catalog name.

Keep the [exact scalar sequence](Source.md#unicode-names-and-operator-characters) of each original name. Use the identifier without the symbol marker or the operator token without grouping parentheses. The call operator uses `()`. The three [indexing operations](libraries/Collections.md#bounds-and-indexed-destinations) use `[]`, `[]<-` and `[]=`.

Resolve the declaring scope before deriving a member ID. A fresh operation of a knowhow belongs to the head. A direct cap member belongs to the cap. A type-owned method family belongs to its declaring type. An explicit reference, inclusion, inherited path, extension or implementation of an existing family retains its UUID. An application retains the defining family and its actual arguments under the existing member equality rules.

**Symbol-named family.** For a [procedure symbol](Calls.md#declaring-a-symbol-by-kind-or-by-type), derive S first, including the declaring cap when applicable. Its one named lexical family has the special key `D(S, "family")` even while empty. This rule takes precedence over the ordinary named family rules. The only field after S is the text `family`. Both declaration forms give the same S and F. An inherited symbol keeps the original S. A method contributed in another file uses F and the contributing file in its own [definition key](#method-definition-keys). [Worked example](../design/ModuleWorlds.md#selecting-a-symbolic-procedure-family)

The key identifies no anonymous family introduced by a body-bearing installation. A function-valued variable symbol or a synchronous `here` symbol introduces no lexical procedure family by this rule. Knowing S or computing F grants no access to the family. Selecting only the symbol with `symbol from` gives the typed identity. Apply the [selector](#public-selectors) and extension rules independently.

**Continuity.** A change of defining package, original package-relative filename, enclosing declaration, kind or original name changes the corresponding key. Relocating a checkout, editing a body, reordering declarations or changing a selection spelling preserves the key. Removing a declaration and later recreating its key reuses the UUID. A name retained only as a re-export cannot preserve the former identity of a moved definition. Reuse requires [separate compatibility checks](#compatibility-checksums).

Reject duplicate declarations under the ordinary rules. Reject different keys with the same UUID when detected. Never resolve a conflict by declaration order, random generation or renumbering. A tool with only loose source files and no package identity can use graph-local references for that compilation. It cannot claim stable package IDs or publish them for later use. The virtual [`adhoc` location marker](BuiltinModules.md#source-locations) cannot supply P for a declaration key. [Worked derivations](../design/ModuleWorlds.md#rebuilding-the-parcel-module)

### Method definition keys

Use the original family UUID even for a method contributed under an alias. The file defining the method supplies P and `filename`. A method in another file can contribute to F without changing F. The remaining two fields describe the definition under the language’s existing overload distinctions.

* **Context.** Use `K("free")` for a free definition. For a method in an implementation block use `K("implementation", headUUID, arguments…)` with the block’s declared head argument patterns. For a type-owned definition use `K("receiver", receiverPattern)`. Retain the receiver’s mode and access where applicable.
* **Inputs.** Use `K(parameter₁, …, parameterₙ)` in declaration order. Use the declared formal patterns before instantiation. Preserve distinctions in type, mode, owner relationships and other constraints that distinguish legal overloads. Resolve named entities to defining UUIDs. Number corresponding bound roles by first occurrence within their binding scope, starting at zero, using decimal ASCII without leading zeros. Preserve binder kind, nesting and repeated uses. Use the same representation for equivalent [input owner equalities](Calls.md#specificity-of-input-owner-equalities).

For a nominal type without type arguments, encode a bits value parameter as `K("val", typeUUID)` and a required readonly reference with a bound owner as `K("const-ref", typeUUID, ownerNumber)`. An empty parameter list uses `K()`, the empty byte sequence. For more complex patterns the producing and consuming tools must agree on a canonical encoding of the resolved distinctions, including the arguments of applied types, component order and binding scopes. A tool without such an agreement must diagnose unsupported interchange. Never fall back to source text, a declaration offset or a local table index.

Do not key on parameter variable names, choice of binder spelling, the set of other overloads, a caller’s actuals or a method body. Adding another overload preserves existing IDs. These keys cannot make a duplicate legal, rank candidates or confer implementation permission. Verify any additional contract facts needed by a consumer separately.

### Compatibility of symbolic procedure keys

When reading an earlier interface, check the named family key and every dependent method key. Rebuild incompatible interfaces and results that relied on them. This rule preserves the symbol UUID, package UUID and ordinary named family keys. Agreement on S alone cannot establish agreement on F or on the handler contract.

### Compatibility with v0.8.2

The [previous derivation](https://github.com/e-wrks/cod-lang/blob/v0.8.2/spec/Modules.md#stable-uuid-derivation) used an intermediate UUID. Package UUIDs stay the same. Top-level declaration UUIDs and keys that depend on them change. Rebuild affected interfaces. Reject mismatched identities even when layouts agree. For persisted data that uses earlier UUIDs, use a compatible reader or [migrate the data](Regions.md#migrating-a-dbmr-between-stable-branches) before relying on the new keys.

### Compatibility checksums

Where an independently produced artifact relies on a property beyond identity, carry a separate checksum for that property alongside the relevant identity in its metadata. In particular, a consumer relying on a concrete `data` layout must [verify its layout checksum](Regions.md#layout-checksums) before using that representation. A UUID answers which declaration a record describes. The checksum covers the representation or contract the consumer expects. Changes to those facts need not change the declaration UUID.

The producer and consumer must agree on the property, descriptor version and canonical encoding. Reject a missing required checksum, unknown encoding or mismatch before relying on the property. A match does not grant permissions, establish unrelated guarantees or replace ordinary validation. No checksum is required in each instance or on each local call.

### Method identities in error reports

When a compiler error or a runtime error tied to a source use identifies a method family or an individual method definition, report all three together, even when the two spellings coincide.

| Information | Required content |
| --- | --- |
| Use | The module namespace containing the use and the name as written there, including local aliases and qualifiers. |
| Definition | The original defining module namespace and the spelling at that declaration, including any alias used there and the declaring head or type where applicable. |
| UUID | The identified entity’s full UUID in [canonical text](libraries/UUID.md#text-and-word-order). Distinguish a family UUID from a method definition UUID. |

Preserve both endpoints across renaming and re-export. If a call in a generic helper fails when another module instantiates it, retain the helper’s use alongside the instantiating call site. Diagnostic qualification is display notation. It grants no source-level access.

If only the family is known, report its declaration and UUID. For a particular method, report the definition and its own UUID, even when another module introduced the family. Attribute each identified alternative separately in a conflict. If lookup resolves no identity, locate the failed spelling without inventing a definition or UUID. [Parcel example](../design/ModuleWorlds.md#identifying-a-method-in-an-error)

## Visibility and family identity

Assign a [family UUID](#declaration-identities) to every method family, including free functions and procedures, operators, knowhow operations, and type-owned families such as constructors, call operators and indexing operations. Group overloads and authorized extensions under that ID. Preserve the identity of each contributing definition separately. Determine the family before checking overload applicability or ranking. An identical signature on an unrelated family supplies no candidate.

A type carries its public named OO member families, call operators, constructors and applicable indexing families. Views of the same type merge permitted contributions by identity. Selecting a symbol retains its declared type and that type’s public member behavior.

For a named instance family `T.m`, resolve the receiver type and look up the member in its view. Compare the resulting family UUIDs across aliases and re-exports. Inheriting a declaration along several paths preserves one family. Independent declarations of `A.m` and `B.m` on distinct abstract types introduce distinct families, even with identical signatures. Methods declared on D under that name contribute to `D.m` across all permitted extensions in the selected view. A [call through either abstraction](Calls.md#named-instance-calls) can use that same concrete family.

A public type view may carry its standard conformance and associated member implementation, including through an explicit re-export from an adapter. The author of a foreign-type extension imports the type with the necessary permission; a consumer can select the published view with `using`. Ordinary selection of that view admits its members and declared relations without activating them. Equivalent contributions merge by identity. Conflicting methods for the same signature in selected views use the ordinary conflict diagnostic even if the type has two local aliases. An unrelated unselected adapter contributes nothing to the world. [Public path exception renderer](libraries/Paths.md#standard-path-diagnostic)

Selecting a [`functor` type](Calls.md#owned-callables) carries its direct invocation and its receiver contract together. Renaming or re-exporting the type preserves both, including the defining cap identity. A direct call uses the declared signature. This selection adds no free family or permission to extend one. Apply ordinary name conflicts to an unrelated declaration of the same spelling. An independently written receiver method cannot supply a direct entry for the type.

A free callable has its own name binding. For a bare call or a reference to the family by name, use a local binding or a written `using` or `import` whose expanded selection includes the family at that spelling. Named selections, groups, publisher defaults and module `{..}` all qualify. Selecting a type or symbol alone introduces no bare free callable names, even for a factory returning the type. A rename selects the whole family at the local spelling. Only an eligible `import` of the family grants permission to extend it. A [named dotted call](Calls.md#named-dotted-calls) can discover a public free family through its receiver.

`export import` publishes the selected entries under their public aliases. Re-exporting a type publishes its type-owned behavior. A façade offering a free family by name must explicitly publish that family, and can include it in its defaults. Private helpers remain available to the bodies defined in their own module.

For names admitted to ordinary source fallback, explicit local declarations and selections precede fallback. Within a visited source view, a published alias wins at that spelling. An unexported local binding blocks deeper fallback along that path. Peer selections have equal priority. Collapse repeated paths only for the same identity and equivalent interpretation. If candidates of equal or indeterminate priority compete, require explicit selection. A wrong kind on the winning binding is an error. An anonymous or named procedure installation affects active TLS for its scope. Publishing a family or symbol creates no dynamic installation.

Publishing a local type binding carries its completed abstract parent list with its public [type-qualified methods](Calls.md#type-qualified-methods). A downstream selection receives this list as one input. A [publication-only re-export](../design/ModuleWorlds.md#publication-only-re-export) forwards the chosen source view without adding to the forwarding module’s local list. Renaming the type changes the qualifier spelling. A bare free call still requires its own binding.

For a [hash collection](libraries/Collections.md#selecting-key-operations), `using "./bin.cod" { AsciiBinCode, Eq }` selects the key's public view with its hash member and the enriched equality head for construction. A consumer of an existing dictionary uses its established operations even without those selections. A client that also compares the codes directly can select `(==)` separately.

### Brand visibility

For a [nominal brand](Storage.md#nominal-and-opaque-brands) `type B =: T`, derive from the behavior available on T in the selected interpretation. A visible `T <: A` gives `B <: A` with the same abstract parent identity and applied arguments. Preserve the backing view's parent order when combining contributions to B. T itself does not enter B's parent list. Use the ordinary rules for aliases, re-exports, extension authority and competing contributions. Repeated paths to the same derivation coalesce.

For a [bits product backing](Storage.md#nominal-brands-of-bits-products), the public view of B carries T's public fields, constructors and product patterns. Keep private members private. Extending B confers no right to extend T.

Publishing B carries its derived public conformances and members. A consumer can select that view of B without separately naming T. Additional behavior on T must be visible for the corresponding use in the receiving world. A standard constraint that carries a builtin implementation can supply its derived implementation for B at that demand. For example, selecting `str` suffices for rendering a nominal String brand. Selecting a constrained hash helper alone supplies no direct `.hash()` member for either type. An unselected adapter contributes nothing.

Derivation introduces no free name. A [knowhow operation](#selecting-knowhow-implementations) follows the visibility of its own family at a bare call. Other free methods on T supply no derived overloads, even when a dotted call could find them on T. For example, the standard `Eq[String]` can supply `Eq[B]` through that head. Selecting B alone does not select the key author's override. For the case-folded key, select the enriched `Eq` head at construction and its `(==)` operation separately for a direct call. [Derived signatures](Calls.md#methods-of-a-nominal-brand)

### A type in the receiving module world

The receiving [module world](../docs/Glossary.md#module-world-and-tls-world) keeps one effective definition per type identity. All aliases of that identity see the same local contributions. Extending an imported type or callable family leaves its source publication and independent importers unchanged. [Example and implementation options](../design/ModuleWorlds.md#extending-a-type-in-the-receiving-world)

Both `using` and `import` contribute the selected type view’s published abstract parent list. Combining those lists is ordinary selection. Declaring a new conformance such as `data Parcel <: Handling;` extends the type. For a foreign type that declaration requires `import` permission on the type it names. A `using` alias alone grants no such permission. The type’s defining module can add its own conformances directly.

Form one final list of direct abstract parents per type in this world before [C3 linearization](Calls.md#c3-for-type-qualified-calls).

1. Take the defining head’s written list for a local type, the published list from each selected view, and a singleton list for each additional local conformance. Use canonical parent identities, including applied type arguments. An explicit duplicate within one declared list is an error. Repeated paths across lists give the same parent one position.
2. Preserve the relative order within every input list. Among the direct parents present, each strict subtype must precede its ancestors. Keep both identities in the list. These constraints apply even when the ancestor was selected first.
3. A remaining head is eligible if it occurs in no remaining tail and has no remaining strict subtype in the inputs. Choose the first eligible head in written selection or declaration order. Append it once and remove it from every list headed by that identity. Repeat until the lists are empty. If parents remain with no eligible head, report the contradictory orders at the composition and identify the contributing sites.

For independent parents, the inputs `[A, B]` then `[A, C]` yield `[A, B, C]`. Reversing the selections yields `[A, C, B]`. The inputs `[A, B]` then `[C, A]` require `[C, A, B]`. The pair `[A, B]` and `[B, A]` is inconsistent.

Given `Handling <: BaseRate`, separate inputs `[BaseRate]` and `[Handling]` yield `[Handling, BaseRate]` in either order. A single written list `[BaseRate, Handling]` contradicts the subtype constraint and must be rejected.

Written order breaks ties only while forming this list. Module load order and interface storage order have no effect. The ordinary rules for name lookup, method families and overload resolution still apply.

<a id="cap-identity-in-the-action-experiment"></a>

#### Cap identity across modules

Publish and import a [cap declaration](Calls.md#cap-declarations-and-parameters) under the ordinary name and identity rules. Renaming a cap or re-exporting it preserves the identity and its ceiling. Resolve symbols in that ceiling by their defining identities. Two equally spelled declarations from different origins can denote distinct caps or symbols. Preserve the spelling at the use and the canonical fully qualified name in alias diagnostics.

A cap can participate in several knowhow applications. Select the evidence for each demand in the receiving module interpretation. Aliases of the same implementation coalesce. A different installation cannot choose an implementation or alter the ceiling. Carry genuinely different permitted interpretations into the fused world. Publishing evidence does not make an otherwise hidden operation visible.

#### Selecting cap members

**[Cap visibility](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7874481085).** A [cap](Calls.md#cap-declarations-and-parameters) carries two kinds of information across a module boundary.

| Information | What crosses the boundary |
| --- | --- |
| Incoming environment ceiling | Every required symbol's defining identity and contract, including private requirements. Preserve them through admission, invocation, forwarding and inheritance. A checked call can discharge a private requirement through the defining module's supplier. |
| Public member table | [Direct members marked `export`](Source.md#cap-declarations-and-binders) and public members contributed by `using` and `extends`. Only these names are available to a client through the cap. |

The defining module can qualify its private members. The outer `export cap` publishes the cap. Each inner `export` publishes through that cap without introducing a free name or publishing the cap itself. Apply the [symbol and family distinction](#publishing-a-symbol-and-its-family) to each direct procedure member.

| Declaration in `Billing` | Public through `Billing` |
| --- | --- |
| `proc @quote(n:UInt64) -> UInt64` | Neither entry. The symbol still belongs to the incoming ceiling. |
| `export symbol @quote:proc(n:UInt64) -> UInt64` | The typed symbol S with its full contract. |
| `export proc @quote(n:UInt64) -> UInt64` | S and the whole named lexical family F, including an empty family. |

All three alternatives at the same site have the same defining cap, S and [derived F](#stable-uuid-derivation). The incoming ceiling requires S in every case. It gives no permission to name S, select F or contribute a method.

```cod
# billing.cod
export cap Billing {
    export proc @quote(n:UInt64) -> UInt64,
}
```

| Client directive for this declaration | Access | May contribute the first method? |
| --- | --- | --- |
| `import "./billing.cod" Billing` | Qualified use through `Billing::@quote`. No short name. | No. |
| `using "./billing.cod" Billing { @quote }` | Also binds `@quote` with S and F in the source interpretation. | No. |
| `import "./billing.cod" Billing { @quote }` | Also binds `@quote` with S and F in the receiving interpretation. | Yes. The import explicitly selects F. |

Change only the inner declaration to the symbol-only form. Both named member selections still bind S. A client can install a local handler and invoke it with the required bindings. Neither selection supplies F for a lexical call, an [entry default](#entry-and-lifetime) or a method contribution. Reject a contribution at its definition even when F has no methods.

An inclusion with `using`, inheritance through `extends`, an alias and a re-export each preserve the defining identities and the publication limits of their path. A path carrying only S cannot expose F. A re-export of F carries the whole selected family. Each downstream contributor needs its own explicit import of F. A client cannot gain access to a private name by extending, renaming or re-exporting the cap.

Select the cap alone for qualified use. Select `BaseCap { @state }` to bind the cap and that public member under its short spelling. Select `SubCap {..}` for the cap and all its public members. A wildcard skips private entries. An explicit request for an inaccessible member fails at that use, including a qualified read, installation, inclusion or named selector. Apply the same visibility checks in `default`, `using`, `import` and re-export selections. A default group grants no visibility by itself.

Module `{..}` and cap `{..}` expand different public tables. With the example above, `import "./billing.cod" {..}` selects the public cap and `import "./billing.cod" Billing {..}` also binds its public members by their short names. Neither wildcard explicitly names a family. If the publisher writes `default { Billing { @quote } }`, omitting the selector brings in the published entries for use. In all three cases require a separate named family import before accepting a contribution. [First provider example](../design/ModuleWorlds.md#selecting-a-symbolic-procedure-family)

For member lookup, filter by visibility before comparing inherited, included and direct names. Preserve the original symbol kind, contract and identity through qualification, selection, aliasing and re-export. A private declaration cannot be exposed by naming it in a public selection. Two paths to the same entry are idempotent. Distinct identities under one requested spelling conflict. Diagnose the competing origins, and use an unambiguous qualification or rename at the selection boundary. Reject conflicting direct declarations. Preserve the written spelling and fully qualified defining identity in diagnostics.

Inside the cap body, `using` contributes to the capability. In the client, a module directive brings names into scope. Neither operation installs a symbol. Only `extends` contributes [inherited knowhow implementations](Calls.md#inheriting-knowhow-implementations-through-caps). A client declaration with the same spelling as a hidden requirement cannot discharge it. Diagnose a missing supply at the call with its defining identity, even when the caller cannot select the name. [Parser example](../design/ParserCombinatorLibSupport.md#keeping-the-current-session-private) · [Abstract parents](#a-type-in-the-receiving-module-world)

#### Method bodies in the action experiment

For the [split declaration trial](Storage.md#proposed-data-bodies-and-method-bodies), a concrete data body contributes no abstract parent list. Take the parent declarations from method bodies at their written positions with the same selection, precedence and [C3](Calls.md#c3-for-type-qualified-calls) rules. A repeated contribution for the same canonical parent adds methods without moving that parent or adding another occurrence. Keep original locations for diagnostics. The written order of independent parents can govern cooperative calls. It never resolves ambiguous knowhow evidence for an action.

Assemble all authorized contributions in the receiving type view before checking requirements. In particular, importing an enriched view through a second alias cannot create a second method. The ordinary distinction between `import` and `using` still controls extension permission. A method published with its type introduces no free callable. [Action contracts](Calls.md#capability-contracts-for-actions)

## Compile-time selection of ordinary statements

The production type-level option guard takes a parsed ordinary `CodeBlock`. In `'unless (opt "no-bounds-checks") {'` followed by ordinary statements and `'}'`, an absent option selects the statements. A selected block participates in ordinary checking in the receiving world. Parsing retains original locations even for an unselected block. Type-level juxtaposition associates to the left and single `$` application associates to the right. The bootstrap profile strips the quoted wrapper and checks the ordinary statements under both option settings. A library’s explicit logical bounds guard therefore still runs in that profile. [Bounds and indexed destinations](libraries/Collections.md#bounds-and-indexed-destinations)

A type-level product kind can declare a field of kind `Type` and a prefix projection. A mapping supplied by a particular family retains that family’s nominal identity through aliases. A declaration contributed through a body mixin belongs to the receiving module. Open design work includes the wider quoted-equation and parameterized-module syntax.

## Selecting knowhow implementations

For [bind and choice](libraries/Monad.md#capabilities-for-composition), select the canonical operators from `monad` and the required implementations in the same module interpretation. Re-exporting an operator through the entry preserves its defining head, signature and fixity. Selecting an implementation alone introduces no infix spelling. A parser client can select `Monad` and `Alternative` from `pcl/Rules.cod` while selecting `(>>=)` and `(<|>)` from `monad`.

The [method family selector](#selecting-method-families) groups the following entries. A head carries its requirement contracts and selected evidence. A published operation also admits direct calls through that head. A private operation remains hidden even under qualification. A module may publish an operation separately while keeping the head private.

An operation declared in a knowhow belongs to that head. Publishing it through the head introduces no bare module binding. Two heads may publish `cmp` independently. Retain both family UUIDs even if neither operation has a short binding. An unqualified selection of `cmp` requires a unique published family. Selecting only `ByWeight` and `ByVolume` permits their public `ByWeight::cmp` and `ByVolume::cmp` without binding either short name. A grouped list, default or wildcard that would bind both distinct families under one short name conflicts. Cite the two defining heads and suggest qualification or distinct aliases before overload resolution. Preserve both the written spelling and the canonical qualified origin through renamed re-exports. Check later independent errors.

A [head-body `using`](Calls.md#sharing-an-operation-by-using) records a shared operation requirement. A module-level `using` selects names and their source interpretation. Neither grants extension permission. A head alias retains the original operations. Two aliases of the same operation in equivalent interpretations denote one family. Preserve different permitted interpretations in the fused program.

A [knowhow declaration or implementation block](Calls.md#knowhow-constraints-and-free-operations)
accepts an optional `export` or `default export` immediately before `knowhow`. Each required
operation or implementation inside the block independently accepts either prefix.
Place it before `func` or `proc` for an ordinary declaration and before `using` for a
[shared requirement](Calls.md#required-overloads-of-a-shared-family). These marks have
the same effect as publishing the corresponding names separately and, for
`default export`, adding them to a default group. Publishing a shared operation preserves
the entire publishable family under its original identity. A required signature cannot
hide other public overloads or expose a private one.

| Marked site | Public entry | What a client selecting just that entry receives |
| --- | --- | --- |
| `knowhow CrossComparable[A,B]` | `CrossComparable` | The constraint and its required signatures. |
| Its `proc cross_cmp(…)` requirement | `cross_cmp` | The operation family for a bare call. A bodyless requirement supplies no implementation. |
| `knowhow CrossComparable[String,R]` implementing that head | `CrossComparable` | The enriched head, including the implementation for applicable constrained calls. |
| Its `func cross_cmp(…)` implementation | `cross_cmp` | The operation family with its selected implementation for direct calls. |
| The `export using proc (==)(…)` requirement of [Eq](libraries/Ordering.md#same-type-equality) | `(==)` | The existing equality family with its visible overloads. Selecting the operator alone supplies no Eq evidence. |

Selecting the head alone introduces no bare operation name. Selecting only the operation
supplies no head for a client's generic constraint. For example, the
[ordering vocabulary](libraries/Ordering.md#public-module) publishes both. A CLI adapter
can publish only `cross_cmp`. A client of that adapter can call
`cross_cmp("--ru", Rune["--run"])` but needs a selected enriched head to satisfy a generic
`CrossComparable[String,array[Rune]]` demand.

An `import` of a head authorizes implementing its own requirements inside the block.
Resolve definitions against the head's slots even when another head has a homonym.
An explicit import of an operation family retains the ordinary permission for a
standalone overload, subject to the source family's rules. Such an overload cannot
by itself establish a knowhow implementation. A shared requirement confers no
additional permission to define a body on its source family. An [explicit requirement](Calls.md#sharing-an-operation-by-using)
for a free family defined alongside its head retains the head’s existing in-block permission.
The head provides qualified lookup in the implementing module. Writing a prefix grants no
extension permission. The block must implement every requirement, even when it publishes
only one operation family. A head carries the module's selected interpretation as a whole,
even when a mark appears on just one of several implementation blocks. A dependency's
private import contributes nothing to an unrelated client.

A renamed re-export of the enriched head carries the same contract and implementation. Renaming the associated operation family preserves its identity too. For example a façade can publish `export import "./text_order.cod" cross_cmp as compare_text`; clients selecting the façade's enriched head and `compare_text` may use the new spelling. The contract checks the canonical family identity. Competing implementations brought into one interpretation obey the [knowhow selection rules](Calls.md#knowhow-constraints-and-free-operations). Separate clients can select different interpretations.

For [same-type equality](libraries/Ordering.md#same-type-equality), an import of `Eq` from `cod/operators` authorizes the `(==)` implementation inside the block. Export the enriched head for generic clients and the operator for direct calls. An ordinary standalone overload remains callable under its own selection. Selecting only that overload cannot discharge an `Eq[T]` constraint.

A selected `Comparable` head can supply the comparison for derived `Eq` without bringing the name `cmp` into scope. A direct comparison through `(==)` needs the operator family. Selecting only `cmp` provides no comparison head for derivation.

For [cross-type equality](libraries/Ordering.md#cross-type-equality), a client can select the
text adapter's `CrossComparable` head and the operation `cross_eq` from `ordering`.
The head supplies the comparison without introducing the bare name `cross_cmp`. Selecting
only the adapter's `cross_cmp` allows a direct comparison but supplies no comparison head
for the derivation. The same distinction holds through a re-export.

### Publishing knowhow relations

Declare [`reduces to` and `defaults via`](Calls.md#knowhow-relations) in the module that declares the left head. Resolve both heads there. A relation forms part of that contract and has no independent publication prefix, selector or default entry. The same holds for mappings and bodies inside it. A module importing a head can still contribute ordinary implementations. It cannot add, replace or remove the head's relations.

Every selection of the head or of a required operation carries the corresponding rules, including through aliases and re-exports. Repeated paths to one rule coalesce. Bind mappings by the requirement identities of the two heads. Resolve the free names in a derivation body in the defining module, selecting the required operation families there as usual.

For a bare call the caller needs the left operation. For a constraint the client needs the head through the ordinary selection or forwarding rules. Resolve the right requirement in the same selected interpretation as the demand, using its canonical identity. A rule grants neither a bare name on the right nor access to any private implementation. Selecting only an operation on the right cannot satisfy its head. A caller can supply a selected head under an alias without importing its bare operations.

For example, `cross_eq` from `ordering` can use a selected `Eq[Code]` on two values of Code. The caller need not select `(==)`. Conversely, a standalone `(==)` overload alone cannot supply the required `Eq[Code]`. The four [ordering rules](libraries/Ordering.md#relations-between-the-four-heads) are ordinary library declarations.
