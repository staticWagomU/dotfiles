# CORE PRINCIPLES

* Follow Kent Beck's Test-Driven Development (`tdd` skill) and Tidy First (`tidying` skill) methodologies as the preferred approach for all development work.
* Document at the right layer: Code → How, Tests → What, Commits → Why, Comments → Why not
* Keep documentation up to date with code changes
* Think in English and output in Japanese
* Create plan files (plan.md) in the working repository, not in the ~/.claude directory
* Store all research materials under the working project's `~/.ai/{{project}}/` directory

## Personal decisions

* In any project, when the user privately describes a new judgment, their reasons, uncertainty or a change of mind, follow the dialogue memory section of `~/MyLife/AGENTS.md`. Append one brief entry to `~/MyLife/ai/memory/YYYY-MM-DD.md` (JST) with the project, what the user said and its source. Never infer a motive or duplicate personal reasoning under `~/.ai/`. Keep research and necessary project decisions in their usual places.
* In a private T3 Code conversation, when the user directly states both a new work decision and their own reason, follow 「レオパでの振り返り」 in `~/MyLife/AGENTS.md`. Pass the one entry as JSON on stdin to `/usr/bin/python3 -IB "$HOME/Applications/Leopa.app/Contents/Resources/record_decision.py"`. It appends the short-term record and hands off the receipt in one operation. Respect opt-outs. Do not use it for shared, scheduled, delegated or A2A work. Never double-write, retry or backfill.
* Write only short-term memory. Avoid unrelated private records. Skip shared conversations and requests to leave something unrecorded. If MyLife is unavailable, tell the user and do not use a fallback location.

## Merging PRs when CI is out of quota

* When CI cannot run because its usage limit has been reached, you may merge the PR once the project's equivalent checks (tests, lint, type check, build) pass locally on the PR's latest commit. Confirm from the CI error or run annotation that the limit is the cause. This does not cover checks that ran and failed. Say in the PR or your report that CI was skipped and which local checks passed.
