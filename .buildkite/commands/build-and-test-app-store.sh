#! /bin/bash -eu

echo "--- :rubygems: Setting up Gems"
install_gems

echo "--- :swift: Restoring Swift Package Manager cache"
restore_swiftpm_cache --package-resolved Simplenote.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved

source "$(dirname "${BASH_SOURCE[0]}")/install-a8c-secrets.sh"

echo "--- :hammer_and_wrench: Build and Test"
build_started="$(mktemp)"
bundle exec fastlane test_app_store_build

# DO NOT MERGE: uploads the build for the AINFRA-3589 shipped-secrets audit.
echo "--- :mag: Upload the App Store build for the secrets audit"
apps=()
while IFS= read -r app; do apps+=("$app"); done < <(find "$HOME/Library/Developer/Xcode/DerivedData" -path '*/Build/Products/*/Simplenote.app' -type d -prune -newer "$build_started")
if [[ ${#apps[@]} -ne 1 ]]; then
  echo "Expected one freshly built Simplenote.app, found ${#apps[@]}:" >&2
  printf '  %s\n' ${apps[@]+"${apps[@]}"} >&2
  exit 1
fi
app="${apps[0]}"
echo "Built app: $app"

appex="$app/Contents/PlugIns/IntentsExtension.appex"
[[ -d "$appex" ]] || { echo "IntentsExtension.appex missing from $app" >&2; exit 1; }

for binary in "$app/Contents/MacOS/Simplenote" "$appex/Contents/MacOS/IntentsExtension"; do
  if grep -a -q -F 'history-analyst-dad' "$binary"; then
    echo "$binary was built with the template credentials, not a8c-secrets" >&2
    exit 1
  fi
  echo "$binary has no template credentials"
done

mkdir -p audit
ditto -c -k --keepParent "$app" audit/Simplenote-AppStore-unsigned.zip
ls -l audit/Simplenote-AppStore-unsigned.zip
buildkite-agent artifact upload audit/Simplenote-AppStore-unsigned.zip
