#!/bin/bash

# Used by update.yml to check for a new upstream release and update the spec file.
# Sets the "tag" output if there is something to release.

set -euo pipefail

current=v$(awk '/^%global (ffmpeg_version|patchset_release) / { print $3 }' jellyfin-ffmpeg.spec | paste -sd - -)

# This endpoint ignores pre-releases
latest=$(gh api "repos/$UPSTREAM/releases/latest" --jq .tag_name)
echo "Spec file: $current, upstream: $latest"

if gh api "repos/$GH_REPO/releases/tags/$latest" --silent; then
    echo "$latest is already released"
    exit 0
fi

# Upstream's latest release can be an update to an older ffmpeg branch
if ! printf '%s\n' "$current" "$latest" | sort -CV; then
    echo "The spec file is newer than upstream's latest release"
    exit 0
fi

# The spec file is already up to date if it was updated by hand
if [[ $current != "$latest" ]]; then
    for tag in "$current" "$latest"; do
        gh api -H 'Accept: application/vnd.github.raw+json' \
            "repos/$UPSTREAM/contents/debian/rules?ref=$tag" > "$RUNNER_TEMP/rules-$tag"
    done

    # New configure options need to be carried over to the spec file by hand
    if ! diff -u "$RUNNER_TEMP/rules-$current" "$RUNNER_TEMP/rules-$latest"; then
        echo "::error::Upstream changed debian/rules in $latest. Run .github/update-spec.sh $latest, carry over the changes and push, the next run will release it."
        exit 1
    fi

    .github/update-spec.sh "$latest"
    git diff
fi

echo "tag=$latest" >> "$GITHUB_OUTPUT"
