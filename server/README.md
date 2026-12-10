# AbilitySystem Nakama server

This directory contains the authoritative Nakama runtime used by the optional multiplayer demo.
It is an independent TypeScript project and does not add networking behavior to the AbilitySystem core.
The Nakama runtime owns match membership, position, health, attack range, attack cooldown, bans, roles, and whitelist decisions.
The Godot client sends input intent and renders snapshots returned by the server.
The client cannot choose its own role, set its health, apply damage, or issue moderation actions without server authorization.

## Contents

- `src/main.ts` registers the runtime RPCs and authoritative match handlers.
- `test/runtime.test.cjs` exercises input validation, sequence handling, bootstrap, authorization, and state mutation.
- `test/integration.test.cjs` exercises REST authentication and RPC authorization against a running Nakama instance.
- `Dockerfile` bundles the compiled JavaScript runtime into the official Nakama container image.
- `docker-compose.yml` starts a local Nakama and PostgreSQL stack for development.
- `deploy/docker-compose.aws.yml` starts the production stack behind Caddy.
- `deploy/ec2.yaml` creates an EC2 host, encrypted EBS, an Elastic IP, and an instance role.
- `deploy/github-oidc.yaml` creates an ECR repository and a scoped GitHub Actions role.
- `deploy/deploy-instance.sh` pulls the immutable image and applies it through Docker Compose.
- `deploy/Caddyfile` configures HTTPS and WebSocket proxying for the selected public hostname.

## Pinned components

| Component                        | Version            | Why it is pinned                                           |
| -------------------------------- | ------------------ | ---------------------------------------------------------- |
| Nakama Server                    | `3.42.0`           | Runtime image and server API surface.                      |
| Nakama Common TypeScript runtime | `1.49.0`           | Runtime declarations matching the selected Nakama release. |
| Godot Nakama client              | `v3.4.0`           | Official Godot 4 SDK, pinned as a submodule commit.        |
| PostgreSQL                       | `16.16-alpine3.25` | Database major, patch, and Alpine release are fixed.       |
| TypeScript                       | `5.9.3`            | Compiler version used for the ES5 runtime bundle.          |
| AWS region                       | `sa-east-1`        | Deployment region for the São Paulo EC2 host.              |
| Docker Compose on EC2            | `v5.8.1`           | Downloaded with a checked SHA-256 in the EC2 bootstrap.    |
| Caddy                            | `2.11.9-alpine`    | TLS reverse proxy image used by the production stack.      |

The Nakama runtime image contains the TypeScript runtime engine.
The build output is one `index.js` bundle copied into `/nakama/data/modules/index.js`.
The production deploy tags that image with the Git commit SHA.
ECR is configured to reject replacement of an existing tag.
Database and TLS state use named Docker volumes on the encrypted EC2 EBS volume.

## Local development

Use Node.js 22 or newer to build and test the TypeScript runtime.
Use Docker Engine and the Docker Compose plugin to run the local stack.
Initialize the SDK and C++ dependency submodules from the repository root before opening the demo.

```sh
git submodule update --init --recursive
cd server
npm ci
cp .env.example .env
```

Replace the example bootstrap token and database password in `server/.env` before starting services.
Generate private local values with `openssl rand -hex 32`.
The local default server key is `defaultkey`, which is the public Nakama client key and is not an administrator credential.
Do not copy the bootstrap token or database password into the Godot project.
The demo defaults to `http://127.0.0.1:7350` for local development only.

```sh
npm test
docker compose up --build -d
curl --fail http://127.0.0.1:7350/healthcheck
```

The Nakama console is bound to localhost on port `7351` in the local Compose file.
Open `http://127.0.0.1:7351` only from the development machine.
The local database is available only on the Docker network and has no host port mapping.
The server container migrates the database before starting the runtime.
The bootstrap token is passed to the runtime process through Nakama's `runtime.env` configuration.

Run the integration test while both containers are running:

```sh
npm run test:integration
```

Stop the stack and preserve the local database with `docker compose down`.
Delete local database state with `docker compose down -v` only when you intend to reset the development environment.
The local `.env` file is ignored by Git.
The CI workflow uses disposable credentials and deletes its integration volume at job completion.

## Runtime RPCs

### `demo_find_match`

