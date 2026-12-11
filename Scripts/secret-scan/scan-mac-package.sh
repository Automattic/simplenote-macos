#!/usr/bin/env bash

set -euo pipefail

# Scan the archive and the contents of the exact installer submitted to App Store Connect.
baseline="${1:?expected a baseline}"
archive="${2:?expected an archive}"
package="${3:?expected an exported installer}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

/usr/sbin/pkgutil --expand-full "$package" "$work/Payload" || exit 2
if [[ -z "$(find "$work/Payload" -type d -name '*.app' -print -quit)" ]]; then
    echo 'The exported installer contains no app.' >&2
    exit 2
fi
# The toolkit accepts ZIPs with a Payload root. Preserve links and include every component.
(cd "$work" && /usr/bin/zip -0qry exported.zip Payload) || exit 2
scan_shipped_secrets --baseline "$baseline" "$archive" "$work/exported.zip"
