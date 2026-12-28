#!/bin/bash

# Used by update.yml to commit the updated spec file and publish the RPMs in rpms/
# as release $TAG.

set -euo pipefail

previous=$(gh api "repos/$GH_REPO/releases/latest" --jq .tag_name)

gh api "repos/$UPSTREAM/releases/tags/$TAG" --jq .body | tr -d '\r' | sed \
    -e "/^## What's Changed/d" \
    -e '/^## New Contributors/,$d' \
    -e '/^\*\*Full Changelog\*\*/d' \
    -e 's/^\* /- /' > notes.md
echo "**Full Changelog**: $GITHUB_SERVER_URL/$GH_REPO/compare/$previous...$TAG" >> notes.md

# There is nothing to commit if the spec file was updated by hand
if ! git diff --quiet; then
    git config user.name 'github-actions[bot]'
    git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
    git commit -am "Update to ${TAG#v}"
    git push
fi

# Releases created with GITHUB_TOKEN don't trigger build-rpm.yml again
gh release create "$TAG" rpms/*.rpm \
    --target "$(git rev-parse HEAD)" \
    --title "$TAG" \
    --notes-file notes.md \
    --latest
