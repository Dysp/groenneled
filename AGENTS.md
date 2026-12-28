# How to work in this repository

## Before each task: clean up merged branches

GitHub deletes the remote branch after a merge. Local branches and worktrees are yours to remove.

1. Run `git fetch --prune`.
2. In the main folder (the first line of `git worktree list`), run `git switch master && git pull --ff-only`. Skip this if it holds another task's unfinished work.
3. For each branch that `git branch -vv` marks as `gone`: remove its worktree if it has one and no session is using it (`git worktree remove <path>`), then run `git branch -d <branch>` from the main folder.

Never use `--force` or `-D`. If git refuses, tell the owner.

## One task at a time (the normal case)

Work in the main folder, so the owner's server on <http://localhost:9292> shows the changes. Do not create a worktree.

1. Start from an up-to-date `master`: `git switch master && git pull --ff-only`, then `git switch -c feature/<short-name>`. If the session is already in a worktree, run `git switch -c feature/<short-name> --no-track origin/master` there instead.
2. Make the change. Run `npm run build` if you touched `assets/`, `tailwind.config.js` or Tailwind classes, then both tests in `test/`.
3. Ask the owner to look at it. Say whether the server needs a restart (needed after changes to `.rb` files).
4. Commit, push or merge only when the owner asks.

## "Ship it"

1. Commit on the feature branch, push, and open a pull request with `gh pr create`.
2. If `master` has moved, run `gh pr update-branch`. On conflicts, merge `origin/master` into the feature branch, resolve, rebuild `public/` and run the tests.
3. Wait with `gh pr checks --watch`, then give the owner the pull request link and stop. A person reviews and merges it on GitHub. Never run `gh pr merge` or turn on auto-merge.

`master` is protected. Never push to it directly and never bypass a failing check.

## Two tasks at once

Only then use a worktree: `git worktree add -b feature/<name> ../groenneled-<name> origin/master`. Run `npm ci` there and start its server on another port: `bundle exec rackup -p 9393`. Tell the owner which address shows which task. The cleanup above removes the worktree after the merge.