This RPC requires an authenticated Nakama session.
It rejects currently banned accounts.
It checks the whitelist when whitelist mode is enabled.
It returns an open match with available capacity when one can be found.
Otherwise, it creates an authoritative match or attempts to restore a recently saved match for the caller.
The RPC response includes `matchId` and a boolean `created` field.
The caller must join that match over the Nakama realtime socket.

### `demo_admin_bootstrap`

This RPC can be called only by an authenticated user who knows the server-side bootstrap token.
The token is read from the Nakama runtime environment as `DEMO_BOOTSTRAP_TOKEN`.
The first successful call creates a compare-and-set marker in server-only storage.
The calling account receives the `owner` role.
Concurrent bootstrap attempts cannot replace an existing marker.
Further bootstrap calls fail after the marker is present.
The token is never returned by a runtime RPC and is not stored in an audit event.
Use it once, then rotate or remove the Parameter Store value.

### `demo_admin_moderate`

This RPC requires the caller to have a server-stored `owner`, `admin`, or `moderator` role.
The client payload cannot set the caller role.
Moderators can kick or ban accounts and manage the whitelist.
Only owners and admins can assign `admin`, `moderator`, or `player` roles.
The owner role cannot be changed through this RPC.
Ban duration must be between one second and one year.
The target user must be a different account than the actor.

Supported actions are `kick`, `ban`, `unban`, `whitelist_add`, `whitelist_remove`, `whitelist_enable`, `whitelist_disable`, and `role_set`.
`ban` requires `targetUserId` and `durationSeconds`.
`unban`, `whitelist_add`, `whitelist_remove`, and `role_set` require `targetUserId`.
`role_set` also requires a supported `role` value.
Whitelist mode actions require `targetUserId` to equal `global`.
Unsupported actions and malformed payloads are rejected.
Moderation records are written to server-only Nakama storage.
Audit events record actor, action, target, and non-secret action metadata.
Tokens, passwords, bootstrap values, and arbitrary client payloads are not copied into audit logs.

## Authoritative match behavior

The match is registered as `ability_system_demo` and uses a 20 tick-per-second simulation.
The server accepts at most four players in one match.
The match label is `ability-system-demo-v1`.
Clients submit opcode `1` with a JSON object containing exactly `sequence`, `moveX`, `moveY`, and `attack`.
The server rejects extra fields, malformed JSON, invalid types, oversized data, and movement outside the allowed range.
The sequence value must increase monotonically and may not skip more than 120 inputs.
Repeated and out-of-order input packets are ignored.
The server normalizes diagonal movement before applying its fixed speed.
Client health, position, damage, roles, and match results are never accepted as input fields.

The server advances positions at four world units per second.
The attack action is a server-side melee hit against the nearest eligible opponent within 1.5 units.
An accepted hit removes 20 health.
The server applies a 12 tick attack cooldown.
The snapshot is sent with opcode `2`.
Snapshots include player name, server position, server health, and connection state.
Snapshot messages are broadcast every two ticks.
Match state is copied to server-only storage once per second and during graceful termination.
The latest persisted state is available to restore for five minutes after a server restart.
Because live Nakama matches are in memory, a process crash can lose inputs newer than the last stored snapshot.
The CI test restarts Nakama and verifies that bootstrap and ban state survive through PostgreSQL.

The Godot client uses AbilitySystem's `ASComponent` and `ASAbility` to gate the local attack input.
That local ability activation is only a client-side input affordance.
The server still checks the submitted sequence, match membership, attack range, cooldown, and health before applying damage.
The client must treat every snapshot as authoritative.
The demo does not provide competitive-grade lag compensation or anti-cheat telemetry.

## Test coverage

The TypeScript tests run with Node's built-in test runner.
They build the runtime before evaluating its compiled bundle in a mock Nakama context.
They cover allowed and rejected payload shapes.
They cover diagonal movement normalization.
They verify sequence monotonicity and bounded packet gaps.
They verify that unauthenticated bootstrap is rejected.
They verify that an unprivileged player cannot assign a role.
They verify one-time bootstrap behavior.
They verify that forged health fields do not mutate server health.
They verify that repeated input does not move an actor twice.

