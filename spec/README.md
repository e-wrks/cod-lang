# CoD language specification

The first edition specifies how a program selects a module, obtains storage, calls an operation and observes its result. The library chapters apply those rules to text, shipment workflows, collections and paths. Read the specification and its linked design sections at the same release tag. The initial language design was published in [v0.1.0](https://github.com/e-wrks/cod-lang/releases/tag/v0.1.0).

| Chapter | Question it answers |
| --- | --- |
| [Reading CoD source](Source.md) | How are declarations, literal types, case arms and statement boundaries read? |
| [Modules and program execution](Modules.md) | What does an import select, which module runs, and when are bindings available? |
| [Values, types and owners](Storage.md) | Where does a value live, who may allocate, and what survives a backing move? |
| [Calls, effects and failures](Calls.md) | Which operation runs, what must its caller supply, and what happens on departure? |
| [Builtin modules and intrinsic identities](BuiltinModules.md) | Which facilities does the language or host provide, and how does source select them? |
| [Strings and ASCII](libraries/String.md) | How do programs build, render, retain and pass text? |
| [Monad](libraries/Monad.md) | How can independently authored operations become a single callable in their shared owner? |
| [Container interfaces and collections](libraries/Collections.md) | Which providers preserve order, lend slots or transfer an item on removal? |
| [Filesystem paths](libraries/Paths.md) | Which path operations are pure, and which query the host or raise an exception? |

A rule in these chapters describes the observable behavior of a conforming program. Compiler coverage is a separate question. A compiler supporting a subset must preserve the specified behavior of programs it accepts and diagnose unsupported forms. An explicitly open question remains open at publication. Subsequent changes to this specification follow the [design issue, PR and release process](../AGENTS.md#design-issues-pull-requests-and-releases).

## Scope of this edition

The chapters give the rules needed to read and write library clients. Their linked design sections supply the detailed contracts, including initialization order, numeric conversions, borrowing and cleanup. The [glossary](../docs/CoDGlossary.md) defines the shared terminology. The [idiomatic guide](../docs/IdiomaticCoD.md) and [syntax showcase](../examples/syntax/showcase.cod) give longer examples.

The full grammar, native interoperability, generator protocols, persistent storage formats and concurrency merit dedicated chapters in later editions. Their existing specifications continue to apply, including the distinctions between established rules, planned facilities and research questions. [Language design](../design/DomainLanguageDesign.md) · [Native calls](../design/NativeInterop.md) · [Generators](../design/RangedForAndGenerators.md) · [DBMR](../design/ConstructionAndAcquisition.md#dbmr-modes) · [Actors and channels](../design/ActorChannels.md)
