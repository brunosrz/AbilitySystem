# AbilitySystem Nakama server

This directory contains a small Nakama Server runtime and deployment examples.
The runtime is written in TypeScript and compiled for Nakama's JavaScript runtime.
It is separate from the AbilitySystem C++ library.
It does not implement combat, matchmaking, player movement, moderation, or persistence APIs.
The current Godot demo is a setup scene and does not connect to the runtime yet.
The server currently provides one authenticated status RPC.
That RPC confirms that the runtime bundle loaded and responds to an authenticated user.

## Current behavior

The runtime registers `demo_server_status` during Nakama initialization.
The RPC rejects calls that do not have an authenticated user ID.
A successful response includes the service name and runtime API version.
The response contains no account data or secret values.
The runtime does not store data or change Nakama state.
The server is a deployable foundation for later multiplayer work.

The server image combines the official Nakama Server image with the compiled runtime bundle.
PostgreSQL stores Nakama's database data in a Docker volume.
Local development uses Docker Compose and binds the HTTP and console ports to loopback.
The AWS example runs Nakama, PostgreSQL, and Caddy on one EC2 instance.
Caddy terminates HTTPS and proxies REST and WebSocket traffic to Nakama.
GitHub Actions can deploy an immutable image through ECR and Systems Manager.
The AWS deployment is opt-in and requires infrastructure and GitHub Environment values.

## Repository files

- `src/main.ts` registers the runtime RPC.
- `test/runtime.test.cjs` verifies registration and authentication behavior.
- `test/integration.test.cjs` calls the runtime through Nakama's HTTP API.
- `package.json` defines build and test commands.
- `package-lock.json` supports reproducible npm installs.
- `pnpm-lock.yaml` is retained for contributors who use pnpm.
- `tsconfig.json` targets the runtime JavaScript environment.
- `Dockerfile` adds the compiled `build/index.js` bundle to Nakama.
- `docker-compose.yml` starts a local Nakama and PostgreSQL instance.
- `.env.example` documents local-only settings without credentials.
- `deploy/docker-compose.aws.yml` defines the AWS production containers.
- `deploy/Caddyfile` configures TLS termination and HTTP proxying.
- `deploy/ec2.yaml` provisions the EC2 host and its instance profile.
- `deploy/github-oidc.yaml` provisions ECR and a GitHub Actions role.
- `deploy/deploy-instance.sh` updates containers on the EC2 host.
- `deploy/.env.example` lists GitHub Environment configuration values.
- The repository workflow `https://github.com/brunosrz/AbilitySystem/blob/master/.github/workflows/nakama-server.yml` validates and deploys the server.
- The repository workflow `https://github.com/brunosrz/AbilitySystem/blob/master/.github/workflows/demo-release.yml` builds release archives.

## Pinned components

| Component                        | Pin                | Purpose                                        |
| -------------------------------- | ------------------ | ---------------------------------------------- |
| Nakama Server                    | `3.42.0`           | Runtime host and REST/WebSocket service.       |
| Nakama Common TypeScript runtime | `1.49.0`           | Types used when compiling `src/main.ts`.       |
| TypeScript                       | `5.9.3`            | Runtime bundle compiler.                       |
| Node.js                          | `22`               | Local and CI build environment.                |
| PostgreSQL                       | `16.16-alpine3.25` | Nakama database container.                     |
| Caddy                            | `2.11.9-alpine`    | HTTPS reverse proxy in the AWS example.        |
| AWS region                       | `us-east-2`        | Region selected for the example deployment.    |
| Docker Compose on EC2            | `v5.8.1`           | Compose binary installed by the EC2 bootstrap. |

The Nakama Godot client is pinned separately as a Git submodule under `demo/vendor`.
The parent repository records the exact commit, which is the upstream `v3.4.0` tag.
The server package does not vendor a second copy of that client.
The C++ plugin dependencies are also submodules at the repository root.

## Requirements for local development

