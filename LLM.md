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

Ability System is consumed through two distribution paths. They share the project's gameplay concepts, but do not assume that every class or API is identical in every engine build:

1. **Godot GDExtension plugin:** Install the built plugin under `addons/ability_system` and enable it in Project Settings. Follow the plugin README for setup.
2. **Zyris Engine native module:** Use the Ability System classes compiled into the particular Zyris Engine build and follow that engine's module setup. Do not install the GDExtension in a native-module game.

Ask which distribution is in use only when it affects the solution and the user has not specified it. Game code should use the API exposed by its actual engine build; GDExtension macros and C++ integration details are implementation concerns. Verify API availability against the XML for the relevant Ability System revision and, for native Zyris usage, the engine checkout that consumes it.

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
- Use signal names and argument lists exactly as declared in XML; do not infer signal naming or payload from a method name.

These are naming and intent conventions, not substitutes for method signatures. For any API in code, check its exact class XML. `BUSINESS_RULES.md` §14 contains the fuller Ability System naming contract; `LIMBOAI_BUSINESS_RULES.md` §13 covers LimboAI naming. The rules describe this repository's code conventions; consumers should rely on the public XML contract rather than internal C++ implementation details.

## Practical response checklist

1. Identify the distribution (GDExtension or Zyris native module) and whether LimboAI is involved.
2. Read the XML for each class and API used; consult the corresponding business-rules document for gameplay constraints.
3. Follow the consuming game's existing resources, registered tags, node paths, and conventions. Treat sample names such as `ability.fireball` or `Health` as examples only.
4. Keep game-specific rules in the game project. Use Ability System resources and component APIs for their documented responsibilities.
5. Provide code in the user's language (usually GDScript), matching XML signatures. Mark pseudocode and state assumptions that the docs do not resolve.
6. If XML, examples, or requested behavior conflict, inspect the relevant implementation for context and explain the uncertainty instead of guessing.

This guide is a concise usage summary, not a replacement for the XML API reference, the gameplay guides, or the business rules. For repository changes, builds, tests, formatting, dependencies, or Git operations, use `AGENTS.md` and the applicable contributor documentation instead.

## Consumer rules distilled from the business rules

Apply the following rules when answering questions about a game that consumes this project.

They summarize the contracts in `BUSINESS_RULES.md` and `LIMBOAI_BUSINESS_RULES.md`.

The source documents are longer and authoritative for project-specific rules.

### Tags represent different kinds of facts

`NAME` tags identify resources.

`CONDITIONAL` tags represent persistent or temporary gameplay conditions.

`EVENT` tags represent dispatched occurrences.

Use the tag type required by the field in XML and the Inspector.

Do not put event tags into persistent condition state.

Do not use a condition tag to identify an ability or effect resource.

Register tags with the global registry before relying on them in editor-authored data.

Keep spelling and case consistent across resources, scripts, and tests.

Dots group tag names by convention.

Dots do not create code types or automatically register child tags.

Check the documented matching operation before assuming that a parent tag query matches descendants.

### Ability operations have distinct intent

Use a `can_` method to query a documented precondition.

Use a `try_` method to request an operation through its normal validation path.

Check the return value when XML declares one.

Do not treat a query result as a reservation of the state it observed.

Do not replace the activation request with a low-level mutation.

Costs, requirements, cooldowns, required tags, and blocked tags have different meanings.

Read the ability resource XML for the exact fields and checks.

Use `unlock_` and `lock_` APIs for catalog availability as their XML describes.

Unlocking an ability does not mean that it is currently activatable.

Ending or cancelling an ability is distinct from unlocking or locking it.

### Effects have explicit application paths

An effect resource is configuration; its spec represents a runtime application.

Activation checks and direct application methods have different contracts.

Read the `ASComponent` method description before choosing between `can_`, `try_`, and `apply_` operations.

Do not assume `apply_` checks the same conditions as a `try_` method.

Duration, period, stacking, granted tags, and removed tags are separate effect settings.

An instantaneous effect and a periodic effect have different lifecycles.

Do not assume that removing a granted tag manually is equivalent to removing its effect.

Prefer the effect lifecycle API when the intended operation is to remove an active effect.

### Keep definitions and runtime state separate

Resources are commonly shared configuration objects.

Do not mutate shared resources to represent one actor's temporary state.

