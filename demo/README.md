# AbilitySystem Nakama multiplayer demo

This project is the Godot client for the AbilitySystem multiplayer example.
Its backend is a separate TypeScript runtime in [`../server`](../server/README.md).
Nakama Server owns match state and validates every gameplay input that can affect another player.
The client is an input device and renderer; it does not authoritatively decide position, damage, health, roles, bans, or match access.
The demo is intentionally small so its trust boundary can be inspected and tested.

## What is included

- Godot 4.6 client project and a single small multiplayer arena.
- Official Nakama Godot 4 client, pinned at tag `v3.4.0` in the repository submodule.
- AbilitySystem native extension package metadata and class icons.
- A local `ASComponent` attached to a `CharacterBody2D` ability actor.
- A small `ASAbility` resource that gates the local attack input.
- Device authentication using a local persistent device ID.
- A realtime Nakama socket for joining a server authoritative match.
- Server input opcode `1` and authoritative snapshot opcode `2`.
- A visible server snapshot for player positions, health, and connection status.
- A small server-side melee action with range, damage, and cooldown checks.
- Unit and REST integration tests in the sibling TypeScript server project.
- A CI workflow that compiles the Linux editor extension for the Godot project smoke check.

The demo does not include a production account UI, a ranked matchmaking system, or an operator dashboard.
It does not expose the bootstrap token or the database password to the Godot project.
Its default Nakama server key identifies the application but grants no moderation role.

## Versions and source layout

| Dependency                     | Fixed version                   | Location                                  |
| ------------------------------ | ------------------------------- | ----------------------------------------- |
| Godot                          | `4.6.2` stable                  | `deps.env` in the repository root.        |
| Nakama Godot client            | `v3.4.0`                        | `demo/vendor/nakama-godot` submodule.     |
| Nakama Server                  | `3.42.0`                        | `server/deploy/docker-compose.aws.yml`.   |
| Nakama TypeScript common types | `1.49.0`                        | `server/package.json`.                    |
| PostgreSQL                     | `16.16-alpine3.25`              | Server Compose files.                     |
| AbilitySystem API              | Current commit in this PR stack | Root `src/doc_classes` and `src` sources. |

The Nakama client repository includes a separate `project.godot` for its own test project.
The submodule is kept under `demo/vendor/nakama-godot` so Godot does not treat it as another project root.
The demo addon path is a symlink to the SDK's actual addon directory.
The parent Git repository records the exact submodule commit and the symlink.
Clone the repository with recursive submodules or initialize them after cloning.

```sh
git clone --recurse-submodules https://github.com/brunosrz/AbilitySystem.git
cd AbilitySystem
git submodule update --init --recursive
```

If the project was cloned without submodules, the update command fetches the pinned client source.
Do not check out the Nakama client's default branch to build the demo.
The reviewed revision remains the commit selected by the parent repository.
The AbilitySystem plugin package under `demo/addons/ability_system` includes its `.gdextension` descriptor and icons.
Platform binaries are produced by the repository's GDExtension build workflow.
The editor smoke job supplies the Linux editor binary before opening this project.

## Requirements

- Godot Engine `4.6.2` stable for local interactive testing.
- Git with submodule support.
- Node.js 22 or newer for the sibling TypeScript runtime tests.
- Docker Engine and the Docker Compose plugin for a local Nakama server.
- The compiled AbilitySystem editor extension for the current operating system.
- A reachable Nakama endpoint on TCP port `7350` for the local development setup.
- A hostname and HTTPS endpoint for the public AWS deployment.

Godot is a desktop client in this demo.
The current project does not include export presets for Android, iOS, web, or consoles.
No cross-platform multiplayer or platform identity provider has been proven by this project.
The current sample uses Nakama device authentication.
Device authentication is convenient for a prototype and is not an account recovery system.

## Prepare the local project

Build or obtain the AbilitySystem GDExtension editor binary for your current platform.
The `.gdextension` descriptor expects files in `demo/addons/ability_system/bin`.
The extension exposes `ASComponent`, `ASAbility`, and other native class names used by the demo script.
Do not add local compiled binaries to the source commit unless a release packaging workflow explicitly requires them.
The binary is ignored by Git and should be generated by SCons or fetched from the appropriate build artifact.

Run the Godot editor once to scan addons and import resources.
The first editor scan may need a second launch before global class names appear in the script cache.
After importing, verify that the project has no GDScript parse errors.
Open `demo/project.godot` from the editor or pass `--path demo` to the Godot executable.

