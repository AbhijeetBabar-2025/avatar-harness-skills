.PHONY: check test lint
lint:
	@for f in $$(find skills tests -name '*.sh'); do bash -n "$$f" || exit 1; done
	@python3 -m py_compile skills/harness-evals-cost/scripts/session_cost.py docs/examples/guard_adapter.py
	@echo "lint ok"
test:
	@bash tests/run.sh
check: lint test
