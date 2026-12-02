# ============================================================
# VCK190 - Aurora 64B/66B dual endpoint
#
# J287:
#   SFP0 -> GTY105 channel 2
#   SFP1 -> GTY105 channel 3
#
# Reference clock:
#   GTY105 REFCLK0 = 156.25 MHz
# ============================================================


# ------------------------------------------------------------
# GTY105 Quad placement
# GTY_QUAD_X0Y5 corresponds to physical Quad GTY105
# ------------------------------------------------------------

set gty105_quad \
    [get_cells -hier -filter {REF_NAME =~ *GTYE5_QUAD*}]

set_property LOC GTY_QUAD_X0Y5 $gty105_quad


# ------------------------------------------------------------
# GTY105 REFCLK0 placement
# Dedicated GT differential clock buffer
# ------------------------------------------------------------

set zsfp_refclk_buffer \
    [get_cells -hier -filter {REF_NAME =~ *IBUFDS_GTE5*}]

set_property LOC GTY_REFCLK_X0Y10 $zsfp_refclk_buffer


# ------------------------------------------------------------
# External reference clock constraint
#
# 156.25 MHz -> period = 6.4 ns
# The clock is declared only on the positive differential port.
# ------------------------------------------------------------

create_clock \
    -name ZSFP_REFCLK_156_25MHZ \
    -period 6.400 \
    [get_ports {aurora_64b66b_0_diff_gt_ref_clock_clk_p[0]}]


# ------------------------------------------------------------
# SFP0 transmitter enable
#
# SFP0_TX_DISABLE_B = 1 enables the external transmitter
# ------------------------------------------------------------

set_property PACKAGE_PIN G21 \
    [get_ports {SFP0_TX_DISABLE_B[0]}]

set_property IOSTANDARD LVCMOS33 \
    [get_ports {SFP0_TX_DISABLE_B[0]}]


# ------------------------------------------------------------
# SFP1 transmitter enable
#
# SFP1_TX_DISABLE_B = 1 enables the external transmitter
# ------------------------------------------------------------

set_property PACKAGE_PIN H21 \
    [get_ports {SFP1_TX_DISABLE_B[0]}]

set_property IOSTANDARD LVCMOS33 \
    [get_ports {SFP1_TX_DISABLE_B[0]}]