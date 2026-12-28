# UUID values

## Public module

The bundled `uuid` module re-exports the builtin nominal bits product `UUID` and its public constructor. [Source locations](../BuiltinModules.md#source-locations) require this exact type even when the library is replaced. The `uuid` library contributes parsing, generation, equality, hashing and display in its selected type view. The builtin product has no dependency on a renderer, hash collection or random source. For example, a producer generates a request ID once. A consumer reads the same ID from text.

```cod
using "uuid"
using "string" str
using "std:exceptions" IOException

proc check_request_id() -> bool throws IOException {
    val issued <- uuid4()
    const ref text = str(issued)
    try {
        val received <- parse_uuid(text)
        return received == issued
    } catch (bad:const InvalidUUIDException) {
        return false
    }
}
```

The default selection is `{ UUID, InvalidUUIDException, parse_uuid, uuid4, Eq { (==) } }`. The module publishes the existing [equality family](Ordering.md#same-type-equality) with its implementation for UUID. Selecting only the type carries its public members. Select the equality operation and the enriched head for bare equality and generic evidence respectively. The `str` collector belongs to `string`.

| Public contract | Meaning |
| --- | --- |
| `UUID` | A product with two `UInt64` fields, `high` and `low`, in that order. Its two-argument function constructor takes those same labels and copies both words unchanged. |
| `InvalidUUIDException <: Exception` | Checked failure with `byte_offset:UInt64` identifying the first malformed or missing byte. |
| `func parse_uuid(text:const String in S) -> UUID throws InvalidUUIDException ∀[const owner S]` | Read the complete input under a readonly loan. Return an independent value. |
| `proc uuid4() -> UUID throws IOException` | Generate a random version 4 UUID using the host. Propagate checked [IOException](../BuiltinModules.md#standard-exceptions-and-output) on failure. |
| `Eq[UUID]` and `(==)` | The function compares both words exactly, with independent readonly input owners. |
| `UUID <: Hashable` | The public readonly function `.hash() -> UInt64` hashes the complete value under the [hash key contract](Collections.md#hashable-keys). |
| `UUID <: DisplayRenderable` | The public readonly procedure `.emitStr() -> void` writes the canonical text to the current `@sout` under the [rendering contract](String.md#building-and-rendering). |

For example, `make UUID(7 -> low, 3 -> high)` and `make UUID(3, 7)` produce equal values. The [constructor example](../../design/DomainLanguageDesign.md#constructor-labels-that-match-field-names) shows how the method binds its inputs locally.

All 128 bits participate in equality. Equal keys have equal hashes. Resolve hash collisions by equality. A UUID carries no owner, pointer or reference to its input. Ordinary bits transfer preserves the value.

## Text and word order

Use the [RFC 9562 representation](https://www.rfc-editor.org/rfc/rfc9562.html#section-4). In the canonical 16-octet sequence, the first eight octets form `high` and the last eight form `low`, most significant octet first in each word. This defines a correspondence independent of host byte order. A native memory dump need not have that order.

Accept exactly 36 ASCII bytes. Read groups of 8, 4, 4, 4 and 12 hexadecimal digits separated by single hyphens. Accept uppercase, lowercase and mixed case. Rendering always uses lowercase with no prefix, surrounding whitespace or terminator. For example, `00112233-4455-6677-8899-AABBCCDDEEFF` yields words `0x0011223344556677` and `0x8899aabbccddeeff` and renders as `00112233-4455-6677-8899-aabbccddeeff`. Preserve every bit pattern, including Nil and Max. Parsing imposes no version restriction.

On failure, report the first mismatch at a zero-based UTF-8 byte offset. An early end reports the input length. Any byte following a valid spelling, including U+0000, fails at 36. Deliver no partial UUID. The exception carries the offset independently of the input's lifetime.

Compiler [package and declaration UUIDs](../Modules.md#stable-uuid-derivation) use this same octet order and text representation. Their deterministic version 8 derivation is independent of `uuid4()` and of the hash used for collection lookup.

## Generation

Each successful `uuid4()` obtains fresh randomness from a cryptographically secure host source and sets the [version and variant](https://www.rfc-editor.org/rfc/rfc9562.html#section-5.4). In the octet order above, set the top four bits of byte 6 to `0100` and the top two bits of byte 8 to `10`, retaining the other 122 random bits. If the source cannot supply the required randomness, fail without a result. No clock, name or counter fallback is permitted.

The operation provides no absolute collision guarantee. An application requiring distinct keys must handle a duplicate. Generating a value confers no authority to define, import or extend anything. The compiler preserves [declaration identities](../Modules.md#declaration-identities) across selections independently of this public generation operation.