Install Node.js 22 or a compatible newer Node.js release.
Install npm with Node.js; the lockfile is written for npm.
Install Docker Engine and the Docker Compose plugin.
Use Git with submodule support from the repository root.
Network access is needed to download npm dependencies and container images.

Initialize repository submodules before opening the demo or building the extension.
Run these commands from the AbilitySystem repository root:

```sh
git submodule update --init --recursive
```

Enter this directory and install the locked dependencies:

```sh
cd server
npm ci
```

The TypeScript runtime outputs `build/index.js` when it is compiled.
The build output is generated and should not be committed.
The Dockerfile expects this output to exist before building the Nakama image.

## Configure a local Nakama stack

Copy the example environment file and replace the database password.
Use a random value for local work rather than reusing an AWS secret.
The sample server key is a public client identifier for local development.
It is not an AWS credential or an administrator credential.

```sh
cp .env.example .env
openssl rand -hex 32
```

Set `NAKAMA_DB_PASSWORD` in `.env` to the generated value.
Keep `NAKAMA_SERVER_KEY` as `defaultkey` unless you also update the Compose command.
Keep the bind addresses at `127.0.0.1` for a local-only service.
Do not add the resulting `.env` file to Git.

Build the TypeScript bundle and run the unit tests:

```sh
npm test
```

Start PostgreSQL and Nakama from this directory:

```sh
docker compose up --build -d
```

Check the health endpoint and container state:

```sh
curl --fail http://127.0.0.1:7350/healthcheck
docker compose ps
```

The console is bound to `127.0.0.1:7351` by default.
The Compose file does not expose PostgreSQL on a host port.
The local database data is stored in the named `postgres_data` volume.

To view runtime or database logs, run:

```sh
docker compose logs --tail=100 nakama
docker compose logs --tail=100 postgres
```

Stop the containers while preserving the local database with:

```sh
docker compose down
```

Delete the local database volume only when you intend to erase local data:

```sh
docker compose down -v
```

The integration test starts a disposable stack in GitHub Actions.
It checks authentication and the status RPC, then removes its test volume.
It does not test multiplayer behavior or game state.

## Runtime API

The runtime registers exactly one RPC called `demo_server_status`.
A caller must first authenticate with Nakama and send the session token.
An unauthenticated call is rejected by the runtime.
The input payload is ignored because this endpoint accepts no user-supplied data.
The response is JSON with `service` and `runtimeVersion` fields.
The current service identifier is `ability-system-demo`.
The current runtime API version is `1`.

Example response:

```json
{
	"service": "ability-system-demo",
	"runtimeVersion": 1
}
```

The local integration test creates a temporary Nakama device account.
It authenticates through Nakama's REST endpoint.
It calls `demo_server_status` using the returned bearer token.
The test verifies the JSON response and does not create a match.

The RPC does not grant roles or expose server configuration.
The endpoint is intended as a health and deployment smoke check for the runtime.
Do not treat an RPC response as a complete health check for PostgreSQL or Caddy.
Use Nakama's `/healthcheck` endpoint for the Nakama process health check.
Use container health and logs to inspect PostgreSQL and the reverse proxy.

## GitHub Actions checks

Pull requests that change `server/**`, `demo/**`, or the workflow run validation jobs.
The runtime job installs dependencies and runs the Node test suite.
The container job compiles the bundle and builds the Nakama image.
The integration job starts PostgreSQL and Nakama with Docker Compose.
The integration job authenticates a test device and calls the status RPC.
The Godot smoke job checks out all pinned submodules recursively.
It builds a Linux editor GDExtension and imports the demo project headlessly.
These jobs verify the current setup foundation, not multiplayer gameplay.

The deploy job runs after a push to `main` or `master`.
It can also be started manually from GitHub Actions on `main` or `master` only.
Pull request jobs do not receive AWS deployment credentials.
The job uses GitHub's OIDC token to assume a short-lived AWS role.
It builds an immutable image tagged with the full commit SHA.
It pushes the image to the configured ECR repository.
It asks Systems Manager to run the deployment script on one EC2 instance.
The EC2 instance pulls the image using its own instance role.

## AWS architecture

