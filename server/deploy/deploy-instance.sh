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
db_password="$(aws ssm get-parameter --name "${parameter_prefix}/NAKAMA_DB_PASSWORD" --with-decryption --query 'Parameter.Value' --output text --region "$aws_region")"
printf 'NAKAMA_DB_PASSWORD=%s\n' "$db_password" > "$app_dir/.env"
domain="$(aws ssm get-parameter --name "${parameter_prefix}/NAKAMA_DOMAIN" --query 'Parameter.Value' --output text --region "$aws_region")"
test -n "$domain" || { echo "Set /ability-system/nakama/NAKAMA_DOMAIN before deploying" >&2; exit 1; }
printf 'NAKAMA_DOMAIN=%s\n' "$domain" >> "$app_dir/.env"
printf 'NAKAMA_IMAGE=%s\n' "$image_uri" >> "$app_dir/.env"
chmod 600 "$app_dir/.env"

config_tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$config_tmp_dir"' EXIT
curl --fail --silent --show-error --location \
  "https://raw.githubusercontent.com/brunosrz/AbilitySystem/${git_sha}/server/deploy/docker-compose.aws.yml" \
  --output "$config_tmp_dir/compose.yml"
curl --fail --silent --show-error --location \
  "https://raw.githubusercontent.com/brunosrz/AbilitySystem/${git_sha}/server/deploy/Caddyfile" \
  --output "$config_tmp_dir/Caddyfile"
test -s "$config_tmp_dir/compose.yml" || { echo "Downloaded Compose file is empty" >&2; exit 1; }
test -s "$config_tmp_dir/Caddyfile" || { echo "Downloaded Caddyfile is empty" >&2; exit 1; }

install_config_file() {
  local source="$1"
  local destination="$2"
  if [[ -L "$destination" || ( -d "$destination" && ! -L "$destination" ) ]]; then
    rm -rf -- "$destination"
  fi
  if [[ -f "$destination" ]]; then
    cat "$source" > "$destination"
    chmod 644 "$destination"
  else
    install -m 644 "$source" "$destination"
  fi
}

install_config_file "$config_tmp_dir/compose.yml" "$app_dir/compose.yml"
install_config_file "$config_tmp_dir/Caddyfile" "$app_dir/Caddyfile"
cd "$app_dir"
docker compose --env-file .env -f compose.yml pull
docker compose --env-file .env -f compose.yml up -d --remove-orphans
docker image prune -f
