# Python version and dependencies

The standard for every SB Python project. MT is the reference implementation;
another repo adopting this copies the files listed under **Layout** and changes
nothing else.

The rule underneath all of it: **every version is written down exactly once,**
**and every other place reads it or is checked against it.**

## Layout

| File | Holds | Example |
| -- | -- | -- |
| `.python-version` | **The** Python version: minor only | `3.14` |
| `pyproject.toml` `requires-python` | The same minor, as a range | `"==3.14.*"` |
| `pyproject.toml` `[tool.uv] required-version` | The uv version range the project needs | `">=0.14,<0.15"` |
| `pyproject.toml` `[project] dependencies` | Direct dependencies, as ranges (`>=`), never `==` | `"fastapi>=0.168"` |
| `uv.lock` | Every resolved version, committed |  |
| `Dockerfile` `FROM` | The runtime image, same minor as `.python-version` | `python:3.14-slim` |
| `Dockerfile` uv copy | uv, pinned exactly | `COPY --from=ghcr.io/astral-sh/uv:0.14.0 /uv /uvx /bin/` |
| `Dockerfile` `ENV` | uv may not download a Python | `UV_PYTHON_DOWNLOADS=never` |
| `.github/dependabot.yml` | Weekly updates for `uv`, `docker`, `github-actions` |  |
| `scripts/check-python-version.sh` | CI check that the places above agree |  |

For an application `requires-python` names one minor (`==3.14.*`), so the lock
resolves only for the Python that ships. A library published to PyPI uses a
floor (`>=3.12`) instead.

## Who provides Python

| Where | Python comes from | Version read from |
| -- | -- | -- |
| A laptop | uv (`uv sync` installs it if missing) | `.python-version` |
| CI | uv, via `astral-sh/setup-uv`; **no** `actions/setup-python` | `.python-version` |
| Docker | the official `python:X.Y-slim` image | `FROM`, checked against `.python-version` |

In Docker, `UV_PYTHON_DOWNLOADS=never` makes the image's own Python the only
one uv may use. If it does not satisfy `requires-python`, `uv sync --locked`
fails the build; uv never downloads a second Python to cover the mismatch.

CI does not set a Python version anywhere. `setup-uv` installs uv, and
`uv sync --locked` installs the Python `.python-version` names. Its
`python-version` input is never used: it overrides `.python-version`, which
is the drift this standard exists to prevent.

## Commands

```bash
uv sync --locked          # CI and Docker: fail if uv.lock is out of date
uv sync                   # laptop: install exactly what uv.lock says
uv lock --upgrade         # everything to the newest versions the ranges allow
uv lock --upgrade-package fastapi   # one package
uv python pin 3.14        # writes .python-version
```

`--locked` everywhere but a laptop: a build that silently re-resolves is not
reproducible.

A standalone script that runs outside the project environment still takes its
Python from `.python-version`; it never names a version of its own:

```bash
uv run --no-project --python "$(cat backend/.python-version)" --with psycopg2-binary scripts/x.py
```

## Ruff on Python 3.14+

In a FastAPI or Pydantic project, keep ruff's `TC001`, `TC002`, `TC003` and
`UP037` off. From 3.14 these rules move imports used only in annotations under
`TYPE_CHECKING` (or unquote annotations). FastAPI and Pydantic read annotations
at runtime, so a hidden import breaks an endpoint, and no lint or type check
catches it.

## Holding a package back

Sometimes a new release breaks us. A hold is allowed only with all four of
these, written where the next person will see them:

1. **The cap in** `pyproject.toml`, with a comment directly above it:

   ```toml
   # HOLD fastapi <0.137 (YYYY-MM-DD): 0.137 added _IncludedRouter, which
   # crashes prometheus-fastapi-instrumentator (500 on every request).
   # Lift when: the instrumentator handles it, or we drop the instrumentator.
   "fastapi>=0.115.4,<0.137",
   ```
2. **The matching** `ignore` **in** `.github/dependabot.yml`, with the same reason,
   so Dependabot stops opening PRs that cannot merge.
3. **A date**, so the age of a hold is visible.
4. **A lift condition**: what has to change upstream (or here) for the hold to go.

A hold without all four is removed at the next review.

**A hold forced by another package's cap** (for example `httpx`, held back by
`supabase`'s upper bound) has no cap in `pyproject.toml` to annotate. Its HOLD
is the Dependabot `ignore` alone: the reason names the capping package, plus
the date and the lift condition (usually "when <that package> raises its cap").
Do not add a cap to `pyproject.toml` just to annotate it.

## Cadence

| When | What | Who |
| -- | -- | -- |
| Weekly (Saturday) | Dependabot opens grouped minor/patch PRs after a 7-day cooldown | merged when CI is green |
| Major bumps | Dependabot opens one PR each | read the changelog, then merge or add a hold |
| Monthly | `uv lock --upgrade` on a branch, to catch what Dependabot's groups missed | one PR |
| Quarterly | Review every `HOLD`: lift it, or update its date and reason | one PR |
| New Python minor | Adopt when it is ≥ 6 months old and every dependency ships wheels for it. Never run more than one minor behind the newest. | one ticket, checklist below |
| Python end of life | Must be off a minor before its security support ends: about five years after its x.y.0 release (3.14: October 2030, PEP 745) |  |

## Upgrading the Python minor

One ticket, one PR:

- [ ] Every dependency has wheels for the new minor (check the heaviest first:
      anything with native code).
- [ ] `uv python pin X.Y` → `.python-version`
- [ ] `requires-python = "==X.Y.*"`
- [ ] `[tool.ruff] target-version = "pyXY"`, mypy `python_version` if set
- [ ] Every `Dockerfile` `FROM python:X.Y-slim` (API, worker, any sidecar)
- [ ] `uv lock`, then `uv sync --locked`
- [ ] `scripts/check-python-version.sh` passes
- [ ] Full test suite, image build, local smoke test of every process
- [ ] Docs that name the version
- [ ] After deploy: check the running version in prod

## The check

`scripts/check-python-version.sh` runs in CI and fails when:

* `requires-python` does not name the minor in `.python-version`
* a `Dockerfile` `FROM python:` tag has a different minor
* `[tool.ruff] target-version` or `[tool.mypy] python_version` names a different minor
* a workflow uses `actions/setup-python` or `setup-uv`'s `python-version`
* a `Dockerfile` copies `ghcr.io/astral-sh/uv:latest`, or installs uv with pip
* a dependency in `pyproject.toml` has an upper cap or an exact pin with no `HOLD` comment