Use documented runtime objects for per-execution state.

Use component APIs to query and modify actor state.

Check resource duplication and ownership behavior in class XML before explaining it.

Do not assume that an `ASAttributeSet` or `ASContainer` has been applied just because it is assigned in a scene.

Use the documented initialization path and confirm it has run before querying the catalog.

### Event and cue responsibilities

Use an event tag for a transient occurrence that another system should react to.

Use a condition tag for state that remains true until removed.

Use an ability or effect for the corresponding gameplay lifecycle.

Use a cue for the feedback described by the cue resource and API.

Use `ASPackage` to group supported effects, cues, and delivery events.

Use `ASDelivery` when the scene needs the documented target-delivery behavior.

Do not describe cues as a general-purpose networking event bus.

Do not describe event history as durable persistence.

### Use documented LimboAI bridges

Before proposing a bridge node, confirm that its XML exists in the selected revision.

Read the bridge class XML and the base LimboAI task/state XML.

Use its documented node path, tag, payload, and time-window properties.

Respect LimboAI task statuses and callback lifecycle.

Do not assume a task waits, retries, or succeeds based only on its display name.

Use the blackboard contract for shared AI task data.

Avoid hidden coupling through global singleton state or unvalidated scene paths.

Keep AI selection policy separate from the Ability System's activation checks.

### Treat snapshots as a narrow state facility

Read `ASStateSnapshot.xml`, `ASStateCache.xml`, and the relevant `ASComponent` methods together.

Identify exactly which attributes, tags, and active effect data are included by the selected method.

Do not infer that arbitrary game state is captured.

Do not infer that network transport or authority validation is implemented by a snapshot.

Do not infer that rollback restores unrelated nodes or physics state.

Specify the tick source and the owner of capture/restore calls in any proposed design.

State clearly which additional reconciliation logic belongs to the consuming game.

### Naming contract for game code

Copy public class names and property spelling from XML.

Preserve PascalCase for public class/resource names.

Preserve `snake_case` for documented methods and properties.

Preserve enum names and enum values exactly.

Use a tag lookup when the game identifies a resource by registered identity.

Use a resource lookup when the game has the concrete resource reference.

Do not invent a missing overload to make example code shorter.

Treat similar prefixes as intent clues only; XML defines actual semantics.

Use signal argument order exactly as documented.

Check whether a method returns `void`, `bool`, an object, or a collection before writing control flow.

### Evidence and version selection

Identify the consuming distribution and its Ability System revision.

For GDExtension, inspect the plugin package and its descriptor.

For a native Zyris project, inspect the engine's checked-in Ability System module source.

Do not rely on a `master` link when the project uses an older or pinned checkout.

Prefer a checkout-local XML file when available.

When a page is only available remotely, include the repository path and branch or commit in your reasoning.

If an XML file and generated RST disagree, use XML as the API source of truth.

If XML and implementation disagree, identify the conflict rather than silently choosing a behavior.

Do not label an API as supported in both distributions without checking both relevant builds.

Do not claim an export platform is supported solely because a workflow has a job for it.

The release asset list is the evidence for binaries published in that release.

### Preferred response structure

State which distribution your code targets.

Name the exact classes and methods used.

Link to or cite the XML classes consulted.

Explain any required resources, registered tags, or scene setup.

Keep code examples limited to the public API.

State assumptions explicitly when the consuming game details are missing.

Explain any extra networking, saving, authority, or presentation work the game must supply.

Keep the user's language and coding conventions where the project makes them clear.

Avoid broad claims such as “full parity,” “automatic multiplayer,” or “works on every platform” without specific evidence.

These consumer rules do not replace `AGENTS.md`.

`AGENTS.md` tells repository contributors how to work on the project.

`LLM.md` tells game developers and coding agents how to use the compiled plugin or native module.

## Arena Fighter game

This repository includes Arena Fighter, a Godot 4.8 2D arena fighting game integrated with the Ability System, LimboAI, and Nakama. Its project files are under `demo/` as a repository layout path; the product name shown to players and in product documentation is Arena Fighter. The game includes local matches against LimboAI bots, online account and lobby flows, five arenas, and local/online snapshot persistence. See `demo/README.md`, `demo/GDD.md`, and `demo/DIRECAO_DE_ARTE.md` for current project details.