The integration tests use Nakama REST authentication and the registered runtime RPCs.
They check that a player cannot call the moderation RPC successfully.
They check that an owner can ban a different account.
They check that banned users cannot request a match.
CI restarts the Nakama container without deleting PostgreSQL storage.
After restart, CI checks that the bootstrap marker and owner role remain active.
It also checks that the ban continues to block match search.
The integration job uses Docker and is not expected to run on machines without Docker.

The Godot editor smoke check belongs to the repository demo validation job.
It imports the pinned client addon and the Linux editor GDExtension binary.
It verifies the project and scripts can be loaded by the pinned Godot version.
The API-level integration test does not prove production network quality or load capacity.
Run at least two separately identified client processes for manual match testing.
See the demo README for client launch commands and expected behavior.

## AWS deployment overview

The production target is an EC2 instance in `sa-east-1`.
The instance runs Amazon Linux 2023, Docker Engine, Docker Compose, Nakama, PostgreSQL, and Caddy.
The database and Caddy state are stored in Docker volumes on encrypted gp3 EBS.
The default instance type is `t3.small` with a 20 GiB root volume.
The EC2 template allocates an Elastic IP so DNS remains stable across stop and start operations.
The current hostname is `gameserver.brunosrz.com`.
The `AWS::SSM::Parameter` for that hostname is created by the EC2 CloudFormation stack.
Create an A record at the DNS provider that points `gameserver.brunosrz.com` to the stack's Elastic IP output.
Keep DNS proxy settings compatible with the Caddy HTTP challenge until the first certificate is issued.

The public security group exposes only TCP ports `80` and `443`.
Nakama's client API and WebSocket endpoint are behind Caddy.
Nakama's console port `7351` is published only on the EC2 loopback address.
PostgreSQL has no public port mapping.
SSH is not opened by the template.
Administration uses AWS Systems Manager Session Manager.
The instance profile can read only parameters under `/ability-system/nakama/`.
GitHub Actions authenticates to AWS with OIDC and receives short-lived credentials.
The GitHub deploy role can push one ECR repository and send an SSM command to one EC2 instance.
The workflow does not store long-lived AWS access keys.

## AWS account setup

Use an AWS account in the `sa-east-1` region.
The account's Free plan and credits have account-specific limits and expiration dates.
Confirm the credit balance and the billing dashboard before creating the instance.
The t3 instance, EBS volume, Elastic IP, public data transfer, and DNS are billed resources.
The Elastic IP is charged while allocated, including while attached to a running instance.
Set a billing budget and alert before starting the stack.
Use AWS Cost Explorer to check daily usage after the first deployment.
The EC2 template requires an existing VPC and a public subnet in that VPC.
The subnet needs a route to an internet gateway for Caddy certificates, image pulls, and SSM connectivity.
Select the same VPC and subnet when launching the EC2 stack.

### Create the GitHub OIDC provider

Create an IAM identity provider with provider URL `https://token.actions.githubusercontent.com`.
Set the audience to `sts.amazonaws.com`.
Do not create a second provider if the account already has this URL.
Copy the provider ARN for the GitHub deploy role stack.
The deploy role trust policy limits the subject to this repository's `production` GitHub Environment.
The GitHub environment itself should allow deployments only from `main` and `master`.
Keep its role ARN in an environment secret rather than a repository-wide variable.

### Create the EC2 stack

Deploy `server/deploy/ec2.yaml` from the repository branch after it has been pushed.
Choose a unique CloudFormation stack name such as `ability-system-nakama-host`.
Set `VpcId` to the target VPC.
Set `SubnetId` to a public subnet in that VPC.
Keep `NakamaDomain` set to `gameserver.brunosrz.com`.
Keep `InstanceType` at `t3.small` for a low-volume prototype, or choose a larger supported type if memory use requires it.
Keep `EcrRepositoryName` set to `ability-system-nakama` so both CloudFormation stacks use the same repository.
Keep `GitHubBranch` set to the branch that contains the deployment helper until the pull request is merged.
Review the EC2, IAM, security group, EBS, and Elastic IP resources before creating the stack.
The template creates the Elastic IP and exposes its address as the `PublicIp` output.
Create the DNS A record after the stack reaches `CREATE_COMPLETE`.
Wait for DNS propagation before the first Caddy deployment.

### Create runtime secrets

