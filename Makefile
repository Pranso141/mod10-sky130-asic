SHELL := /bin/bash
.PHONY: test gls prepare verify
test gls:
	bash tools/sim.sh $@

prepare:
	@test -d "$${SKY130A:?Set SKY130A to the sky130A directory}/libs.ref/sky130_fd_sc_hd"
	mkdir -p build
	mkdir build/flow
	mkdir build/flow/{reports,outputs}
	cp -R scripts build/flow/
	cp rtl/modten.v build/flow/

verify:
	sha256sum -c SHA256SUMS
	mkdir -p build
	python3 tools/routing.py results/pnr/modten.gds > build/routing.svg
	cmp docs/routing.svg build/routing.svg
