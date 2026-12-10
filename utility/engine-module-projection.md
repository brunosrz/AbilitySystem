# Engine module source projection

`engine-module-src` is the source projection consumed as the Zyris submodule. Its
root mirrors `src/` from the AbilitySystem source branch, with nested submodules
checked out and the engine build compatibility rewrite applied.

Refresh it from the latest `master` source with:

```sh
python utility/project_engine_module.py --push
```

The command validates the source with the repository's pre-commit hooks, creates
a projection commit on `engine-module-src`, and pushes that branch. In Zyris,
advance the submodule with:

```sh
git submodule update --remote modules/ability_system
```

Git records the selected projection revision as the submodule gitlink, while
`.gitmodules` tells future remote updates to follow `engine-module-src`.