## Start the local Nakama stack

Create a local environment file from the example and replace its values.
The example file contains placeholders only.
Use independent random hexadecimal values for the database password and bootstrap token.
Keep `NAKAMA_SERVER_KEY=defaultkey` unless you also change the Godot project setting.

```sh
cd server
cp .env.example .env
openssl rand -hex 32
```

Build and start PostgreSQL and Nakama from the `server` directory.
The container build compiles the runtime into `build/index.js` and copies it into the Nakama image.
The local Compose file maps game traffic to `127.0.0.1:7350`.
It maps the console to `127.0.0.1:7351`.
It does not publish the PostgreSQL port.

```sh
npm ci
npm test
docker compose up --build -d
curl --fail http://127.0.0.1:7350/healthcheck
```

Check the logs if the health endpoint does not return successfully.

```sh
docker compose ps
docker compose logs --tail=100 nakama
docker compose logs --tail=100 postgres
```

Keep this terminal session or leave the containers running while the Godot clients connect.
Run `docker compose down` to stop the stack without deleting its database volume.
Run `docker compose down -v` only when you intend to erase local accounts and test data.
The integration workflow deliberately creates a disposable database and removes its volume at the end.

## Run a single local client

Open the project and press Play from the Godot editor.
The local default endpoint is `http://127.0.0.1:7350`.
The client authenticates a device, opens a Nakama socket, requests a match, and joins it.
The status line shows a shortened match ID after it joins.
The upper-left text shows the current player count when a server snapshot arrives.
The arena draws each player using the authoritative coordinates received in that snapshot.

Default controls are as follows:

| Input              | Effect                                                                |
| ------------------ | --------------------------------------------------------------------- |
| `W`, `A`, `S`, `D` | Send a movement vector to the server.                                 |
| Arrow keys         | Send a movement vector to the server.                                 |
| `Space`            | Ask the local AbilitySystem component to activate the attack ability. |
| `F5`               | Reload the scene and reconnect with the same local device identity.   |

The local player input is sent every 100 milliseconds.
The server runs a 20 Hz match loop.
Each input message includes an increasing sequence number.
The client does not include an authoritative position or health field.
The server sends snapshots every two ticks.
The displayed local actor positions are not predicted between server snapshots.

## Run two clients on one machine

Two local processes must use separate Nakama device IDs.
If they use the same device identity, Nakama sees an existing active session and rejects the second match join.
Set `NAKAMA_DEVICE_ID` to a different value in each process.
These values are test identities and should not be reused as real account credentials.

```sh
NAKAMA_HOST=127.0.0.1 NAKAMA_SCHEME=http NAKAMA_PORT=7350 NAKAMA_DEVICE_ID=demo-client-a godot --path demo
```

Start the second process in a separate terminal with another identity.

```sh
NAKAMA_HOST=127.0.0.1 NAKAMA_SCHEME=http NAKAMA_PORT=7350 NAKAMA_DEVICE_ID=demo-client-b godot --path demo
```

Both clients should receive the same match snapshots.
Move either client and confirm the other window sees the server position change.
Move into melee range and press Space to request an attack.
The server selects the nearest connected opponent within range.
The server subtracts health and includes the new health value in later snapshots.
Repeated inputs with the same sequence number do not repeat movement.
The server rejects inputs that contain extra health or position fields.

If you prefer explicit executable paths, set an absolute path to the Godot binary in both commands.
If the Linux Godot binary is not on `PATH`, invoke its full filename.
Use separate operating-system users or `user://` directories only if you need independent persistent data beyond the environment override.
When `NAKAMA_DEVICE_ID` is set, it takes precedence over the local saved ID file.

## Configure a remote AWS endpoint

The AWS production hostname is `gameserver.brunosrz.com`.
The EC2 stack creates a stable Elastic IP and the Caddy proxy obtains a public TLS certificate.
The game endpoint uses HTTPS for REST and WSS for real-time traffic.
The server implementation detail is configured in [`../server/README.md`](../server/README.md).

Set these environment values before starting a production client:

```sh
NAKAMA_HOST=gameserver.brunosrz.com
NAKAMA_SCHEME=https
NAKAMA_PORT=443
```

