export DESIGN_NICKNAME = axi4_lite_slave
export DESIGN_NAME = axi4_lite_slave
export PLATFORM = sky130hd

export VERILOG_FILES = /project/rtl/axi_register_bank.sv \
                       /project/rtl/axi_write_controller.sv \
                       /project/rtl/axi_read_controller.sv \
                       /project/rtl/axi4_lite_slave.sv

export SDC_FILE = /project/physical_design/constraint.sdc

export CORE_UTILIZATION = 40
export PLACE_DENSITY_LB_ADDON = 0.20