The example deploys one EC2 instance in `us-east-2`.
The instance runs Nakama Server, PostgreSQL, and Caddy through Docker Compose.
The EC2 CloudFormation template allocates an Elastic IP.
The default hostname is `gameserver.brunosrz.com`.
Create a DNS A record that points this hostname to the stack's Elastic IP output.
Caddy requests and renews the TLS certificate after DNS and port 80 are ready.
Clients use HTTPS and WSS through TCP port 443.

The security group opens TCP ports 80 and 443 to the internet.
It does not expose PostgreSQL, the Nakama console, or SSH.
Use AWS Systems Manager Session Manager for operator access.
The root EBS volume is encrypted and stores the Compose data volumes.
The instance role reads the Nakama database password and domain from Parameter Store.
The EC2 stack writes the domain parameter when it is created.
The password parameter must be created as a SecureString before first deployment.

The GitHub OIDC stack creates one ECR repository and one deploy role.
The trust policy limits role assumption to this repository's `production` environment.
The role can push images to the selected repository and issue SSM commands.
It does not use long-lived AWS access keys in GitHub.
The GitHub Environment must contain the role ARN secret and three variables.
The required names are `AWS_DEPLOY_ROLE_ARN`, `AWS_REGION`, `AWS_ECR_REPOSITORY`, and `AWS_EC2_INSTANCE_ID`.
Use `us-east-2` for `AWS_REGION` and `ability-system-nakama` for the repository variable.
Set the instance ID to the `InstanceId` output of the EC2 stack.

## AWS CLI profile and sign-in

An AWS CLI profile name is a local label for credentials and configuration.
The name `ability-system` does not create a second AWS account or IAM identity.
The account identity remains the one selected by the AWS browser sign-in.
The profile's configured region is `us-east-2`.

To authenticate the named CLI profile, run this command in a terminal:

```sh
aws login --region us-east-2 --profile ability-system
```

If the CLI cannot open a browser automatically, use its remote authorization mode:

```sh
aws login --region us-east-2 --profile ability-system --remote
```

Open the printed authorization URL in the browser session for the intended AWS account.
Complete sign-in on the AWS page.
Enter the authorization code shown by AWS into the terminal running the command.
Do not paste that short-lived code into GitHub, chat, a source file, or an issue.
Verify the authenticated account and region with:

```sh
aws sts get-caller-identity --profile ability-system --region us-east-2
aws configure get region --profile ability-system
```

The CLI session is temporary and must be refreshed when it expires.
A browser session alone does not automatically place AWS credentials in the CLI.
The profile stores the CLI login result locally on this computer.
Do not commit the AWS CLI credential cache or share it with another user.

## Provision AWS infrastructure

Choose a public subnet in the desired `us-east-2` VPC.
The subnet must have a route to an internet gateway.
The instance needs outbound internet access for ECR, SSM, Docker images, and Caddy.
Create an A record only after the EC2 stack reports its public IP.
Review the AWS cost dashboard before creating EC2, EBS, EIP, and data transfer resources.

Create an SSM SecureString parameter for the database password:

```sh
aws ssm put-parameter \
  --name /ability-system/nakama/NAKAMA_DB_PASSWORD \
  --type SecureString \
  --value "$(openssl rand -hex 32)" \
  --region us-east-2 \
  --profile ability-system
```

The command creates a random secret and sends it to Parameter Store.
If you prefer to create the value in the AWS console, do not reuse the example password.
Do not print or commit the value after it has been created.

Create the EC2 CloudFormation stack from `deploy/ec2.yaml`.
Provide the VPC ID and public subnet ID as stack parameters.
Keep the default instance type only if it fits the expected load.
The stack output includes the EC2 instance ID and Elastic IP.
Create the DNS A record for `gameserver.brunosrz.com` using that IP.
Wait for DNS propagation before expecting Caddy to obtain a certificate.

The template currently selects a small instance and one encrypted 20 GiB volume.
This single-host layout has no automatic failover.
It is appropriate for a low-volume demo, not a production availability promise.

