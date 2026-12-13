# Credits and third-party software

AbilitySystem is built on the work of maintainers and contributors across several open-source projects.
This file records the upstream projects used by the repository and Arena Fighter.
It also points to each project's canonical source and license information.
The upstream project remains the authoritative place for names, licenses, and notices.
Please consult the linked license file before redistributing a dependency outside this repository.

## Godot Engine

Project: Godot Engine.
Organization: Godot Engine community and contributors.
Source: https://github.com/godotengine/godot
License: MIT.
License file: https://github.com/godotengine/godot/blob/master/LICENSE.txt
Use in this repository: editor, runtime, project import, and Arena Fighter exports.
The Arena Fighter CI downloads the official Godot release and export templates.
Godot is not included as source in this repository.
Godot trademarks and logos remain the property of their respective owners.

## godot-cpp

Project: godot-cpp.
Organization: Godot Engine organization and contributors.
Source: https://github.com/godotengine/godot-cpp
License: MIT.
License file: https://github.com/godotengine/godot-cpp/blob/master/LICENSE.md
Use in this repository: C++ bindings for building the AbilitySystem GDExtension.
The dependency is pinned as the `godot-cpp` Git submodule.
The parent repository selects the exact commit used for each build.
The source is not copied into the Arena Fighter plugin directory.

## LimboAI

Project: LimboAI.
Maintainer: Limbonaut and project contributors.
Source: https://github.com/limbonaut/limboai
License: MIT.
License file: https://github.com/limbonaut/limboai/blob/master/LICENSE.md
Use in this repository: optional behavior tree and state machine integration.
The source is pinned as the `src/limboai` Git submodule.
The repository uses its own integration code and upstream public APIs.
LimboAI is not a dependency of the Nakama TypeScript runtime.

## Nakama Server

Project: Nakama Server.
Organization: Heroic Labs.
Source: https://github.com/heroiclabs/nakama
License: Apache License 2.0.
License file: https://github.com/heroiclabs/nakama/blob/master/LICENSE
Use in this repository: local and AWS examples for hosting the TypeScript runtime.
The server image is based on the official Heroic Labs container image.
This repository does not contain the Nakama Server source tree.

## Nakama Godot client

Project: Nakama Godot client.
Organization: Heroic Labs and client contributors.
Source: https://github.com/heroiclabs/nakama-godot
License: Apache License 2.0.
License file: https://github.com/heroiclabs/nakama-godot/blob/master/LICENSE
Use in this repository: Godot SDK installed in the Arena Fighter addon path.
The source is linked as the `demo/vendor/nakama-godot` Git submodule.
The pinned parent commit points to upstream tag `v3.4.0`.
Godot generates local `.gd.uid` metadata during project import on newer versions.
Those generated UID files do not change the pinned upstream source revision.
Arena Fighter uses the SDK autoload named `Nakama`.

## Nakama Common

Project: Nakama Common.
Organization: Heroic Labs and contributors.
Source: https://github.com/heroiclabs/nakama-common
License: Apache License 2.0.
License file: https://github.com/heroiclabs/nakama-common/blob/master/LICENSE
Use in this repository: TypeScript runtime declarations in the `server` project.
The dependency is pinned to a release in `server/package.json` and its lockfiles.
It provides compile-time interfaces for the Nakama runtime APIs.
It is not copied into the exported Godot game.

## PostgreSQL

Project: PostgreSQL.
Organization: PostgreSQL Global Development Group.
Source: https://www.postgresql.org/
License: PostgreSQL License.
License text: https://www.postgresql.org/about/licence/
Use in this repository: database service in Docker Compose examples.
The server runtime does not bundle the PostgreSQL database source.
The local and AWS examples use official container images.

## Caddy

Project: Caddy.
Maintainer: Caddy project contributors.
Source: https://github.com/caddyserver/caddy
License: Apache License 2.0.
License file: https://github.com/caddyserver/caddy/blob/master/LICENSE
Use in this repository: optional HTTPS reverse proxy in the AWS deployment example.
Caddy terminates TLS and proxies requests to the Nakama service.
Caddy is not included in the Godot client package.

