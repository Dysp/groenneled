# How to work in this repository

## One task at a time (the normal case)

Work in the main folder, so the owner's server on <http://localhost:9292> shows the changes. Do not create a worktree.

1. Start from an up-to-date `master`: `git switch master && git pull --ff-only`, then `git switch -c feature/<short-name>`.
2. Make the change. Run `npm run build` if you touched `assets/`, `tailwind.config.js` or Tailwind classes, then both tests in `test/`.
3. Ask the owner to look at it. Say whether the server needs a restart (needed after changes to `.rb` files).
4. Commit, push or merge only when the owner asks.

## "Ship it"

1. Commit on the feature branch, push, and open a pull request with `gh pr create`.
2. If `master` has moved, run `gh pr update-branch`. On conflicts, merge `origin/master` into the feature branch, resolve, rebuild `public/` and run the tests.
3. Wait with `gh pr checks --watch`, then give the owner the pull request link and stop. A person reviews and merges it on GitHub. Never run `gh pr merge` or turn on auto-merge.
4. When the owner says it is merged: `git switch master && git pull --ff-only && git branch -d feature/<short-name>`.

`master` is protected. Never push to it directly and never bypass a failing check.

## Two tasks at once

Only then use a worktree: `git worktree add -b feature/<name> ../groenneled-<name> origin/master`. Run `npm ci` there and start its server on another port: `bundle exec rackup -p 9393`. Tell the owner which address shows which task. Remove the worktree after the merge: `git worktree remove ../groenneled-<name>`.
