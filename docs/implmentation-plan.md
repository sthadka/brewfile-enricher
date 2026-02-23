---
name: Brewfile enricher shell script
overview: Implement the Brewfile enricher as a single bash script that reads a Brewfile, fetches descriptions via curl from formulae.brew.sh and GitHub (for taps), and writes an enriched Brewfile to a new file or stdout. Include a Bats-based test suite with mocked HTTP and a shellcheck-clean implementation.
todos: []
isProject: false
---

# Brewfile enricher: shell script implementation

## Goal

Deliver a **single bash script** that enriches a Brewfile with one-line comments (descriptions) for each entry, writing to a different file or stdout and never modifying the input. Include **tests** (Bats) and ensure the script **passes shellcheck**.

## Key design decisions


| Aspect       | Choice                          | Rationale                                                                                                                                    |
| ------------ | ------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| Language     | Bash (4+ or macOS default bash) | Spec asks for "bash script"; keep shebang `#!/usr/bin/env bash` and avoid bash-only syntax where easy so shellcheck can enforce portability. |
| JSON parsing | `jq`                            | Required to extract `desc` from API responses; widely available on macOS (e.g. via Homebrew). Document as dependency.                        |
| Network      | `curl` only                     | Spec: "Use curl (and standard shell tools) for all network lookups."                                                                         |
| APIs         | formulae.brew.sh + GitHub       | Formulae/cask: `desc` from JSON; taps: GitHub repo description or fallback to `"user/repo tap"`.                                             |


## Script behavior (aligned with [docs/brewfile-creator-with-description.md](docs/brewfile-creator-with-description.md))

- **Input**: Path to Brewfile; default `./Brewfile`.
- **Output**: `-o FILE` to write to a file, otherwise stdout. Never overwrite the input path.
- **Line handling**:
  - **Blank lines and existing comments**: Pass through unchanged.
  - `**brew "name"`**: Fetch description from Homebrew formula API; print `# <desc>` then the line (or `# name (no description found)` on failure).
  - `**cask "name"**`: Same from cask API.
  - `**tap "user/repo"**`: Prefer GitHub API `GET /repos/user/repo` → `.description`; fallback `# user/repo tap`.
  - **Other directives** (e.g. `mas`, `whale`): Print a generic comment (e.g. `# <directive> entry`) and the line.
- **Idempotent**: Same input → same output; no side effects on input file.

## API usage (curl + jq)

- **Formulae**: `https://formulae.brew.sh/api/formula/<name>.json` — use `.desc`. If the single-formula endpoint does not exist (404), fall back to fetching `https://formulae.brew.sh/api/formula.json` and use `jq` to select the object by `.name` and then `.desc` (only when needed to avoid large download for every run).
- **Casks**: Same idea with `https://formulae.brew.sh/api/cask/<name>.json` and `.desc` (cask API mirrors formula structure).
- **Taps**: `https://api.github.com/repos/<user>/<repo>` — use `.description`; no token required for public repos. Rate limits apply; optional 1s delay between tap lookups if we add multiple requests.

Prefer **single-resource URLs** (`/api/formula/NAME.json`, `/api/cask/NAME.json`) first to avoid downloading full lists; only fall back to full JSON if the maintainers confirm no per-item endpoint.

## File layout

```
brewfile-enricher/
├── enrich-brewfile          # Main script (executable)
├── test/
│   ├── enrich-brewfile.bats # Bats tests
│   └── fixtures/            # Sample Brewfiles and mock JSON
├── Makefile or script       # Targets: test, shellcheck
└── README.md                # Usage, deps (curl, jq), examples
```

(Optional: `bin/enrich-brewfile` if you prefer a `bin/` directory.)

## Implementation outline

1. **Argument parsing**: One positional arg (input Brewfile path, default `Brewfile`), `-o FILE` for output path. Validate that output path ≠ input path when both are files.
2. **Main loop**: Read input line by line (e.g. `while IFS= read -r line`). For each line:
  - If blank or already a comment (`^[[:space:]]*#`), print and continue.
  - If matches `brew "..."`, `cask "..."`, `tap "..."`, extract token and call a small helper to get description, then print `# <description>` and the line.
  - Else (other directive): print `# <directive> entry` (or similar) and the line.
3. **Helpers** (each with a single responsibility):
  - `fetch_formula_desc(name)`: curl formula API, jq -r '.desc' (with silent failure and fallback text).
  - `fetch_cask_desc(name)`: same for cask API.
  - `fetch_tap_desc(user_repo)`: curl GitHub API, jq -r '.description' with fallback to `"user_repo tap"`.
  - Optional: `get_desc_generic(directive)` for mas/whale/etc. returning a fixed string.
4. **Robustness**: Use `curl -sSf` (or similar) and short timeouts; on failure or empty jq output, use fallback comment. No `set -e` in the main script unless carefully scoped (shellcheck will flag unchecked failures); prefer explicit checks after curl/jq.

## Tests (Bats)

- **Location**: `test/enrich-brewfile.bats`.
- **Mocking**: To avoid network in tests, either:
  - **PATH mock**: Put a directory before `$PATH` containing a fake `curl` that prints fixture JSON (and fake `jq` if needed), or
  - **Wrapper script**: Source the script and override `curl` with a function that echoes fixture files; then run the main loop logic on fixture Brewfiles.
- **Cases to cover**:
  - Blank lines and existing comments are preserved.
  - A line `brew "wget"` produces a comment line with the expected description (e.g. "Internet file retriever") then the same line (mock formula JSON with `"desc": "Internet file retriever"`).
  - Same for `cask "something"` with mocked cask JSON.
  - `tap "homebrew/cask"` produces a comment (from mock GitHub JSON or fallback).
  - Other directive (e.g. `mas "id"`) gets a generic comment.
  - Output goes to stdout when `-o` is not given.
  - Output goes to the file given by `-o`.
  - Refusal to overwrite input (when output file equals input file).
- Run with: `bats test/` (install Bats via Homebrew or use the core repo).

## Shellcheck

- Run: `shellcheck enrich-brewfile` (or `shellcheck bin/enrich-brewfile`).
- Fix all reported issues (quoting, unused vars, failure checks, etc.). Add a `check` or `lint` target (e.g. in a Makefile or a small `scripts/check.sh`) that runs `shellcheck` and then `bats test/` so CI can run one command.

## Dependencies (document in README)

- **Runtime**: `bash`, `curl`, `jq`.
- **Development**: `shellcheck`, `bats` (bats-core).

## Optional enhancements (keep for later)

- Rate limiting (e.g. 1s between API calls) to be nice to GitHub/formulae.brew.sh.
- Caching of API responses in a temp dir for repeated runs.
- Support for `brew "tap/name"` style formulae (different API or fallback).

## Summary

- One main script: argument parsing, line-by-line read, branch on line type, call fetch helpers, print comment + line.
- Fetch helpers use only `curl` and `jq`; fallbacks for missing/failed responses.
- Bats tests with mocked curl (or PATH) to avoid network; assert preserved lines and expected comment format.
- Shellcheck clean; `make check` (or equivalent) runs shellcheck and Bats.

