# AbilitySystem and Nakama setup demo

This Godot project is a basic integration setup for AbilitySystem and the Nakama Godot client.
It is not a playable game and contains no multiplayer gameplay.
The scene displays a title, a background panel, and a `CharacterBody2D` with an `ASComponent`.
The Nakama SDK is installed and configured as an autoload.
The scene does not authenticate, open a socket, join a match, or call the server RPC.
The server runtime currently exposes only an authenticated status RPC.

This distinction is intentional for this stage of the project.
A later change can add the client flow and gameplay after the integration foundation is reviewed.
Do not infer network behavior from the presence of the SDK or server container.
The checks in CI validate that packages compile and the projects import.
They do not prove that a multiplayer game is implemented.

## Contents

- `project.godot` is the Godot project configuration.
- `scenes/main.tscn` is the current placeholder scene.
- `addons/ability_system` contains the GDExtension descriptor and editor icons.
- `addons/com.heroiclabs.nakama` points to the official Nakama Godot SDK addon.
- `vendor/nakama-godot` is the pinned upstream SDK Git submodule.
- `export_presets.cfg` defines Linux, Windows, and macOS desktop exports.
- `../server` contains a separate TypeScript runtime and deployment examples.
- `../.github/workflows/nakama-server.yml` validates and deploys the server.
- `../.github/workflows/demo-release.yml` exports clients for GitHub Releases.
- `../CREDITS.md` attributes the upstream projects used by this setup.

## Included versions

| Dependency                       | Version or source                                     |
| -------------------------------- | ----------------------------------------------------- |
| Godot Engine                     | `4.6.2-stable`, pinned in root `deps.env`.            |
| AbilitySystem                    | This repository's current source revision.            |
| Nakama Godot SDK                 | Official `v3.4.0` upstream tag, pinned by Git commit. |
| Nakama Server                    | `3.42.0`, pinned in the server Dockerfiles.           |
| Nakama Common TypeScript runtime | `1.49.0`, pinned in `server/package.json`.            |
| PostgreSQL                       | `16.16-alpine3.25`, pinned in Compose files.          |
| TypeScript                       | `5.9.3`, pinned in `server/package.json`.             |

The Nakama SDK source is maintained by Heroic Labs and contributors.
The parent repository stores a Git submodule pointer to its upstream commit.
The submodule commit is exactly the public `v3.4.0` tag.
No fork or new copy of the SDK is published by this repository.
The repository's `.gitmodules` file names the canonical upstream URL.
The parent Git commit publishes the pin when this branch is pushed.

## How the SDK is installed

The submodule lives under `demo/vendor/nakama-godot`.
It has its own `project.godot` for the SDK's upstream test project.
The demo links the SDK addon directory into `demo/addons`.
That symlink keeps the official SDK files in the submodule checkout.
It avoids copying third-party source into the AbilitySystem repository.
The project config registers the SDK's `Nakama.gd` singleton as an autoload.
This makes the client object available as a global named `Nakama` in Godot scripts.
The current demo scene does not call the singleton.

Clone the repository with recursive submodules:

```sh
git clone --recurse-submodules https://github.com/brunosrz/AbilitySystem.git
cd AbilitySystem
```

For a checkout that already exists, initialize the pins with:

```sh
git submodule update --init --recursive
```

The recursive update checks out the exact Nakama client revision recorded by the parent.
Do not select the submodule's default branch when reproducing a release build.
Do not commit generated editor metadata from inside the Nakama SDK submodule.
The editor can create `.gd.uid` files when importing the SDK under newer Godot versions.
Those files are local import metadata unless deliberately contributed upstream.
They do not change the selected submodule revision.

## AbilitySystem addon package

The demo keeps a project-local package at `addons/ability_system`.
The package includes `ability_system.gdextension`, `plugin.cfg`, and icon SVGs.
The extension descriptor points to compiled binaries in `addons/ability_system/bin`.
Build artifacts are created by SCons or downloaded from CI.
They are not compiled from the Godot editor itself.
The GitHub Actions smoke job builds the Linux editor extension before importing the project.
The release workflow builds Linux, Windows, and macOS extension binaries before exporting.

The descriptor has entries for supported build targets and architectures.
Only the binaries produced by the selected build workflows are available to an export.
A descriptor path without a binary will prevent that platform from loading the extension.
The release pipeline checks for build artifacts before attempting desktop exports.
The sample currently includes no player script, ability resource, or combat logic.
The `ASComponent` is present to demonstrate class registration in the scene tree.

## Requirements

Use Godot Engine `4.6.2-stable` for local project import and export.
Use Git with support for submodules and symlinks.
Build the native extension with the repository's pinned godot-cpp and LimboAI submodules.
The Nakama client addon is GDScript and is checked out from its upstream submodule.
Node.js 22 is needed only for the separate Nakama TypeScript server.
Docker is needed only when running the local Nakama server.
Export templates are required to create a standalone Godot desktop build.

