# Native C calls and handles

## Declarations and scalar results

`func "C"` requires the transitive CoD function contract. It can mutate an explicit writable input, acquire an allowed resource or report a declared failure. Use `proc "C"` for an operation that needs procedural permissions. A synchronous `here` callback executes under the permissions of its supplier. C linkage preserves the declared callable kind, owner, access, result and checked obligations through module selection and call checking.

| Ordinary result | Provider contract on a successful call |
| --- | --- |
| `bool` | Write the complete `uint8_t` result, 0 or 1. The generated adapter checks transport status first, then the entire byte. A byte from 2 through 255 gives `COD_NATIVE_BOUNDARY_ERROR`. |
| `UInt64` | Write the independent `uint64_t` output. All 64 bits, including zero, are valid payloads. |

Transport failure publishes no ordinary result, even if the provider wrote a temporary. A generated entry delivering a Boolean to C uses the same canonical encoding. A `UInt8` payload admits all 256 values.

## Borrowed locations

The generated view establishes the target's type, actual owner or lender, layout, access, bounds and loan duration. Preserve the selected target independently of the variable that supplied it. Forwarding a loan cannot strengthen access. An independent scalar crosses as its value. For an admitted recursively bits-only by-value `data "C"` record, pass the value under the target C ABI.

| Target owner | Interpretation available to the C provider |
| --- | --- |
| `static` | A readonly program-image target with its declared layout and image lifetime. |
| `handle` | A provider-supplied absolute pointer associated with the particular live lender and its bounded loan. Permission to write depends on the lent target. |
| `crt` | A native absolute pointer into a manual heap allocation. An interior borrow carries its stated access. Whole-allocation release has its own authority. |
| Backed lexical scope or intrinsic region | The actual backing and its pointer width determine the layout. Stored nullable graph edges are unsigned owner-base offsets with zero for null. The view distinguishes the backing kind and its access, including an immutable opened DBMR. |

Convey a location in CoD-managed backing as a byte offset from the actual target owner’s backing base, including for an immediate C leaf. Check arithmetic, alignment, selected extent and element layout for every derived range. A present empty range permits no dereference. Presence is a separate property of a nullable loan. Across a callback that can move backing, resolve the original location against the current base before accessing it again. A successful rebind elsewhere does not retarget this loan. A native absolute pointer stays associated with the lender or allocation that supplied it.

For a synchronous C string argument, supply a stable NUL-terminated byte sequence for the entire native loan. `String` can contain U+0000. A `CString` argument permits only NUL-free content, and its CoD byte length excludes the native terminator. [String and CString](libraries/String.md#immutable-text)

## Native handles

| Declaration or use | Ownership and lifetime |
| --- | --- |
| `handle type S` and `make own handle S(...)` | The provider establishes an opaque nominal resource. A successful acquisition creates one disposal obligation. |
| `handle type T in S` and `make handle T(...) in s` | Construct a borrowed T under the specified live instance s of S. A matching native type alone cannot substitute a different owner. |
| `handle x:T in O`, or a result `handle T in O` | Forward the selected native payload with its owner witness. Its borrower acquires no release obligation. A rebind must satisfy the fixed owner and lifetime. |
| A constructor borrowing a parent for an owning child | Preserve the actual parent until the dependent child’s disposal completes. On acquisition failure the provider rolls back partial acquisition. |
| An owning handle installed as an effect resource | Installation and restoration obey the declared handle ownership and scope cleanup. Reading the active resource lends that live selection. |

The C interface describes the resources and calls exposed by the selected package for that build. Cross-release provider binary compatibility is a separate design question. The production swarm-qualified owning-handle contract also requires the actual swarm selected at acquisition. [Swarm ownership and transfer](Concurrency.md#ownership-and-transfer)

## Manual placement in the C heap

| Owner | Authority available to ordinary CoD code |
| --- | --- |
| `in handle` | Forward an opaque C handle or access a native-backed target under its declared loan. The owner is read-only and has no `reuser` root. A writable loan can still update its already-lent target when the provider permits it. The lending resource and activation determine the lifetime. |
| `in crt` | Select manual C runtime heap storage with `make T in crt`, including through an ordinary allocation-capable owner role bound to `crt`. This process-lifetime owner has one fixed, runtime-registered manager, `crt.reuser`. |

A `crt` allocation uses the malloc family and may fail with `OutOfMemoryError`. Its author is responsible for release. `crt.reuser.spare` releases a whole outstanding allocation under its field policy. An interior free, double free or access after release has undefined behavior. Scope exit alone does not sweep the manual heap. A provider-supplied handle retains its own disposal protocol.