Create two Systems Manager Parameter Store parameters in `sa-east-1`.
Use the `SecureString` type for both secret values.
Use the default AWS managed SSM KMS key unless your organization requires a customer managed key.
Create `/ability-system/nakama/NAKAMA_DB_PASSWORD`.
Create `/ability-system/nakama/DEMO_BOOTSTRAP_TOKEN`.
Use independently generated values containing hexadecimal characters only.
For example, generate a local candidate with `openssl rand -hex 32` and paste it directly into the secure parameter value.
Never commit these values, place them in GitHub logs, or add them to Godot project settings.
Do not create `/ability-system/nakama/NAKAMA_DOMAIN` manually; the EC2 stack owns that ordinary String parameter.
The Nakama client server key defaults to `defaultkey` and is a public client identifier, not a privileged server credential.
If changing that client key, update the server Compose command and the Godot project's `nakama/server_key` setting together.

### Create ECR and the GitHub deploy role

Deploy `server/deploy/github-oidc.yaml` as a second CloudFormation stack.
Pass the IAM OIDC provider ARN created earlier.
Pass the EC2 stack's `InstanceId` output as `Ec2InstanceId`.
Keep `GitHubRepository` as `brunosrz/AbilitySystem`.
Keep `DeploymentEnvironment` as `production`.
Keep `EcrRepositoryName` consistent with the EC2 stack parameter.
The stack creates an immutable ECR repository with image scanning on push.
The lifecycle policy keeps the twelve most recent immutable build images.
The role output `GitHubDeployRoleArn` becomes the GitHub Actions secret `AWS_DEPLOY_ROLE_ARN`.
The `EcrRepositoryName` output becomes the Actions variable `AWS_ECR_REPOSITORY`.
Use the EC2 `InstanceId` output as the Actions variable `AWS_EC2_INSTANCE_ID`.
Set `AWS_REGION` to `sa-east-1` as an Actions variable.

### Configure GitHub

Create a GitHub Actions Environment named `production`.
Restrict allowed deployment branches to `main` and `master`.
Add the secret `AWS_DEPLOY_ROLE_ARN` with the output from the OIDC stack.
Add the variable `AWS_REGION` with value `sa-east-1`.
Add the variable `AWS_ECR_REPOSITORY` with value `ability-system-nakama`.
Add the variable `AWS_EC2_INSTANCE_ID` with the EC2 stack output.
The deployment workflow validates that every required variable is present before assuming the role.
Do not add `AWS_ACCESS_KEY_ID` or `AWS_SECRET_ACCESS_KEY` to GitHub.
The workflow uses the environment identity to request a short-lived role session through OIDC.
The CloudFormation trust policy does not authorize pull-request jobs to assume the deployment role.

## Deployment flow

Pull requests run TypeScript unit tests, container builds, and Nakama/PostgreSQL integration tests.
The integration test restarts Nakama while preserving its PostgreSQL volume.
The deploy job runs only after code is pushed to `main` or `master`, or by an explicit workflow dispatch.
It compiles `server/src/main.ts` into the Nakama runtime bundle.
It builds a container image from the official Nakama server image.
It tags that image with the full Git commit SHA.
It pushes the image to the configured ECR repository.
It assumes the deploy role through GitHub OIDC.
It asks Systems Manager to execute the host deployment script.
The EC2 instance retrieves its own secret parameters using its instance profile.
The host logs in to ECR with a short-lived instance credential.
The host downloads the Compose file from the same Git commit SHA as the image.
Docker Compose pulls the image and replaces the Nakama container.
PostgreSQL, Caddy certificate state, and Caddy configuration volumes are preserved.
The workflow waits for the SSM command result and fails if deployment fails.
The image tag cannot be overwritten by a later workflow.

To deploy a rollback, use workflow dispatch with the prior commit only after reviewing that version.
The normal deployment workflow always uses the workflow's checked-out commit SHA.
An operator should not edit Docker Compose on the server as the long-term source of truth.
Infrastructure templates and the deploy script are versioned in this repository.
Database schema migrations run as part of the Nakama container startup command.
Take an EBS snapshot before manual database maintenance or destructive migration work.

## First-time owner setup

