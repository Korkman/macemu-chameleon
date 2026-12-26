#! /bin/bash
# Rebuilds "appimage" from upstream and the branches in branches.txt.
# Runs in a clone with full history, whose remote "origin" is this repository. Pushes to origin, except with DRY_RUN=y.
#
# Each version of "appimage" is one commit with the complete source, on top of the previous version. It does not
# contain the history of upstream or its workflows, because GitHub does not let a workflow push changes to workflows.
set -euo pipefail

UPSTREAM="${UPSTREAM:-https://github.com/asvitkine/macemu}"
BASE="${BASE:-master}"
LIST="$(dirname "$(readlink -f "$0")")/branches.txt"

fail() {
	[ -z "${GITHUB_ACTIONS:-}" ] || echo "::error::$*"
	echo "ERROR: $*" >&2
	exit 1
}

# the list may be empty, once upstream has all changes
mapfile -t BRANCHES < <(sed 's/[[:space:]]*$//' "$LIST" | grep -v '^#' | grep .)

git fetch --quiet --no-tags --prune origin '+refs/heads/*:refs/remotes/origin/*'
git fetch --quiet --no-tags "$UPSTREAM" "$BASE"
base=$(git rev-parse FETCH_HEAD)

work=$(mktemp -d)
trap 'git worktree remove --force "$work/tree" 2>/dev/null || true; rm -rf "$work"' EXIT
git worktree add --quiet --detach "$work/tree" "$base"
{
	echo "Source for the AppImage"
	echo
	echo "Upstream: $base"
} > "$work/message"
for branch in "${BRANCHES[@]}"; do
	commit=$(git rev-parse --verify --quiet "refs/remotes/origin/$branch") || fail "branch $branch does not exist"
	if ! git -C "$work/tree" merge --quiet --no-ff -m "Merge branch '$branch' into appimage" "$commit"; then
		git -C "$work/tree" diff --name-only --diff-filter=U >&2
		fail "branch $branch does not merge. appimage was not changed."
	fi
	echo "Branch: $branch $commit" >> "$work/message"
	echo "merged $branch"
done
git -C "$work/tree" rm -r --quiet --ignore-unmatch .github
tree=$(git -C "$work/tree" write-tree)

old=$(git rev-parse --verify --quiet refs/remotes/origin/appimage || true)
if [ -n "$old" ] && [ "$(git rev-parse "$old^{tree}")" = "$tree" ]; then
	echo "appimage: source unchanged"
	exit
fi
new=$(git commit-tree "$tree" ${old:+-p "$old"} -F "$work/message")
if [ "${DRY_RUN:-n}" = y ]; then
	echo "dry run: git push origin $new:refs/heads/appimage"
else
	git push --quiet origin "$new:refs/heads/appimage"
fi
echo "appimage: updated to $new (upstream $base)"