The project has desktop export presets for Linux, Windows, and macOS.
It does not currently define Android, iOS, web, or console export presets.
The macOS archive is not signed or notarized by the current workflow.
The CI output is a development release artifact, not a store-certified distribution.

## Build AbilitySystem for local editor use

Open a shell in the repository root and initialize submodules:

```sh
git submodule update --init --recursive
```

Install the C++ build requirements documented in the root README and developer instructions.
Import the pinned values from `deps.env` when configuring your local environment.
Build the editor library for your operating system with SCons.
For example, on Linux x86_64:

```sh
scons target=editor platform=linux arch=x86_64 precision=single
```

The Linux editor binary is written under `addons/ability_system/bin`.
Copy or stage that binary into `demo/addons/ability_system/bin`.
The project descriptor expects the platform-specific library name to match the build output.
Do not copy a template release library into the editor library path.
Use the editor target when running the project inside the Godot editor.

The project can also use compiled artifacts from the matching CI run.
Check that the artifact was built from the same AbilitySystem revision.
A stale binary can expose different methods from the checked-out XML and C++ source.
Do not add local generated binaries to a source commit unless intentionally publishing them.
The release workflow attaches exported clients rather than committing native binaries.

## Open the project

Start the Godot editor using the `demo` directory as the project path:

```sh
godot --editor --path demo
```

On first import, Godot scans the addon and registers native classes.
If `ASComponent` is not recognized, verify that the editor library exists and loads.
Check the editor output for a GDExtension load error before opening the scene.
The `main.tscn` scene has a `CharacterBody2D` parent with one `ASComponent` child.
The stage and title are ordinary Godot nodes.
There are no input actions or gameplay controls configured.

The Nakama SDK autoload is present in `project.godot`.
Autoloading only makes the SDK API available to future scripts.
It does not create an account or connect to a server by itself.
The current scene has no script that calls `Nakama.create_client`.
The scene has no server hostname, account form, socket, or match join logic.
The default Nakama address settings are for local development only.

## Run the local Nakama server

The server code and Docker Compose files live in the sibling `server` directory.
Follow [`../server/README.md`](../server/README.md) for the full local setup.
From the repository root, run:

```sh
cd server
npm ci
cp .env.example .env
```

Set a local random `NAKAMA_DB_PASSWORD` in the environment file.
Keep the sample local server key as `defaultkey` unless server configuration is changed.
Start the stack with:

```sh
npm test
docker compose up --build -d
```

Check Nakama's local health endpoint:

```sh
curl --fail http://127.0.0.1:7350/healthcheck
```

This endpoint verifies that the Nakama process answers HTTP requests.
The current demo does not connect to the local server.
The server's authenticated status RPC can be called with Nakama REST after a device login.
Integration coverage for that RPC runs in CI.

Stop the local server while keeping the database volume with:

```sh
docker compose down
```

To reset local test accounts and data, remove the volume deliberately:

```sh
docker compose down -v
```

Do not use `down -v` if local data should be preserved.
The Compose stack does not publish PostgreSQL on a host port.
The Nakama console is bound to loopback by default.

## Current server API

The runtime registers one function named `demo_server_status`.
A caller must authenticate with Nakama before invoking it.
The RPC rejects calls without an authenticated user ID.
It returns the service identifier and a runtime API version.
It does not return account information or private configuration.
It does not create matches or store player data.

The RPC is a server runtime smoke check rather than a game feature.
It confirms that Nakama loaded `build/index.js` and registered its initializer.
The integration test checks authentication and the returned JSON object.
No client code in this demo calls the RPC yet.
The presence of Nakama and the SDK is not evidence that multiplayer works.

## AWS endpoint configuration

The infrastructure example uses region `us-east-2`.
The public hostname configured for the example is `gameserver.brunosrz.com`.
The EC2 CloudFormation stack allocates an Elastic IP.
After stack creation, create an A record for the hostname pointing to that IP.
The Caddy container obtains a certificate after DNS and HTTP port 80 are reachable.
The public endpoint uses HTTPS for HTTP and WSS for WebSocket traffic.

The exported demo currently does not connect to this endpoint.
The hostname is an infrastructure value for future client integration.
Do not embed the AWS role ARN, database password, or CLI credentials in the Godot project.
The Nakama server key is a public identifier and must not be treated as a secret.
The actual operator secrets remain in AWS Systems Manager Parameter Store.

## Export the desktop project manually

Install the export templates that match the installed Godot version.
Build the editor and release extension binaries for the target platform.
Open `demo/export_presets.cfg` and select the desktop preset in the export dialog.
Export paths in the checked-in file point to a parent `dist` directory.
Godot may request an executable template the first time a platform is exported.
Use official Godot export templates that match `4.6.2-stable`.

The Linux preset emits an x86_64 executable with embedded project data.
The Windows preset emits an x86_64 executable with embedded project data.
The macOS preset emits a universal `.zip` archive.
The workflow does not sign the Windows executable.
The workflow does not sign or notarize the macOS application.
The output is intended for project review and test distribution.

