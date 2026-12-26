# macemu-chameleon for chameleon-appimage

This repository contains the source for the AppImage of [chameleon-appimage](https://github.com/Korkman/chameleon-appimage). It follows [asvitkine/macemu](https://github.com/asvitkine/macemu), which contains Chameleon, and adds small fixes which are not there yet.

| Branch | Contents |
|---|---|
| `appimage` | asvitkine's `master` with the branches in [branches.txt](branches.txt) merged. Generated, do not commit here. |
| `sync` | This file and the workflow which updates `appimage`. |
| others | One change each, based on asvitkine's `master`. |

The workflow runs daily, after a push to `sync`, and when started by hand on the Actions page. It only updates `appimage` if the source changed. Each version is one commit, whose message names the commit of upstream and of each merged branch. For the history of the source, see asvitkine's repository.

## Changes

| Branch | Problem it fixes |
|---|---|
| `fix/x86_64-linux-framebuffer` | On x86_64 Linux, SheepShaver shows a black screen and can crash. |
| `fix/jit-test-alignment` | On aarch64 Linux, the test of the PowerPC JIT compiler stops with an assertion. |

## Changing something

- **Change a branch:** commit to it, push it and start the workflow.
- **Add or remove a branch:** edit [branches.txt](branches.txt) and the table above. Remove branches once upstream has their changes.
- **A branch does not merge:** the workflow fails and names the branch, and `appimage` stays as it was. Merge asvitkine's `master` into the branch or rebase it, resolve the conflict and push it.

This repository is not a fork on GitHub, because an account can only have one fork of the same project. Pull requests for asvitkine come from [Korkman/macemu](https://github.com/Korkman/macemu), which is one.

To test locally without pushing, check out `sync` and run `DRY_RUN=y ./sync.sh`.

GitHub turns off scheduled workflows in public repositories after 60 days without activity. They can be turned on again on the Actions page.
