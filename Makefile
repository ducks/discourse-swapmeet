DV_AGENT ?= swapmeet
export DV_AGENT

.PHONY: test qunit lint screenshots install-hooks release

test:
	bin/check

qunit:
	bin/qunit

screenshots:
	bin/screenshots

lint:
	bin/lint

install-hooks:
	printf '#!/usr/bin/env bash\nexec make lint\n' > .git/hooks/pre-commit
	chmod +x .git/hooks/pre-commit

# Date-versioned release: make release VERSION=YYYYMMDD
release:
	@test -n "$(VERSION)" || (echo "VERSION=YYYYMMDD required" && exit 1)
	git checkout -b release/$(VERSION) main
	sed -i 's/^# version: .*/# version: $(VERSION)/' plugin.rb
	git commit -am "Release $(VERSION)"
	git checkout main
	git merge --no-ff release/$(VERSION) -m "Merge release/$(VERSION)"
	git tag v$(VERSION)
