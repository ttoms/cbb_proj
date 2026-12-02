# CBB 开发流程指南

> 定位：外网个人小项目，暂按单时钟全同步；流程轻量，先跑通闭环。
> 基线：`my_env` 的 `rtl-developer` skill，编码细则以其规范为准。
> 前置：先在机器上安装 my_env 并注册全局 skill / agent，见 README「前置依赖」。
> 不强制覆盖率/形式化；定向回归统一由 `scripts/regress.py` 执行，没跑仿真就写“未跑”，不伪造结果。CDC 保持 P4，无需求不启动。

## 1. 目录与命名

```text
cbb_proj/
├── docs/{development-guide.md, cbb-list.md, cbb/, architecture/}
├── rtl/                         # 全部 cbb_<module>.sv，扁平目录
├── sva/                         # 全部 cbb_<module>.sva，扁平目录
├── tb/                          # 全部 cbb_<module>_tb.sv，扁平目录
├── scripts/regress.py           # 一键质量门控 + 全量定向 TB
└── build/                       # 仿真产物，git 忽略
```

工具（skill / 质量门控 / 对齐）来自全局安装的 my_env：`$SKILL=~/.claude/skills/rtl-developer`，安装见 README「前置依赖」。

| 目录 | 放什么 |
|---|---|
| `rtl/` | 全部可综合 RTL，文件名和模块名均带 `cbb_` 前缀 |
| `tb/` | 全部定向 TB，顶层模块和文件名使用 `cbb_<module>_tb` |
| `sva/` | 全部断言文件，使用 `cbb_<module>.sva` |

文档：简单件用 `docs/cbb/_template_simple.md`，复杂件用 `docs/cbb/_template.md`，规则见 [`cbb/README.md`](cbb/README.md)。

命名硬约束：

- 模块名统一使用 `cbb_` 前缀，与文件名一致，小写蛇形；一个文件一个 `module`，三个代码目录均不再按类别分层。
- 实例名全大写（`U_*`）；TB 用 `_tb.sv`，断言用 `.sva`。
- 端口无 `_i` / `_o` 后缀；按 `clk/rst → 配置 → 输入 → 输出 → 状态` 排序。
- 控制类寄存器用 `cbb_dffr`，数据通路寄存器用 `cbb_dff`，均显式 `en`。
- 存储阵列（`mem` / `next_ram` / `dst_ram`）的写端口用 `always_ff`；不要把
  每个字拆成 `cbb_dff`，否则综合成触发器阵列而不是 RAM，面积/功耗不可接受。

## 2. 准入条件

开工前只检查两条：

1. 已在 [cbb-list.md](cbb-list.md) 登记，有唯一 ID、优先级、依赖。
2. 端口、参数、复位、valid-ready 行为已说清；复杂件先在文档中写微架构/状态机章节。

## 3. 开发流程

```text
实现 → 自检/仿真/对齐 → 文档收尾
```

| 步骤 | 动作 | 退出条件 |
|---|---|---|
| 1. 实现 | 建 `docs/cbb/<module>.md`，写 RTL 和定向 TB | 代码可编译；文档端口/参数与实际一致 |
| 2. 自检/仿真/对齐 | `quality_gate.py`、iverilog/verilator、`align.sh` | 0 error；TB PASS 或写清未跑项 |
| 3. 文档收尾 | 补验证状态，更新 `cbb-list.md`，与 RTL 同一次提交 | 状态、依赖、备注一致 |

复杂度判定：

- **简单件**：单时钟、端口 ≤ 20、状态 < 4、无 FIFO / 状态化仲裁 / 协议 / CDC，用 `_template_simple.md`。
- **复杂件**：其余情况，用 `_template.md`，先补微架构、数据流、状态机、时序/PPA、风险。

## 4. 实现约定

- `module` 前首个非注释内容为 `` `default_nettype none ``，文件末尾 `` `default_nettype wire ``。
- 模块头注释必须含 `Module / Description / Features / Parameters / Limitations`。
- `valid` 与 `data` 同周期；`vld` 不依赖 `rdy`。
- 组合逻辑用 `always_comb` + 默认值；`case` 必须有 `default`。
- 寄存器阵列用 packed 二维数组（`logic [DEPTH-1:0][W-1:0]`）；写使能优先用独热掩码，不要每项一个比较器。
- 多路子向量（端口 / 内部信号 / 函数形参）同样用 packed 二维数组 `logic [N-1:0][W-1:0]`，按 `x[i]` 取第 `i` 路；禁止手写 `x[i*W +: W]`。
- 禁止 `initial` / `force` / `#delay` / `casex` / `always @(...)` / `always_latch`。
- **latch 唯一例外**：`cbb_icg` 行为模型可在 `always_latch` 同行加 `// gate: allow-latch`，`quality_gate.py` 行级跳过。
- 模块 `.sv` 内不写断言；需要时建 `sva/cbb_<module>.sva`，用 `` `ifdef SVA_ON `` include；仿真/断言编译加 `-I sva`。
- 代码中不加对齐标记，交付前统一跑 `$SKILL/scripts/align.sh`。

## 5. 自检与仿真命令

```bash
export SKILL=~/.claude/skills/rtl-developer

# 0) 全量一键回归
python3 scripts/regress.py

# 1) 秒级文本自检（0 error 才算通过）
python3 $SKILL/scripts/quality_gate.py rtl/cbb_counter.sv
python3 $SKILL/scripts/quality_gate.py rtl/cbb_counter.sv --lint

# 2) 功能仿真
mkdir -p build
iverilog -g2012 -o build/cbb_counter.simv \
    rtl/cbb_dff.sv rtl/cbb_dffr.sv rtl/cbb_counter.sv \
    tb/cbb_counter_tb.sv
vvp build/cbb_counter.simv

# 3) SVA（可选；Verilator >= 5.0）
verilator --assert -DSVA_ON --binary --timing -I sva \
    --top-module cbb_counter_tb rtl/*.sv tb/cbb_counter_tb.sv
# Verilator 4.x 不支持 --binary / --timing，只做 lint：
# verilator --lint-only -Wall --top-module cbb_counter_tb rtl/*.sv tb/cbb_counter_tb.sv

# 4) 强制对齐
$SKILL/scripts/align.sh rtl/cbb_counter.sv
```

`align.sh` 通过全局 skill 调用，会自动定位 my_env 的 `vim/rtl_align`；`$RTL_ALIGN_RTP` 可覆盖，最后回退 `~/.vim/plugged/rtl_align`。

## 6. 评审 checklist

- [ ] 文件/模块名一致，单文件单 `module`，`default_nettype` 完整，无禁用语法
- [ ] 端口、参数、复位、valid-ready 行为与文档逐项一致
- [ ] `quality_gate.py` 0 error（latch 豁免仅限 `cbb_icg` 模型）
- [ ] 定向 TB 通过；SVA 按需；未跑项已说明
- [ ] `align.sh` 通过；文档与 RTL 同一次提交，清单状态已更新

## 7. 交付与完成

每个 CBB 交付：`rtl/<cat>/<module>.sv`、按需 `sva/<cat>/<module>.sva` / `tb/<cat>/<module>_tb.sv`、`docs/cbb/<module>.md`、交付说明。
**完成定义**：checklist 全过 + `quality_gate.py` 0 error + 仿真结论明确 + 已对齐 + 文档与实现一致 + 清单状态更新。
CBB ID 不复用；已发布件语义变更视为不兼容，必须评审。
