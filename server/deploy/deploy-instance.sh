#!/usr/bin/env bash
set -euo pipefail

image_uri="${1:?usage: deploy-instance.sh IMAGE_URI DEPLOYMENT_ASSETS_DIR}"
assets_dir="${2:?usage: deploy-instance.sh IMAGE_URI DEPLOYMENT_ASSETS_DIR}"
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

test -s "$assets_dir/docker-compose.aws.yml" || { echo "Deployment Compose file is missing or empty" >&2; exit 1; }
test -s "$assets_dir/Caddyfile" || { echo "Deployment Caddyfile is missing or empty" >&2; exit 1; }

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

install_config_file "$assets_dir/docker-compose.aws.yml" "$app_dir/compose.yml"
install_config_file "$assets_dir/Caddyfile" "$app_dir/Caddyfile"
cd "$app_dir"
docker compose --env-file .env -f compose.yml pull
docker compose --env-file .env -f compose.yml up -d --remove-orphans
for attempt in $(seq 1 60); do
  if curl --fail --silent --max-time 5 http://127.0.0.1:7350/healthcheck >/dev/null; then
    docker compose --env-file .env -f compose.yml ps
    docker image prune -f
    exit 0
  fi
  if ((attempt == 60)); then
    docker compose --env-file .env -f compose.yml ps --all >&2
    docker compose --env-file .env -f compose.yml logs --tail=100 nakama postgres caddy >&2
    exit 1
  fi
  sleep 5
done
