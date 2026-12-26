#! /bin/bash
# Rebuilds the source for the AppImages, from upstream and the branches in branches.txt:
#   appimage          the newest development version
#   appimage-release  the newest release, which gets the same changes
# Runs in a clone with full history, whose remote "origin" is this repository. Pushes to origin, except with DRY_RUN=y.
# Uses GITHUB_TOKEN, if set, to avoid the rate limits of the GitHub API.
#
# Each version is one commit with the complete source, on top of the previous version. It does not contain the
# history of upstream or its workflows, because GitHub does not let a workflow push changes to workflows.
set -euo pipefail

UPSTREAM="${UPSTREAM:-https://github.com/asvitkine/macemu}"
BASE="${BASE:-master}"
RELEASES="${RELEASES:-https://api.github.com/repos/asvitkine/macemu/releases?per_page=50}"
RELEASE_TAGS="${RELEASE_TAGS:-^chameleon-}"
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
for branch in "${BRANCHES[@]}"; do
	git rev-parse --verify --quiet "refs/remotes/origin/$branch" > /dev/null || fail "branch $branch does not exist"
done

work=$(mktemp -d)
trap 'git worktree remove --force "$work/tree" 2>/dev/null || true; rm -rf "$work"' EXIT

# TARGET_BRANCH UPSTREAM_COMMIT [ RELEASE ]
update() {
	local target="$1" upstream="$2" release="${3:-}" branch commit tree old new
	git worktree remove --force "$work/tree" 2> /dev/null || true
	git worktree add --quiet --detach "$work/tree" "$upstream"
	{
		echo "Source for the AppImage${release:+ of $release}"
		echo
		[ -z "$release" ] || echo "Release: $release"
		echo "Upstream: $upstream"
	} > "$work/message"
	for branch in "${BRANCHES[@]}"; do
		commit=$(git rev-parse "refs/remotes/origin/$branch")
		# Adds only the changes made in the branch. Merging it would add newer commits of upstream to a release
		git diff --binary "$(git merge-base "$base" "$commit")" "$commit" > "$work/patch"
		if git -C "$work/tree" apply --reverse --check "$work/patch" 2> /dev/null; then
			echo "$target: upstream already has $branch"
			continue
		fi
		if ! git -C "$work/tree" apply --3way --index "$work/patch" 2> "$work/errors"; then
			cat "$work/errors" >&2
			fail "$branch does not apply to $target ($upstream). $target was not changed."
		fi
		echo "Branch: $branch $commit" >> "$work/message"
		echo "$target: added $branch"
	done
	git -C "$work/tree" rm -r --quiet --cached --ignore-unmatch .github
	tree=$(git -C "$work/tree" write-tree)

	old=$(git rev-parse --verify --quiet "refs/remotes/origin/$target" || true)
	# a release can have the same source as the one before
	if [ -n "$old" ] && [ "$(git rev-parse "$old^{tree}")" = "$tree" ] &&
		[ "$(git log -1 --format=%B "$old" | sed -n 's/^Release: //p')" = "$release" ]; then
		echo "$target: source unchanged"
		return
	fi
	new=$(git commit-tree "$tree" ${old:+-p "$old"} -F "$work/message")
	if [ "${DRY_RUN:-n}" = y ]; then
		echo "dry run: git push origin $new:refs/heads/$target"
	else
		git push --quiet origin "$new:refs/heads/$target"
	fi
	echo "$target: updated to $new (upstream $upstream)"
}

# each one also if the other one fails
failed=n
(update appimage "$base") || failed=y

release=$(curl -fsSL --retry 5 ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} "$RELEASES" |
	jq -r --arg tags "$RELEASE_TAGS" '[.[] | select((.draft | not) and (.tag_name | test($tags)))] | max_by(.published_at).tag_name // empty')
if [ -n "$release" ]; then
	git fetch --quiet --no-tags "$UPSTREAM" "refs/tags/$release"
	(update appimage-release "$(git rev-parse 'FETCH_HEAD^{commit}')" "$release") || failed=y
fi
[ "$failed" = n ]
