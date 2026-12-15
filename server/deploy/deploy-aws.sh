#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd -- "$script_dir/../.." && pwd -P)"
cd "$repo_root"

usage() {
  cat <<'USAGE'
Usage: server/deploy/deploy-aws.sh [--region REGION] [--repository NAME] [--instance-id ID]

Builds the Nakama runtime image with Podman, pushes it to ECR, then deploys it
to the configured EC2 instance through AWS Systems Manager.

Environment overrides:
  AWS_PROFILE             AWS CLI profile (default: ability-system)
  AWS_REGION              AWS region (default: us-east-2)
  AWS_ECR_REPOSITORY      ECR repository (default: ability-system-nakama)
  AWS_EC2_INSTANCE_ID     EC2 instance (default: i-08712e52f1a7b6b2c)
  EXPECTED_AWS_ACCOUNT_ID Expected AWS account (default: 278451796741)
USAGE
}

region="${AWS_REGION:-us-east-2}"
repository="${AWS_ECR_REPOSITORY:-ability-system-nakama}"
instance_id="${AWS_EC2_INSTANCE_ID:-i-08712e52f1a7b6b2c}"
expected_account_id="${EXPECTED_AWS_ACCOUNT_ID:-278451796741}"
export AWS_PROFILE="${AWS_PROFILE:-ability-system}"

while (($#)); do
  case "$1" in
    --region) region="${2:?--region requires a value}"; shift 2 ;;
    --repository) repository="${2:?--repository requires a value}"; shift 2 ;;
    --instance-id) instance_id="${2:?--instance-id requires a value}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

for command in aws jq npm podman; do
  command -v "$command" >/dev/null || { echo "Required command not found: $command" >&2; exit 127; }
done

if ! git diff --quiet HEAD -- server || [[ -n "$(git ls-files --others --exclude-standard server)" ]]; then
  echo "Refusing to deploy: server/ has uncommitted or untracked files. Commit and push the server changes first." >&2
  exit 1
fi

aws_args=(--region "$region")
if [[ -n "${AWS_PROFILE:-}" ]]; then
  aws_args+=(--profile "$AWS_PROFILE")
fi

account_id="$(aws sts get-caller-identity "${aws_args[@]}" --query Account --output text)"
if [[ "$account_id" != "$expected_account_id" ]]; then
  echo "AWS profile resolved to unexpected account ${account_id}; expected ${expected_account_id}." >&2
  exit 1
fi

git_sha="$(git rev-parse HEAD)"
registry="${account_id}.dkr.ecr.${region}.amazonaws.com"
image_uri="${registry}/${repository}:${git_sha}"

if image_description="$(aws ecr describe-images "${aws_args[@]}" \
  --repository-name "$repository" \
  --image-ids "imageTag=${git_sha}" 2>&1)"; then
  echo "Reusing immutable runtime image ${image_uri}"
else
  if [[ "$image_description" != *ImageNotFoundException* ]]; then
    printf '%s\n' "$image_description" >&2
    exit 1
  fi
  npm --prefix server ci --ignore-scripts
  npm --prefix server run build
  aws ecr get-login-password "${aws_args[@]}" \
    | podman login --username AWS --password-stdin "$registry"
  podman build --format docker --platform linux/amd64 --file server/Dockerfile --tag "$image_uri" server
  if ! podman push "$image_uri"; then
    if aws ecr describe-images "${aws_args[@]}" \
      --repository-name "$repository" \
      --image-ids "imageTag=${git_sha}" >/dev/null 2>&1; then
      echo "Another deploy published the immutable image ${image_uri}; reusing it."
    else
      exit 1
    fi
  fi
fi

remote_script="$(printf 'export AWS_REGION=%q\nexport IMAGE_URI=%q\nexport GIT_SHA=%q\n' "$region" "$image_uri" "$git_sha"; printf '\n'; cat "$script_dir/bootstrap-instance.sh")"
parameters="$(jq -cn --arg script "$remote_script" '{commands: [$script]}')"
command_id="$(aws ssm send-command \
  "${aws_args[@]}" \
  --instance-ids "$instance_id" \
  --document-name AWS-RunShellScript \
  --comment "AbilitySystem Nakama ${git_sha}" \
  --timeout-seconds 1200 \
  --parameters "$parameters" \
  --query 'Command.CommandId' \
  --output text)"

echo "Waiting for SSM deployment ${command_id}..."
for attempt in $(seq 1 240); do
  status="$(aws ssm list-command-invocations \
    "${aws_args[@]}" \
    --command-id "$command_id" \
    --details \
    --query 'CommandInvocations[0].Status' \
    --output text)"
  case "$status" in
    Success)
      aws ssm get-command-invocation \
        "${aws_args[@]}" \
        --command-id "$command_id" \
        --instance-id "$instance_id" \
        --query StandardOutputContent \
        --output text
      echo "Deployment succeeded: ${image_uri}"
      exit 0
      ;;
    Failed|Cancelled|TimedOut|Cancelling)
      aws ssm get-command-invocation \
        "${aws_args[@]}" \
        --command-id "$command_id" \
        --instance-id "$instance_id" \
        --output json
      exit 1
      ;;
  esac
  if ((attempt < 240)); then sleep 5; fi
done

echo "Timed out waiting for SSM deployment command ${command_id}" >&2
exit 1
