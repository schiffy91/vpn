# Local development. The tests import btrc's testkit as a package; a Nix build places it at tests/testkit, and
# here it is linked there from the btrc this repository's lock names, for the editor and a local compiler.
BTRC_FOUND := $(shell command -v btrcc 2>/dev/null || command -v btrc 2>/dev/null || command -v btrcpy 2>/dev/null)
BTRC ?= $(if $(BTRCC),$(BTRCC),$(or $(BTRC_FOUND),btrcc))
BTRC_ROOT ?= $(shell d="$$(dirname "$(BTRC)")"; if [ -d "$$d/../src/stdlib" ]; then cd "$$d/.." && pwd; else nix eval --raw --no-warn-dirty --inputs-from . 'btrc.outPath' 2>/dev/null || printf '../btrc'; fi)
BTRC_HOME ?= $(BTRC_ROOT)/src
CC ?= $(shell command -v clang 2>/dev/null || command -v cc 2>/dev/null || echo cc)
CXX ?= $(shell command -v clang++ 2>/dev/null || command -v c++ 2>/dev/null || echo c++)

.PHONY: testkit lint unit unit-local vm qa
testkit: tests/testkit
tests/testkit: flake.lock
	ln -sfn "$$(nix eval --raw --no-warn-dirty --inputs-from . 'btrc#lib.testkit')" $@
lint:
	nix flake check --no-build
unit:
	ci/checks.sh unit
unit-local:
	@mkdir -p build
	BTRC_HOME=$(BTRC_HOME) $(BTRC) --strict-imports --emit-c --emit-link-plan build/unit.link.json -o build/unit.c tests/UnitTests.btrc
	PYTHONPATH=$(BTRC_ROOT) python3 -m src.runtime.link_plan.native_plan --plan build/unit.link.json --generated-c build/unit.c --output build/vpn-unit-tests --cc $(CC) --cxx $(CXX) --object-cache build/obj-cache
	./build/vpn-unit-tests
vm:
	ci/checks.sh vm
qa:
	@mkdir -p build
	BTRC_HOME=$(BTRC_HOME) $(BTRC) --strict-imports --emit-c --emit-link-plan build/qa.link.json -o build/qa.c tests/VpnQA.btrc
	PYTHONPATH=$(BTRC_ROOT) python3 -m src.runtime.link_plan.native_plan --plan build/qa.link.json --generated-c build/qa.c --output build/vpn-qa --cc $(CC) --cxx $(CXX) --object-cache build/obj-cache
	BTRC_GUI_BACKGROUND=1 BTRC_UI_WATCHDOG_FAIL=1 ./build/vpn-qa
