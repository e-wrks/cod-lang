# Files, standard streams and logging in the production libraries

The [data explorer](ProductionCompilerRoadmap.md#bokehcod) associates A, B and C with 11, 21 and 31. Give its command-line importer the following CSV, first as a file and then through a pipe.

```csv
id,value
A,11
B,21
C,31
```

Selecting B should write one JSON record `{"id":"B","value":21}` to stdout. An optional progress message `read 3 rows` goes to a separately selected destination. The next command in the pipeline can parse the record unchanged. A binary export of the same table needs to write its row count at the beginning after processing the last row.

[Issue #137](https://github.com/e-wrks/cod-lang/issues/137) records the plan for bundled libraries in the future `e-wrks/cod` distribution. It adds no delivery work to the C++ seed or CoD booter and leaves the [milestone order](ProductionCompilerRoadmap.md) intact. Names below guide library design. The starting point is [v0.7.3](https://github.com/e-wrks/cod-lang/releases/tag/v0.7.3).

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

Start with the [cap declaration example](../spec/Source.md#cap-declarations-and-binders) for the planned logging module.

```cod
export cap Logging { export proc @log(message:String) }
```

The importer can report progress with `behave Logging::@log("read 3 rows")`. The [cap](../spec/Calls.md#cap-declarations-and-parameters) names the requirement. The application installs a handler, for example one writing to stderr. A nested test can install a collector instead. Check restoration on normal and exceptional exit. Importing the cap supplies no handler. An entry with an unsupplied requirement must fail [incoming binding checks](../spec/Calls.md#incoming-bindings-and-checked-departures).

## First production review

Run the importer through `cod` and a saved `cfe` executable. Compare the JSON, the separately captured log and the binary export. Reopen the export and check the count of three and B's value of 21. Repeat with failed completion and an abandoned builder. Record the results in `e-wrks/cod`.

Before specifying the API, settle the handle receiver form, checked `IOException` paths and the logging handler's failure policy. The existing `Utf8StreamOut.writeUtf8` contract has no checked departure. A file adapter must respect that ceiling. If independent writers need a shared interface with checked failures, follow the [named library capability rules](../spec/Storage.md#named-library-capabilities). These callers need no inheritance between concrete handles. A single input can contain both a binary header and UTF-8 text.