The Godot project also has `nakama/host`, `nakama/scheme`, `nakama/port`, and `nakama/server_key` settings.
For a local client, leave those values at their checked-in defaults.
For a packaged client build, set the public hostname and HTTPS scheme in a deployment-specific configuration.
The server key is a public client identifier and must match Nakama's configured socket server key.
The default value is `defaultkey`.
It is not the bootstrap token, database password, AWS role ARN, or an administrator credential.

Do not point a production client to the EC2 public IP over plain HTTP.
Do not configure an AWS secret as an exported Godot project setting.
Do not commit a private bootstrap token into a client build.
Never send an administrator password or AWS credential through the realtime socket.
The only client identity in this demo is a Nakama device session.

## How the client uses AbilitySystem

The client creates a `CharacterBody2D` ability actor for the local player.
It adds an `ASComponent` child to that actor.
It loads a small `ASAbility` script with the tag `Demo.Attack`.
The local component unlocks that resource during scene setup.
When Space is pressed, the client asks `ASComponent.try_activate_ability_by_resource` to activate it.
The activation creates local feedback metadata on the ability actor.
Only a successful activation queues the attack intent for the next network input.
This local activation is not proof that the attack should damage another player.
The Nakama match handler independently validates membership, sequence, cooldown, target range, and health.
Only the server changes authoritative health.
The clients render the server's next snapshot.

The example deliberately separates local AbilitySystem behavior from server authority.
It does not claim that a local native plugin call is trusted by the server.
It does not deserialize an `ASAbility` object over the wire.
It does not ask Nakama to execute arbitrary client-provided scripts or resources.
The server owns a small TypeScript combat rule because it is the authority for the match result.
The client ability is an input path and local effect hook for this example.

## Network message shape

The client sends opcode `1` with a compact JSON object.
The shape contains exactly the following fields:

```json
{
	"sequence": 7,
	"moveX": 0.0,
	"moveY": -1.0,
	"attack": false
}
```

The server checks that `sequence` is an integer greater than the last accepted sequence.
Sequence gaps are limited to 120 to allow small network drops without accepting a replay.
The movement axes must each be between negative one and one.
The attack value must be a boolean.
The JSON payload may not exceed the runtime size limit.
Any unexpected field causes the packet to be rejected.

The server returns opcode `2` with a snapshot object.
The snapshot contains a server tick and a dictionary of player states.
Each player state has a display name, position, health, and connection status.
The client parses only those values for rendering.
It does not write snapshots back to the server as input.

## Authentication and moderation boundary

The client authenticates using a device ID saved locally under `user://nakama_device_id.txt`.
For testing, the environment variable `NAKAMA_DEVICE_ID` can supply a temporary override.
The Nakama session token is handled by the official client SDK.
The server receives the authenticated `userId` and session ID in match callbacks.
The server verifies that each input sender belongs to the current match state.
It also verifies that the active sender session matches the session recorded for that player.

Moderation data is stored in server-only Nakama storage collections.
A regular client cannot write to those collections directly.
The moderator RPC reads the caller role from server storage before performing an action.
Ban expiry is checked on the server.
Whitelist mode is checked both during match search and when a player tries to join.
Role changes are permitted only to owner or admin roles.
The bootstrap token is read only by the server runtime.
No bootstrap UI or admin UI is included in this project.

For first-time setup, run a trusted operator client against the secure endpoint.
Invoke the bootstrap RPC once with the server token from AWS Parameter Store.
Do not put that token into this gameplay client's project settings.
After the owner account is created, rotate or remove the bootstrap token.
Use a separate trusted tool for later moderation operations.
Do not test privileged RPCs by adding the token to a commit or GitHub artifact.

## Tests and checks

Run the runtime unit tests from the server directory:

```sh
cd server
npm ci
npm test
```

The TypeScript tests validate packet decoding, movement normalization, bounded sequence progression, one-time bootstrap, role authorization, and server-only health changes.
The integration test requires the local Nakama and PostgreSQL containers.
Start them with `docker compose up --build -d` before running `npm run test:integration`.
The CI integration job exercises authenticated RPCs, denies an ordinary player's moderation call, bans a player, restarts Nakama, and verifies that persistent role and ban data remain.

The Godot editor smoke validation compiles the Linux editor GDExtension and scans this project with the pinned Godot version.
For an interactive check, open two clients and follow the manual steps in the local test section.
The smoke check does not perform a real two-machine network test.
The integration test does not measure latency or production connection load.
Manual checks are needed after the AWS endpoint and certificate are provisioned.

