# Local development. The tests import btrc's testkit as a package; a Nix build places it at tests/testkit, and
# here it is linked there from the btrc this repository's lock names, for the editor and a local compiler.
BTRCC ?= /Users/alexanderschiffhauer/Projects/btrc-master/bin/btrcc
BTRC_ROOT ?= /Users/alexanderschiffhauer/Projects/btrc-master
BTRC_HOME ?= $(BTRC_ROOT)/src
CC ?= /usr/bin/clang
CXX ?= /usr/bin/clang++

.PHONY: testkit lint unit vm qa
testkit: tests/testkit
tests/testkit: flake.lock
	ln -sfn "$$(nix eval --raw --no-warn-dirty --inputs-from . 'btrc#lib.testkit')" $@
lint:
	nix flake check --no-build
unit:
	ci/checks.sh unit
vm:
	ci/checks.sh vm
qa:
	@mkdir -p build
	BTRC_HOME=$(BTRC_HOME) $(BTRCC) --emit-c --emit-link-plan build/qa.link.json -o build/qa.c tests/VpnQA.btrc
	PYTHONPATH=$(BTRC_ROOT) python3 -m src.runtime.link_plan.native_plan --plan build/qa.link.json --generated-c build/qa.c --output build/vpn-qa --cc $(CC) --cxx $(CXX) --object-cache build/obj-cache
	BTRC_GUI_BACKGROUND=1 BTRC_UI_WATCHDOG_FAIL=1 ./build/vpn-qa
