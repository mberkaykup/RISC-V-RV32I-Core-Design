# =============================================================================
# create_project.tcl - Builds the Vivado project for the RV32I SoC
#
# In the Vivado Tcl Console:
#     cd <repo>/fpga/scripts
#     source create_project.tcl
#
# Then use these commands (defined below):
#     load_program isa_test    ;# pick a program: isa_test hello sort bench_accel demo
#     run_sim                  ;# behavioural simulation of tb_soc (prints PASS/FAIL)
#     run_unit_tests           ;# ALU, register file, immediate generator testbenches
#     build_bitstream          ;# synth + impl + bitstream (uses the loaded program)
#
# Batch mode (no GUI):
#     vivado -mode batch -source create_project.tcl -tclargs sim isa_test
#     vivado -mode batch -source create_project.tcl -tclargs bit demo
#
# Default part: Basys 3 (xc7a35tcpg236-1). Another board: set PART before
# sourcing, and adapt fpga/constraints/*.xdc.
# =============================================================================

set script_dir [file dirname [file normalize [info script]]]
set ROOT       [file normalize "$script_dir/../.."]
if {![info exists PART]} { set PART xc7a35tcpg236-1 }
set PROJ_DIR   "$ROOT/vivado"

# ------------------------------------------------------------- project ------
create_project rv32i_soc $PROJ_DIR -part $PART -force

add_files -norecurse [glob $ROOT/rtl/*.v]
add_files -norecurse $ROOT/rtl/riscv_defines.vh
set_property file_type {Verilog Header} [get_files riscv_defines.vh]
set_property include_dirs [list $ROOT/rtl] [get_filesets sources_1]
set_property include_dirs [list $ROOT/rtl] [get_filesets sim_1]

add_files -fileset constrs_1 -norecurse $ROOT/fpga/constraints/basys3.xdc
set_property top fpga_top [get_filesets sources_1]

add_files -fileset sim_1 -norecurse [glob $ROOT/tb/*.v]
set_property top tb_soc [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]

# Program images live in fpga/mem/. Vivado copies .mem files that are part of
# the project into the synthesis and simulation run directories, so
# $readmemh("imem.mem") finds them.
file mkdir $ROOT/fpga/mem

# ------------------------------------------------------------- commands -----
proc load_program {name} {
    global ROOT
    set src "$ROOT/sw/prebuilt/$name"
    if {![file exists "$src/imem.mem"]} {
        error "No prebuilt program '$name'. Available: [lsort [glob -tails -directory $ROOT/sw/prebuilt *]]"
    }
    file copy -force "$src/imem.mem" "$ROOT/fpga/mem/imem.mem"
    file copy -force "$src/dmem.mem" "$ROOT/fpga/mem/dmem.mem"
    foreach f {imem.mem dmem.mem} {
        if {[llength [get_files -quiet $f]] == 0} {
            add_files -norecurse "$ROOT/fpga/mem/$f"
        }
    }
    puts "INFO: loaded program '$name' into fpga/mem/"
}

proc run_sim {} {
    catch {close_sim -force -quiet}
    set_property top tb_soc [get_filesets sim_1]
    launch_simulation
}

proc run_unit_tests {} {
    foreach tb {alu_tb regfile_tb imm_gen_tb} {
        catch {close_sim -force -quiet}
        set_property top $tb [get_filesets sim_1]
        launch_simulation
    }
    catch {close_sim -force -quiet}
    set_property top tb_soc [get_filesets sim_1]
}

proc build_bitstream {} {
    reset_run synth_1
    launch_runs synth_1 -jobs 4
    wait_on_run synth_1
    launch_runs impl_1 -to_step write_bitstream -jobs 4
    wait_on_run impl_1
    open_run impl_1
    report_utilization -file [get_property DIRECTORY [current_run]]/utilization.rpt
    report_timing_summary -file [get_property DIRECTORY [current_run]]/timing.rpt
    puts "INFO: bitstream: [get_property DIRECTORY [current_run]]/fpga_top.bit"
}

load_program demo
update_compile_order -fileset sources_1
puts "INFO: project ready. Commands: load_program <name> | run_sim | run_unit_tests | build_bitstream"

# ------------------------------------------------------- batch mode ----------
if {[info exists argv] && [llength $argv] >= 1} {
    set action [lindex $argv 0]
    if {[llength $argv] >= 2} { load_program [lindex $argv 1] }
    switch -- $action {
        sim  { run_sim }
        unit { run_unit_tests }
        bit  { build_bitstream }
    }
}