## GitHub Release automation

The workflow `../.github/workflows/demo-release.yml` starts when a GitHub Release is published.
It calls the repository's existing Linux, Windows, and macOS extension build workflows.
It checks out the release tag with recursive submodules.
It downloads the matching extension artifacts.
It downloads the official Godot editor and matching export templates.
It imports the project headlessly before exporting clients.

The release attaches Linux, Windows, and macOS demo builds.
It also attaches a ZIP archive of the server runtime and deployment examples.
The server ZIP contains TypeScript source, tests, Docker files, and AWS templates.
It is not a prebuilt server image and does not provision an AWS account.
A self-hosting operator needs to provide Docker, secrets, and a host.

To rebuild assets for an existing release, dispatch the workflow with its existing tag.
The workflow expects the selected tag to have a GitHub Release already.
It uses the source commit and dependency pins recorded at that tag.
If required build artifacts are missing, the release job fails before upload.
The release workflow does not publish or modify the Nakama Godot submodule repository.
It clones the already-published upstream tag selected by this repository.

## CI checks and their scope

The server workflow runs on pull requests that affect the demo or server files.
It compiles the TypeScript runtime and runs unit tests.
It builds the Nakama container image.
It starts a temporary Nakama and PostgreSQL stack for the integration check.
It imports the Godot project after building the Linux editor extension.
It checks that the pinned Nakama SDK submodule is available.

The deployment job is limited to pushes on `main` or `master` and manual dispatch.
It runs only after the runtime and container build jobs succeed.
It uses OIDC to assume the AWS role in the `production` environment.
Pull request jobs cannot assume the deployment role.
The release workflow does not deploy the server to AWS.
The release workflow only attaches downloadable artifacts to GitHub Releases.

## How the Nakama submodule is published

The SDK repository is already public at `heroiclabs/nakama-godot`.
This repository does not need to fork or push the SDK upstream.
The parent repository stores a gitlink to one commit in that public repository.
Pushing the AbilitySystem branch publishes that selected gitlink in the AbilitySystem repository.
GitHub can then clone the SDK from its canonical public URL.

A `?` indicator in GitHub Desktop means the local submodule worktree differs from its pin.
Godot can generate `.gd.uid` files inside the SDK directory during project import.
Those generated local files are not a new SDK revision.
Do not stage them in the Nakama repository just to clear the desktop indicator.
Do not change the parent gitlink unless intentionally updating the SDK version.
Run `git submodule status` from the parent repository to inspect the pinned commit.

## Troubleshooting

If the `Nakama` identifier is missing, confirm the SDK symlink and submodule exist.
If the symlink is broken, initialize submodules from the repository root.
If the plugin fails to load, inspect the Godot output for a missing native library.
If `ASComponent` is unknown, build or stage the editor target for the current OS.
If the extension fails to load, check that the `.gdextension` path matches the binary filename.
If the editor import hangs, remove only the generated `demo/.godot` cache and reopen the project.
If a scene import error appears, verify the project uses Godot 4.6.2.

If the server container exits, inspect `docker compose logs nakama` and PostgreSQL logs.
If local Nakama is unreachable, check that port 7350 is bound to loopback.
If device authentication fails, check that the server key matches the local configuration.
If the status RPC is missing, rebuild the runtime and container image.
If a CI job cannot clone a submodule, inspect the `.gitmodules` URL and checkout settings.
If a release export cannot find templates, check the exact Godot version and template path.
If a release export cannot find an extension binary, inspect the platform build artifacts.
If a release asset upload fails, verify the release tag exists and the workflow has write permission.

## Safety and project boundaries

Do not put AWS credentials in `project.godot` or a Godot export preset.
Do not commit `.env` files containing local secrets.
Do not expose PostgreSQL or the Nakama console to the public internet.
Do not assume a successful import means multiplayer gameplay is complete.
Do not ship unreviewed GDExtension binaries from a different source revision.
Do not change the Nakama submodule to its moving default branch for a reproducible release.

The AWS stack is an example single-host deployment with limited capacity.
It does not provide automatic failover or managed backups.
The release artifacts are not code-signed.
The current scene is deliberately minimal and contains no game mechanics.
The current runtime exposes only an authenticated status endpoint.
Future gameplay and multiplayer behavior need separate implementation and validation.

## References

- [AbilitySystem repository](https://github.com/brunosrz/AbilitySystem)
- [Nakama Godot client](https://github.com/heroiclabs/nakama-godot)
- [Nakama Server](https://github.com/heroiclabs/nakama)
- [Nakama Godot client guide](https://heroiclabs.com/docs/nakama/client-libraries/godot/)
- [Nakama Server documentation](https://heroiclabs.com/docs/nakama/)
- [Godot Engine documentation](https://docs.godotengine.org/)
- [AWS deployment details](../server/README.md)
- [Third-party credits](../CREDITS.md)