## Configure GitHub OIDC deployment

Create or reuse the IAM identity provider for `token.actions.githubusercontent.com`.
Its audience must include `sts.amazonaws.com`.
Do not create duplicate OIDC providers in the same AWS account.
Deploy `deploy/github-oidc.yaml` after the EC2 stack exists.
Pass the existing OIDC provider ARN as `GitHubOidcProviderArn`.
Pass the EC2 stack's `InstanceId` output as `Ec2InstanceId`.
Keep the repository at `brunosrz/AbilitySystem`.
Keep the environment name at `production`.
Keep the ECR repository name at `ability-system-nakama`.

Create a GitHub Actions Environment named `production`.
Restrict it to the default branch used for production releases.
Add the `GitHubDeployRoleArn` output as the `AWS_DEPLOY_ROLE_ARN` secret.
Set `AWS_REGION` to `us-east-2`.
Set `AWS_ECR_REPOSITORY` to `ability-system-nakama`.
Set `AWS_EC2_INSTANCE_ID` to the EC2 stack's instance ID output.
Do not add static `AWS_ACCESS_KEY_ID` or `AWS_SECRET_ACCESS_KEY` secrets.

The workflow validates all four values before requesting an OIDC role session.
An empty or incorrect value causes the deployment job to stop before deployment.
The environment and IAM trust policy both restrict the production deploy path.
Keep the production role permissions limited to the one ECR repository and EC2 instance.

## Deployment lifecycle

A push to the default branch runs unit, container, and Nakama/PostgreSQL integration checks before the deploy job.
The workflow compiles `src/main.ts` into the Nakama runtime bundle.
It builds the container from `heroiclabs/nakama:3.42.0`.
It tags the image with the workflow commit SHA.
ECR rejects overwriting an existing image tag.
The workflow sends one SSM command to the configured EC2 instance.
The instance logs in to ECR with its temporary instance-role credentials.
It reads the database password from Parameter Store.
It downloads the Compose file from the same source commit as the image.
Docker Compose updates Nakama while preserving PostgreSQL and Caddy volumes.
The workflow waits for the SSM command and fails if deployment reports an error.

The deployment script is installed at `/opt/ability-system-nakama/deploy-instance.sh`.
Its local environment file is root-readable only.
It does not write the database password to command output.
A rollback requires running a reviewed commit or image tag deliberately.
Do not edit server Compose files only on the EC2 host.
Keep infrastructure changes in this repository so that they can be reviewed.

## GitHub Release assets

When a GitHub Release is published, `demo-release.yml` builds desktop extensions.
It exports Linux x86_64, Windows x86_64, and macOS universal clients.
It attaches the exported client archives to the existing GitHub Release.
It also attaches a ZIP with the TypeScript runtime, Docker setup, and deploy examples.
The Nakama Godot SDK is cloned using the committed submodule pointer.
The runtime archive can be used as source for a separate self-hosted server.

The server archive is source and container configuration, not a prebuilt EC2 image.
An operator must choose a host, configure secrets, and start Docker Compose.
The AWS CloudFormation files are examples that still need account-specific parameters.
The desktop demo currently contains a setup scene and does not play a multiplayer game.
The release pipeline does not claim that multiplayer gameplay has been implemented.

A workflow dispatch can rebuild assets for an existing GitHub Release tag.
The release tag must already exist before the manual run starts.
The workflow uses the release commit and its recursive submodule pins.
The workflow fails if an export template or expected extension binary is missing.
The output archive names include the release tag and operating system.

## Secrets and security

Do not commit `.env` files, AWS credentials, database passwords, or private tokens.
The checked-in examples contain placeholders only.
The default Nakama server key is an application key and is visible in the client.
It is not a replacement for user authentication or a server-side secret.
Use TLS for any public client connection.
Keep PostgreSQL and the Nakama console off public network interfaces.
Use Systems Manager rather than opening SSH on the security group.
Use SecureString for the database password parameter.

