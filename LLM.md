# Ability System — Guide for LLMs Using the Project

This document is for an LLM helping someone build a game with Ability System. It explains how to use the released GDExtension plugin or the native Ability System module in Zyris Engine. It summarizes the project's gameplay and API contracts; it is not a guide for developing this repository. For repository work, follow [`AGENTS.md`](AGENTS.md) and the contributor workflow documents.

## Project and source documentation

- **Repository:** <https://github.com/brunosrz/AbilitySystem>
- **Ability System class reference (XML):** <https://github.com/brunosrz/AbilitySystem/tree/master/src/doc_classes>
- **LimboAI class reference (XML):** <https://github.com/brunosrz/AbilitySystem/tree/master/src/limboai/doc_classes>
- **Generated rendered API reference:** <https://github.com/brunosrz/AbilitySystem/tree/master/doc/source/classes>
- **English gameplay guide:** [`README.md`](README.md)
- **Portuguese gameplay guide:** [`README.pt.md`](README.pt.md)
- **Plugin installation and usage:** [`addons/ability_system/README.md`](addons/ability_system/README.md)
- **Ability System architectural and gameplay rules:** [`BUSINESS_RULES.md`](BUSINESS_RULES.md) and [`BUSINESS_RULES.pt.md`](BUSINESS_RULES.pt.md)
- **LimboAI behavior rules:** [`LIMBOAI_BUSINESS_RULES.md`](LIMBOAI_BUSINESS_RULES.md) and [`LIMBOAI_BUSINESS_RULES.pt.md`](LIMBOAI_BUSINESS_RULES.pt.md)

The XML directories contain the class-level references, not just a handful of examples: `src/doc_classes/` documents Ability System classes, and `src/limboai/doc_classes/` documents LimboAI classes. Browse the relevant directory and read the XML for **every class whose API your answer uses**. The LimboAI XML files are part of the LimboAI submodule. Godot engine APIs are documented by Godot itself; `godot-cpp/test/doc_classes/` is a dependency test fixture, not the Ability System API reference.

**XML is the source of truth for exposed API.** Confirm class names, inheritance, properties, methods, argument order and types, defaults, signals, enums, and documented behavior against the checked-out revision's XML before writing code. Use generated RST as a convenient rendered view only; if it disagrees with XML, prefer XML. Do not invent APIs or semantics from memory. If the project revision is unavailable locally, use the repository links above and keep the documented revision in view.

## Which distribution the game uses

Ability System has the same gameplay model in two distributions:

1. **Godot GDExtension plugin:** Install the built plugin under `addons/ability_system` and enable it in Project Settings. Follow the plugin README for setup.
2. **Zyris Engine native module:** Use the Ability System classes registered by Zyris Engine and follow that engine's module setup. Do not install the GDExtension in a native-module game.

Ask which distribution is in use only when it affects the solution and the user has not specified it. Game code should use the exposed Godot API; GDExtension macros and C++ integration details are implementation concerns.

## Ability System gameplay model

- Add an `ASComponent` to each participating actor. It is that actor's runtime hub for tags, attributes, abilities, effects, events, cues, and state operations documented by its XML.
- Define stats with `ASAttribute` resources and group them in `ASAttributeSet`. Use `ASContainer` as a reusable actor archetype/catalog where appropriate.
- Define actions as `ASAbility` resources. Configure identity, activation requirements, blocked tags, costs, cooldowns, effects, cues, events, and phases in the resource. Use documented virtual callbacks for custom behavior.
- Define attribute changes and granted state with `ASEffect` resources. `ASPackage` groups payload resources such as effects and cues. `ASDelivery` routes a package to targets, for example through collision; check its XML for activation and lifecycle details.
- Prefer the system's resources, nodes, and component APIs over reimplementing their responsibilities in game scripts. Use runtime `Spec` objects only for their documented execution/runtime role; do not treat a resource definition and its runtime instance as interchangeable.

### Tags and events

Tags are hierarchical `StringName` identifiers, usually written in GDScript as `&"category.name"`. Dots define hierarchy; they do not create tag-group classes. Use the game's registered taxonomy and do not assume example identifiers are registered automatically.

The project rules distinguish three tag types:

- **NAME:** resource identity, including Ability System ability/effect identity.
- **CONDITIONAL:** persistent or temporary gameplay state used for logical requirements and blocking.
- **EVENT:** an occurrence dispatched for reactive behavior; it is not persistent actor state.

