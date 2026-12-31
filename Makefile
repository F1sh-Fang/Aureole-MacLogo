SHELL := /bin/bash

.PHONY: app dmg clean

app:
	./scripts/build-app.sh

dmg:
	./scripts/build-dmg.sh

clean:
	rm -rf .build .buildcache build dist
