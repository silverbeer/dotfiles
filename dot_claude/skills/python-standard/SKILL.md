---
name: python-standard
description: The SB Python standard — one source for the Python version, uv for everything, explained dependency holds — with procedures to audit a repo, adopt the standard, and upgrade. Use before any Python version upgrade; before adding, upgrading, pinning or capping a dependency; when working with uv, `uv.lock`, `requires-python` or `.python-version`; when starting a new Python project; when writing or changing a Python Dockerfile or Python CI setup; for a quarterly review of HOLDs; or when asked to "bring this repo up to the Python standard".
---

# SB Python standard

The full standard is in [STANDARD.md](STANDARD.md), next to this file. **Read it
before you act.** This file only says how to apply it; if the two disagree,
STANDARD.md wins.

## Status: v1, reference in progress

missing-table (MT) is the reference implementation, tracked in
[SB-2288](https://linear.app/silverbeer/issue/SB-2288). It has not shipped yet.
Check before relying on it:

```bash
linear issue view SB-2288    # State: Done = the reference has merged
```

Until SB-2288 is Done:

- **Run `adopt` only when the user asks for it by name.** A failed audit, a
  dependency change or an upgrade request is not a request to adopt.
- `scripts/check-python-version.sh` may not exist in MT yet. If it is missing,
  say so. Do not write a separate version of it in another repo.

## Which procedure

| Request | Procedure |
|---|---|
| "Does this repo follow the standard?" | audit |
| "Adopt the Python standard", "bring this repo up to the Python standard" | adopt |
| "Move to Python 3.X", "review the HOLDs" | upgrade |
| Add, upgrade or cap one dependency | No procedure: follow STANDARD.md, "Commands" and "Holding a package back" |
| New Python project | No procedure: start from STANDARD.md, "Layout" |

In a repo that has not adopted the standard, keep to the task. Follow the
standard for the lines you change, mention the other differences in one line, and
do not fix them.

## audit

Reports where a repo differs from the standard. **Changes nothing**: no edits, no
`uv lock`, no `uv sync`, no ticket unless the user asks for one.

1. Find every Python project in the repo, not only the root one:

   ```bash
   git ls-files | grep -E '(^|/)(\.python-version|pyproject\.toml|uv\.lock|requirements[^/]*\.txt|[^/]*Dockerfile[^/]*|dependabot\.ya?ml)$|^\.github/workflows/'
   ```

2. Compare each project with every row of "Layout" and "Who provides Python",
   and with each rule in "The check". Run `scripts/check-python-version.sh` if
   the repo has it.
3. Check that the lock is current with `uv lock --check`, which does not write.
4. Check every upper cap and every `==` pin for the four parts of a HOLD.
5. Report one table per project: rule, what the repo has (`file:line`), what the
   standard wants. List what you could not check separately. If there are no
   differences, say so.

A library published to PyPI uses a floor in `requires-python`. That is not a
difference.

## adopt

Brings one repo up to the standard, in one ticket and one PR. Check the gate in
"Status" first.

1. Run `audit`. Its table is the scope of the PR.
2. Keep the Python minor the repo already runs. A new minor is a separate
   `upgrade`, so that a failure has one possible cause.
3. Copy the files listed under "Layout" from MT and change only what is specific
   to the repo. Take exact uv versions from MT, not from the examples in
   STANDARD.md.
4. Move `requirements.txt` projects to `pyproject.toml` + `uv.lock`. Keep the
   resolved versions the same where possible, and list any that moved.
5. For each existing cap, find the reason in git history or upstream. Write the
   full HOLD, or remove the cap and let the tests decide. Never invent a reason.
6. Verify: `uv sync --locked`, the check script, the full test suite, and a build
   of every image. Report anything you could not run.

## upgrade

Two uses. Each is one ticket and one PR.

**Python minor.** Confirm the target meets the "New Python minor" row in
"Cadence". Look up release dates and wheel availability; do not answer from
memory. Then work through the checklist in "Upgrading the Python minor" and put
it in the PR body. If a dependency has no wheels for the target, stop and report
which one. The last item, checking the version in prod, happens after deploy:
leave it unticked until someone has done it.

**Quarterly HOLD review.** List the holds:

```bash
git grep -n -A4 'HOLD ' -- '*pyproject.toml' '.github/dependabot.y*ml'
```

For each one, check its lift condition against the upstream changelog or issue:

- **Met:** remove the cap and the matching Dependabot `ignore`, run
  `uv lock --upgrade-package <name>`, then run the tests.
- **Not met:** update the date and the reason in both places.
- **Missing any of the four parts:** remove the hold. If the tests then fail, that
  failure is the reason to write down.

Report each hold as lifted, renewed or removed.