Use only the appropriate type for each field. In particular, logical required/blocked predicates use `CONDITIONAL` tags; resource identity uses `NAME`; event dispatch uses registered `EVENT` tags. Event history is a short-term reactivity aid, not persistent quest or save-game history. Confirm the concrete APIs and supported predicate behavior in the XML and the business rules.

### Authority, reactivity, and multiplayer

Treat the `ASComponent` as the actor-level hub for Ability System operations and the `AbilitySystem` singleton as the global registry/configuration and component-resolution interface described by the docs. Use documented component APIs for ability activation, effects, tags, and snapshots; do not mutate internal state or runtime specs to bypass their lifecycle.

The rules emphasize event-driven reactions and separating ability, effect, and delivery responsibilities. Prefer explicit registered event tags for occurrences over inferring an event from an unrelated state change. For multiplayer, save/load, prediction, rollback, or reconciliation code, inspect the XML for `ASComponent`, `ASStateSnapshot`, `ASStateCache`, and related classes before proposing a design. Do not assume ordinary Godot node replication automatically synchronizes Ability System state or that a snapshot contains arbitrary game state.

## LimboAI usage

When a game uses LimboAI, read the relevant XML in `src/limboai/doc_classes/` as well as [`LIMBOAI_BUSINESS_RULES.md`](LIMBOAI_BUSINESS_RULES.md). Use the `BT*` references for behavior-tree players, tasks, actions, conditions, composites, and decorators; use `Blackboard` and `BlackboardPlan` references for shared task data; use `LimboHSM` and `LimboState` references for hierarchical state machines. The directory also documents built-in tasks, blackboard value types, editor views, and utility classes; do not assume this short map is the full class inventory.

Behavior-tree tasks and HSM states have lifecycle and status contracts. Read the specific task/state XML before overriding callbacks or handling cancellation, preemption, or transitions. Use the blackboard contract for task communication, avoid hidden coupling through scene paths or global state, and preserve the separation between AI decisions and Ability System combat execution. For integrated tasks, use the documented Ability System bridge nodes/APIs rather than calling ability internals from AI code.

## Public API naming and call selection

Follow the spelling and case in XML exactly. The project's general conventions are:

- Public Ability System classes/resources use `AS` plus PascalCase, such as `ASComponent`, `ASAbility`, and `ASEffect`. LimboAI keeps its own class names, such as `BTPlayer`, `BTTask`, and `LimboHSM`.
- Methods and properties generally use `snake_case`; enum names and values must match the XML.
- Methods beginning `can_` check whether an operation is allowed; they do not perform it. A `try_` operation requests an action through its normal validation. Check its documented return value.
- `get_`, `has_`, and `is_` names query state. `add_`, `remove_`, `set_`, and `apply_` mutate or apply according to that particular class's contract; similar names do not imply identical lifecycle behavior.
- `*_by_tag` and `*_by_resource` select different forms of lookup. Choose based on whether the game has a registered tag or a resource instance, and use an overload only if XML documents it.
- `unlock_`/`lock_` manage an actor's available abilities; they are distinct from activating or ending an ability.
- Signals use past-tense names, for example `ability_activated` or `effect_expired`, and signal arguments must be verified in XML.

These are naming and intent conventions, not substitutes for method signatures. For any API in code, check its exact class XML. `BUSINESS_RULES.md` §14 contains the fuller Ability System naming contract; `LIMBOAI_BUSINESS_RULES.md` §13 covers LimboAI naming.

## Practical response checklist

1. Identify the distribution (GDExtension or Zyris native module) and whether LimboAI is involved.
2. Read the XML for each class and API used; consult the corresponding business-rules document for gameplay constraints.
3. Follow the consuming game's existing resources, registered tags, node paths, and conventions. Treat sample names such as `ability.fireball` or `Health` as examples only.
4. Keep game-specific rules in the game project. Use Ability System resources and component APIs for their documented responsibilities.
5. Provide code in the user's language (usually GDScript), matching XML signatures. Mark pseudocode and state assumptions that the docs do not resolve.
6. If XML, examples, or requested behavior conflict, inspect the relevant implementation for context and explain the uncertainty instead of guessing.

This guide is a concise usage summary, not a replacement for the XML API reference, the gameplay guides, or the business rules. For repository changes, builds, tests, formatting, dependencies, or Git operations, use `AGENTS.md` and the applicable contributor documentation instead.

