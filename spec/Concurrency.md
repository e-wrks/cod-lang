# Actors, swarms and typed channels

## Launch and completion

A go process starts an Actor on a dedicated OS thread in an actual target swarm. Every launch requires that target, including a niladic entry. Each invocation starts with fresh initial TLS, including on a reused worker. The launcher keeps its active bindings and can continue independently. A named entry procedure takes explicit arguments. A double-braced entry may take an owner list. The main process owns the swarm and a launched child borrows it. The provider can schedule across threads, processes and machines. Worker selection is private to the provider. The final spelling for selecting the target in a launch remains open.

`runtime.actor_done() -> ⊥` completes the current Actor from any depth. Applicable finally blocks, registered defers and resource releases run. Ordinary catches do not intercept the completion request. Cleanup errors retain their handling and reporting rules. A sibling Actor continues. At the application root, completion during initialization skips remaining initializers and the command body and drains established cleanup. A successful drain finishes the command successfully. [Host termination operations](BuiltinModules.md#host-modules)

## Ownership and transfer

| Use | Association | Rule |
| --- | --- | --- |
| Ordinary region for local work | Omit the swarm at construction. | A procedure in the same go process can borrow, consume or return it. Running inside a swarm gives a local region no implicit association. |
| Ordinary region sent as a packet | Independent of swarms. | If it satisfies the chan’s message contract, the endpoint can send it within or across swarms. Reception publishes the whole validated packet. |
| Swarm region | The actual swarm in `own region within(s) r <- ...` releases it. | An owning launch can hand the binding to a child borrowing that swarm. Every chan rejects it. |

A swarm-bound resource must be handed off through the same live swarm and released by that swarm. Distinct instances of the same swarm type remain distinct. The provider must declare applicable transfer support for each owning argument and a placement compatible with all of them. The launch rejects an unsupported transfer at the argument. An accepted transfer consumes the sender’s owning binding at handoff. A native mapping or matching graph schema alone cannot establish ownership, reachability or transport capability.

## Typed messages

A typed `chan` carries ordinary regions within or across swarms. Check the message type at the endpoints and validate the complete received representation before publishing it. A swarm region cannot be sent, including between threads of the same swarm. Endpoints can be modeled independently.

An ordinary send is fire-and-forget. Report a systemic communication fault when evidence indicates that subsequent sends are likely to fail. A normal send supplies no per-message receipt. An application needing a result, acknowledgement, ordering, retry or duplicate handling defines its own protocol. The selected inter-Actor network path uses an AKCP stream over UDP for semi-reliable region transfer. Endpoint declaration syntax, exact systemic-fault criteria and queue/backpressure policy remain open.

| Observation | Meaning at the confirmed boundary |
| --- | --- |
| A send completes without a system-fault report | The sender obtains no delivery or processing evidence and need not follow that individual transmission. |
| A systemic communication fault is reported | The communication facility has a fault expected to compromise subsequent sending; its precise scope and evidence need a contract. |
| A deadline expires while an application awaits a reply | The application has not observed the required reply; execution and external effects may already have happened. |
| A worker sends a result, refusal or cancellation response | This is an application protocol message, not a chan-generated receipt. |
| A connection closes | A transport observation. Its relation to an Actor, chan, in-flight work and system-fault reporting must be defined explicitly. |
