#!/bin/sh
# Writes the user-facing release notes for one tag from CHANGELOG.md.
#
# The "## [VERSION]" section of CHANGELOG.md is the only source of the changes
# list: commit subjects describe the repository, not what a user gets. The
# section is copied verbatim, between the fork note/install block and the
# verification line, so the body keeps whatever Markdown the changelog uses.
# A missing or empty section is an error, never a fallback to `git log`.
#
# usage: scripts/release-notes-from-changelog.sh <vX.Y.Z> <sha256> [changelog]
#   <sha256>     digest of moonleaf.dmg as shipped
#   [changelog]  defaults to CHANGELOG.md at the repository root
set -eu

usage() {
    printf 'Usage: %s <vX.Y.Z> <sha256> [changelog]\n' "$0" >&2
}

SCRIPT_DIR=$(dirname -- "$0")

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
    usage
    exit 2
fi

RELEASE_TAG=$1
SHA256=$2
CHANGELOG=${3:-"$SCRIPT_DIR/../CHANGELOG.md"}

case "$RELEASE_TAG" in
    v[0-9]*.[0-9]*.[0-9]*) VERSION=${RELEASE_TAG#v} ;;
    *)
        printf 'error: release tag %s does not look like vX.Y.Z\n' "$RELEASE_TAG" >&2
        usage
        exit 2
        ;;
esac

if ! printf '%s' "$SHA256" | grep -Eq '^[0-9a-f]{64}$'; then
    printf 'error: expected a lowercase sha256 digest, got %s\n' "$SHA256" >&2
    exit 2
fi

if [ ! -f "$CHANGELOG" ]; then
    printf 'error: %s not found\n' "$CHANGELOG" >&2
    exit 1
fi

# Copy the body of "## [VERSION]" up to the next version heading. The heading
# must match the version exactly, so 4.2.1 is never matched by 4.2.10 or by a
# link reference. Prints nothing and fails when the section is absent.
section=$(awk -v version="$VERSION" '
    BEGIN { heading = "## [" version "]" }
    index($0, heading) == 1 {
        rest = substr($0, length(heading) + 1)
        if (rest == "" || rest ~ /^[ \t-]/) { found = 1; next }
    }
    found && /^## \[/ { exit }
    found && /^\[[^]]*\]:/ { exit }
    found { print }
    END { if (!found) exit 1 }
' "$CHANGELOG") || {
    printf 'error: %s has no "## [%s]" section\n' "$CHANGELOG" "$VERSION" >&2
    exit 1
}

# Drop leading and trailing blank lines and collapse runs into one, so the
# body reads the same however the section was written.
body=$(printf '%s\n' "$section" | awk '
    /^[[:space:]]*$/ { if (seen) blank = 1; next }
    { if (blank) { print ""; blank = 0 } print; seen = 1 }
')

if [ -z "$body" ]; then
    printf 'error: "## [%s]" in %s is empty\n' "$VERSION" "$CHANGELOG" >&2
    exit 1
fi

cat <<EOF
> [!NOTE]
> **Actively Maintained Fork:** This is an actively maintained fork of [\`illufied/moonleaf\`](https://github.com/illufied/moonleaf) (formerly \`macpaper\`, archived at \`v4.0.0\`). Development continues with bug fixes, modern macOS support, and Sparkle auto-updates.

### 📦 Quick Install with Homebrew
\`\`\`bash
brew install shiquda/moonleaf/moonleaf
\`\`\`

### What's Changed

$body

### Verification

To verify your download, run \`shasum -a 256 moonleaf.dmg\` and compare the result with \`$SHA256\`.
EOF
