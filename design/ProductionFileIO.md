# Files, standard streams and logging in the production libraries

The [data explorer](ProductionCompilerRoadmap.md#bokehcod) associates A, B and C with 11, 21 and 31. Give its command-line importer the following CSV, first as a file and then through a pipe.

```csv
id,value
A,11
B,21
C,31
```

Selecting B should write one JSON record `{"id":"B","value":21}` to stdout. An optional progress message `read 3 rows` goes to a separately selected destination. The next command in the pipeline can parse the record unchanged. A binary export of the same table needs to write its row count at the beginning after processing the last row.

[Issue #137](https://github.com/e-wrks/cod-lang/issues/137) records the plan for bundled libraries in the future `e-wrks/cod` distribution. Keep these libraries out of the C++ seed and CoD booter. The [Lean seed](ProductionCompilerRoadmap.md#building-from-lean-4) covers the operations used by the production sources. The [milestone order](ProductionCompilerRoadmap.md) stays intact. Names below guide library design. The starting point is [v0.7.3](https://github.com/e-wrks/cod-lang/releases/tag/v0.7.3).

## Three ways to use a file

| Resource | Caller | Planned behavior |
| --- | --- | --- |
| `InputFile` | Read a table, inspect a binary header or revisit an earlier byte range | Prefer a read-only memory mapping (`mmap` on POSIX) for a stable regular file. Lend bounded bytes under the live input owner. An empty file gives an empty range. |
| `OutputFile` | Produce an unknown number of rows | Buffer sequential byte and UTF-8 writes. Expose flush and explicit completion so a caller can observe late failures. A failed write can leave an accepted prefix. |
| `FileBuilder` | Fill in the binary header after the records | Create a temporary file on the destination filesystem. Use a writable mapping that updates that file. Start with fixed capacity. End all writable loans before trimming to the used length, flushing and atomically installing the result. |

Use [filesystem paths](../spec/libraries/Paths.md) and [native handles](../spec/NativeInterop.md#native-handles) with a C provider. Each successful owning acquisition creates one cleanup obligation. A synchronous `here` body can borrow bytes from that particular owner. Copy any data needed beyond the loan into a suitable destination owner. Keep completion outside the loan, even through an alias. A builder that lends writable bytes and lets its callback publish the file before the final write would expose an incomplete result. The library can keep the owning handle private until the callback returns. Revisit growth only when a caller needs both random access and unknown capacity.

**Take no file locks.** A mapped reader requires the opened file object to stay unchanged, including its length. Replacing a directory entry can leave an existing reader on the old object. Truncating that object in place can invalidate a live range. Use ordinary reads when stability cannot be established or mapping is unavailable. A pipe only offers sequential input. A consumer needing random access can explicitly collect its bytes.

For `FileBuilder`, reject a used length beyond capacity. On abandonment or failure before installation, discard private work and preserve the destination. Make creation at a fresh name and replacement of an existing entry explicit choices. Scope cleanup alone never publishes. Reuse the [private construction pattern](../spec/Regions.md#publishing-a-private-graph) for arbitrary bytes, without requiring a DBMR header, schema or graph. Review power-loss durability separately from visibility.

## Formats over bytes

Keep input, decoding and result ownership separate. Read the same CSV record from memory, a mapping or stdin. Include a quoted field containing a line break split across input chunks. It remains one field. Share the CSV and TSV reader and writer machinery. Specify each format’s quoting policy and round-trip the decoded fields. Preserve arbitrary bytes such as `00 FF 00` through binary I/O. Make byte order explicit when encoding numbers.

Plan JSON and YAML readers and writers as independently selectable libraries. Decide their supported profiles with representative documents. Keep YAML optional. A decoder can borrow an unmodified field for its permitted lifetime. Escapes may require new storage. Validate UTF-8 when constructing [String](../spec/libraries/String.md#immutable-text) and distinguish malformed text or syntax from host I/O failure and ordinary end of input.

## Standard streams and Logging

Borrow stdin, stdout and stderr from the host. Keep raw bytes available even when an application also uses text. Support redirection and pipes without assuming a known size or seeking. Ending a local borrow leaves the host stream open. Give the caller a way to flush buffered output. Keep [`std:io` output](../spec/BuiltinModules.md#standard-exceptions-and-output), the current [`@sout` writer](../spec/libraries/String.md#building-and-rendering) and log routing independently selectable.

### A scoped Logger

A call such as `info("read 3 rows")` should work unchanged when the command writes progress to a terminal, a JSON log or both. Install one object with its destinations and policy. Selecting the [cap](../spec/Calls.md#cap-declarations-and-parameters) establishes the vocabulary. The application supplies the live binding.

```cod
using "cod/lang" { SourceLocation, source_location }

export type Logger;
export const func Logger.enabled(site:const SourceLocation in static, level:LogLevel) -> bool;
export proc (Logger in L).log(entry:const LogRecord in E) -> void
    ∀[owner L, const owner E];

export ref symbol @logger:Logger in O ∀[owner O];
export cap Logging { using @logger }
```

These are planned [named members](../spec/Storage.md#named-library-capabilities). `LogLevel` orders optional messages from `Trace` through `Debug`, `Info`, `Warning` and `Error`. The configuration value `off` disables optional messages. Follow the [current writer](../spec/libraries/String.md#building-and-rendering) pattern with an independent symbol. A command uses `effect @logger = terminal_logger`. A nested test can install a collector. Restore the previous selection on [every exit](../spec/Calls.md#installing-a-declared-symbol), keeping each object and its destination alive through use. An entry with an [unsupplied requirement](../spec/Calls.md#incoming-bindings-and-checked-departures) fails checking.

Deliver one complete record with `(@logger).log(entry)`. The producer supplies the information. Each destination chooses its presentation.

| Part of a record | Example |
| --- | --- |
| Severity, message and logging origin | The importer reports three rows. Its call site selects the verbosity rule. |
| Optional primary source span and excerpt | A malformed field in the CSV input, including a span across lines. |
| Ordered related notes and suggestions | Show where a column was declared and how to supply the missing value. Keep any related locations with their notes. |

A log call borrows the record synchronously. Copy retained content into the collector’s actual owner. A static origin can be borrowed directly during preparation. Storing it in another owner follows the [ordinary field rules](../spec/Storage.md#stored-fields), including placement of the filename. Keep terminal escapes and compiler-specific objects out of the record.

### Caller location and verbosity

Use the [source location intrinsic](https://github.com/e-wrks/cod-lang/blob/8422cbecadea201d3c84c93b69e2e8266fdce48f/spec/BuiltinModules.md#source-locations) from [#139](https://github.com/e-wrks/cod-lang/issues/139) and [PR #140](https://github.com/e-wrks/cod-lang/pull/140). A logging helper can request `site:const SourceLocation in static {{ return source_location() }}`. Forward that selection through wrappers. A definition-context default would attribute every call to the helper.

Match the origin by `pkg_uuid` and `filename`, the resolved package-relative file path including its basename. Keep `__main__.cod` and `__modu__.cod` distinct. Renaming an import, moving a checkout or specializing a generic must preserve the rule selected for a written site. The path already identifies the module within the package. Only show an absolute path when its package root is known. Treat the virtual `adhoc` zero UUID as local to the loose-source compilation.

**External configuration.** Load options into the logger at setup. Give command-line settings priority over environment settings, then use application defaults. For each setting take the first source with a matching rule. Within that source prefer a package-qualified match, then an exact file over a directory prefix, then the longest matching prefix over a global default. Resolve a human-readable package qualifier to one package UUID. Reject ambiguous qualifiers. A scoped replacement supplies its own policy.

For example, these spellings illustrate separate settings for the compiler and the program it launches.

```sh
COD_LOG='info,storage/*=warn,storage/index.cod=trace' \
COD_COMPILER_LOG='warn,frontend/*=info,frontend/Inference.cod=trace' \
cod --log='frontend/Inference.cod=debug,backend/*=off' demo.cod
```

With real origin metadata the compiler uses `debug` for `frontend/Inference.cod`, `info` for other frontend files and disables optional backend messages. The program still traces `storage/index.cod`. The compiler consumes its options and preserves application arguments. A saved executable reads its own configuration at launch. Allow per-module controls for showing origins and collecting timings. Keep timestamps, color, output format and routing with the destination. Leave precise option spellings to the command design.

A single fixed origin cannot distinguish compiler modules for verbosity control. The [bootstrap allowance](ModuleWorlds.md#building-the-compiler-before-locations-are-available) concerns `cod-seed`. The [Lean seed](https://github.com/e-wrks/cod/blob/main/design/LeanSeed.md#preserve-real-source-locations) supplies real compiler log origins. Check per-module verbosity with the first seed-built production compiler. Programs compiled by either production entry receive real locations from the start.

For expensive details, a helper can check `(@logger).enabled(site, level)` before invoking a synchronous `here` body. Skip that body if no destination wants it. When several want it, produce the details once. Ordinary eager arguments still evaluate in call order. The actual log operation applies the policy even if the client skipped the query.

### Rendering at the destination

Start with `TerminalLogger`, `TextLogger`, `JsonLogger` and `CollectingLogger`. A `MultiLogger` can send one borrowed record to multiple destinations. For the same finding, a terminal can highlight the primary span while a JSON file receives structured fields without styling. Clients supply neither a style argument nor separate colored and plain messages.

Detect capabilities on the actual output destination. For example, redirected stdout can carry the JSON result while stderr still points to a terminal. In automatic mode, check terminal attachment and supported styles before using color, bold or underline. Honor a nonempty [`NO_COLOR`](https://no-color.org/) for automatic color. Let an explicit `--color=always` or `--color=never` override the automatic policy. Fall back to plain text on redirected or unknown destinations in automatic mode. Keep severity labels and caret markers readable without color.

A location carries a one-based `line` and UTF-8 `byte_column`. Compute caret alignment from the corresponding source revision, accounting for tabs and display width. Editors translate to their negotiated [position encoding](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.17/types/position.md). For the prefix `界🚀`, the next character starts at byte column 8 and zero-based UTF-16 offset 3. When the original text is unavailable, preserve the coordinates without guessing a display column.

### Compiler diagnostics through Logging

Both production commands and the [interactive compiler](ProductionCompilerRoadmap.md#interactive-cod) send selected diagnostics through the current `@logger`. Install a terminal logger on borrowed stderr for the command. Restore the previous binding before `cod` starts the program. The program supplies its own effects.

**Collect before reporting.** The [two missing initializers](ParserCombinatorLibSupport.md#recovering-two-missing-initializers) in `answer` produce two located errors. Retain the later `return 42` for tools. Logging every failed parser alternative would expose errors from [abandoned choices](../spec/libraries/Parser.md#backtracking-at-choice). Let recovery select the findings first. Preserve reporting order regardless of worker completion order.

**Keep the two locations separate.** A compiler module such as `frontend/Inference.cod` emits a finding about the user’s `fees.cod`. Only the first is the logging origin. The second supplies the diagnostic span. Preserve the compiler’s structured evidence for tools. In the [parcel example](ModuleWorlds.md#identifying-a-method-in-an-error), submit one record connecting the instantiation site to `fees.cod::Weight::weigh`, `shipping.cod::ByVolume::weigh` and the [full family UUID](../spec/Modules.md#method-identities-in-error-reports). The logger can display notes together without knowing the compiler’s type system.

**Keep required diagnostics visible.** The compiler decides which findings to report, including any applicable warning policy and backend failures. Distinguish required reports from optional tracing in the record. The command logger delivers required reports even with `--log=off`. Changing logging verbosity cannot change program acceptance.

**Standalone compiler commands exit with status 74 on a failed diagnostic write or final flush.** Even a required warning about valid source can encounter this failure. Stop without retrying, replaying a prefix, switching destinations or logging the failure recursively. Finish delivery before launch or publication. `cod` skips execution and `cfe` preserves the previous executable.

Allow command-scope cleanup to finish before the CLI entry calls [`exit`](../spec/BuiltinModules.md#host-modules). A library logger must never terminate its host. Keep the structured findings available to tools. See [the compiler's delivery decision](https://github.com/e-wrks/cod/blob/main/design/Diagnostics.md#delivery).

With working stderr or a collector, expect exactly two reports for `answer` in source order, empty stdout and a failed compilation. On that input `cod` skips execution and `cfe` preserves any existing executable. A failed second write leaves both findings available even if only the first reached the user.

## First production review

Run the importer through `cod` and a saved `cfe` executable. Compare the JSON, the separately captured log and the binary export. Reopen the export and check the count of three and B's value of 21. Repeat with failed completion and an abandoned builder. Record the results in `e-wrks/cod`.

Use checked [`IOException`](../spec/BuiltinModules.md#standard-exceptions-and-output) where concrete file operations report host I/O failure. A caller exporting rows can handle failure during a write, flush or explicit completion together. The existing [`Utf8StreamOut.writeUtf8` contract](../spec/libraries/String.md#building-and-rendering) has no checked departure. A file adapter must respect that ceiling. See [production file I/O](https://github.com/e-wrks/cod/blob/main/design/Native.md#file-pipe-or-table-export).

Review the handle receiver form with the first concrete caller. If independent writers need a shared interface with checked failures, follow the [named library capability rules](../spec/Storage.md#named-library-capabilities). These callers need no inheritance between concrete handles. A single input can contain both a binary header and UTF-8 text.
