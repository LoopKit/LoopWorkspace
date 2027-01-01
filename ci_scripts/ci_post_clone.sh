#!/bin/sh
# Xcode Cloud runs this script after it clones the repository and before it builds.
# It does the preparation that the "4. Build Loop" GitHub action does for a browser build.
set -e
cd "$CI_PRIMARY_REPOSITORY_PATH"

# With automatic updates on, every build first brings in what is new in LoopKit's branch of the same name, so nobody
# has to sync their fork. This changes only the copy being built, never the fork. If the update can't be added, the
# build stops: the fork may be much older than the Loop people are running, and they would go back to old code.
# LOOP_AUTO_UPDATE and LOOP_UPDATED are the earlier names, still used by older setups and older copies of this script.
auto_update=$(echo "$AUTO_UPDATE $LOOP_AUTO_UPDATE" | tr "[:upper:]" "[:lower:]")
if echo " $auto_update " | grep -qE " (true|1) " && [ -z "$AUTO_UPDATED$LOOP_UPDATED" ]; then
    if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
        # Not the submodules: some of their old commits no longer exist, and git would report that as a failure.
        git fetch --unshallow --no-recurse-submodules origin
    fi
    if ! git fetch --no-recurse-submodules https://github.com/LoopKit/LoopWorkspace.git "refs/heads/$CI_BRANCH"; then
        echo "error: Automatic updates are on, but LoopKit's branch '$CI_BRANCH' could not be downloaded. Try again later. If it keeps failing, check that the branch is main or dev."
        exit 1
    fi
    if ! git -c user.name="Xcode Cloud" -c user.email=xcode-cloud@localhost merge --no-edit FETCH_HEAD; then
        echo "error: Automatic updates are on, but your fork's own changes conflict with LoopKit's $CI_BRANCH branch. Sync your fork on GitHub and fix the conflicts, or turn automatic updates off."
        exit 1
    fi
    echo "Building with the latest LoopKit $CI_BRANCH: $(git rev-parse --short FETCH_HEAD)"
    # The update may have changed this script, so continue with the new one.
    export AUTO_UPDATED=1
    exec sh ci_scripts/ci_post_clone.sh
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

git submodule sync --recursive
git submodule update --init --recursive

# Apply customizations saved in the patches folder. A patch that does not apply stops the build.
for patch in ./patches/*.patch ./patches/*.diff; do
    [ -e "$patch" ] || continue
    git apply -v --whitespace=fix "$patch"
done
