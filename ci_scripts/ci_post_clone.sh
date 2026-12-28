#!/bin/sh
# Xcode Cloud runs this script after it clones the repository and before it builds.
# It does the preparation that the "4. Build Loop" GitHub action does for a browser build.
set -e
cd "$CI_PRIMARY_REPOSITORY_PATH"

# A weekly build first brings in what is new in LoopKit's branch of the same name, so nobody has to sync their fork.
# This changes only the copy being built, never the fork. A build started by hand uses the fork as it is.
if [ "$CI_START_CONDITION" = schedule ] && [ -n "$CI_BRANCH" ] && [ -z "$LOOP_UPDATED" ]; then
    if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
        git fetch --unshallow origin || echo "Could not get the fork's full history."
    fi
    if ! git fetch --no-recurse-submodules https://github.com/LoopKit/LoopWorkspace.git "refs/heads/$CI_BRANCH"; then
        echo "warning: could not get LoopKit's $CI_BRANCH branch. Building your fork as it is."
    elif git -c user.name="Xcode Cloud" -c user.email=xcode-cloud@localhost merge --no-edit FETCH_HEAD; then
        echo "Building with the latest LoopKit $CI_BRANCH: $(git rev-parse --short FETCH_HEAD)"
        # The update may have changed this script, so continue with the new one.
        export LOOP_UPDATED=1
        exec sh ci_scripts/ci_post_clone.sh
    else
        git merge --abort || true
        echo "warning: your fork's own changes conflict with LoopKit's $CI_BRANCH branch. Building your fork as it is, without the update."
    fi
fi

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