## TypeScript

Project: TypeScript.
Organization: Microsoft and TypeScript contributors.
Source: https://github.com/microsoft/TypeScript
License: Apache License 2.0.
License file: https://github.com/microsoft/TypeScript/blob/main/LICENSE.txt
Use in this repository: compile the Nakama runtime from TypeScript to JavaScript.
The compiler is a development dependency in `server/package.json`.
The desktop game does not execute the TypeScript compiler.

## Node.js

Project: Node.js.
Organization: OpenJS Foundation and Node.js contributors.
Source: https://github.com/nodejs/node
License: MIT and bundled third-party licenses.
License information: https://github.com/nodejs/node/blob/main/LICENSE
Use in this repository: local tests and CI compilation of the Nakama runtime.
Node.js is not required to run an exported Godot client.

## Docker Compose

Project: Docker Compose.
Organization: Docker and Compose contributors.
Source: https://github.com/docker/compose
License: Apache License 2.0.
License file: https://github.com/docker/compose/blob/main/LICENSE
Use in this repository: local development and single-host server orchestration.
The AWS example installs the Compose plugin on the EC2 host.
Docker Engine and Compose are not included in the desktop game.

## GitHub Actions

Project: GitHub Actions.
Organization: GitHub.
Documentation: https://docs.github.com/actions
Use in this repository: CI, server deployment, and release artifact assembly.
Workflow actions are identified by their `uses` references in `.github/workflows`.
Each action remains governed by its own license and terms.
The repository does not redistribute GitHub-hosted runners.

## Amazon Web Services

Service: Amazon Web Services.
Organization: Amazon Web Services, Inc.
Documentation: https://docs.aws.amazon.com/
Use in this repository: optional EC2, ECR, IAM, Systems Manager, and Parameter Store templates.
AWS is a commercial hosted service and is not open-source software bundled here.
The CloudFormation templates are examples and require account-specific review.
AWS marks and product names belong to Amazon Web Services, Inc.

## Other utilities

The repository uses SCons to configure and build native targets.
SCons source and license: https://github.com/SCons/scons
The pre-commit framework runs formatting and validation hooks.
Pre-commit source and license: https://github.com/pre-commit/pre-commit
SVGO optimizes scalable vector graphics in the pre-commit workflow.
SVGO source and license: https://github.com/svg/svgo
Prettier formats selected Markdown files in the repository.
Prettier source and license: https://github.com/prettier/prettier
ClangFormat formats C++ sources according to repository configuration.
LLVM source and license: https://github.com/llvm/llvm-project
These tools are development dependencies and are not part of the exported game.

## AbilitySystem project assets

The AbilitySystem C++ framework and its original project assets are maintained in this repository.
Project source: https://github.com/brunosrz/AbilitySystem
The plugin uses native classes, XML reference files, and SVG editor icons.
Review the root `LICENSE` file for the project license.
Arena Fighter copies the plugin package and builds its platform binaries in CI.
Compiled release binaries are generated from the source revision attached to each release.

## Notices for redistributors

Keep upstream copyright and license notices when copying dependency files.
Do not remove a dependency's license file from a source archive.
Include this credits document when redistributing the Arena Fighter server archive.
Check the generated release contents before uploading them to another store.
Check current upstream license terms before making a commercial redistribution.
This summary is an attribution guide and is not a substitute for the license texts.
The release archive includes `LICENSE` for the AbilitySystem project.
Third-party source remains in its upstream repository or submodule.
The server source archive includes dependency declarations and lockfiles.
It does not bundle a copy of Node.js, PostgreSQL, Docker, Caddy, or Nakama source.

## Changes to this list

Add an entry when a new third-party library becomes part of Arena Fighter or the runtime.
Record its upstream project, maintainer or organization, source link, and license location.
State whether the dependency is a source submodule, package dependency, or container image.
Keep each version pin in the dependency manifest or lockfile rather than duplicating guesses here.
Update this document when a dependency is removed or its role changes.
Use the upstream license file as the source of truth for current terms.
