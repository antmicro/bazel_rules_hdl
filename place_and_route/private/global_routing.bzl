# Copyright 2021 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""Global Routing openROAD commands"""

load("//pdk:open_road_configuration.bzl", "get_open_road_configuration")
load("//place_and_route:open_road.bzl", "OpenRoadInfo", "format_openroad_do_not_use_list", "merge_open_road_info", "openroad_command", "placement_padding_commands")
load("//place_and_route:private/report_area.bzl", "generate_area_results")
load("//place_and_route:private/report_json.bzl", "report_area_json", "report_power_json", "report_units_json")
load("//place_and_route:private/report_power.bzl", "generate_power_results")
load("//synthesis:defs.bzl", "SynthesisInfo")

def _global_routing_layer_adjustments(adjustments):
    adjustment_command = "{"
    for layer, value in adjustments.items():
        adjustment_command += "{{{metal_layer} {adjustment}}}".format(
            metal_layer = layer,
            adjustment = value,
        )
        adjustment_command += " "
    adjustment_command += "}"
    return adjustment_command

def global_routing(ctx, open_road_info):
    """Performs clock tree synthesis.

    Returns:
        OpenRoadInfo: the openROAD info provider containing required input files and
            and commands run.
    Args:
       ctx: Bazel rule ctx
       open_road_info: OpenRoadInfo provider from a previous step.

    """
    open_road_configuration = get_open_road_configuration(ctx.attr.synthesized_rtl[SynthesisInfo])

    general_routing_power_results = ctx.actions.declare_file("{}_general_routing_power_results.textproto".format(ctx.attr.name))
    general_routing_area_results = ctx.actions.declare_file("{}_general_routing_area_results.textproto".format(ctx.attr.name))
    report_json = ctx.actions.declare_file("{}_global_routing_report.json".format(ctx.attr.name))

    placement_padding_struct = placement_padding_commands(ctx)

    open_road_commands = [
        """
foreach layer_adjustment {global_routing_layer_adjustments} {{
    lassign $layer_adjustment layer adjustment
    set_global_routing_layer_adjustment $layer $adjustment
}}
        """.format(
            global_routing_layer_adjustments = _global_routing_layer_adjustments(open_road_configuration.global_routing_layer_adjustments),
        ),
        "set_routing_layers -signal \"{global_routing_layers}\" -clock \"{global_routing_clock_layers}\"".format(
            global_routing_layers = open_road_configuration.global_routing_signal_layers,
            global_routing_clock_layers = open_road_configuration.global_routing_clock_layers,
        ),
        "global_route -congestion_iterations 10 -allow_congestion",
        "set_propagated_clock [all_clocks]",
        "estimate_parasitics -global_routing",
        # Repair slew/cap and timing again with the global routing parasitics,
        # which are worse than the placement estimates used by the earlier
        # repair steps. Buffers are legalized and the affected nets rerouted.
        format_openroad_do_not_use_list(open_road_configuration.do_not_use_cell_list),
        "global_route -start_incremental -allow_congestion",
        # TODO: Investigate impact of remove_fillers
        "remove_fillers",
        "repair_design",
        "repair_timing -repair_tns 100",
    ] + placement_padding_struct.commands + [
        "detailed_placement",
        "filler_placement \"{filler_cells}\"".format(
            filler_cells = " ".join(open_road_configuration.fill_cells),
        ),
        "global_route -end_incremental -congestion_iterations 10 -allow_congestion",
        "estimate_parasitics -global_routing",
        "report_checks -path_delay min_max -format full_clock_expanded -fields {input_pin slew capacitance} -digits 3",
        "report_checks -path_delay min_max -format json -digits 4 > {}".format(report_json.path),
        "report_wns",
        "report_tns",
        "report_check_types -max_slew -max_capacitance -max_fanout -violators",
        "report_floating_nets -verbose",
        "report_units",
    ]
    if ctx.attr.clock_period or ctx.attr.clocks or ctx.file.sdc:
        open_road_commands.append("set_power_activity -input -activity {} -duty 0.5".format(ctx.attr.power_switching_activity))

    open_road_commands.extend(generate_power_results(ctx, general_routing_power_results))
    open_road_commands.extend(generate_area_results(general_routing_area_results))

    # JSON reports
    cmd = report_power_json("json_power") + report_area_json("json_area") + report_units_json("json_unit")
    open_road_commands.extend([cmd])
    json_report_cmd = """
set fp [open "{report_json}" w]
puts $fp "{{\\\"global_routing\\\": {{"
puts $fp "  \\\"area\\\": {{\n$json_area"
puts $fp "  }},"
puts $fp "  \\\"power\\\": $json_power"
puts $fp "}},"
puts $fp "  \\\"units\\\": {{\\n$json_unit"
puts $fp "}}"
puts $fp "}}"
close $fp
""".format(report_json = report_json.path)
    open_road_commands.extend([json_report_cmd])

    command_output = openroad_command(
        ctx,
        commands = open_road_commands,
        input_db = open_road_info.output_db,
        inputs = placement_padding_struct.inputs,
        outputs = [
            general_routing_power_results,
            general_routing_area_results,
            report_json,
        ],
        step_name = "global_routing",
    )

    current_action_open_road_info = OpenRoadInfo(
        commands = open_road_commands,
        input_files = depset(),
        output_db = command_output.db,
        logs = depset([command_output.log_file]),
        general_routing_power_results = general_routing_power_results,
        general_routing_area_results = general_routing_area_results,
        report_json = depset([report_json]),
    )

    return merge_open_road_info(open_road_info, current_action_open_road_info)
