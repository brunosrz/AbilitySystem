# Ability System — Release Notes

[Português](release_note.pt.md) · [README](README.md)

This release contains the Ability System source and, where included in the release assets, a compiled Godot GDExtension plugin. The version recorded in `VERSION` is the project version; the files attached to this release are authoritative for its actual binaries and build targets.

## Included functionality

- `ASComponent` manages registered tags, attributes, ability activation, effects, events, cues, and the state operations described by its class reference.
- `ASAbility`, `ASEffect`, `ASAttributeSet`, `ASContainer`, `ASPackage`, and `ASDelivery` provide resource-driven gameplay configuration and delivery.
- `ASStateSnapshot` and `ASStateCache` provide capture and restore operations for Ability System state. They do not synchronize a whole game or provide a complete multiplayer prediction/rollback implementation.
- LimboAI integration classes are documented under `src/limboai/doc_classes/`; their availability depends on the build and distribution being used.

## Compatibility and build assets

The GDExtension API target in this repository is Godot 4.6. No universal platform/architecture matrix is promised by these notes. Check the assets attached to this release for the binaries and export targets actually built. For the Zyris Engine native module, use an engine build that includes the corresponding Ability System source and follow that engine's build instructions.

## API and migration reference

Class signatures, inheritance, properties, defaults, signals, enums, and documented behavior are defined by the XML files in [`src/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes) and, for LimboAI, [`src/limboai/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/limboai/doc_classes). Read the corresponding XML for APIs used by your project. See [`BUSINESS_RULES.md`](https://github.com/brunosrz/AbilitySystem/blob/master/BUSINESS_RULES.md) for gameplay constraints and [`LLM.md`](https://github.com/brunosrz/AbilitySystem/blob/master/LLM.md) for the consumer-oriented usage guide.

## Feature reference

The following list identifies the principal public classes and their documented roles.

It is an index for this release, not a substitute for individual class XML.

| Class                         | Documented role                                                                  |
| ----------------------------- | -------------------------------------------------------------------------------- |
| `AbilitySystem`               | Global tag registry and project-level utilities.                                 |
| `ASComponent`                 | Actor component for abilities, attributes, effects, tags, events, and snapshots. |
| `ASAttribute`                 | Attribute identity, base value, and bounds.                                      |
| `ASAttributeSet`              | Attribute definitions, attribute drivers, and unlocked abilities.                |
| `ASContainer`                 | Actor archetype containing attributes and gameplay resources.                    |
| `ASAbility`                   | Ability definition, activation checks, costs, cooldown, and callbacks.           |
| `ASAbilityPhase`              | Ability phase resource.                                                          |
| `ASAbilitySpec`               | Runtime ability state.                                                           |
| `ASEffect`                    | Attribute modifiers, conditions, granted/removed tags, duration, and stacking.   |
| `ASEffectSpec`                | Runtime effect state.                                                            |
| `ASPackage`                   | Reusable effects, cues, and delivery event collection.                           |
| `ASDelivery`                  | Targeted package delivery node.                                                  |
| `ASCue`                       | Base cue resource.                                                               |
| `ASCueAnimation`              | Animation-oriented cue resource.                                                 |
| `ASCueAudio`                  | Audio-oriented cue resource.                                                     |
| `ASCueSpec`                   | Runtime cue context.                                                             |
| `ASTagSpec`                   | Unique tag collection.                                                           |
| `ASTagUtils`                  | Tag validation and tag history utilities.                                        |
| `ASStateSnapshot`             | Captured Ability System state resource.                                          |
| `ASStateCache`                | Recent state cache used by the component.                                        |
| `ASStateUtils`                | State comparison and serialization utilities.                                    |
| `ASBridgeState`               | LimboAI state with Ability System support.                                       |
| `BTActionAS_ActivateAbility`  | LimboAI task that activates an ability by tag.                                   |
| `BTActionAS_DispatchEvent`    | LimboAI task that dispatches an Ability System event.                            |
| `BTActionAS_WaitForEvent`     | LimboAI task that waits for an Ability System event.                             |
| `BTConditionAS_CanActivate`   | LimboAI condition that queries ability activation.                               |
| `BTConditionAS_EventOccurred` | LimboAI condition that queries recent event history.                             |
| `BTConditionAS_HasTag`        | LimboAI condition that queries a tag.                                            |

## Consumer setup checklist

Select one distribution for the project.

For a standard Godot build, install the GDExtension package.

For Zyris Engine, use a native build that contains the matching module source.

Do not load the plugin and native module together in the same game project.

Check the plugin's `.gdextension` descriptor and the Godot API target.

Use release assets to determine which compiled binaries are available.

Add an `ASComponent` to each actor that participates in Ability System behavior.

Define game-specific attributes with `ASAttribute` resources.

Group attribute definitions in an `ASAttributeSet`.

Define actor catalogs with `ASContainer` when the setup is reusable.

Register tags and assign the tag types required by their uses.

Add abilities to the catalog before calling ability query or activation methods.

Configure effect identity and conditions in effect resources.

Use the resource XML to check modifier operation and duration enum values.

Group delivery payloads with `ASPackage`.

Configure `ASDelivery` for the intended scene and target groups.

Use cues for documented feedback responsibilities.

Use events for registered, transient occurrences.

Connect component signals using their exact XML signatures.

Keep game-specific policy in the consuming game.

## Tag type summary

| Type          | Use                                                                 |
| ------------- | ------------------------------------------------------------------- |
| `NAME`        | Resource identity, including ability/effect identity.               |
| `CONDITIONAL` | Persistent or temporary condition queried by gameplay requirements. |
| `EVENT`       | Occurrence identifier for event dispatch and reactive queries.      |

Use the tag registration and XML contracts to verify which fields accept each type.

Do not treat the three tag types as interchangeable.

Do not assume dot-separated names define behavior without a documented query.

## Activation and effect behavior

`can_activate_ability_by_tag()` queries an available ability and its documented requirements.

`try_activate_ability_by_tag()` requests an activation by registered ability tag.

Use resource-based variants when a concrete `ASAbility` reference is available.

The resource and runtime spec have different responsibilities.

Use XML to confirm the checks performed by a particular method.

Direct application methods and validated activation methods are not equivalent.

Effects support documented instant, duration, and infinite duration policies.

Periodic application and stacking are configured through the `ASEffect` resource.

Effect tag conditions and attribute requirements should be checked before relying on a particular application path.

Use signals such as `ability_activated`, `effect_applied`, and `tag_changed` only with the documented payload types.

## Snapshot and networking scope

The component can capture state for internal cache and assigned snapshot storage.

The internal cache is documented as a circular buffer with a default capacity of 128 entries.

`apply_snapshot(tick)` restores the documented Ability System state for a captured tick when available.

The snapshot API is not an implementation of a multiplayer transport.

It does not choose client/server authority or define RPCs for the game.

It does not automatically replicate game nodes or unrelated game data.

It does not prove that every gameplay operation is deterministic across peers.

Games remain responsible for the authority and reconciliation rules around those calls.

Do not interpret capture/restore support as full multiplayer prediction and rollback support.

## API and documentation changes for consumers

Check the XML class reference for the exact version selected by the project.

Use generated RST as a rendered view, not as the canonical source.

Use `BUSINESS_RULES.md` for gameplay invariants and tag policy.

Use `LIMBOAI_BUSINESS_RULES.md` for AI task and state lifecycle conventions.

Use `LLM.md` when an LLM is generating game code against the plugin or module.

Use `AGENTS.md` only for instructions about contributing to this source repository.

Do not treat a repository contributor instruction as a gameplay API contract.

Do not assume a sample tag, attribute, resource, or scene is included in every game.

Register game-specific vocabulary and resources in the consuming project.

### API naming reference

| Pattern            | Consumer interpretation                                        |
| ------------------ | -------------------------------------------------------------- |
| `can_`             | Query a documented possibility or precondition.                |
| `try_`             | Attempt an operation through a documented path.                |
| `get_`             | Retrieve the documented value or object.                       |
| `has_`             | Query documented possession or availability.                   |
| `is_`              | Query a documented state.                                      |
| `apply_`           | Apply or restore according to that method's specific contract. |
| `add_` / `remove_` | Mutate a collection or definition as documented.               |
| `_by_tag`          | Select by registered tag identity.                             |
| `_by_resource`     | Select by a concrete resource reference.                       |

These prefixes are intent conventions, not a substitute for method descriptions.

Check return type, defaults, and argument order in XML.

Preserve the exact class, method, property, signal, and enum spelling.

Do not invent a convenience method or overload absent from the reference.

## Build and package availability

The GDExtension API target configured by the source repository is Godot 4.6.

The exact compatibility of a downloaded binary depends on the package descriptor and engine version.

The release assets and checksums identify the artifacts published for a given release.

The CI workflows describe intended build jobs, not a guarantee that a job passed for every commit.

The project may build some editor binaries and some export template binaries separately.

Inspect the actual files in the release package before enabling a target in a game's export preset.

For native Zyris Engine use, the native engine build determines available platforms and architectures.

These notes do not promise identical platform coverage between the two distributions.

## Reporting a compatibility issue

Include the exact Godot or Zyris Engine version.

Include the release asset name or source commit.

Include the operating system and architecture.

Include whether the project uses GDExtension or the native module.

Include the relevant XML class and method names.

Include a minimal reproduction and the exact error output.

State whether the issue occurs in the editor, an exported build, or both.

Separate missing binaries from API incompatibility and runtime behavior.

This information makes the report actionable without guessing the target environment.

## Scope of these notes

These notes describe the documented Ability System interfaces and the limits of claims made for them.

They do not introduce a new networking service or multiplayer protocol.

They do not claim that the Arena Fighter game is part of every Ability System release package.

They do not claim that every platform job is green for every revision.

They do not imply complete API parity between GDExtension and native module builds.

Use the exact source revision, engine build, and release assets relevant to the project.

When a feature's behavior is unclear, inspect the class XML before writing game code.

When the XML is incomplete, state the uncertainty and verify against implementation and tests.

Do not present an assumption as a supported feature.

For setup steps, see the [README](https://github.com/brunosrz/AbilitySystem/blob/master/README.md).

For Portuguese, see the [Portuguese release notes](https://github.com/brunosrz/AbilitySystem/blob/master/release_note.pt.md).
