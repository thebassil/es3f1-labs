# ===========================================================================
# Lab 3 — HLS on FPGA (automated block design)
#
# Prerequisites: Run Lab 2 sweep first to get array_mult_ip.zip
# Then extract it to C:/es3f1-labs/lab3/ip_repo/array_mult/
#
# Usage in Vivado TCL console:
#   cd C:/es3f1-labs/lab3
#   source lab3_vivado.tcl
# ===========================================================================

set script_dir [file normalize [file dirname [info script]]]

# Create project (no board file needed)
create_project lab3 ./lab3_vivado -part xc7z020clg400-1

# Add HLS IP repository
set_property ip_repo_paths [list "$script_dir/ip_repo"] [current_project]
update_ip_catalog

# Create block design
create_bd_design "design_1"

# Add IPs
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_0
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_1
create_bd_cell -type ip -vlnv xilinx.com:hls:array_mult:1.0 array_mult_0

# Configure Zynq PS manually (no board preset)
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" } [get_bd_cells processing_system7_0]

set_property -dict [list \
    CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_UART1_UART1_IO {MIO 48 .. 49} \
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100} \
    CONFIG.PCW_EN_CLK0_PORT {1} \
    CONFIG.PCW_USE_M_AXI_GP0 {1} \
    CONFIG.PCW_USE_FABRIC_INTERRUPT {1} \
    CONFIG.PCW_IRQ_F2P_INTR {1} \
    CONFIG.PCW_USE_S_AXI_HP0 {1} \
    CONFIG.PCW_UIPARAM_DDR_PARTNO {MT41K256M16 RE-125} \
    CONFIG.PCW_UIPARAM_DDR_ENABLE {1} \
] [get_bd_cells processing_system7_0]

# Configure DMA — disable scatter gather
set_property -dict [list \
    CONFIG.c_include_sg {0} \
] [get_bd_cells axi_dma_0]

# Configure Concat — 3 ports
set_property CONFIG.NUM_PORTS {3} [get_bd_cells xlconcat_0]

# Connect clocks
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
    [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK] \
    [get_bd_pins processing_system7_0/S_AXI_HP0_ACLK] \
    [get_bd_pins proc_sys_reset_0/slowest_sync_clk] \
    [get_bd_pins axi_dma_0/s_axi_lite_aclk] \
    [get_bd_pins axi_dma_0/m_axi_mm2s_aclk] \
    [get_bd_pins axi_dma_0/m_axi_s2mm_aclk] \
    [get_bd_pins array_mult_0/ap_clk] \
    [get_bd_pins axis_data_fifo_0/s_axis_aclk] \
    [get_bd_pins axis_data_fifo_1/s_axis_aclk]

# Connect resets
connect_bd_net [get_bd_pins processing_system7_0/FCLK_RESET0_N] [get_bd_pins proc_sys_reset_0/ext_reset_in]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] \
    [get_bd_pins axi_dma_0/axi_resetn] \
    [get_bd_pins array_mult_0/ap_rst_n] \
    [get_bd_pins axis_data_fifo_0/s_axis_aresetn] \
    [get_bd_pins axis_data_fifo_1/s_axis_aresetn]

# Connect interrupts
connect_bd_net [get_bd_pins array_mult_0/interrupt] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_bd_pins axi_dma_0/mm2s_introut] [get_bd_pins xlconcat_0/In1]
connect_bd_net [get_bd_pins axi_dma_0/s2mm_introut] [get_bd_pins xlconcat_0/In2]
connect_bd_net [get_bd_pins xlconcat_0/dout] [get_bd_pins processing_system7_0/IRQ_F2P]

# Connect data path: DMA -> FIFO_0 -> HLS -> FIFO_1 -> DMA
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axis_data_fifo_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_0/M_AXIS] [get_bd_intf_pins array_mult_0/in_a]
connect_bd_intf_net [get_bd_intf_pins array_mult_0/result] [get_bd_intf_pins axis_data_fifo_1/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_data_fifo_1/M_AXIS] [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]

# Run block and connection automation for AXI interconnects
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Clk_master "Auto" Clk_slave "Auto" Clk_xbar "Auto" Master "/processing_system7_0/M_AXI_GP0" Slave "/axi_dma_0/S_AXI_LITE" ddr_seg "Auto" intc_ip "New AXI Interconnect" master_apm "0"} [get_bd_intf_pins axi_dma_0/S_AXI_LITE]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Clk_master "Auto" Clk_slave "Auto" Clk_xbar "Auto" Master "/processing_system7_0/M_AXI_GP0" Slave "/array_mult_0/s_axi_CTRL" ddr_seg "Auto" intc_ip "/ps7_0_axi_periph" master_apm "0"} [get_bd_intf_pins array_mult_0/s_axi_CTRL]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Clk_master "Auto" Clk_slave "Auto" Clk_xbar "Auto" Master "/processing_system7_0/M_AXI_GP0" Slave "/array_mult_0/s_axi_DATA_IN_B" ddr_seg "Auto" intc_ip "/ps7_0_axi_periph" master_apm "0"} [get_bd_intf_pins array_mult_0/s_axi_DATA_IN_B]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Clk_master "Auto" Clk_slave "Auto" Clk_xbar "Auto" Master "/axi_dma_0/M_AXI_MM2S" Slave "/processing_system7_0/S_AXI_HP0" ddr_seg "Auto" intc_ip "New AXI Interconnect" master_apm "0"} [get_bd_intf_pins processing_system7_0/S_AXI_HP0]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Clk_master "Auto" Clk_slave "Auto" Clk_xbar "Auto" Master "/axi_dma_0/M_AXI_S2MM" Slave "/processing_system7_0/S_AXI_HP0" ddr_seg "Auto" intc_ip "/axi_mem_intercon" master_apm "0"} [get_bd_intf_pins axi_dma_0/M_AXI_S2MM]

# Validate and save
regenerate_bd_layout
validate_bd_design
save_bd_design

# Create wrapper
make_wrapper -files [get_files design_1.bd] -top
add_files -norecurse ./lab3_vivado/lab3.gen/sources_1/bd/design_1/hdl/design_1_wrapper.vhd
update_compile_order -fileset sources_1

# Generate bitstream
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

# Export XSA
write_hw_platform -fixed -include_bit -force -file ./lab3_wrapper.xsa

puts "============================================"
puts " Lab 3 Vivado DONE!"
puts " XSA: ./lab3_wrapper.xsa"
puts ""
puts " Next in Vitis Classic:"
puts "   1. Create platform from lab3_wrapper.xsa"
puts "   2. Create blank application"
puts "   3. Import lab3.c, platform.c, platform.h"
puts "   4. Build, run on board"
puts "   5. Screenshot serial output (SW vs HW cycles)"
puts "============================================"
