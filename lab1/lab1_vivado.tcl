# ===========================================================================
# Lab 1 — Zynq Matrix Multiplication (SW only)
# Creates Vivado project, block design, generates bitstream, exports XSA.
#
# Usage in Vivado TCL console:
#   cd C:/es3f1-labs/lab1
#   source lab1_vivado.tcl
# ===========================================================================

# Create project (no board file needed — just the part)
create_project lab1 ./lab1_vivado -part xc7z020clg400-1

# Create block design
create_bd_design "design_1"

# Add Zynq PS and configure for Zybo Z7-20 manually
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0
set_property -dict [list \
    CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_UART1_UART1_IO {MIO 48 .. 49} \
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100} \
    CONFIG.PCW_EN_CLK0_PORT {1} \
    CONFIG.PCW_USE_M_AXI_GP0 {1} \
    CONFIG.PCW_USE_FABRIC_INTERRUPT {0} \
    CONFIG.PCW_UIPARAM_DDR_PARTNO {MT41K256M16 RE-125} \
    CONFIG.PCW_UIPARAM_DDR_ENABLE {1} \
] [get_bd_cells processing_system7_0]

# Create external DDR and FIXED_IO ports
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" } [get_bd_cells processing_system7_0]

# Add Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# Connect clocks and resets
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] [get_bd_pins proc_sys_reset_0/slowest_sync_clk]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_RESET0_N] [get_bd_pins proc_sys_reset_0/ext_reset_in]

# Validate, save, wrap
regenerate_bd_layout
validate_bd_design
save_bd_design

# Create HDL wrapper
make_wrapper -files [get_files design_1.bd] -top
add_files -norecurse ./lab1_vivado/lab1.gen/sources_1/bd/design_1/hdl/design_1_wrapper.vhd
update_compile_order -fileset sources_1

# Generate bitstream
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

# Export XSA
write_hw_platform -fixed -include_bit -force -file ./lab1_wrapper.xsa

puts "============================================"
puts " Lab 1 Vivado DONE!"
puts " XSA: ./lab1_wrapper.xsa"
puts " Next: Open Vitis Classic, create platform"
puts " from this XSA, then create app from"
puts " Hello World template. Replace helloworld.c"
puts " with matrix_mult code. Build and run."
puts "============================================"
