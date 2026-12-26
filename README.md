# macemu-chameleon for chameleon-appimage

This repository contains the source for the AppImage of [chameleon-appimage](https://github.com/Korkman/chameleon-appimage). It follows [asvitkine/macemu](https://github.com/asvitkine/macemu), which contains Chameleon, and adds small fixes which are not there yet.

| Branch | Contents |
|---|---|
| `appimage` | asvitkine's `master` with the changes of the branches in [branches.txt](branches.txt). Generated, do not commit here. |
| `appimage-release` | The same for the newest release of Chameleon. |
| `sync` | This file and the workflow which updates `appimage` and `appimage-release`. |
| others | One change each, based on asvitkine's `master`. |

The workflow runs daily, after a push to `sync`, and when started by hand on the Actions page. It only updates a branch if its source changed. Each version is one commit, whose message names the commit of upstream and of each of our branches with changes that upstream does not have yet. For the history of the source, see asvitkine's repository.

## Changes

| Branch | Problem it fixes | Pull request |
|---|---|---|
| `fix/x86_64-linux-framebuffer` | On x86_64 Linux, SheepShaver shows a black screen and can crash. | [#122](https://github.com/asvitkine/macemu/pull/122), merged after Chameleon 1.0 |
| `fix/jit-test-alignment` | On aarch64 Linux, the test of the PowerPC JIT compiler stops with an assertion. | [#123](https://github.com/asvitkine/macemu/pull/123), merged after Chameleon 1.0 |

## Changing something

- **Change a branch:** commit to it, push it and start the workflow.
- **Add or remove a branch:** edit [branches.txt](branches.txt) and the table above. Remove a branch once a release of upstream has its changes. Until then, `appimage-release` needs it.
- **A branch does not apply:** the workflow fails and names the branch, and the generated branch stays as it was. If `appimage` is affected, merge asvitkine's `master` into the branch or rebase it, resolve the conflict and push it.

This repository is not a fork on GitHub, because an account can only have one fork of the same project. Pull requests for asvitkine come from [Korkman/macemu](https://github.com/Korkman/macemu), which is one.

To test locally without pushing, check out `sync` and run `DRY_RUN=y ./sync.sh`.

GitHub turns off scheduled workflows in public repositories after 60 days without activity. They can be turned on again on the Actions page.
