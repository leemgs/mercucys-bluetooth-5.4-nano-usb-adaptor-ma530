.PHONY: check test

check:
	shellcheck scripts/*.sh tests/*.sh

test:
	./tests/test-ma530-kernel-support.sh
