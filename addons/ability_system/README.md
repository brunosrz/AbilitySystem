<p align="center">
  <img src="https://raw.githubusercontent.com/brunosrz/AbilitySystem/master/doc/images/logo.svg" width="600" alt="Ability System Logo">
</p>

# Ability System

Data-driven abilities, attributes, effects, tags, events, and delivery nodes for Godot projects.

The source repository is [github.com/brunosrz/AbilitySystem](https://github.com/brunosrz/AbilitySystem).

The public API is documented in the class XML files under [`src/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes).

Rendered class pages are available in the [generated reference](https://github.com/brunosrz/AbilitySystem/tree/master/doc/source/classes).

[Português](README.pt.md) · [Releases](https://github.com/brunosrz/AbilitySystem/releases) · [LLM usage guide](https://github.com/brunosrz/AbilitySystem/blob/master/LLM.md)

## Choose a distribution

The project provides two ways to consume Ability System.

They share the gameplay concepts and source implementation.

Do not assume every class or API is identical in every engine build.

### Godot GDExtension plugin

Use the compiled plugin in `addons/ability_system` with a standard Godot build.

Download a plugin package from [Releases](https://github.com/brunosrz/AbilitySystem/releases).

Copy its `addons/ability_system` directory into the same path in your Godot project.

Open **Project > Project Settings > Plugins**.

Enable **AbilitySystem**.

The plugin requires binaries compatible with the Godot API targeted by that package.

The source repository currently targets the Godot 4.6 GDExtension API.

Each release asset is the source of truth for the binaries it actually contains.

Check the release files before selecting an operating system, architecture, or export target.

Do not infer availability from a workflow name or from another release's assets.

### Zyris Engine native module

Use a Zyris Engine build that includes the Ability System native module.

Follow the module setup and build instructions for that Zyris Engine checkout.

Do not install the GDExtension plugin into a project that already uses the native module.

The engine checkout determines which Ability System revision and APIs are available.

Use the XML files and source revision corresponding to that engine checkout.

If the engine's module source differs from this repository, prefer the engine's checked-in source.

### Selecting the correct path

Choose the distribution before following installation or build instructions.

For a normal Godot download, the GDExtension plugin is the relevant path.

For a custom Zyris Engine build with the native module, use the engine module path.

Do not load two copies of the Ability System into the same project.

The plugin and module are alternative integrations of the system.

## What the system provides

Ability System organizes gameplay rules into resources and runtime components.

It provides typed tags, attribute definitions, abilities, effects, events, cues, and delivery helpers.

The API exposes class-specific operations for configuring and running those objects.

The system does not choose your game's attributes, tag vocabulary, combat rules, or network protocol.

Those remain decisions for the consuming game.

### Main classes

| Class             | Role                                                                                  |
| ----------------- | ------------------------------------------------------------------------------------- |
| `AbilitySystem`   | Project-level tag registry and utilities documented by its XML.                       |
| `ASComponent`     | Actor-level component for Ability System gameplay state and operations.               |
| `ASAttribute`     | Resource defining one attribute and its base value and limits.                        |
| `ASAttributeSet`  | Collection of attribute definitions, drivers, and unlocked abilities.                 |
| `ASContainer`     | Reusable actor archetype containing attributes, abilities, effects, cues, and events. |
| `ASAbility`       | Resource defining an action, its configuration, requirements, costs, and lifecycle.   |
| `ASAbilityPhase`  | Ability-derived resource used for phase configuration.                                |
| `ASAbilitySpec`   | Runtime instance and state associated with an ability.                                |
| `ASEffect`        | Resource defining attribute modifiers, tags, conditions, duration, and stacking.      |
| `ASEffectSpec`    | Runtime instance and state associated with an effect.                                 |
| `ASPackage`       | Reusable group of effects, cues, and delivery events.                                 |
| `ASDelivery`      | Node that delivers a package to eligible targets.                                     |
| `ASCue`           | Resource for gameplay feedback actions.                                               |
| `ASStateSnapshot` | Resource that stores a captured Ability System state.                                 |
| `ASStateCache`    | Circular cache used by `ASComponent` for recent state capture and restoration.        |
| `ASTagSpec`       | Runtime collection of unique tags.                                                    |
| `ASTagUtils`      | Tag type validation and tag history query utilities.                                  |

The table is an orientation map, not a complete API reference.

The XML files document all classes, properties, methods, signals, enums, and defaults.

### Resource definitions and runtime specifications

Resources define reusable configuration.

Runtime `Spec` objects represent execution-specific state.

An `ASAbility` resource is not the same object as an `ASAbilitySpec` runtime instance.

An `ASEffect` resource is not the same object as an `ASEffectSpec` runtime instance.

Read the class XML before storing or modifying either kind of object.

Prefer documented `ASComponent` APIs for gameplay operations.

Avoid changing runtime internals to bypass validation or lifecycle behavior.

## Gameplay setup flow

The following outline describes the resource setup path.

Use the Inspector and the actual class XML to confirm each property name and default.

### 1. Register gameplay tags

Create a vocabulary that reflects the game's gameplay domain.

Register tags through the Ability System editor and use the tag type required by each field.

The system uses three tag types with distinct roles.

| Tag type      | Consumer role                                                             |
| ------------- | ------------------------------------------------------------------------- |
| `NAME`        | Identifies Ability System resources such as abilities and effects.        |
| `CONDITIONAL` | Represents persistent gameplay state and is used by logical requirements. |
| `EVENT`       | Identifies an occurrence dispatched to reactive gameplay logic.           |

Treat those roles as separate contracts.

Do not use an event as persistent state.

Do not use a resource identity as a logical condition.

Use the registered tag spelling in resources and scripts.

Dotted tag names express an organizational hierarchy.

The hierarchy does not create classes or gameplay behavior by itself.

Use the project's tag registration and the relevant API to determine matching semantics.

### 2. Define attributes

Create an `ASAttribute` resource for each numeric value managed by the system.

Set its `attribute_name` and `base_value`.

Configure `min_value` and `max_value` when limits apply.

Group definitions in an `ASAttributeSet` resource.

Keep attribute names consistent across definitions, modifiers, costs, and game code.

Do not assume that sample names such as `Health` or `Mana` are built into the system.

The game defines its own attribute schema.

An `ASAttributeSet` can also declare unlocked abilities and attribute drivers.

Check its class XML for the exact structure and behavior of those fields.

### 3. Define abilities

Create an `ASAbility` resource for each action that should use the Ability System lifecycle.

Set a registered ability identity tag.

Configure required and blocked conditional tags as needed.

Add attribute costs when activation should consume a value.

Add attribute requirements when activation depends on a value but should not consume it.

Configure cooldown tags and duration using the properties documented by `ASAbility.xml`.

Use the documented activation callbacks when custom ability behavior is required.

Use `ASAbilityPhase` only when the action needs phase-based configuration.

Use the phase properties and callbacks exactly as defined by the XML.

Add the ability to the appropriate `ASContainer` or attribute set catalog.

Make sure the component has access to the ability before querying or activating it.

### 4. Configure effects

Create an `ASEffect` resource for a reusable change to attributes or tags.

Set a registered effect identity tag.

Add modifiers for the attributes the effect changes.

Choose a documented modifier operation and magnitude.

Configure required and blocked conditions using conditional tags.

Choose the correct duration policy for the effect.

An effect may be instant, duration-based, or infinite as documented by its enum.

Periodic effects use the documented period properties.

Granted tags describe state while an effect is active.

Removed tags and stacking policies have class-specific behavior; consult `ASEffect.xml`.

Effect requirements and ability activation requirements are separate checks.

Do not assume applying an effect directly runs every activation check.

For method-specific behavior, consult the corresponding `ASComponent` method description.

### 5. Group resources in a container

Use `ASContainer` to bundle an attribute set, abilities, effects, cues, and event tags.

Use it as a reusable setup for actors with the same initial catalog.

The `apply_container()` method initializes a component from a container as documented by XML.

Check its arguments and initialization behavior before calling it from game code.

Avoid assigning game-specific resources that belong to a different actor archetype.

### 6. Add and configure a component

Add an `ASComponent` node to each actor that uses the system.

Its class XML documents the supported parent relationship and public API.

Connect to its signals when game presentation needs to react to state changes.

Use the signal argument types and order exactly as documented.

Initialize the component from the intended `ASContainer` or through documented setup calls.

Do not rely on resource sharing behavior without checking the resource and component contracts.

### 7. Activate an ability

Use `can_activate_ability_by_tag()` to query whether an unlocked ability meets its activation checks.

Use `try_activate_ability_by_tag()` to attempt activation by identity tag.

Both methods are documented on `ASComponent`.

The `try_` method returns a boolean indicating whether activation was attempted successfully.

Use the resource-based methods when the game already holds an `ASAbility` reference.

The `by_tag` and `by_resource` APIs select different lookup forms.

Do not assume an overload exists unless it appears in the XML.

```gdscript
func activate_fire_ability(asc: ASComponent) -> bool:
	if not asc.can_activate_ability_by_tag(&"ability.fire"):
		return false
	return asc.try_activate_ability_by_tag(&"ability.fire")
```

The example tag must be registered and the corresponding ability must be available to the component.

Replace it with the tag and catalog used by your game.

### 8. React to changes

`ASComponent` exposes signals for documented changes such as ability activation, effect application, and tag changes.

Use the exact signal names and arguments from `ASComponent.xml`.

For example, the XML documents `tag_changed(tag_name, is_present)`.

```gdscript
func _ready() -> void:
	$ASComponent.tag_changed.connect(_on_tag_changed)

func _on_tag_changed(tag_name: StringName, is_present: bool) -> void:
	print("Tag changed: ", tag_name, " present: ", is_present)
```

Signals report Ability System events to the consuming game.

Use them to update presentation or other game-owned systems.

Avoid using a signal as a replacement for a documented state query.

### 9. Deliver a package

Use `ASPackage` to group effects, cues, and events for a delivery.

Add an `ASDelivery` node to a projectile, area, or other suitable scene node.

Assign its package and configure its documented target groups and lifetime.

`auto_connect` attempts to connect to `Area2D` or `Area3D` signals on the parent node.

`activate()` enables delivery; a positive duration argument overrides the configured lifetime.

`one_shot` controls automatic deactivation after a successful delivery.

`source_component` identifies the originating Ability System component where needed.

Read `ASDelivery.xml` for exact lifecycle and target validation behavior.

Do not assume any collision shape, group, or source is created automatically.

### 10. Use cues and events

Use cues for the feedback described by the cue class and resource configuration.

The project includes cue classes such as `ASCueAnimation` and `ASCueAudio`.

Check their XML before depending on a particular playback method or field.

Use registered `EVENT` tags for transient occurrences.

Use the documented event dispatch APIs and payload types.

Event history is useful for short-term reactive queries where supported.

It is not a durable event log, save-game journal, or server protocol.

## LimboAI integration

This repository contains Ability System bridge classes for LimboAI.

The bridge includes documented behavior-tree actions, conditions, and an HSM state class.

Examples include activating an ability by tag, dispatching or waiting for an event, and checking activation or tag state.

Read the corresponding XML in [`src/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes).

LimboAI itself has a separate class reference in [`src/limboai/doc_classes/`](https://github.com/brunosrz/AbilitySystem/tree/master/src/limboai/doc_classes).

Use a bridge node only when the selected build includes the required LimboAI classes.

Configure the documented `asc_node_path`, tags, and time windows in the node Inspector.

Do not infer task status or state transitions from a node's name.

Read the LimboAI task/state XML and business rules for lifecycle contracts.

Keep AI decisions and Ability System execution separate in game architecture.

## State snapshots and networking boundaries

`ASStateSnapshot` captures and restores documented Ability System data.

`ASComponent.capture_snapshot()` captures a component state.

`ASComponent.apply_snapshot(tick)` attempts to restore a previously captured tick.

The internal `ASStateCache` is documented as a circular buffer with a default size of 128 entries.

An assigned snapshot resource is used as a fallback for longer-term storage as described by XML.

These APIs do not replicate the rest of a game world.

They do not select a server authority model or define RPCs for a game.

They do not guarantee deterministic simulation across different machines.

They do not automatically synchronize nodes, physics, inventory, animation, or arbitrary game state.

Treat prediction, reconciliation, authority, transport, and save-game policy as game-level work.

Read the relevant XML and test the exact use case before building a network design around snapshots.

## API reference and naming rules

The public class XML is the source of truth for signatures and documented behavior.

Check inheritance, method arguments, defaults, enums, signals, and return values there.

Follow the spelling and case used by XML.

Ability System class/resource names use the `AS` prefix and PascalCase.

LimboAI class names use their own documented names such as `BTPlayer` or `LimboState`.

Methods and properties generally use `snake_case`.

Use `can_` methods for queries and `try_` methods for attempts where the XML defines them.

Use `get_`, `has_`, and `is_` methods according to their documented return semantics.

Treat `_by_tag` and `_by_resource` as distinct selection forms.

Do not infer semantics from similar method names.

`BUSINESS_RULES.md` defines gameplay and API conventions for Ability System.

`LIMBOAI_BUSINESS_RULES.md` defines the project conventions for LimboAI integration.

## Documentation map

- [Ability System class XML](https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes)
- [LimboAI class XML](https://github.com/brunosrz/AbilitySystem/tree/master/src/limboai/doc_classes)
- [Generated class reference](https://github.com/brunosrz/AbilitySystem/tree/master/doc/source/classes)
- [Ability System business rules (English)](https://github.com/brunosrz/AbilitySystem/blob/master/BUSINESS_RULES.md)
- [Ability System business rules (Português)](https://github.com/brunosrz/AbilitySystem/blob/master/BUSINESS_RULES.pt.md)
- [LimboAI business rules (English)](https://github.com/brunosrz/AbilitySystem/blob/master/LIMBOAI_BUSINESS_RULES.md)
- [LimboAI business rules (Português)](https://github.com/brunosrz/AbilitySystem/blob/master/LIMBOAI_BUSINESS_RULES.pt.md)
- [Plugin installation guide](https://github.com/brunosrz/AbilitySystem/blob/master/addons/ability_system/README.md)
- [LLM consumer guide](https://github.com/brunosrz/AbilitySystem/blob/master/LLM.md)
- [English release notes](https://github.com/brunosrz/AbilitySystem/blob/master/release_note.md)
- [Portuguese release notes](https://github.com/brunosrz/AbilitySystem/blob/master/release_note.pt.md)

## Build from source

The C++ dependencies are pinned as Git submodules in this repository.

Clone with recursive submodule initialization:

```bash
git clone --recurse-submodules https://github.com/brunosrz/AbilitySystem.git
```

For an existing checkout, initialize the pinned dependencies with:

```bash
git submodule update --init --recursive
```

Build configuration is stored in `deps.env`.

The checked-in submodule commits select dependency source revisions.

Use the contributor documentation and CI workflows for build commands and toolchain details.

This consumer guide does not guarantee that every local toolchain or platform target is supported.

## Platform availability

The project CI defines build jobs for GDExtension and native-module targets.

The presence of a workflow job does not itself prove that a binary was successfully produced.

The assets attached to a specific release show which artifacts were actually published.

Use those release assets and checksums when selecting a target.

Do not assume all releases contain the same platforms, architectures, or build types.

No platform matrix is promised by this README.

## Support and contribution boundary

This README explains how a game project consumes Ability System.

It is not a contributor guide for changing this repository.

For repository changes, builds, tests, formatting, dependencies, or Git workflow, read [`AGENTS.md`](https://github.com/brunosrz/AbilitySystem/blob/master/AGENTS.md).

For use in a game, start with the relevant class XML and gameplay rules.

When documentation, examples, and API disagree, verify the exact source revision.

Use the class XML for the exposed API contract.

Use implementation source only for additional context where public documentation is incomplete.

Do not promise behavior that the selected build and its tests do not demonstrate.