## Common errors

If Godot reports `ASComponent` as unknown, confirm the extension binary exists under `addons/ability_system/bin`.
Check that the library filename matches the current OS and architecture in the `.gdextension` descriptor.
Run the editor once to import native extension classes.
Restart the editor if a stale global class cache remains.
If the editor complains about missing icons, confirm the ability system addon scaffold includes the icon directory.

If Nakama cannot connect locally, check that the Compose stack is running and port `7350` is bound on localhost.
If the device authentication call fails, inspect the Nakama container logs and check the client server key.
If the client reports a duplicate session, launch it with a unique `NAKAMA_DEVICE_ID`.
If no match ID is returned, inspect the `demo_find_match` RPC error in the server logs.
If one client cannot join, check ban status, whitelist mode, match capacity, and current device session.
If the match is full, start a new demo instance or wait for a player to leave.
If the second player does not appear, verify both sockets joined the same match ID.
If the player does not move, check the keyboard focus, input sequence, connection status, and server snapshot stream.
If attack does not activate, confirm the AbilitySystem binary is loaded and that the local resource tag is unlocked.
If attack activates but health does not change, move within the authoritative 1.5 unit range and wait for cooldown.
If an attack fails remotely, inspect opcode `1` validation and the active session check in the server runtime.
If snapshots are delayed, inspect Nakama tick loop logs and the network proxy's WebSocket timeout.

If HTTPS fails, verify the DNS A record points to the current Elastic IP.
Check that TCP ports 80 and 443 are open to the instance.
Confirm Caddy has initialized its persistent certificate volume.
Wait for DNS propagation before restarting Caddy repeatedly.
If a DNS proxy is enabled, verify it allows WebSocket traffic and HTTP challenge routing.
If a Godot client cannot use HTTPS, set `NAKAMA_SCHEME=https` and use port `443`.
If the client tries port 7350 in production, remove stale environment overrides.
If the certificate is valid but login fails, confirm the hostname reaches the Nakama Caddy route.

## Supported behavior and explicit limits

The repository CI tests the TypeScript runtime and its REST RPC security boundary.
It starts real Nakama and PostgreSQL containers in the integration job.
It verifies that selected persistent moderation state survives a Nakama restart.
It compiles and loads the project using a Linux editor extension build.
The manual client path uses the official Nakama Godot SDK pinned as a submodule.

No external production deployment has been run as part of this code change.
The AWS stack must be created in the user's account before the endpoint is reachable.
The DNS record and runtime secrets must be configured before a first AWS deploy succeeds.
The instance is a single host with no automatic failover.
Active matches are in memory and restored from periodic snapshots after a restart.
The demo does not guarantee lossless recovery after a sudden power failure.
The sample has no account recovery flow for device-authenticated identities.
The sample does not include TLS certificate monitoring beyond Caddy's automatic renewal.
The sample does not include game analytics or moderation UI.
The sample does not include a load test or security penetration assessment.
The supported desktop editor smoke check does not prove export behavior on mobile or web.

## Reference files

- [`project.godot`](project.godot) defines the client scene, Nakama endpoint defaults, and SDK autoload.
- [`scenes/main.tscn`](scenes/main.tscn) is the project start scene.
- [`scripts/main.gd`](scripts/main.gd) authenticates, joins a match, sends inputs, and renders snapshots.
- [`scripts/demo_attack_ability.gd`](scripts/demo_attack_ability.gd) implements the small local AbilitySystem hook.
- [`vendor/nakama-godot`](vendor/nakama-godot) is the pinned official Nakama client submodule.
- [`../server/src/main.ts`](../server/src/main.ts) implements server RPCs, moderation, match checks, and snapshots.
- [`../server/README.md`](../server/README.md) documents local server operations and AWS deployment.
- [Nakama Godot client repository](https://github.com/heroiclabs/nakama-godot) documents the upstream SDK.
- [Nakama authoritative multiplayer](https://heroiclabs.com/docs/nakama/concepts/multiplayer/authoritative/) describes the match model.
- [Nakama TypeScript runtime](https://heroiclabs.com/docs/nakama/server-framework/typescript-runtime/) documents runtime module registration.
- [Issue #15](https://github.com/brunosrz/AbilitySystem/issues/15) tracks the overall multiplayer demo and backend work.