## Working without an included sample project

The repository no longer ships a demo project. Build a minimal scene in the consuming game and rely on the installed plugin's class registrations and the XML reference. Do not copy paths, scripts, scenes, or configuration from historical screenshots or archived releases as though they were part of the current package.

A minimal consumer integration should be assembled from public resources and the actor-facing component. First configure attribute definitions, then attach the component to the actor, grant the required abilities, and connect game input to documented activation methods. Keep the game scene and gameplay policy outside the plugin.

The framework classes remain available even though the sample game and its server harness have been removed. In particular, the removal of demo assets does not remove `ASStateCache`, `ASStateUtils`, `ASStateSnapshot`, or the prediction bridge classes. Inspect their XML before depending on any of their behavior.

### Framework boundary checks

- The plugin package contains the built extension and plugin files, not a runnable sample game.
- The native module is compiled as part of the engine source build.
- LimboAI bridge behavior is defined by the bridge classes and the bundled LimboAI revision.
- The game project owns its scenes, input actions, UI, persistence orchestration, and networking.
- Test workflows validate the framework; they do not start a sample multiplayer server.
- A save snapshot is a framework resource with the exact fields described by its XML.
- A prediction or rollback API must be verified in the class XML and implementation for the selected revision.
- Do not claim an API exists solely because an old example called it.
- Do not claim a package contains an executable demo unless the artifact manifest proves it.
- Keep scripts that call the framework in the consumer's project unless a specific integration is part of the plugin.

### When adapting older examples

Older versions of this repository contained a Godot game project with player, enemy, inventory, user interface, and server scripts. Those files are not part of the current checkout. If an older snippet refers to a scene path or helper class, first determine whether that type belongs to the public framework or only to the removed sample. Port only the application logic that your game requires.

Historical multiplayer examples may also use a distinct transport setup, test runner, or CI artifact convention. Treat those details as application-specific. The framework's retained state and prediction classes do not prescribe how a game authenticates peers, selects an authority, transports data, or handles disconnects.

### Consumer verification checklist

1. Confirm the plugin or native module is built from the intended repository revision.
2. Confirm that required public classes are registered in the target editor or engine.
3. Read the XML for every class used by game code.
4. Check the implementation when XML leaves lifecycle or side effects unclear.
5. Keep example-only nodes and resources in the game repository.
6. Test persistence and networking policy in the consuming game, not through an assumed bundled demo.
7. State uncertainty when documentation and implementation do not agree.
8. Keep copied examples synchronized with the exact API signatures in the XML.

### Useful API reference paths

- `src/doc_classes/ASComponent.xml` describes the actor-facing runtime component.
- `src/doc_classes/ASStateCache.xml` describes the retained state cache API.
- `src/doc_classes/ASStateUtils.xml` describes retained state helper utilities.
- `src/doc_classes/ASStateSnapshot.xml` describes the snapshot resource.
- `src/doc_classes/ASBridgePrediction.xml`, when present, describes prediction bridge behavior.
- `doc/source/classes/` contains generated rendered references.
- `BUSINESS_RULES.md` and `BUSINESS_RULES.pt.md` explain system semantics and naming conventions.

Use the XML to resolve exact method names, argument ordering, return types, defaults, and signals. This guide summarizes the project boundary and does not replace class-level reference material.

### Reporting API uncertainty

If the XML and C++ implementation disagree, describe the mismatch with the exact class and method names. Include the repository revision so the consumer can compare the same source. Avoid presenting an inferred behavior as a supported guarantee. When an example is needed, keep it short, use only documented calls, and identify any game-owned helper code explicitly.

### Package contents

The plugin directory contains integration files and compiled extension artifacts when built. It is not a project template. A game should enable the plugin through its own project configuration and create its own scenes. The native module distribution likewise provides engine classes rather than a playable project. Preserve this distinction when preparing consumer instructions or migration notes.

Do not rely on the old `demo/` directory, its Godot project settings, exported clients, or server scripts: they are not included in this repository revision. Keep consumer examples self-contained and verify that every referenced asset is available to the game project.

- Keep consumer examples under the game project that owns the scenes.
- Check feature registration in the target build before use.
- Consult XML when the API name or its lifecycle is uncertain.
- Do not infer package contents from historical releases.
