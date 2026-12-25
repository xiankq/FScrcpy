#!/usr/bin/env bash
# GitHub 没有空闲的托管机器时，约 15 分钟后会取消还没开始的作业，timeout-minutes 管不到这段等待。
# 只在所有未成功的作业都是这个原因时重跑它们。代码失败、人工取消和被新提交取代的运行保持原样。
set -euo pipefail

repository="$1"
run="repos/$repository/actions/runs/$2"
max_attempts=8
previous_attempt=0

while true; do
  state="$(gh api "$run" --jq '[.status, (.conclusion // "-"), .run_attempt] | @tsv')"
  IFS=$'\t' read -r status conclusion attempt <<< "$state"
  if [[ "$status" != completed || "$attempt" == "$previous_attempt" ]]; then
    sleep 30
    continue
  fi
  if [[ "$conclusion" == success ]]; then
    printf 'Attempt %s succeeded.\n' "$attempt"
    exit 0
  fi

  jobs="$(gh api --paginate "$run/attempts/$attempt/jobs?per_page=100" \
    --jq '.jobs[] | select(.conclusion != "success" and .conclusion != "skipped") | [.id, .name] | @tsv')"
  if [[ -z "$jobs" ]]; then
    printf 'Attempt %s concluded with %s without an unsuccessful job.\n' "$attempt" "$conclusion"
    exit 0
  fi
  while IFS=$'\t' read -r id name; do
    unassigned="$(gh api "repos/$repository/check-runs/$id/annotations" \
      --jq 'any(.[]; .message | contains("was not acquired by Runner"))')"
    if [[ "$unassigned" != true ]]; then
      printf 'Not rerunning: %s did not fail for lack of a runner.\n' "$name"
      exit 0
    fi
    printf 'No runner was available for %s.\n' "$name"
  done <<< "$jobs"

  if (( attempt >= max_attempts )); then
    printf '::error title=No hosted runner::Still no runner after %s attempts. Rerun the failed jobs later.\n' "$attempt"
    exit 1
  fi
  gh api --method POST "$run/rerun-failed-jobs" --silent
  printf 'Requested attempt %s.\n' "$((attempt + 1))"
  previous_attempt="$attempt"
done
