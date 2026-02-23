# Brewfile enricher

A small bash script that adds short descriptions to every entry in a [Brewfile](https://github.com/Homebrew/homebrew-bundle), so you can see what each formula, cask, and tap does without looking them up.

## Requirements

- **bash**
- **curl** — used for all API requests
- **jq** — used to parse JSON responses

On macOS with Homebrew:

```bash
brew install jq   # curl is usually already available
```

## Usage

```bash
# Enrich Brewfile and print to stdout
./enrich-brewfile

# Enrich a specific Brewfile and print to stdout
./enrich-brewfile /path/to/Brewfile

# Write enriched output to a file
./enrich-brewfile -o Brewfile.enriched
./enrich-brewfile -o Brewfile.enriched my.Brewfile

# Help
./enrich-brewfile -h
```

- **Input**: Path to a Brewfile (default: `Brewfile` in the current directory).
- **Output**: With `-o FILE`, writes the enriched Brewfile to `FILE`. Without `-o`, prints to stdout. The input file is never modified.

## Example

Before:

```
brew "curl"
brew "jq"
tap "homebrew/cask"
```

After running `./enrich-brewfile -o Brewfile.enriched`:

```
# Get a URL from the command line
brew "curl"

# Lightweight and flexible command-line JSON processor
brew "jq"

# Install macOS apps via CLI
tap "homebrew/cask"
```

## Development

- **shellcheck**: Lint the script.  
  `make shellcheck`
- **tests**: Bats tests (mocked network).  
  `make test`
- **check**: Run shellcheck and tests.  
  `make check`

Developers need [bats-core](https://github.com/bats-core/bats-core) and [shellcheck](https://www.shellcheck.net/) installed (e.g. `brew install bats-core shellcheck`).