The GitHub role is assumed with a short-lived OIDC session.
The instance role grants read access only to the Nakama Parameter Store path.
The instance role grants pull access only to the selected ECR repository.
The deploy role should remain bound to this repository and environment.
Do not widen the trust policy to all repositories in the organization.
Do not enable a production deployment from pull request jobs.

## Operations and costs

Inspect service state on the EC2 host using Systems Manager Session Manager.
Run `docker compose --env-file .env -f compose.yml ps` to check containers.
Run `docker compose --env-file .env -f compose.yml logs --tail=200 nakama` for Nakama logs.
Run `docker compose --env-file .env -f compose.yml logs --tail=200 postgres` for database logs.
Run `docker compose --env-file .env -f compose.yml logs --tail=200 caddy` for proxy logs.

Check the public health endpoint after DNS and TLS are ready:

```sh
curl --fail https://gameserver.brunosrz.com/healthcheck
```

The status RPC is not a liveness probe for all services.
A healthy Nakama process can coexist with an unavailable external dependency.
Use CloudWatch, EC2 status checks, SSM status, and Docker logs together.

EC2 compute, EBS storage, Elastic IP, data transfer, ECR storage, and DNS may incur charges.
Stopping an EC2 instance does not delete its EBS volume or release the Elastic IP.
Check AWS billing and create a budget before leaving a server running.
Back up important PostgreSQL data before deleting the EC2 stack.
The template uses delete-on-termination for the root EBS device.
Create and verify a snapshot before intentionally deleting the host stack.

## Troubleshooting

If `npm ci` fails, check Node.js version and network access to GitHub.
If TypeScript compilation fails, run `npm ci` and inspect `tsconfig.json`.
If `docker compose up` fails, check the local `.env` values and Docker daemon.
If Nakama cannot connect to PostgreSQL, compare the database password values.
If PostgreSQL does not become healthy, inspect its startup logs and volume state.
If `/healthcheck` fails, inspect Nakama logs and the port binding.
If authentication fails, check that the client and server use the same server key.
If the status RPC returns unauthorized, authenticate first and send its session token.
If the runtime RPC is missing, confirm `build/index.js` was included in the image.
If an integration test fails, inspect the disposable Compose logs before teardown.

If GitHub cannot assume its AWS role, verify the OIDC provider ARN and audience.
Check the repository, environment, branch restrictions, and role trust subject.
Confirm that `id-token: write` is set only on the deploy job.
If ECR rejects a push, verify the region and repository name.
If EC2 cannot pull from ECR, verify its instance profile and ECR permissions.
If SSM cannot find the host, verify the instance profile and SSM connectivity.
If an SSM command fails, inspect the command invocation output in AWS Systems Manager.
If the deployment script is missing, recreate the EC2 host from the current template.
If HTTPS certificate issuance fails, confirm DNS and inbound TCP 80 reach the Elastic IP.
If WebSocket connections fail, check TLS proxy logs and DNS proxy WebSocket support.

## Current limits

The runtime does not register matches or implement game state.
The demo scene does not authenticate or connect to Nakama yet.
The status RPC is the only implemented game server endpoint.
The repository does not include an account UI or a production identity system.
The AWS example is a single EC2 host without automatic failover.
The sample is not a benchmark for concurrent users or production availability.
The release archives do not provide signed or notarized desktop binaries.
The macOS package is exported without a Developer ID certificate.

## References

- [Nakama Server documentation](https://heroiclabs.com/docs/nakama/)
- [Nakama TypeScript runtime documentation](https://heroiclabs.com/docs/nakama/server-framework/typescript-runtime/)
- [Nakama Godot client repository](https://github.com/heroiclabs/nakama-godot)
- [AWS EC2 documentation](https://docs.aws.amazon.com/ec2/)
- [AWS Systems Manager documentation](https://docs.aws.amazon.com/systems-manager/)
- [GitHub Actions OIDC for AWS](https://docs.github.com/actions/security-for-github-actions/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services)
- [Docker Compose documentation](https://docs.docker.com/compose/)
- [Caddy documentation](https://caddyserver.com/docs/)
