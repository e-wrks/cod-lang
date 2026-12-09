# Builtin modules and intrinsic identities

A program selects a host facility or intrinsic by its published identity. An import alias retains that identity. Declaring an ordinary module or method with a familiar name grants only the permissions of its own declaration. The bundled `cod/lang` namespace is reserved for declarations closely tied to a language intrinsic. The [module selection rules](Modules.md) also govern ordinary bundled source such as `string`, `monad` and `os/path`. [Intrinsic identities and bundled scope](../design/ModuleWorlds.md#scope-of-the-bundled-codlang-module)

| Selection | What a client receives |
| --- | --- |
| `using "std:exceptions" NullPointerException` | The canonical checked exception type for a potentially null dereference. |
| `using symbol "std:io" @print` | The identity of the output procedure symbol. An invocation uses the applicable active binding. |
| `using "os" { argv, exit }` | Host launch arguments and the procedure that terminates the hosting process. |
| `using "runtime" actor_done` | A procedure that completes the current Actor and runs its applicable cleanup. |
| `using "cod/lang" Reuse` | The canonical manager type for intrinsic storage reuse. |

## Standard exceptions and output

`Exception` is the general root. `Error <: Exception` is the unchecked root. A catch for `Exception` can handle both. An alias preserves classification. The name suffix is a convention for canonical builtins. The declared type determines handling obligations. [Builtin failure names](../design/ExceptionControl.md#built-in-failure-names-and-assertion-responsibility)

| Observable condition | Canonical failure |
| --- | --- |
| Dereferencing a possibly absent pointer on the null path | Checked `NullPointerException` |
| Index outside the admitted domain under default bounds checking | Unchecked `IndexOutOfBoundsError` |
| Explicit runtime type assertion fails | Unchecked `TypeAssertionFailedError` |
| Explicit integer conversion cannot represent the value exactly | Unchecked `InexactError` |
| Invalid capacity, exhausted region capacity, or exhausted memory | `InvalidCapacityError`, `RegionCapacityExceededError`, or `OutOfMemoryError`, respectively |
| Filesystem space or quota exhaustion during DBMR construction, or a backing I/O fault during private acquisition or growth | `DiskSpaceExhaustedError` or `BackingIOError`, respectively |

A program that selects `@print` can invoke it with `behave @print(7u64)` in a context that supplies its binding. Selection publishes no output on its own. For formatted text, the bundled string library defines its own writer interface and `@sout` binding. [Symbol identity and dynamic values](../design/SymbolicDynamicScope.md#symbol-origins-aliases-and-dynamic-values) · [String output](libraries/String.md)

## Host modules

The host prepares `os` and `runtime` before any CoD module initializer runs. A dependency can read `argv`. Its readonly sequence of `CString` preserves the argument count, order and empty entries. `launch_dir` records the launch directory. `executable` identifies the running executable and `launcher_executable` identifies its CoD launcher when present. `entry_module_path`, `entry_module_dir`, `project_root` and `cod_entry_name` distinguish source context from the logical command name. An installed command retains its logical name. Consult the availability rules before depending on source paths in a deployed command. [Launch data](../design/ModuleWorlds.md#host-environment-and-paths) · [Deployed commands](../design/ModuleWorlds.md#source-runs-and-deployed-commands)

A dependency can record the argument count in its initializer.

```cod
using "os" argv
val count <- argv.size
```

`getenv(name)` returns null for a missing key and immutable empty text for a present empty value. Invalid keys, malformed returned UTF-8 and host lookup failure raise checked `IOException`. `pwd()` queries the live directory. A successful result remains valid in the caller’s full lexical scope after a subsequent change of directory. The same module specifies `realpath`, `path_kind`, `home_dir`, `temp_dir` and `getpid`. [Host queries](../design/ModuleWorlds.md#host-environment-and-paths)

`os.exit(ec:Int32) -> ⊥` terminates the hosting OS process through C exit. Pending CoD defers do not run. `runtime.actor_done() -> ⊥` ends the current Actor. During root initialization it skips the remaining initialization and command body and drains established cleanup. Neither call has a normal successor. [Command completion](../design/ModuleWorlds.md#command-body-and-host-modules) · [Actor completion](../design/ActorChannels.md#finishing-the-current-actor)

## Intrinsic storage reuse

`Reuse` and the `@reuse` policy family belong in `cod/lang`. Placement selects the manager for an instance. The type’s reuse declaration selects eligible fields, and the manager governs reuse of the offered extents. Two managers in the same owner can implement different policies. A collection must pair its storage acquisition and retirement with the selected manager. The ordinary composition operators are selected from `monad`. [Reuse field selection](../design/RegionalOwnership.md#intrinsic-field-selection-for-reuse) · [Manager responsibilities](../design/ReuseImplementationPlan.md#required-manager-shape)
