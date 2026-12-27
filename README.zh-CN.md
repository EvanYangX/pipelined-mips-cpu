# LoongMIPS · 用 Verilog 实现的五级流水线 MIPS 处理器

[English](README.md) · 简体中文 · [EvanYangX/pipelined-mips-cpu](https://github.com/EvanYangX/pipelined-mips-cpu)

这是计算机组成与系统结构课程中用 Verilog 实现的 32 位五级流水线 MIPS 处理器。[译码器](func/sram/CTRL.v)覆盖 57 条指令。仓库中的两个仿真示例分别用于检查数据冒险处理逻辑，以及写回阶段的 PC 与指令是否对应。

## 流水线与旁路

![五级流水线及从执行、访存、写回级返回操作数选择器的旁路](docs/pipeline.svg)

[顶层模块](func/sram/mycpu_top.v)在译码级判断分支，在执行级计算访存地址。[乘除法单元](func/sram/MDU.v)通过忙信号协调 HI/LO 的访问，[CP0 控制逻辑](func/sram/CP0_Control.v)负责异常处理和流水线冲刷。

**一条加载指令之后要等几拍？** [冒险检测单元](func/sram/HZD.v)会根据下一条指令需要操作数的时机决定是否暂停取指。以 `lw $1, 0($0)` 为例，紧随其后的三种指令会触发不同的处理路径。

| 下一条指令 | 暂停取指的周期数 | 数据来源 |
| --- | ---: | --- |
| `addu $2, $1, $3` | 1 | 写回级将加载结果转发到执行级。 |
| `beq $1, $0, target` | 2 | 译码级的分支比较需要等到加载结果进入写回级。 |
| `sw $1, 0($0)` | 0 | 写存储器的数据可以直接取自访存级的结果。 |

暂停取指时，PC 和 FD 寄存器保持原值，DE 寄存器清零，向流水线插入一个气泡。图中展示了通用操作数的旁路，存储指令另有一条专用的数据通路。

## 运行冒险检测测试

安装 Icarus Verilog 11.0 后，在 POSIX Shell 中克隆仓库并运行 [15 组定向测试](tests/hazard_tb.v)。

```sh
git clone https://github.com/EvanYangX/pipelined-mips-cpu.git
cd pipelined-mips-cpu
iverilog -g2005 -s hazard_tb -o /tmp/hazard.vvp func/sram/HZD.v tests/hazard_tb.v
vvp /tmp/hazard.vvp
```

预期输出为 `PASS: 15 hazard checks`。这 15 组用例单独驱动冒险检测单元，检查暂停和旁路选择信号，覆盖多条指令写入同一寄存器时的转发优先级，以及 HI/LO 忙时的等待逻辑。

### 待排查的写回 PC 偏差

[整核诊断用例](tests/trace_tb.v)在复位地址提供一条 `addiu $1, $0, 7`，后续指令均为 NOP。

```sh
iverilog -g2005 -s trace_tb -o /tmp/trace.vvp func/sram/*.v tests/trace_tb.v
vvp /tmp/trace.vvp
```

在 Icarus 11.0 下，首次写回的寄存器号和数据正确，但 `debug_wb_pc` 为 `0x00000000`，预期值为 `0xbfc00000`。检测到这一偏差时，仿真程序以状态码 1 退出。编译器还报告了三处端口位宽告警，涉及 MDU 和 store_unit 的 `MEM_Out_EXC`，以及 store_unit 的 `sram_wen`。写回 PC 偏差的原因仍待确认。

## SRAM 与 AXI

[func/sram](func/sram) 和 [func/axi](func/axi) 中的 RTL 完全相同，编译时任选一个目录即可。两者的顶层模块 `mycpu_top` 都提供独立的指令和数据 SRAM 端口，接入 AXI 系统需要外部桥接模块。

原项目记录提到在 Vivado 2019.2 和 2020 年龙芯杯团队赛环境下通过了 SRAM 与 AXI 功能测试。当前仓库未包含竞赛测试平台、参考跟踪文件和 AXI 桥接模块，本次未复现完整竞赛测试、综合及静态时序分析。

维护者 [Evan](https://github.com/EvanYangX) · [MIT 许可证](LICENSE)
