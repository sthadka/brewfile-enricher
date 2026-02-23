# Bats tests for enrich-brewfile (with mocked curl)

setup_file() {
  export PROJECT_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
  cd "${PROJECT_ROOT}"
  export BATS_FIXTURES_DIR="${BATS_TEST_DIRNAME}/fixtures"
  export PATH="${BATS_FIXTURES_DIR}/bin:${PATH}"
}

# Blank lines and existing comments are preserved
@test "preserves blank lines and existing comments" {
  run ./enrich-brewfile test/fixtures/sample.Brewfile
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"# A comment to preserve"* ]]
}

# brew "wget" produces comment with description then the line
@test "enriches brew with description from API" {
  run ./enrich-brewfile test/fixtures/sample.Brewfile
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"# Internet file retriever"* ]]
  [[ "${output}" == *'brew "wget"'* ]]
}

# cask produces comment with description
@test "enriches cask with description from API" {
  run ./enrich-brewfile test/fixtures/sample.Brewfile
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"# Editor for building and debugging modern web and cloud applications"* ]]
  [[ "${output}" == *'cask "visual-studio-code"'* ]]
}

# tap produces comment from GitHub or fallback
@test "enriches tap with description from GitHub API" {
  run ./enrich-brewfile test/fixtures/sample.Brewfile
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"# Install macOS apps via CLI"* ]]
  [[ "${output}" == *'tap "homebrew/cask"'* ]]
}

# Other directive gets generic comment
@test "other directive gets generic comment" {
  run ./enrich-brewfile test/fixtures/sample.Brewfile
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"# mas entry"* ]]
  [[ "${output}" == *'mas "123456789"'* ]]
}

# Output goes to stdout when -o is not given
@test "output to stdout when -o not given" {
  run ./enrich-brewfile test/fixtures/sample.Brewfile
  [[ "${status}" -eq 0 ]]
  [[ -n "${output}" ]]
  [[ "${output}" == *"# Internet file retriever"* ]]
}

# Output goes to file when -o is given
@test "output to file when -o given" {
  tmp="$(mktemp -t brewfile-enricher.XXXXXX)"
  run ./enrich-brewfile -o "${tmp}" test/fixtures/sample.Brewfile
  [[ "${status}" -eq 0 ]]
  [[ -f "${tmp}" ]]
  grep -q "# Internet file retriever" "${tmp}"
  grep -q 'brew "wget"' "${tmp}"
  rm -f "${tmp}"
}

# Refusal to overwrite input when output equals input
@test "refuses to write output to input file" {
  tmp="$(mktemp -t brewfile-enricher.XXXXXX)"
  cp test/fixtures/sample.Brewfile "${tmp}"
  run ./enrich-brewfile -o "${tmp}" "${tmp}"
  [[ "${status}" -ne 0 ]]
  [[ "${output}" == *"output file must differ from input file"* ]]
  rm -f "${tmp}"
}

# Default input is Brewfile
@test "uses Brewfile when no input path given" {
  tmpdir="$(mktemp -d)"
  cd "${tmpdir}"
  printf 'brew "wget"\n' > Brewfile
  export PATH="${BATS_FIXTURES_DIR}/bin:${PATH}"
  run "${PROJECT_ROOT}/enrich-brewfile"
  cd "${PROJECT_ROOT}"
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"# Internet file retriever"* ]]
  [[ "${output}" == *'brew "wget"'* ]]
  rm -rf "${tmpdir}"
}

# Missing or unreadable input file fails with clear message
@test "fails when input file is missing or unreadable" {
  run ./enrich-brewfile /nonexistent/Brewfile
  [[ "${status}" -ne 0 ]]
  [[ "${output}" == *"no such file"* ]] || [[ "${output}" == *"cannot read"* ]]
  [[ "${output}" == *"-h"* ]]
}

# -h shows usage
@test "usage with -h" {
  run ./enrich-brewfile -h
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"Usage"* ]]
}
