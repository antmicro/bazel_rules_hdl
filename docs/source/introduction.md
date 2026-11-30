# Introduction

`rules_hdl` provides Bazel rules for hardware description languages (Verilog,
VHDL, Chisel, nMigen, etc.) built on top of open-source tools such as Yosys,
Verilator, Surelog and OpenROAD.

The goal is to be a one-stop shop for hardware development with Bazel:

* Supporting designs targeting FPGAs and ASICs.
* Supporting software targeted to run on this custom hardware.
* Supporting testing via simulation, formal verification, emulation and others.

Rules can take RTL and be chained to emit GDSII (Sky130/FOSS-PDKs), but can
also be used to target FPGAs and soft CPUs.

## Installation

To use these rules, add the following to your `MODULE.bazel` file:

```starlark
bazel_dep(name = "rules_hdl", version = "...")
```

See the repository `README.md` for a complete example that synthesizes and
places and routes a Verilog counter.
