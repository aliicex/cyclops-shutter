#!/usr/bin/env bash
# ==============================================================================
# Cyclops Shutter -> Cinnamon Spices Sync & Validation Helper
# ==============================================================================
#
# WORKFLOW & MAINTAINER NOTES:
# 1. Source of Truth:
#    Always develop, test, and tag releases inside `aliicex/cyclops-shutter`
#    first. Keep `~/.local/share/cinnamon/applets/cyclops-shutter@aliicex`
#    symlinked to `cyclops-shutter/files/cyclops-shutter@aliicex` for live testing.
#
# 2. Community PRs & Translations:
#    Because `"author": "aliicex"` is in `info.json`, GitHub will notify you if
#    translators or contributors open PRs on `linuxmint/cinnamon-spices-applets`
#    (e.g., adding `.po` files under `files/cyclops-shutter@aliicex/po/`).
#    Before overwriting files in a future release, check `upstream/master` for
#    any new `po/` files and copy them back into `cyclops-shutter` first.
#
# 3. Usage:
#    ./sync-to-spices.sh <version-or-branch-suffix>
#    Example: ./sync-to-spices.sh v1.1.0
#
# 4. After Running This Script:
#    - Review `git status` / `git diff` in `cinnamon-spices-applets/`
#    - Commit & push:
#        git add cyclops-shutter@aliicex
#        git commit -m "cyclops-shutter@aliicex: Update to <version>"
#        git push -u origin update-cyclops-shutter-<version>
#    - Open a Pull Request on GitHub to `linuxmint/cinnamon-spices-applets`
#      with the exact title:
#        cyclops-shutter@aliicex: Update to <version>
# ==============================================================================

set -euo pipefail

UUID="cyclops-shutter@aliicex"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_REPO="$(cd "${SCRIPT_DIR}/.." && pwd)"
SPICES_REPO="$(cd "${SRC_REPO}/.." && pwd)/cinnamon-spices-applets"
UPSTREAM_URL="https://github.com/linuxmint/cinnamon-spices-applets.git"

VERSION="${1:-}"
if [[ -z "$VERSION" ]]; then
  echo "Usage: $0 <version>   (e.g., $0 v1.1.0)" >&2
  exit 1
fi

if [[ ! -d "$SRC_REPO" || ! -d "$SPICES_REPO" ]]; then
  echo "Error: Expected both '$SRC_REPO' and '$SPICES_REPO' to exist." >&2
  exit 1
fi

BRANCH_NAME="update-cyclops-shutter-${VERSION}"

echo "==> Syncing $SPICES_REPO with upstream/master..."
cd "$SPICES_REPO"

if ! git remote get-url upstream >/dev/null 2>&1; then
  git remote add upstream "$UPSTREAM_URL"
fi

git checkout master
git fetch upstream
git merge --ff-only upstream/master
git push origin master

echo "==> Creating branch '$BRANCH_NAME'..."
git checkout -b "$BRANCH_NAME"

# Preserve any upstream community translations (po/) before copying
TMP_PO=""
if [[ -d "${UUID}/files/${UUID}/po" ]]; then
  TMP_PO="$(mktemp -d)"
  cp -r "${UUID}/files/${UUID}/po" "$TMP_PO/"
fi

echo "==> Copying updated files from $SRC_REPO..."
mkdir -p "$UUID"
rm -rf "${UUID:?}"/*
cp -r \
  "${SRC_REPO}/files" \
  "${SRC_REPO}/info.json" \
  "${SRC_REPO}/README.md" \
  "${SRC_REPO}/LICENSE" \
  "${SRC_REPO}/screenshot.png" \
  "${UUID}/"

# Restore upstream po/ translations if they existed and aren't already in SRC_REPO
if [[ -n "$TMP_PO" && -d "${TMP_PO}/po" ]]; then
  mkdir -p "${UUID}/files/${UUID}/po"
  cp -rn "${TMP_PO}/po/"* "${UUID}/files/${UUID}/po/" || true
  rm -rf "$TMP_PO"
fi

echo "==> Running Cinnamon Spices validator..."
./validate-spice "$UUID"

echo ""
echo "Ready! Next steps inside $SPICES_REPO:"
echo "  git add $UUID"
echo "  git commit -m \"${UUID}: Update to ${VERSION}\""
echo "  git push -u origin ${BRANCH_NAME}"
