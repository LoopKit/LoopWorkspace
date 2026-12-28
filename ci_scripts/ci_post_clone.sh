#!/bin/sh
# Xcode Cloud runs this script after it clones the repository and before it builds.
# It does the preparation that the "4. Build Loop" GitHub action does for a browser build.
set -e
cd "$CI_PRIMARY_REPOSITORY_PATH"

# Sign with the team that owns this Xcode Cloud workflow. Xcode Cloud provides CI_TEAM_ID.
if [ -z "$CI_TEAM_ID" ]; then
    echo "error: Xcode Cloud did not provide CI_TEAM_ID, so Loop cannot be signed."
    exit 1
fi
printf '\nLOOP_DEVELOPMENT_TEAM = %s\n' "$CI_TEAM_ID" >> LoopConfigOverride.xcconfig

# Loop shows the branch it was built from. Name the branch in case only a commit was checked out.
if [ -n "$CI_BRANCH" ]; then
    git checkout -B "$CI_BRANCH"
fi

git submodule update --init --recursive

# Apply customizations saved in the patches folder. A patch that does not apply stops the build.
for patch in ./patches/*.patch ./patches/*.diff; do
    [ -e "$patch" ] || continue
    git apply -v --whitespace=fix "$patch"
done
