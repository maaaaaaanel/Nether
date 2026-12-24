#!/bin/bash
# Puts Nether-<platform>.ipa in a release of the owner's private repository: deliver.sh tvOS | iOS
# "deliver.sh check" only tests that the token reaches it.
# Needs GH_TOKEN (may write to that repository only), BUILDS_REPO, TAG and COMMIT.
set -euo pipefail

if [ -z "${GH_TOKEN:-}" ]; then
  echo "::notice::App not delivered: the secret NETHER_BUILDS_TOKEN is not set"
  exit 0
fi
# The app must never be public, so anything but a clear "true" stops here.
private="$(gh api "repos/$BUILDS_REPO" --jq .private)" || private=""
if [ "$private" != true ]; then
  echo "::error::App not delivered: $BUILDS_REPO is not private, or the token expired or cannot reach it"
  exit 1
fi

if [ "$1" = check ]; then
  echo "::notice::The delivery token reaches the private repository"
  exit 0
fi

TAG="${TAG//\//-}"
# Both apps build at once, so the other one may create the release first.
gh release view "$TAG" -R "$BUILDS_REPO" > /dev/null 2>&1 ||
  gh release create "$TAG" -R "$BUILDS_REPO" --title "Nether $TAG" --notes "Built from maaaaaaanel/Nether. Keep private." ||
  gh release view "$TAG" -R "$BUILDS_REPO" > /dev/null
gh release upload "$TAG" "Nether-$1.ipa#Nether-$1.ipa (commit ${COMMIT:0:8})" -R "$BUILDS_REPO" --clobber
echo "::notice::Delivered Nether-$1.ipa to release $TAG of the private repository"
