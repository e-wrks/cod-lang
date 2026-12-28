# Building and rendering UTF-8 text


## Building a piece of text

`left ++ right` returns a builder in the full lexical scope of the operator use. The four text-only func overloads accept each pairing of String and StringBuilder. The same standard family also provides a procedural display path for other operands. A `CString` can widen to `String`. Chaining associates left at additive precedence. Evaluate each operand once in source order. For two text operands, the result contains both byte sequences as observed by the operation. Later appends to either input or to the result leave the others unchanged. This also defines `b ++ b`. Use `b.append(piece)` to extend a particular builder. Appending a builder to itself appends its entry contents once.

The working owner comes from the use site; a lowering can pass its scratch destination into the operator. For a selected standard method, the result has the owner it would have in an explicit `make StringBuilder(left, right)` at that use site. An ordinary method returning a reference into its own activation would fail the lifetime check. An optimization that happens to allocate a return slot in the caller cannot by itself establish this source-level owner. A builder preserves its accumulated bytes if a shorter-lived input expires. Retain an immutable segment only with proof that its owner covers every use; otherwise materialize the contribution in the builder's own workspace. Segment layout and allocation are library choices. A sequence of appends can grow incrementally, and a chain of concatenations need not flatten every prefix. Ordinary owner checks prevent escaping the workspace. Neither a region field nor a native string argument accepts the working builder.

`make String(piece) in D` is the builder overload of the existing owner-directed text construction. It consumes the current *contents* and returns a reference to complete immutable text in D. The builder remains usable. An empty builder produces the empty string. If the result is destined for a direct field in D, construct first and install with `entry.name = ready`. Earlier borrowers keep their selected text. A separately written `entry.name <- input` still selects a visible transfer method. Selecting the building operations does not install a general transfer method.

### Concatenating displayable values

Selecting the text namespace’s `(++)` gives the operator a text meaning even when both operands have other types. Its general library method builds the concatenation of their display forms. A String (including a widened CString) or StringBuilder contributes its existing bytes. Each other operand must conform to `DisplayRenderable` with a usable `.emitStr()` member in the selected interpretation. A `repr` spelling is requested explicitly when wanted. Use of `++` grants no general conversion for assignment, argument passing or another operator.

```cod
# In a proc with the standard operator and the public SourcePosition view.
# p is a SourcePosition at line 2, byte column 1.
ref label = "at " ++ p;                 # builder containing "at 2:1"
ref code = 12u64 ++ 7u64;               # builder containing "127"
ref quoted = "path=" ++ repr("a\nb");    # contains a quoted path, with an escaped newline
```

The four text-only cases keep their more-specific func methods and need no output installation. The general method is a proc because its user-defined renderer can access dynamic effects. A direct call in a func whose selected method invokes a procedural display renderer rejects under the existing callable rules. A library may define a more-specific function using explicit inputs only. Select the unique most-specific visible operator method before checking its body. An application’s specific `(++)` method can define its own operation and result under the ordinary module rules. An ambiguity rejects. If a demanded standard formatting call lacks a display method, diagnose that call; looking for a different operator or rendering mode after failure would change the outcome of overload resolution. Ordinary access, owner, initialization, nullable argument and checked failure rules apply to the selected methods.

For each binary call, prepare the left and right operands once in order under the caller’s existing effects. Then produce their contributions left to right, routing formatting output into a private lexical builder. Read borrowed targets with the ordinary prepared-reference semantics. The formatter for the left operand can therefore observe a payload write performed by the right operand expression. Each contribution is appended once; later mutation of an operand cannot alter the completed bytes. `a ++ b ++ c` completes the first binary call before evaluating c. A throwing operand prevents rendering for that call. A throwing renderer stops the remaining contributions, restores the prior `@sout` and returns no result. Previously executed user effects keep their ordinary behavior. The standard result belongs to the full lexical scope of the operator use. A direct write into result storage may eliminate scratch and intermediate immutable Strings when it preserves these observations, including the dynamic output loan. The operator supplies the output installation used by its renderers, so its caller can build text without first installing a writer.

Verify a native writer already bound to `@sout` sees no concatenated bytes until an explicit write, and that an operand’s own output before the redirection still reaches it. Exercise a builder with a custom value on either side, two non-text values, a String/CString text-only call from a func, an absent or ambiguous display, an explicit more-specific operator, and failure/cleanup in a chained expression. An optimization may avoid repeated allocation on the ordinary path while preserving observable user formatting and order.

