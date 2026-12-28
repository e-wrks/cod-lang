# Namespace modules with `__modu__.cod`

Give each major reusable namespace a `__modu__.cod` so a new caller has one place to find its public interface. A small library can keep all its code there. As it grows, keep implementation details in ordinary `.cod` files and group them by responsibility. A directory used only to organize helpers needs no entry.

Consider the [freight library](#one-freight-library-for-booking-filing-and-audit). Booking clients should be able to keep writing `using "freight"` when the customs team reorganizes its evidence files. An evidence specialist who selects a particular file depends on that narrower interface. Give its callers the same care in [documenting defaults](../docs/IdiomaticsGuideline.md#publication-and-module-documentation). The audience guides the layout. The [selection rules](../spec/Modules.md#public-selectors) still let any caller select a published name from that file.

## A single-file module

See [Namespace modules and project roots](../spec/Modules.md#project-roots-and-entry-files).

Suppose a pallet holds up to 48 cartons. The entire library is one file:

```cod
# cartons/__modu__.cod
"""Check carton counts against the packing desk's single-pallet limit."""
default { fits_pallet }

default export func fits_pallet(cartons:UInt64) -> bool {
    return cartons <= 48:UInt64
}
```

A caller writes `using "cartons"` and can call `fits_pallet(24:UInt64)`. The opening group
shows the packing desk what it receives. The definition publishes the same default, so the
caller receives one family.
[Module overview and declaration prefixes](../docs/IdiomaticsGuideline.md#publication-and-module-documentation)

## Select a library by its namespace

For a CoD source operand of `using` or `import`, an extensionless path selects the directory's `__modu__.cod`. An ordinary file requires its `.cod` suffix. A leading `./` resolves relative to the selecting source. Logical paths require a unique eligible module after [package replacement](../spec/Modules.md#package-replacement). Resolution uses the requested target even when a same-stem file and directory coexist.

| Operand | Selected module |
| --- | --- |
| `"string"` | `string/__modu__.cod` |
| `"./origin"` | `origin/__modu__.cod` under the selecting directory |
| `"./origin.cod"` | The ordinary sibling `origin.cod` |
| `"./origin/__modu__.cod"` | The same nested module as `"./origin"` |

The two paths to the same nested file identify one module and initialize it
once. A command in that namespace would have its own `origin/__main__.cod`.
Running it reaches the adjacent interface only through an actual dependency.
Selecting `"./origin"` as a library always selects the interface. An entry
cannot be a source dependency or re-export.
[Module selection](../spec/Modules.md#selecting-a-module) ·
[Entry and initialization](../spec/Modules.md#entry-and-lifetime)

## One public operation backed by private modules

A parcel carrier quotes one price. Its weight and tariff rules change for different business reasons, so the maintainers keep them in separate files. The tariff team groups its zone bands and handling charges under the same directory.

```text
parcel_rates/
  __modu__.cod
  weight/
    billable.cod
  tariff/
    zones/
      bands.cod
    handling.cod
```

```cod
# parcel_rates/__modu__.cod
"""Quote a parcel for a shipping clerk before booking."""
default { quote }

using "./weight/billable.cod" billable_kg
using "./tariff/zones/bands.cod" zone_charge
using "./tariff/handling.cod" handling_charge

default export func quote(
    zone:UInt64, mass_kg:UInt64, volume_litres:UInt64, fragile:bool
) -> UInt64 {
    val kg <- billable_kg(mass_kg, volume_litres)
    return zone_charge(zone, kg) + handling_charge(fragile)
}
```

Each helper is private in its defining file. The parent selects it by relative filename, even two directories deep. Moving the bands into a different file requires updating that selection. Intermediate directories need a `__modu__.cod` only if the author wants them selectable as namespaces.

A caller writes `using "parcel_rates"` and receives `quote`. Asking for the complete public table with `using "parcel_rates" {..}` also yields just `quote`. An ordinary caller selecting the file `"parcel_rates/tariff/zones/bands.cod"` directly cannot select its private `zone_charge`. An explicit export in that file would make the helper available by that path.

## One freight library for booking, filing and audit

Consider a forwarder that books international shipments. Its customs team can file for shipments booked elsewhere, and its origin team can assess a dossier before there is a filing. The author gives those callers their own filing and assessment interfaces as well as the booking interface.

```text
freight/
  __modu__.cod                 booking interface
  booking.cod                  booking and capacity requests
  customs/
    __modu__.cod               filing interface
    filing.cod                 prepares a filing from an origin assessment
    origin.cod                 decodes origin codes in archived filings
    origin/
      __modu__.cod             origin assessment interface
      evidence.cod             proof kinds, missing proof and dossier review
```

These three modules show how the author assembles the interfaces:

```cod
# freight/customs/origin/__modu__.cod
"""Help origin reviewers identify missing evidence before filing."""
default { assess_origin }

using "./evidence.cod" review_evidence as assess_origin
export assess_origin
```

```cod
# freight/customs/__modu__.cod
"""Prepare a filing for brokers handling a shipment booked elsewhere."""
default { prepare_filing }

using "./filing.cod" assemble_declaration as prepare_filing
export prepare_filing
```

```cod
# freight/__modu__.cod
"""Book a shipment or let an auditor review its origin separately."""
default { book_shipment }

using "./booking.cod" book_with_carrier as book_shipment
using "./customs/origin/evidence.cod" review_evidence as audit_origin
export book_shipment
export audit_origin
```

`booking.cod` selects `using "./customs" prepare_filing`. Inside `customs`, `filing.cod` selects `using "./origin" assess_origin`. The ordinary `origin.cod` remains separately addressable as `"./origin.cod"`.

A parent `__modu__.cod` using `./` in a named `using` or `import` can select a private binding in the resolved target. This works for a child carrier and for a file below it, even across several nested carriers. In the example the root selects `review_evidence` directly from its defining file. Its public name `audit_origin` and the nested public name `assess_origin` identify the same procedure. The author may publish either, both, or neither, then choose defaults from the published names. The compiler resolves those declarations using ordinary identity, alias and verb rules. CoD imposes no policy check on the author's choice of exposure.

An ordinary module selecting `evidence.cod` directly sees its public interface. Here the file exports `ProofKind` and `missing_proof`, while `review_evidence` is private. On an eligible relative selection a published alias at the requested spelling takes precedence, then the target's own binding can supply the name. `using` keeps the selected interpretation and `import` grants its ordinary extension permission. Omitting selectors still expands the declared defaults, and module `{..}` selects the public table. [Selection and publication](ModuleWorlds.md#public-definitions-and-grouped-selections) · [Default selections](ModuleWorlds.md#default-and-complete-public-selections)

### Follow one consignment through the public interfaces

| Caller | Selection | Outcome for consignment M-17 |
| --- | --- | --- |
| Booking desk | `using "freight"` | `book_shipment` prepares the filing and requests capacity once the filing is ready. |
| Customs broker | `using "freight/customs"` | `prepare_filing` returns a draft and its origin findings. The broker can stop there. |
| Origin reviewer | `using "freight/customs/origin"` | `assess_origin` records which evidence the consignment lacks. |
| Auditor | `using "freight" audit_origin` | Calls that same assessment through the root's public alias. |
| Evidence specialist | `using "freight/customs/origin/evidence.cod" { ProofKind, missing_proof }` | Identifies the missing document directly using the published proof vocabulary. |
| Archivist | `using "freight/customs/origin.cod" legacy_origin_code` | Decodes a stored origin code independently of the current assessment. |

If M-17 lacks its mill attestation, both assessment names identify the same gap, the filing needs review, and booking makes zero capacity requests. After the attestation arrives, preparing the filing alone still makes zero requests. Booking the ready shipment makes one. These are the example's business choices. They explain why this particular library has several useful interfaces.