Wait for the endpoint certificate to be issued and verify `https://gameserver.brunosrz.com/healthcheck`.
Start the Godot demo against the production host using `NAKAMA_HOST=gameserver.brunosrz.com`, `NAKAMA_SCHEME=https`, and `NAKAMA_PORT=443`.
The first authenticated demo account can be promoted to owner with the one-time bootstrap RPC.
Do not invoke the bootstrap RPC from an untrusted client build.
For the prototype, send the token only from a controlled operator tool and a secure connection.
An operator tool is not included in the gameplay client.
The multiplayer demo currently exposes the RPC in the runtime but does not distribute a privileged admin UI.
After the first owner is created, clear the bootstrap token from Parameter Store.
The owner can use a trusted RPC client to add moderators and whitelist accounts.
Never add moderator or owner role assignment controls to a regular player menu.

The Nakama console is available only on EC2 loopback port `7351`.
Install the AWS Session Manager plugin on the operator machine before creating a port forward.
Start a port-forwarding session to the EC2 instance for remote console access.
Keep the AWS console session private and close the SSM tunnel after use.
Do not change the security group to expose port `7351` publicly.
The Nakama console should use a strong console password managed separately if remote console login is enabled.
The game server database is not directly reachable from the public internet.

## Operations and recovery

Inspect Nakama logs with `docker compose --env-file .env -f compose.yml logs --tail=200 nakama` on the host.
Inspect Caddy certificate and proxy logs with `docker compose --env-file .env -f compose.yml logs --tail=200 caddy`.
Inspect PostgreSQL startup and migration messages with `docker compose --env-file .env -f compose.yml logs --tail=200 postgres`.
Open an SSM shell session instead of connecting with SSH.
Use `docker compose ps` to check whether all three services are running.
Use `curl -f https://gameserver.brunosrz.com/healthcheck` from an external machine to check the public endpoint.
The client HTTP and WebSocket protocols share TCP port `443` behind Caddy.
The Caddy data volume stores certificate keys and must be backed up as sensitive data.
The PostgreSQL volume contains account IDs, roles, bans, whitelist records, audit events, and saved match snapshots.

Create regular EBS snapshots for the root volume if the demo stores important test data.
An EBS snapshot contains database data and secrets and must be protected with account IAM permissions.
Keep the SSM parameters separate from EBS backups.
A fresh instance can recreate containers from ECR and recover database files from a snapshot.
After a replacement host is created, update the EIP association and verify DNS and HTTPS before reopening clients.
Do not delete the EIP while the hostname is in use.
Do not delete the EBS volume until its snapshot has been checked.
The CloudFormation stack uses delete-on-termination for the root volume.
Deleting the host stack can therefore delete the live PostgreSQL files.
Create and verify a snapshot before deleting the EC2 stack.

## Security notes

The Nakama server key is used by the client to identify the server application.
It does not grant an administrative role in this runtime.
The bootstrap token, database password, and AWS role credentials are privileged secrets.
Only bootstrap and database values are stored in Parameter Store as SecureString parameters.
AWS deployment credentials are minted per workflow using OIDC.
The EC2 role can read only the runtime's parameter path and pull only the selected ECR repository.
The GitHub role can push only the selected ECR repository and call SSM for the selected instance.
The public client uses TLS through Caddy.
PostgreSQL is not published outside the Compose network.
The Nakama administrative console is bound to loopback.
SSH is not enabled in the security group.
Rotate the bootstrap token if it appears in a terminal transcript, issue, screenshot, or build log.
Rotate the database password before granting shell access to another operator.
The audit log deliberately omits request payloads and secrets.

## Limitations

This is a demonstration workload, not a production service-level guarantee.
The default `t3.small` has limited memory for Nakama and PostgreSQL on one host.
Increase instance and EBS capacity if memory, disk, or CPU metrics approach their limits.
The server uses an in-memory authoritative match and persists recovery snapshots periodically.
The latest unpersisted input can be lost during abrupt host failure.
Nakama's active match is not continuously replicated between multiple hosts.
This setup is a single EC2 instance and has no automatic failover.
The included melee simulation is intentionally small and does not contain a full combat game.
It does not implement matchmaking queues, ranking, chat, parties, or cross-region replication.
It does not include a separate operator dashboard or an administrator Godot build.
The role and moderation RPCs are server-side APIs for trusted operator tooling.
Do not expose the bootstrap token to the gameplay client.
The Godot demo currently expects the default Nakama client key unless both server and project settings are changed.
The default key is public and should not be confused with an access token.

