#!/usr/bin/env bash
set -euo pipefail
bundle="$1"
image="$2"
stage="$(mktemp -d "$(dirname "$image")/.macos-package.XXXXXX")"
step=stage
started=$SECONDS
trap 'status=$?; if (( status != 0 )); then printf "ERROR [macOS installer/%s] Failed after %ss (exit %s)\n" "$step" "$((SECONDS - started))" "$status" >&2; fi; rm -rf "$stage"' EXIT
begin() {
  printf 'INFO [macOS installer/%s] Completed in %ss\n' "$step" "$((SECONDS - started))"
  step="$1"
  started=$SECONDS
  printf 'INFO [macOS installer/%s] Started\n' "$step"
}
mkdir "$stage/root"
staged="$stage/root/FScrcpy.app"
disk="$stage/FScrcpy.dmg"
ditto "$bundle" "$staged"
ln -s /Applications "$stage/root/Applications"

begin 'create disk image'
hdiutil create -format UDZO -volname FScrcpy -srcfolder "$stage/root" "$disk"

begin 'verify disk image'
hdiutil verify "$disk"
mv "$disk" "$image"
printf 'INFO [macOS installer/%s] Completed in %ss\n' "$step" "$((SECONDS - started))"
