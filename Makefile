ID = Deco Zahraan Saputra - 101032400150 - TK4805
.PHONY: sim wave gds view-gds

sim:
	iverilog -g2001 -Wall -o sim.vvp src/cmd_parser.v tb/tb_cmd_parser.v
	vvp sim.vvp

wave: sim
	gtkwave cmd_parser.vcd

gds:
	@echo "== $(ID) =="
	librelane openlane/config.json
	@echo "== $(ID) =="

view-gds:
	@echo "== $(ID) =="
	librelane --last-run --flow openinklayout openlane/config.json
