# Brewfile enricher: lint and test
.PHONY: check shellcheck test

check: shellcheck test

shellcheck:
	shellcheck enrich-brewfile
	shellcheck test/fixtures/bin/curl

test:
	bats test/
