# Assembling a package from module regions

[Decision #198](https://github.com/e-wrks/cod-lang/issues/198) · [Transfer](../spec/Transfer.md#transfer-into-a-borrowed-region) · [Layout and lifetime](../spec/Regions.md#nested-regions) · [Stored fields](../spec/Storage.md#borrowed-region-fields)

The compiler can finish a module, release its parse session and keep its
[source, line index and located syntax](https://github.com/e-wrks/cod/blob/ca25c343e275622d88b18e66e188331fae94ff0c/compiler/Revision.cod#L15-L25).
A [managed package](ProductionCompilerRoadmap.md#package-cache) can use one
image per module inside a package DBMR. A declaration that a later session
needs for a diagnostic can stay in that read-only image. The new finding
and the path from the requesting file belong to the session.

## Which operation does the author need?

The package builder needs to use the same module again. An ownership move
would consume its source. An ordinary reference to a separately loaded
module would leave a dependency on that mapping. Embedding gives the
package its own immutable copy and leaves the builder free to release,
reuse or independently edit the source.

Use three independent regions with the schemas below. One field stands
in for a complete syntax tree.

```cod
using "cod/operators" (==)

region Module { number:UInt64 }
data Entry { region tree:const Module, ptr next:Entry }
transfer Entry { tree, next }
region Package { ptr first:Entry, ptr last:Entry }

data Edition { region package:const Package }
transfer Edition { package }
region Archive { ptr current:Edition }

proc assemble(region archive:Archive, region pkg:Package,
    region source:const Module) -> void {
    region x = pkg <- source
    region y = pkg <- source
    ref last = make Entry in pkg {
        tree = x
        next = null
    }
    ref first = make Entry in pkg {
        tree = x
        next = last
    }
    pkg.first = first
    pkg.last = last
    region saved = archive <- pkg
    archive.current = make Edition in archive { package = saved }
    assert y.number == x.number
}
```

The two `pkg <- source` operations create distinct children. The two
`tree = x` bindings select one of them. At `archive <- pkg` the caller
still needs y, yet neither package root reaches it. Copying the allocated
prefix would retain y. Starting a separate transfer for each root could
also duplicate the last entry.

| Change just before saving | Required result after reopening the archive |
| --- | --- |
| Keep the example | The first entry's successor is the last entry. Both select one child. The saved package contains no y. |
| Bind `last.tree = y` | Two distinct module regions survive, even when the bytes of both images agree. |
| Also bind `last.next = first` | The cycle closes on the saved first entry. Neither the entries nor their children multiply. |
| Clear both package roots | The compacted package contains neither entry nor either module, even if the entries still point to each other. |

A root may itself be a borrowed region field. A root and an entry
selecting one child must agree in the saved copy. Ordinary publication of
the original package would [trim the tail](../spec/Regions.md#publishing-a-private-graph)
and keep internal allocations. Moving its backing preserves every offset.
The transfer provides garbage collection by rebuilding the reachable graph
in a different region. The application decides when to do this and which
history or indexes to retain through roots. The source remains available
with its original layout, including y.

## Why the left operand matters

Keep the familiar `<-` family. A writable borrowed destination authorizes
construction. An owning destination can replace the resource it holds.
A helper taking `region pkg:Package` tells its caller that the package
survives. The author of an owning local can write `region pkg = storage`
to express that same intent. Deciding by the expected result would let
discarding a result change which resource gets released.

With three borrowed region names, `archive <- pkg <- source` embeds a
module in pkg and embeds that **module** again in archive. The intermediate
result is the child. To store the package, establish its roots and transfer
pkg itself as in the example. A separate `embed` operation would duplicate
the distinction already made by the left operand.

## One more level

The package contains its module as a contiguous extent. Once complete,
the package can itself occupy one extent inside an archive. The archive
needs the package's alignment, extent and format evidence. It need not
rewrite or re-run transfers on the immutable module's interior. The same
argument applies at the next level. An application link between packages
can use a checked declaration identity and a package index. Storing a
pointer from one module into another would break independent relocation.

Suppose the module needs 256-byte alignment and the other package
allocations need only 16. Placing the module at offset 256 is insufficient
if reopening places the package at an address divisible only by 16.
Propagate the requirement to the package and archive. Conversely, let
only a disconnected child require 4096. The live package still has to
preserve it across growth. The compact copy needs only 256. An ordinary
root named `alignment` cannot report this property for all region schemas.
The [intrinsic query](../spec/BuiltinModules.md#region-alignment) can.

## Counterexamples for verification

These cases also give potential CoD² proof obligations.

* Grow the writable ancestor while copying a child already in it. Keep a
  loan into the original, then rebind the field and move the ancestor
  again. The loan still observes the original. An implementation caching
  the source address or rereading the field can select the wrong bytes.
* Compare module owners before comparing their internal references.
  Offset 64 in two distinct modules proves no target equality. A second
  acquisition of the same archive establishes fresh owners too.
* Refuse a placement just beyond the parent's width or capacity limit,
  including padding. After a failure following registration, retry with
  enough space. The source remains usable and the retry cannot select
  unfinished storage. Check cleanup under the actual allocation policy.
* Reopen a 64-bit archive containing a 32-bit package with a small 64-bit
  module. Reject a child that extends beyond its immediate package even
  if it fits the archive. Reject incompatible layout evidence even when
  the defining UUID matches.

The cache is a production caller after independent self-hosting. Its use
of nested regions adds no prerequisite to the [seed translator build](ProductionCompilerRoadmap.md#accounting-for-seed-work-and-acceptance).
Compiler coverage and implementation choices belong in the
[compiler project](https://github.com/e-wrks/cod/blob/main/design/CompilerState.md).
