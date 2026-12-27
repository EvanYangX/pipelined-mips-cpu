# LoongMIPS · A five-stage MIPS CPU in Verilog

English · [简体中文](README.zh-CN.md) · [EvanYangX/pipelined-mips-cpu](https://github.com/EvanYangX/pipelined-mips-cpu)

A 32-bit, five-stage MIPS processor built in Verilog for a computer architecture course. The [decoder](func/sram/CTRL.v) covers 57 instructions. Two short simulations explore how the pipeline handles data dependencies and how the writeback trace aligns with the instruction stream.

## Pipeline and forwarding

![Five pipeline stages with EX, MEM and WB bypass paths back to the operand selectors](docs/pipeline.svg)

The [top module](func/sram/mycpu_top.v) resolves branches in decode and calculates memory addresses in execute. The [multiply/divide unit](func/sram/MDU.v) tracks HI/LO operations with a busy signal. [CP0 control](func/sram/CP0_Control.v) handles exceptions and pipeline flushes.

**When is a loaded value ready?** The [hazard unit](func/sram/HZD.v) checks where each consumer needs its operand. Consider three alternatives immediately after `lw $1, 0($0)`.

| Next instruction | Fetch holds | How the dependency resolves |
| --- | ---: | --- |
| `addu $2, $1, $3` | 1 | WB forwards the loaded word to EX. |
| `beq $1, $0, target` | 2 | The comparison in ID waits for WB. |
| `sw $1, 0($0)` | 0 | The store takes its data directly from the MEM result. |

During a hold, the PC and FD register keep their values and DE receives a bubble. The diagram shows the general operand paths. The store uses a separate bypass.

## Run the hazard checks

With Icarus Verilog 11.0 installed, use a POSIX shell to clone the repository and run the [15 directed cases](tests/hazard_tb.v).

```sh
git clone https://github.com/EvanYangX/pipelined-mips-cpu.git
cd pipelined-mips-cpu
iverilog -g2005 -s hazard_tb -o /tmp/hazard.vvp func/sram/HZD.v tests/hazard_tb.v
vvp /tmp/hazard.vvp
```

Expected output is `PASS: 15 hazard checks`. These cases exercise stall and forwarding selections, including competing writes and HI/LO interlocks. They drive the hazard unit in isolation.

### Open issue with the writeback trace

The [full-core diagnostic](tests/trace_tb.v) supplies `addiu $1, $0, 7` at the reset address followed by NOPs.

```sh
iverilog -g2005 -s trace_tb -o /tmp/trace.vvp func/sram/*.v tests/trace_tb.v
vvp /tmp/trace.vvp
```

Icarus 11.0 reports the correct register and data with `debug_wb_pc = 0x00000000` instead of `0xbfc00000`. The diagnostic exits with status 1 on this mismatch. Compilation also warns about port widths for `MEM_Out_EXC` in MDU and store_unit, and `sram_wen` in store_unit. The cause of the trace mismatch remains open.

## SRAM and AXI

[func/sram](func/sram) and [func/axi](func/axi) contain identical RTL. Compile one directory at a time. Both expose separate instruction and data SRAM ports on `mycpu_top`. An AXI system needs an external bridge.

The original project notes report SRAM and AXI functional tests with the 2020 NSCSCC team package and Vivado 2019.2. The competition harness, reference traces and AXI bridge are absent from this snapshot. The full test suite, synthesis and timing have not been reproduced here.

Maintained by [Evan](https://github.com/EvanYangX) · [MIT License](LICENSE)
