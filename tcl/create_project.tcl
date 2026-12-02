# Run with Vivado 2024.1: vivado -mode batch -source tcl/create_project.tcl -tclargs raw-prbs|aurora
if {[llength $argv] != 1 || [lindex $argv 0] ni {raw-prbs aurora}} {
    error "Usage: -tclargs raw-prbs|aurora"
}

set variant [lindex $argv 0]
set root [file dirname [file dirname [file normalize [info script]]]]
set project "vck190_[string map {- _} $variant]"
set project_dir [file join $root build $variant]
set board_part xilinx.com:vck190:part0:3.3

if {[llength [get_board_parts -quiet $board_part]] != 1} {
    error "Install the VCK190 revision 3.3 board definition in Vivado 2024.1."
}
if {[file exists [file join $project_dir $project.xpr]]} {
    error "Project already exists in $project_dir. Open it or remove that generated directory to rebuild."
}

create_project $project $project_dir -part xcvc1902-vsva2197-2MP-e-S
set_property board_part $board_part [current_project]

if {$variant eq "aurora"} {
    add_files -fileset sources_1 [list \
        [file join $root rtl aurora_reset_ctrl.v] \
        [file join $root rtl aurora_stream_test.v]]
    update_compile_order -fileset sources_1
    set constraints aurora_vck190.xdc
} else {
    set constraints vck190_gty_loopback.xdc
}

set result [source [file join $root tcl "${variant}-bd.tcl"]]
if {$result in {1 2 3}} {
    error "The $variant block design could not be recreated."
}
validate_bd_design
save_bd_design
set design [lindex [get_files */design_1.bd] 0]
generate_target all $design
add_files -fileset sources_1 [make_wrapper -files $design -top]
add_files -fileset constrs_1 [file join $root constraints $constraints]
set_property top design_1_wrapper [get_filesets sources_1]
update_compile_order -fileset sources_1
puts "Ready: [file join $project_dir $project.xpr]"
