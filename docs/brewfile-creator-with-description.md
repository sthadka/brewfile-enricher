# Brewfile enricher: add descriptions to formulae, casks, taps, and more

## Problem

`brew bundle dump` writes all installed Homebrew formulae, casks, taps, and other entries into a flat Brewfile with no context. You get a list of names but:

- No description of what each tool or tap does
- No way to remember why you installed something
- Hard to review or prune the list later

## Solution

A **bash script** that enriches a Brewfile with short descriptions for every entry type, **without overwriting the input file**.

- **Input**: Path to a Brewfile (e.g. from `brew bundle dump`); default can be `Brewfile` in the current directory.
- **Output**: Write the enriched Brewfile to a **different** file (e.g. `Brewfile.enriched`) or to stdout. The original Brewfile is never modified.
- **Fetching info**: Use simple tools only (e.g. **curl**) to get descriptions — e.g. Homebrew's JSON API or formulae.brew.sh — no dependency on `brew` in the inner loop if avoidable.
- **Entry types to support**:
  - `brew "formula"` — formulae (e.g. from `https://formulae.brew.sh/api/formula/<name>.json` or similar)
  - `cask "name"` — casks (e.g. from cask API or formulae.brew.sh casks)
  - `tap "user/repo"` — tap descriptions where available (e.g. GitHub API or leave as comment with tap name)
  - Any other Brewfile directives (e.g. `mas`, `whale`) — pass through with a generic comment or best-effort description

Example after enrichment (saved to a new file):

```
# curl: Get a URL from the command line
brew "curl"

# jq: Lightweight and flexible command-line JSON processor
brew "jq"

# homebrew/cask: Install macOS apps via CLI
tap "homebrew/cask"
```

## Scope

- **In scope**: All Brewfile entry types (brew, cask, tap, and any others); add descriptions via curl/fetch; bash only; output to a separate file or stdout; idempotent.
- **Out of scope**: Installing or syncing packages; modifying the input Brewfile.

## Notes

- Preserve existing comments and blank lines when writing the enriched output.
- Use curl (and standard shell tools) for all network lookups so the script stays portable and simple.
