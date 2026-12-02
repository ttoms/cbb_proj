# cbb_proj

可复用数字 IC 公共构建模块（CBB）库，开发基线来自 `my_env` 仓库的 `rtl-developer` skill。

当前已完成**首批 14 项 CBB**（P0 基础件 4 项 + P1 简单件 10 项）、**第二批 9 项**（`cbb_reg_slice`、`cbb_arbiter_rr` / `wrr` / `lru` / `qrr`、`cbb_arbiter_wrapper`、`cbb_clkgate`、`cbb_arbmux`、`cbb_strmux`）、**第三批 3 项简单件**（`cbb_ohot_pri_enc`、`cbb_gray_conv`、`cbb_parity`）与**第四批 4 项复杂件**（`cbb_fifo_sync_af`、`cbb_width_conv`、`cbb_flow_shaper`、`cbb_crc`），以及**第五批共享多输出 FIFO**（`cbb_idpool`、`cbb_shared_buffer`、`cbb_link_list`、`cbb_mo_fifo_top`）。业务模块的控制寄存器统一例化 `cbb_dff` / `cbb_dffr`，全部通过质量门控与定向仿真；`cbb_mo_fifo_top` 的 selection 使用 `cbb_dffr` + 连续 next-state/enable。

## 目录框架

```text
cbb_proj/
├── docs/
│   ├── development-guide.md     # 开发流程指南
│   ├── cbb-list.md              # 待开发 CBB 清单 / 状态
│   ├── cbb/                     # 每个 CBB 的文档
│   │   ├── README.md            # 文档规范与索引
│   │   ├── _template_simple.md  # 简单件模板（6 章）
│   │   ├── _template.md         # 复杂件模板
│   │   └── <module>.md          # 每个 CBB 唯一文档
│   └── architecture/            # 跨 CBB / 子系统级架构方案
├── rtl/                         # 全部 cbb_<module>.sv，扁平目录
├── sva/                         # 全部 cbb_<module>.sva，扁平目录
├── tb/                          # 全部 cbb_<module>_tb.sv，扁平目录
├── scripts/
│   └── regress.py               # 一键质量门控 + 全量定向 TB
├── build/                       # 本地仿真产物（git 忽略）
└── .gitignore
```

## 前置依赖

本项目不自带 skill / agent / 质量门控脚本，使用前先在机器上安装 `my_env` 并注册到 Claude Code：

```bash
export MY_ENV=/path/to/my_env        # 改成你本机的 my_env 路径
git clone git@github.com:ttoms/my_env.git "$MY_ENV"
bash "$MY_ENV/bootstrap.sh"
```

之后更新底层只需 `git -C "$MY_ENV" pull`，所有项目共用这一份。
本文档后续命令用 `$SKILL` 指代全局 skill：

```bash
export SKILL=~/.claude/skills/rtl-developer
```

## 文档

- [开发流程指南](docs/development-guide.md)：准入条件、复杂度分级、实现约束、自检/仿真、评审与交付。
- [待开发 CBB 清单](docs/cbb-list.md)：50 项规划，含 P0 模板收编、P1~P3 待开发项、P4 CDC 与合并项。
- [CBB 文档规范](docs/cbb/README.md)：每模块唯一文档的落点、简单/复杂件章节规则与一致性要求。
- [cbb_dff 示例文档](docs/cbb/dff.md)：约 40 行的简单件填写示例。
- 编码规范细则以 `$SKILL/references/rtl-coding-standard.md` 为准（源在 my_env）。

## CBB 文档要求

每个 CBB **只有一个文档**：`docs/cbb/<module>.md`，实现开始时创建。

简单件只写 6 章：功能与范围、端口表、参数表、使用说明、限制、验证状态；基本信息用一行。
复杂件追加：微架构与数据流、状态机、时序/流水线与 PPA、风险与未覆盖项、版本记录。

