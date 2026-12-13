#!/usr/bin/env bash
set -euo pipefail

: "${AWS_REGION:?AWS_REGION is required}"
: "${IMAGE_URI:?IMAGE_URI is required}"
: "${GIT_SHA:?GIT_SHA is required}"
: "${DEPLOY_BUNDLE_BASE64:?DEPLOY_BUNDLE_BASE64 is required}"

app_dir="/opt/ability-system-nakama"
bundle_dir="$(mktemp -d "/tmp/ability-system-nakama-${GIT_SHA}.XXXXXX")"
trap 'rm -rf -- "$bundle_dir"' EXIT

dnf install -y docker awscli-2
systemctl enable --now docker
mkdir -p /usr/local/lib/docker/cli-plugins "$app_dir"
curl --fail --silent --show-error --location \
  https://github.com/docker/compose/releases/download/v5.8.1/docker-compose-linux-x86_64 \
  --output /usr/local/lib/docker/cli-plugins/docker-compose
echo 'cf2713394ca63900da5d00e0be12045634cea93a504e1ab2f2ae24eed7f2d359  /usr/local/lib/docker/cli-plugins/docker-compose' \
  | sha256sum --check
chmod 755 /usr/local/lib/docker/cli-plugins/docker-compose

printf '%s' "$DEPLOY_BUNDLE_BASE64" | base64 --decode | tar --extract --gzip --directory "$bundle_dir"
for required_file in deploy-instance.sh docker-compose.aws.yml Caddyfile; do
  test -s "$bundle_dir/$required_file" || {
    echo "Deployment bundle is missing $required_file" >&2
    exit 1
  }
done
install -m 700 "$bundle_dir/deploy-instance.sh" "$app_dir/deploy-instance.sh"
AWS_REGION="$AWS_REGION" "$app_dir/deploy-instance.sh" "$IMAGE_URI" "$bundle_dir"
