#!/usr/bin/env bash
set -euo pipefail

image_uri="${1:?usage: deploy-instance.sh IMAGE_URI GIT_SHA}"
git_sha="${2:?usage: deploy-instance.sh IMAGE_URI GIT_SHA}"
app_dir="/opt/ability-system-nakama"
parameter_prefix="/ability-system/nakama"
aws_region="${AWS_REGION:?AWS_REGION is required}"
registry="${image_uri%%/*}"

aws ecr get-login-password --region "$aws_region" \
  | docker login --username AWS --password-stdin "$registry"

umask 077
mkdir -p "$app_dir"
for key in NAKAMA_DB_PASSWORD; do
  value="$(aws ssm get-parameter --name "${parameter_prefix}/${key}" --with-decryption --query 'Parameter.Value' --output text --region "$aws_region")"
  printf '%s=%s\n' "$key" "$value"
done > "$app_dir/.env"
domain="$(aws ssm get-parameter --name "${parameter_prefix}/NAKAMA_DOMAIN" --query 'Parameter.Value' --output text --region "$aws_region")"
test -n "$domain" || { echo "Set /ability-system/nakama/NAKAMA_DOMAIN before deploying" >&2; exit 1; }
printf 'NAKAMA_DOMAIN=%s\n' "$domain" >> "$app_dir/.env"
printf 'NAKAMA_IMAGE=%s\n' "$image_uri" >> "$app_dir/.env"
chmod 600 "$app_dir/.env"

curl --fail --silent --show-error --location \
  "https://raw.githubusercontent.com/brunosrz/AbilitySystem/${git_sha}/server/deploy/docker-compose.aws.yml" \
  --output "$app_dir/compose.yml"
curl --fail --silent --show-error --location \
  "https://raw.githubusercontent.com/brunosrz/AbilitySystem/${git_sha}/server/deploy/Caddyfile" \
  --output "$app_dir/Caddyfile"
cd "$app_dir"
docker compose --env-file .env -f compose.yml pull
docker compose --env-file .env -f compose.yml up -d --remove-orphans
docker image prune -f