- 模块头注释只是代码内摘要，**不能替代**模块文档。
- 文档与 RTL 同一次变更提交；端口/参数不一致或文档过期，不得标记为“已发布”。
- 模板：[简单件](docs/cbb/_template_simple.md) / [复杂件](docs/cbb/_template.md)；章节规则：[CBB 文档规范](docs/cbb/README.md)。

## 首批目标（已完成）

P0 4 项 + P1 10 个简单件，共 14 项（CDC 不进入首批），均已发布：

- P0 收编：`cbb_dff`、`cbb_dffr`、`cbb_rst_sync`、`cbb_fifo_sync`
- P1 开发：`cbb_counter`、`cbb_edge_det`、`cbb_pulse_stretch`、`cbb_debounce`、`cbb_icg`、`cbb_bin2ohot`、`cbb_ohot2bin`、`cbb_busmux`、`cbb_binmux`、`cbb_arbiter_pri`
- 第二批：`cbb_reg_slice`、`cbb_arbiter_rr` / `wrr` / `lru` / `qrr`、`cbb_arbiter_wrapper`、`cbb_clkgate`、`cbb_arbmux` 与 `cbb_strmux` 已完成（`cbb_reg_slice` 含 `skid_buffer` 模式；`cbb_strmux` 支持 `GRAN` flit/packet 粒度）
- 第三批：`cbb_ohot_pri_enc`、`cbb_gray_conv`、`cbb_parity` 三个 P2 简单件已完成
- 第四批：`cbb_fifo_sync_af`、`cbb_width_conv`、`cbb_flow_shaper`、`cbb_crc` 四项已完成（位宽转换带 lane `keep` / `last` 尾包；CRC 支持 `DATA_W=1` 逐位与多 bit 模式）
- 第五批：`cbb_idpool`（1 alloc + N free）、`cbb_shared_buffer`（1W N R）、`cbb_link_list`（1 push + N pop + dst sideband）、`cbb_mo_fifo_top`（1W N R 共享 FIFO 顶层）已完成 RTL + 定向 TB；`cbb_mo_fifo_top` 的定向 TB 通过；NOC 集成 co-sim 见 noc 仓库

## 快速开始

```bash
# 全量一键回归：质量门控 + 全部定向 TB；失败日志中的 FAIL 也会返回非零
python3 scripts/regress.py

# 单模块秒级自检：0 error 才算通过
python3 $SKILL/scripts/quality_gate.py rtl/cbb_<module>.sv
python3 $SKILL/scripts/quality_gate.py rtl/cbb_<module>.sv --lint   # 有 verilator 时可选

# 2) 单模块功能仿真
mkdir -p build
iverilog -g2012 -o build/<module>.simv \
    rtl/cbb_dff.sv rtl/cbb_dffr.sv rtl/cbb_<module>.sv \
    tb/cbb_<module>_tb.sv
vvp build/<module>.simv

# 3) 强制对齐
$SKILL/scripts/align.sh rtl/cbb_<module>.sv
```

`align.sh` 通过全局 skill 调用，会自动定位 my_env 的 `vim/rtl_align`；也可用 `$RTL_ALIGN_RTP` 覆盖，最后回退 `~/.vim/plugged/rtl_align`。

## 开发基线

- 模块名统一使用 `cbb_` 前缀，文件名与模块名一致，一个文件一个 `module`；`rtl/`、`tb/`、`sva/` 均保持扁平目录。
- 控制类寄存器用 `cbb_dffr`（异步复位），数据通路寄存器用 `cbb_dff`（无复位），均显式 `en`。
- 每个 CBB 只有一个文档 `docs/cbb/<module>.md`；复杂 CBB 在同一文档中补齐微架构、数据流、状态机等章节。
- `.sv` 内不写断言；需要时建 `sva/cbb_<module>.sva`，由 `SVA_ON` 在 `endmodule` 前 include。
- 交付前必须通过 `quality_gate.py`（0 error）并执行 `align.sh`。
- 不默认附带 Makefile、覆盖率报告等非模块功能向产物。