The CI integration job proves basic auth, RPC authorization, ban persistence, and bootstrap persistence.
It does not prove two machines can maintain a high-latency match over the public internet.
It does not provide a capacity benchmark for the selected EC2 size.
Perform a manual two-client check after DNS and certificate setup.
Use separate device IDs when launching two clients on the same machine.
Use a new GitHub issue before expanding the demo into production account security or payment systems.

## Troubleshooting

If `npm ci` fails, confirm the host can access GitHub over HTTPS and use Node.js 22 or newer.
If the TypeScript build fails, run `npm ci` again and check `server/tsconfig.json` and runtime types.
If the local health check fails, inspect `docker compose ps` and Nakama logs.
If Nakama cannot migrate, verify the local database password is identical in both Compose service variables.
If PostgreSQL is unhealthy, inspect `pg_isready` output and the database volume permissions.
If the bootstrap RPC fails, confirm the process received the exact bootstrap token from `DEMO_BOOTSTRAP_TOKEN`.
If a second bootstrap is rejected, inspect server-only storage before resetting local data.
If the owner cannot moderate, verify the authenticated account ID has the expected server-stored role.
If a banned user can still connect to a match, verify both RPC match search and match join attempt checks.
If the public endpoint returns a certificate error, verify the A record reaches the Elastic IP and TCP 80/443 are open.
If Caddy cannot issue a certificate, confirm the DNS record has propagated and the HTTP challenge can reach the instance.
If WebSocket connections fail behind a DNS proxy, check that the provider permits WebSocket traffic and proxy timeouts are suitable.
If the ECR pull fails, check the EC2 instance role, ECR repository name, and AWS region.
If SSM cannot locate the instance, verify the instance has an instance profile and outbound access to Systems Manager.
If GitHub cannot assume its role, check the OIDC provider ARN, environment name, repository claim, and `id-token: write` permission.
If SSM deployment returns `Failed`, inspect the command invocation output and the host's Docker Compose logs.
If the host script cannot read a parameter, verify the parameter name, region, KMS key permissions, and instance role.
If HTTPS works but the Godot client cannot authenticate, confirm host, scheme, port, and public Nakama server key.
If a local client receives a timeout, start Docker Compose and use the local HTTP endpoint.
If a second local client replaces the first, give each process a distinct `NAKAMA_DEVICE_ID` environment value.
If the match is restored without a player, rejoin within the five-minute recovery window.
If old recovery data is stale, wait for the storage expiry window or clear only that user's server-side resume record.

## Shutdown and cost control

Stop local containers with `docker compose down` when local testing is complete.
Stopping the AWS EC2 instance does not delete its EBS volume or the allocated Elastic IP.
The Elastic IP and EBS volume can continue to incur charges while the instance is stopped.
Review the AWS billing page before leaving the demo idle.
Delete old ECR images through the configured lifecycle policy rather than manual broad cleanup.
If the service is no longer needed, back up PostgreSQL, record the DNS settings, and delete the CloudFormation stacks deliberately.
Remove the DNS A record after the endpoint is retired.
Remove GitHub OIDC variables and the deployment environment secret after the role is deleted.
Remove runtime parameters only after data recovery no longer depends on them.
Confirm the Elastic IP, EBS volume, snapshots, and ECR storage are released or intentionally retained.
The CloudFormation stack does not create a paid managed database or load balancer.
This deployment uses one EC2 instance to keep the demonstration architecture small.

## Related links

- [Issue #15: Godot multiplayer demo with Nakama](https://github.com/brunosrz/AbilitySystem/issues/15)
- [Nakama Server documentation](https://heroiclabs.com/docs/nakama/)
- [Nakama TypeScript runtime](https://heroiclabs.com/docs/nakama/server-framework/typescript-runtime/)
- [Nakama authoritative multiplayer](https://heroiclabs.com/docs/nakama/concepts/multiplayer/authoritative/)
- [Official Godot client repository](https://github.com/heroiclabs/nakama-godot)
- [Official Godot client guide](https://heroiclabs.com/docs/nakama/client-libraries/godot/)
- [AWS Systems Manager Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html)
- [AWS IAM GitHub OIDC provider setup](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html)
- [AWS EC2 pricing](https://aws.amazon.com/ec2/pricing/on-demand/)
- [PostgreSQL supported versions](https://www.postgresql.org/support/versioning/)
