# ============================================================
# VCK190 GTY external loopback - J287 zSFP
# GTY105, physical channels 2 and 3
# ============================================================

# ------------------------------------------------------------
# GTY105 Quad placement
# ------------------------------------------------------------
set_property LOC GTY_QUAD_X0Y5 \
    [get_cells -hier -filter {REF_NAME =~ *GTYE5_QUAD*}]

# ------------------------------------------------------------
# GTY105 REFCLK0 placement
# zSFP Si570 reference clock = 156.25 MHz
# ------------------------------------------------------------
set_property LOC GTY_REFCLK_X0Y10 \
    [get_cells {design_1_i/util_ds_buf/U0/USE_IBUFDS_GTE5.GEN_IBUFDS_GTE5[0].IBUFDS_GTE5_I}]

# 156.25 MHz => period = 6.4 ns
create_clock -name ZSFP_REFCLK_156_25MHZ \
    -period 6.400 \
    [get_ports {gt_bridge_ip_0_diff_gt_ref_clock_clk_p[0]}]

# ------------------------------------------------------------
# SFP0 transmitter enable
# SFP0_TX_DISABLE_B = 1 enables the transmitter
# ------------------------------------------------------------
set_property PACKAGE_PIN G21 \
    [get_ports {SFP0_TX_DISABLE_B[0]}]

set_property IOSTANDARD LVCMOS33 \
    [get_ports {SFP0_TX_DISABLE_B[0]}]

# ------------------------------------------------------------
# SFP1 transmitter enable
# SFP1_TX_DISABLE_B = 1 enables the transmitter
# ------------------------------------------------------------
set_property PACKAGE_PIN H21 \
    [get_ports {SFP1_TX_DISABLE_B[0]}]

set_property IOSTANDARD LVCMOS33 \
    [get_ports {SFP1_TX_DISABLE_B[0]}]