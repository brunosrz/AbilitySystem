#!/usr/bin/env bash
set -euo pipefail

: "${AWS_REGION:?AWS_REGION is required}"
: "${IMAGE_URI:?IMAGE_URI is required}"
: "${GIT_SHA:?GIT_SHA is required}"

app_dir="/opt/ability-system-nakama"
script_path="/tmp/ability-system-nakama-deploy-${GIT_SHA}.sh"

dnf install -y docker awscli-2
systemctl enable --now docker
mkdir -p /usr/local/lib/docker/cli-plugins "$app_dir"
curl --fail --silent --show-error --location \
  https://github.com/docker/compose/releases/download/v5.8.1/docker-compose-linux-x86_64 \
  --output /usr/local/lib/docker/cli-plugins/docker-compose
echo 'cf2713394ca63900da5d00e0be12045634cea93a504e1ab2f2ae24eed7f2d359  /usr/local/lib/docker/cli-plugins/docker-compose' \
  | sha256sum --check
chmod 755 /usr/local/lib/docker/cli-plugins/docker-compose

curl --fail --silent --show-error --location \
  "https://raw.githubusercontent.com/brunosrz/AbilitySystem/${GIT_SHA}/server/deploy/deploy-instance.sh" \
  --output "$script_path"
test -s "$script_path"
install -m 700 "$script_path" "$app_dir/deploy-instance.sh"
rm -f "$script_path"
AWS_REGION="$AWS_REGION" "$app_dir/deploy-instance.sh" "$IMAGE_URI" "$GIT_SHA"
