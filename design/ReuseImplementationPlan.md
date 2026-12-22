# Reuse managers and placement

## Required manager shape

See [Manager selection and field policy](../spec/BuiltinModules.md#manager-selection-and-field-policy).

An application can use ordinary `make` throughout a region or lexical scope and reclaim its allocations together when the owner ends. It can select a reuser for a workload that benefits from recycling storage within that lifetime.

The following root schema illustrates the composition requirement; it does not declare the provider method set or claim current frontend support:

```cod
region WorkingSet {
    ref nodes:Reuse,
    ref buffers:Reuse,
    ref other_buffers:Reuse,
}
```

The acceptance workload uses a fixed-slot strategy through `nodes` and two independent variable-size instances through `buffers` and `other_buffers`. A client can adapt `buffers` to a required root named `reuser` at placement. All manager objects, persistent metadata and managed extents have the region as their actual owner. A scope-owned manager is constructed for a direct root of its full lexical owner. Standalone construction outside a root has undefined behavior.

- Include control blocks, free-list heads, bitmaps, extent descriptions, auxiliary indexes, persistent counters and metadata allocated during growth. Separate descriptors are allowed when they remain in the same owner. Ordinary temporary execution values retain their existing lexical rules.
- Bind the actual manager to each container at construction. Grow an existing instance after rebinding the root and a new instance constructed afterward through the same helper. The first uses the original manager and the second uses the newly selected one. Include distinct managers of the same implementation in one owner.
- Keep metadata references within the ordinary CoD reference/locator model. In the upstream C comparison, identify the persistent addresses, sentinels and base-resolution assumptions the CoD adaptation must account for. A caller-supplied payload arena does not by itself account for control storage.
- Track each instance's managed extent set without requiring a permanent contiguous partition of the region. A region also contains roots, metadata and live objects; its entire payload is not automatically a free pool.
- Accept a valid extent in the same owner regardless of which manager supplied it. If it is already available from a source free list, withdraw it before making it available from the destination. This requires exclusive availability and leaves the bookkeeping strategy to the manager.

The type's `reuse` declaration continues to select fields. The selected manager receives the completed offers and decides storage bookkeeping and allocation. Multiple policy roots do not create multiple field-selection policies or a runtime-installed global manager.

## Size-class free lists for the bootstrap collections

Each manager controls its own free extents. For a request to fit, account
for the actual owner's layout and alignment, including an array's header,
padding and stride. A successful claim withdraws one offer. A miss leaves
unrelated offers available. [Free lists and construction](https://github.com/e-wrks/cod-seed/blob/main/design/BackingAndConstruction.md#initialization-and-live-reuse)

For the deque, pop two byte items and keep both returned item loans. Push two new bytes and observe reuse of both distinct detached links, once each, while the original loans still read their original values. With only those two links available, a third link request reaches the fresh path. The link is eligible for a shallow offer. Its bookkeeping must allow pop to complete without fresh allocation. For vectors, return the old backing only after publishing its replacement. The class heads and links remain usable across owner backing movement. Applications can select other implementations of `Reuse`.

### Tuning a concrete manager

Keep each storage decision and its settings together in the concrete manager. An application selects the implementation and supplies any supported settings when it constructs that instance. For example, a variable-size manager could let an application choose the smallest useful remainder to keep after a split. The manager enforces the space and alignment its bookkeeping needs for every setting. A second instance in the same region can keep its default. Both use the same vector growth code and the same type-defined field policy.

When choosing how much of TLSF to retain, review where a maintainer would change one such decision and how they would observe its effect on the application's own workload. Prefer a small set of documented settings with clear units, defaults and consequences. Existing manager inspection or an opt-in trace can answer a specific tuning question, such as which requests needed fresh backing. Choose the actual settings and observations with the concrete implementation.
