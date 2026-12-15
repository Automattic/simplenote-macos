#!/bin/bash -eu

# DO NOT MERGE: validation-only, see the throwaway PR description.

echo "--- :rubygems: Setting up Gems"
install_gems

echo "--- :swift: Restoring Swift Package Manager cache"
restore_swiftpm_cache --package-resolved Simplenote.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved

source "$(dirname "${BASH_SOURCE[0]}")/install-a8c-secrets.sh"

echo "--- :hammer_and_wrench: Build the signed App Store package"
bundle exec fastlane validate_shipped_secrets_scan_build

{ read -r archive; read -r pkg; } < build/validation-paths
for artifact in "$archive" "$pkg"; do
  [[ -s "$artifact" ]] || { echo "Missing $artifact" >&2; exit 1; }
  ls -l "$artifact"
done

run_scan() {
  Scripts/secret-scan/scan-mac-package.sh "$1" "$archive" "$pkg"
}

source "$(dirname "${BASH_SOURCE[0]}")/assert-shipped-secrets-scan.sh"
