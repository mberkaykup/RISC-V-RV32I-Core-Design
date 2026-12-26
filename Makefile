# =============================================================================
# Makefile - build software, run unit tests and system simulations
#
#   make unit            run Phase 1 unit testbenches (ALU, regfile, imm_gen)
#   make isa             run the RV32I instruction test on the full core
#   make sim P=hello     build sw/programs/hello.c and simulate it
#   make all-tests       everything above for every program
#   make fpga-mem        build the FPGA demo image into fpga/mem/
#   make prebuilt        refresh sw/prebuilt/* (images used by the Vivado script)
#
# Needs: iverilog/vvp, riscv64-unknown-elf-gcc, python3
# =============================================================================
CROSS   ?= riscv64-unknown-elf-
CC       = $(CROSS)gcc
OBJCOPY  = $(CROSS)objcopy
OBJDUMP  = $(CROSS)objdump

ARCH     = -march=rv32i -mabi=ilp32
CFLAGS   = $(ARCH) -O2 -ffreestanding -fno-builtin -nostdlib -nostartfiles \
           -Wall -Wextra -Isw/common
LDFLAGS  = $(ARCH) -nostdlib -nostartfiles -T sw/common/link.ld -Wl,--gc-sections
LIBS     = -lgcc

IVERILOG = iverilog -g2012 -Wall -I rtl
RTL      = rtl/alu.v rtl/regfile.v rtl/imm_gen.v rtl/control_unit.v \
           rtl/alu_control.v rtl/branch_unit.v rtl/lsu.v rtl/accel_unit.v \
           rtl/riscv_core.v rtl/imem.v rtl/dmem.v rtl/uart_tx.v rtl/soc_top.v

PROGRAMS = hello bench_accel sort
B        = build

.PHONY: unit isa sim all-tests fpga-mem prebuilt clean
.SECONDARY:

# ---------------------------------------------------------------- unit tests
unit:
	@mkdir -p $(B)
	@for t in alu regfile imm_gen; do \
	  $(IVERILOG) -o $(B)/$${t}_tb.vvp tb/$${t}_tb.v rtl/$$t.v || exit 1; \
	  (cd $(B) && vvp -n $${t}_tb.vvp | grep -v "VCD info") ; \
	done

# ------------------------------------------------------------ software build
$(B)/%/prog.elf: sw/programs/%.c sw/common/start.S sw/common/lib.c sw/common/soc.h sw/common/link.ld
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ sw/common/start.S sw/common/lib.c $< $(LIBS)

$(B)/isa_test/prog.elf: sw/tests/isa_test.S sw/common/link.ld
	@mkdir -p $(dir $@)
	$(CC) $(ARCH) -nostdlib -nostartfiles -T sw/common/link.ld -o $@ $<

$(B)/%/imem.mem $(B)/%/dmem.mem: $(B)/%/prog.elf
	$(OBJCOPY) -O binary -j .text $< $(B)/$*/imem.bin
	$(OBJCOPY) -O binary -j .rodata -j .data $< $(B)/$*/dmem.bin
	python3 tools/bin2mem.py $(B)/$*/imem.bin $(B)/$*/imem.mem 4096
	python3 tools/bin2mem.py $(B)/$*/dmem.bin $(B)/$*/dmem.mem 4096
	$(OBJDUMP) -d $< > $(B)/$*/prog.dis

# ------------------------------------------------------- system simulation
$(B)/%/tb_soc.vvp: $(B)/%/imem.mem $(B)/%/dmem.mem $(RTL) tb/tb_soc.v
	$(IVERILOG) -P tb_soc.IMEM_INIT=\"$(B)/$*/imem.mem\" \
	            -P tb_soc.DMEM_INIT=\"$(B)/$*/dmem.mem\" \
	            -o $@ tb/tb_soc.v $(RTL)

isa: $(B)/isa_test/tb_soc.vvp
	@echo "=== RV32I instruction test ==="
	@vvp -n $< | grep -v "VCD info"

sim: $(B)/$(P)/tb_soc.vvp
	@echo "=== Program: $(P) ==="
	@vvp -n $< | grep -v "VCD info"

all-tests: unit isa
	@for p in $(PROGRAMS); do $(MAKE) --no-print-directory sim P=$$p || exit 1; done

# --------------------------------------------------- FPGA memory images
fpga-mem: $(B)/demo/imem.mem $(B)/demo/dmem.mem
	@mkdir -p fpga/mem
	cp $(B)/demo/imem.mem fpga/mem/imem.mem
	cp $(B)/demo/dmem.mem fpga/mem/dmem.mem

prebuilt: $(foreach p,isa_test $(PROGRAMS) demo,$(B)/$(p)/imem.mem)
	@for p in isa_test $(PROGRAMS) demo; do \
	  mkdir -p sw/prebuilt/$$p; \
	  cp $(B)/$$p/imem.mem $(B)/$$p/dmem.mem $(B)/$$p/prog.dis sw/prebuilt/$$p/; \
	done
	@echo "sw/prebuilt updated"

clean:
	rm -rf $(B)