### Preparing display operands

The standard general display method can receive its two prepared operands as `left:const L in A` and `right:const R in B`. Each has its own checked owner role. For this method, prepare each operand in the caller as if initializing a fresh readonly target binding, left first. Then pass those bindings as ordinary reference arguments. A source-level model of the two steps is `ref left:const L = lhs;` followed by `ref right:const R = rhs;`, with names private to the compiler. They introduce no source-visible scope or effect installation. [Reference initialization](ScalarCallResults.md#call-site-matrix-new-declarations) and [reference arguments](RegionalOwnership.md#owner-qualified-reference-arguments) supply the two distinct rules.

- An existing readable target, including a scalar variable, borrowed result or product such as SourcePosition, supplies its selected identity and actual owner. A later rebind of its source slot cannot retarget the prepared operand. A later payload write to the selected target is visible when the renderer reads it. A nullable selection needs the ordinary presence proof or an admissible explicit check.
- An independent scalar result, including a literal, an arithmetic result or a [parenthesized scalar](SymbolicDynamicScope.md#parenthesized-value-expressions-and-operator-idioms), supplies its bits at preparation time. Materialize them under the caller’s current full lexical owner as for a fresh local ref. The compiler can keep the bits in a register when observable behavior permits. Other types retain their existing storage and construction rules. The initialized, readable target and its owner must cover each use, including across evaluation of the second operand.

```cod
proc set9(n:u64 in O) -> u64 ∀[owner O] {
    n <- 9u64;
    return 7u64;
}

ref n:u64 = 1u64;
ref live = n ++ set9(n);          # "97": the renderer reads n after set9.
n <- 1u64;
ref snapshot = (n) ++ set9(n);    # "17": (n) reads 1 before set9.
```

The general display method needs checked preparation of these operands. Keep any privileged preparation at the [builtin boundary](../spec/BuiltinModules.md#intrinsic-dependencies). The library selects that operation under its own contract. Recognizing a particular bundled method UUID, a package path or the token `++` would make a replacement either lose the check or inherit authority by spelling. The checker establishes applicability without evaluating either operand and ranks candidates by ordinary specificity. A renamed selection carries the same contract. A more-specific application method receives its operands under its own signature. For example, a plain `proc use(x:const T in A) ∀[T, const owner A]` still requires an existing target for x. The use-site result-owner capability alone grants no input adaptation. The private adapter may share lowering with ordinary ref initialization. A public parameter modifier or general automatic materialization at borrow calls would require a separate language decision.

Verify the two results above, literal/literal and product/literal pairs, a later rebind of the source slot, rejection of an unproved nullable input, and cleanup if the second operand fails. Exercise the same method through a renamed selection and an ordinary competing overload through its own parameter modes. Prepared input borrows and the completed builder retain their independently proved owners.

## One formatter and two destinations

The public output protocol is `Utf8StreamOut`. The module exports one borrowed symbol for **the current UTF-8 output**. Its installer can choose a memory builder, file writer, socket writer or another implementation. No default process stream is implied.

```cod
# string/__modu__.cod
export type Utf8StreamOut;
export ref symbol @sout:Utf8StreamOut in O ∀[owner O];
```

A caller can select `var @sout` alongside `emit` in a single `using` list and install a destination with `effect @sout = writer`. Direct procedural helpers can call `emit(piece)` at any depth. Every reachable lookup requires a live installation. Each binding borrows its own actual owner. A nested installation restores the preceding target and owner on normal and exceptional exit. The stream owner retains responsibility for flush and close.

`emit(piece)` writes the bytes of a String or builder. It delegates to the public writer extension point `(@sout).writeUtf8(piece)`. A new writer type implements the public `.writeUtf8(piece)` member. The writer’s concrete type determines the backend, with [method dispatch](ModuleWorlds.md#actual-type-dispatch-and-concrete-type-evidence) if needed at runtime. A type implementing a representation uses the corresponding readonly receiver members below. The display hook also participates in general string concatenation. A func can compose text or append to an explicit builder. Reading or installing the dynamic output requires a proc context.

For example, a compiler can render an object manifest to a file or use identical bytes as an in-memory test fixture. Here `ObjectList` and the `objects` generator belong to the application.

```cod
proc emit_object(dir:const String in D, file:const String in F)
    ∀[const owner D, const owner F] {
    emit(dir ++ "/" ++ file ++ "\n");
    return;
}

proc render_manifest(list:const ObjectList in L)
    ∀[const owner L] {
    emit("objects\n");
    for ref item = objects(list) { emit_object(item.dir, item.file); }
    return;
}
```

The two calling contexts below use the same imported `@sout`. In the first, D is the allocation-capable owner chosen for the final String. In the second, `writer` is an existing writable output.

```cod
ref b = make StringBuilder();
{{
    effect @sout = b;
    render_manifest(list);
}};
ref text = make String(b) in D;

{{
    effect @sout = writer;
    render_manifest(list);
}};
```

Each call to `emit_object` has its own lexical workspace. A synchronous stream writer consumes a line before that invocation ends. With a bounded backend, streaming needs space for the current piece and the I/O buffer; the manifest can exceed the available memory for a single String. The collecting route retains the manifest bytes by design. An ordinary for body shares its enclosing full scope. Moving a long-running loop's temporary concatenations into a per-record helper or an explicit full scope gives those temporaries a per-record lifetime.

`buildString(entry.name) { render_manifest(list); };` is a candidate convenience call outside the initial prototype. Such a helper would be a **proc**: it creates a private lexical builder, installs it as `@sout`, invokes the synchronous body once, then on successful completion constructs and installs the result in the destination's owner. A replaceable direct field requires a place-taking formal with a first-write contract. A bare `init tgt:String in D` initializes a selected target. Use the two primitive operations in the prototype. The public convenience signature can follow real field uses. A library offering the helper must honor nonlocal exits and prove its promised write on every normal result path.

## User-defined display and diagnostic representations

A source location often needs both a short label such as `12:7` and a diagnostic such as `SourcePosition(line=12, column=7)`. Publish `DisplayRenderable` and `DiagnosticRenderable` on the type view used by those callers. An exception used only in error reports needs just the diagnostic capability. Neither type has to be a writer. [Rendering signatures and builtin implementations](../spec/libraries/String.md#building-and-rendering)

The diagnostics module imports the exception from `PathComponents.cod` with extension authority.
It selects the public `UInt64` and `String` views from `string` because the method below calls
`.emitStr()` on the byte offset and `.emitRepr()` on the spelling.

```cod
import "./../PathComponents.cod" InvalidPathComponentException
using "./../PathComponents.cod" InvalidPathComponentReason { ContainsSeparator, ContainsNul }
using "string" { DiagnosticRenderable, UInt64, String, emit }

data InvalidPathComponentException <: DiagnosticRenderable;
export const proc InvalidPathComponentException.emitRepr() -> void {
    emit("subpath: ")
    case self.reason of {
        ContainsSeparator -> { emit("separator") }
        ContainsNul -> { emit("NUL") }
        _ -> { emit("empty component") }
    }
    emit(" at byte ")
    self.byte_offset.emitStr()
    emit(" in ")
    self.spelling.emitRepr()
}
export InvalidPathComponentException
```

The `os/path` entry selects the exception for the `throws` clause of `subpath` and re-exports
the same type with its diagnostic conformance.

```cod
using "./diagnostics" InvalidPathComponentException
export InvalidPathComponentException
```

A client that catches the exception needs only
`using "os/path" InvalidPathComponentException` and `using "string" repr` to call `repr(error)`.
The two builtin renderer selections stay in the diagnostics module.
[Path diagnostic and expected output](../spec/libraries/Paths.md#standard-path-diagnostic)

Consider a diagnostic already writing to a file. A nested `repr(child)` collects into a private builder. Only an explicit `emit(text)` sends that collected result to the file. A direct `child.emitRepr()` streams there immediately. If the nested renderer raises an exception, cleanup restores the file writer before the outer handler emits its next message. A write that failed after accepting a prefix leaves that prefix observable. Apply the same restoration on normal completion and on failure of final String construction. A custom representation promises reconstruction or version stability only when its own contract establishes it. Future fixed-width fraction rendering must preserve the stored numerator and denominator under the [fraction output contract](FixedWidthFractions.md).

## Library and intrinsic boundary

The bundled `string` module defines the rendering capabilities, implements decimal digits and quoting, and selects the destination. `UInt64` and `String` participate under their actual builtin identities. Decimal and quoting behavior can stay in ordinary CoD. Placement consumes the canonical `Reuse` identity directly, which explains its home in `cod/lang`. [Named library capabilities](../spec/Storage.md#named-library-capabilities)

The compiler/runtime boundary has three responsibilities that source spelling alone cannot prove:

| Operation | Required check or support |
| --- | --- |
| Access validated text or pass it to a writer | Supply a bounded synchronous readonly loan with the true owner and UTF-8 byte length. Preserve interior zeroes. Only the established C string boundary prepares a terminator. The native write primitive must report progress or failure. |
| Create immutable text in a specified owner | Check allocation permission, size arithmetic and lifetime, establish complete immutable backing before publishing the result, and use a relocatable representation in a region. Reuse existing String construction for validated input. |
| Produce a standard result in the use-site owner | For `++`, `str(x)` and `repr(x)`, let the selected library adapter receive checked storage in the full lexical scope of the use. A compiler may specialize or inline it. Preserve operand evaluation, applicable method identity, failures, target lifetime and cleanup. The use-site owner evidence comes from a checked builtin operation available on the same terms to a replacement. |

The [existing builder](https://github.com/e-wrks/cod/blob/9b0c8bbbf0c46aac96972eb21455c5fb9cb14f62/bundled/string/Builder.cod) uses storage operations. Its representation and the definition of `@sout` can change together. A builtin operation that mentions a particular replaceable `StringBuilder` in its own required signature would break this boundary. Preserve the two `97` and `17` observations above when changing the provider. Compiler support for the boundary is a delivery obligation.

A new intrinsic is warranted only for an operation that genuinely needs compiler-owned evidence or native access. Use one checked semantic identity and one shared definition across seed and booter for each operation that needs catalog publication. The library may choose chunks or contiguous scratch and eliminate intermediate materialization when the observable owners, bytes, effects and failure behavior permit it. Byte layout, buffering size and permanent ABI are implementation decisions.

## Failure, cleanup and acceptance

The library defines its own nominal `export data Utf8WriteError <: Error { code:u64 }` with the ordinary `Error` identity from `std:exceptions`. A terminal UTF-8 output failure raises that type. Calls to `.writeUtf8()`, `emit`, the rendering members and the collectors can propagate it without a catch or a `throws` clause. A formatter usually cannot recover from losing its destination. The application boundary that knows how to abandon a report, handle a closed pipe or fail an export can catch the concrete error there. A higher-level operation promising durable publication can translate it into its own checked failure under its normal contract.

```cod
using "string" Utf8WriteError;

# The caller has installed the stream. The recovery helper records the code
# through an independent channel.
try { position.emitRepr() }
catch (e:Utf8WriteError) { record_output_failure(e.code); };
```

A completed write contributes the supplied bytes in order, including U+0000. On successful return the writer has consumed the bytes or established independently live buffering. A short write reports progress; continue from the first unwritten byte when the backend permits it. For a nonempty write that cannot make progress, follow the backend’s wait-or-fail contract. On terminal failure, propagate the error once and preserve the accepted prefix, even if it ends inside a multibyte character. Scope cleanup restores the previous `@sout`. Flush, close and file publication retain the external owner’s contracts. Any adapter queuing bytes beyond a call must establish sufficiently long-lived storage.

The unchecked classification applies to this writer failure. Allocation failure retains its own category; a custom formatter or provider that calls an unrelated checked operation still owes the declared handling contract. The standard adapter does not catch arbitrary exceptions and relabel them as output errors.

For collection, finish before installing the field. If formatting or final construction throws, that final installation has not occurred. The former field and its borrowers remain usable unless the user's code independently changed them. Ordinary cleanup still runs for scratch resources, and prior initializer or output effects keep their semantics.

Verify the same manifest rendered both ways. Compare bytes for empty input, non-ASCII text and an embedded NUL. Reuse a builder after finishing and an operand after concatenation, then end the source scope and verify the finished text under D. Redirect a nested formatter to an inner builder, inject a write failure, catch it outside the installation and emit again to the restored outer target. Exercise short writes and failure following a successful prefix. Stream many records with a bounded writer and per-record scratch, without constructing the complete manifest. Test propagation from a formatter without a catch or `throws`, optional recovery by `catch (e:Utf8WriteError)`, and an unrelated checked operation that still needs coverage. A streaming call that needs the output with no live binding, an escaping reference to a dead workspace, and an attempt to access the symbol from a func must reject.
