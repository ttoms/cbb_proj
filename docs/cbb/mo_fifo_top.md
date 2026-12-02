# cbb_mo_fifo_top CBB 文档

## 1. 基本信息
| 项 | 内容 |
|---|---|
| CBB ID | `CBB-STREAM-007` |
| 模块名 | `cbb_mo_fifo_top` |
| 类别 | `stream` |
| 状态 | RTL + 定向 TB 已实现；NOC 集成 co-sim 见仓库外 E2 |
| 版本 | `v0.1.1` |
| 更新时间 | 2026-11-06 |

## 2. 功能与范围
- **功能**：1 write / N read 共享缓冲 FIFO 顶层；集成 `cbb_idpool`、
  `cbb_link_list`、`cbb_shared_buffer`、每输出 RR 仲裁；包粒度 cut-through、no-drop。
- **VC 语义**：v1 允许一个 VC 混载多个目的地（multi-dst VC）；输出选中
  (input, vc) 后锁定到 EOP。
- **不包含**：v1 不做 VC quota（端口保留、忽略）；不做 wormhole 跨包交织；
  不做多写端口/CDC/ECC。
- **典型场景**：NoC 输出队列、多输出共享缓冲、VC 级缓冲。

## 3. 端口表
写侧：`in_vld/in_rdy/in_data/in_sop/in_eop/in_vc/in_dst`。
读侧每输出：`out_vld/out_rdy/out_data/out_sop/out_eop/out_vc`。
配置：`quota_en`、`quota[VC_NUM]`（v1 恒忽略）。

## 4. 参数
| 参数 | 默认 | 约束 |
|---|---|---|
| `FLIT_W` | 32 | ≥1 |
| `N` | 2 | ≥1 |
| `VC_NUM` | 2 | 2 的幂，≥2 |
| `CELL_NUM` | 16 | 2 的幂，≥2 |
| `DST_W` | `$clog2(N)` | ≥1 |
| `VC_W` | `$clog2(VC_NUM)` | ≥1 |
| `QUOTA_W` | 8 | ≥1（v1 忽略） |

## 5. 微架构
- `cbb_idpool`：1 alloc + N free；同拍 alloc/free，本拍释放的 cell 可被本拍分配复用。
- `cbb_shared_buffer`：1W N R，组合读，payload 低位 + `sop/eop` 两位 metadata；
  同地址读写为 read-old-data。
- `cbb_link_list`：1 push + N pop，per-VC head/tail/next；每节点带 `dst` sideband；
  同队列同拍 push+pop 支持单节点替换和多节点追尾。
- 每输出一个 `cbb_arbiter_rr`，请求为“VC 非空、head.dst==o、未被其他输出锁定”；
  选中后寄存 `sel_vld/sel_vc`，把 VC 标记为 `vc_locked`，直到 EOP 释放。
- 输出仲裁为寄存选择：选中后下一拍才可能输出；`out_vld` 由 selected VC 非空
  决定，输出反压时保持 selection/data 不变。
- 读握手 `out_vld && out_rdy` 时同时 pop cbb_link_list、free cell、写 cbb_idpool free；
  同拍输入写入可能复用刚释放的 cell。

## 6. 限制
- **selection 寄存器**：`sel_vld/sel_vc/vc_locked` 使用 `cbb_dffr`；next-state 和
  enable 用连续赋值（generate + 函数）实现。不要改回单个 `always_comb`：
  iverilog 11 在 `always_comb` 与 `cbb_dffr` 组合下会出现零延迟环（`always @*`
  可绕过，但违反 CBB 规范）。
- v1 无 quota、无 wormhole、无多写口/CDC/ECC。
- 输出每拍最多读 1 个 cell；同一 VC 不会被两个输出同时选中。
- 未做随机 TB、模型/RTL 逐 cycle 联仿、时序/面积评估。
- 顶层 `.sva` 已写，但依赖子 CBB 的并发 SVA，当前 iverilog 11 工具链不能
  整体 `-DSVA_ON` 编译；定向 TB 不启用顶层 SVA。

## 7. 验证状态
- `tb/cbb_mo_fifo_top_tb.sv`：9 个包，覆盖单 flit、多 flit、双输出、
  同 VC 多目的地、输出反压、池填满/排空、payload/seq 连续性和目的/VC 检查。
- 仿真：`iverilog -g2012 -o build/cbb_mo_fifo_top_tb <rtl...> tb/cbb_mo_fifo_top_tb.sv`
  通过（`PASS (9 packets)`）。
- `quality_gate.py` 0 error；`align.sh` 已执行。
- 未跑：随机压力、SVA 运行时、与 Python E1 模型的逐 cycle co-sim。

## 8. 版本记录
- `v0.1.1`（2026-11-06）：selection 寄存器改为 `cbb_dffr` + 连续 next-state/enable；
  修复 iverilog 11 下 `always_comb` + `cbb_dffr` 的零延迟环；定向 TB 仍 PASS。
- `v0.1.0`（2026-11-04）：首版 RTL + 定向 TB；multi-dst VC、1W N R、
  per-output RR、EOP 锁定、同拍 alloc/N-free。
