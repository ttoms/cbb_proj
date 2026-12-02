# CBB 文档规范

## 1. 一项 CBB 一个文档

- 每个 CBB 只维护一个文档：`docs/cbb/<module>.md`，文件名与 RTL 模块名一致。
- **实现开始时创建文档，不预先建空文件**；文档与 RTL 同一次提交。
- 简单 CBB 用 [`_template_simple.md`](_template_simple.md)；复杂 CBB 用 [`_template.md`](_template.md)。
- `docs/cbb/README.md` 只是规范与索引，不属于任何模块。

## 2. 简单 CBB 必写

基本信息用一行写清 `CBB ID · 模块名 · 类别 · 状态`，正文只写 6 章：

| 章节 | 内容 |
|---|---|
| 功能与范围 | 做什么、不做什么、典型场景 |
| 端口表 | 方向、位宽、时钟域、说明；valid-ready 行为 |
| 参数表 | 默认值、合法范围、约束 |
| 使用说明 | 时钟/复位/初始化、延迟/吞吐、反压/握手、例化 |
| 限制 | 已知限制、不可用法 |
| 验证状态 | `quality_gate.py`、定向 TB、SVA、仿真器、未覆盖项 |

不写维护人、版本记录、相关文档。

## 3. 复杂 CBB 追加

在简单件 6 章之外，必须追加：

| 章节 | 内容 |
|---|---|
| 微架构与数据流 | 模块划分、框图、数据流、关键寄存器 |
| 状态机 | 状态表/转移、编码、异常；无 FSM 写“不适用”及原因 |
| 时序、流水线与 PPA | 延迟/吞吐/反压、关键路径、面积功耗、取舍 |
| 风险与未覆盖项 | 设计风险、限制、未验证场景 |
| 版本记录 | 版本、日期、变更、兼容性 |

`相关文档` 可选。复杂件判定见 [开发流程指南 §3](../development-guide.md#3-开发流程)。

## 4. 状态枚举

`模板已有` / `待开发` / `待架构` / `已发布` / `已废弃`。

- `待开发`：简单 CBB，可直接实现。
- `待架构`：复杂 CBB，先完成微架构/状态机等章节再实现。

## 5. 一致性要求

- 端口表、参数表必须与 `.sv` 逐项一致。
- 复杂件的微架构、状态机、时序章节必须与实现一致。
- 端口、参数或时序语义变化时，同步更新本文档和 `cbb-list.md`。
- 缺少文档或文档过期时，CBB 不得标记为“已发布”。

## 6. 文档索引

| 模块 | CBB ID | 文档 | 类型 |
|---|---|---|---|
| `cbb_dff` | CBB-BASIC-001 | [`cbb_dff.md`](cbb_dff.md) | 简单件范例 |
| `cbb_dffr` | CBB-BASIC-002 | [`cbb_dffr.md`](cbb_dffr.md) | 简单件 |
| `cbb_rst_sync` | CBB-BASIC-003 | [`cbb_rst_sync.md`](cbb_rst_sync.md) | 简单件 |
| `cbb_fifo_sync` | CBB-MEM-001 | [`cbb_fifo_sync.md`](cbb_fifo_sync.md) | 复杂件范例 |
| `cbb_counter` | CBB-BASIC-005 | [`cbb_counter.md`](cbb_counter.md) | 简单件 |
| `cbb_edge_det` | CBB-BASIC-006 | [`cbb_edge_det.md`](cbb_edge_det.md) | 简单件 |
| `cbb_pulse_stretch` | CBB-BASIC-007 | [`cbb_pulse_stretch.md`](cbb_pulse_stretch.md) | 简单件 |
| `cbb_debounce` | CBB-BASIC-008 | [`cbb_debounce.md`](cbb_debounce.md) | 简单件 |
| `cbb_icg` | CBB-BASIC-010 | [`cbb_icg.md`](cbb_icg.md) | 简单件 |
| `cbb_clkgate` | CBB-BASIC-009 | [`cbb_clkgate.md`](cbb_clkgate.md) | 复杂件 |
| `cbb_bin2ohot` | CBB-UTIL-005 | [`cbb_bin2ohot.md`](cbb_bin2ohot.md) | 简单件 |
| `cbb_ohot2bin` | CBB-UTIL-006 | [`cbb_ohot2bin.md`](cbb_ohot2bin.md) | 简单件 |
| `cbb_busmux` | CBB-UTIL-007 | [`cbb_busmux.md`](cbb_busmux.md) | 简单件 |
| `cbb_binmux` | CBB-UTIL-008 | [`cbb_binmux.md`](cbb_binmux.md) | 简单件 |
| `cbb_ohot_pri_enc` | CBB-UTIL-002 | [`cbb_ohot_pri_enc.md`](cbb_ohot_pri_enc.md) | 简单件 |
| `cbb_gray_conv` | CBB-UTIL-003 | [`cbb_gray_conv.md`](cbb_gray_conv.md) | 简单件 |
| `cbb_parity` | CBB-UTIL-004 | [`cbb_parity.md`](cbb_parity.md) | 简单件 |
| `cbb_arbiter_pri` | CBB-ARB-001 | [`cbb_arbiter_pri.md`](cbb_arbiter_pri.md) | 简单件 |
| `cbb_arbiter_rr` | CBB-ARB-002 | [`cbb_arbiter_rr.md`](cbb_arbiter_rr.md) | 复杂件 |
| `cbb_arbiter_wrr` | CBB-ARB-003 | [`cbb_arbiter_wrr.md`](cbb_arbiter_wrr.md) | 复杂件 |
| `cbb_arbiter_lru` | CBB-ARB-004 | [`cbb_arbiter_lru.md`](cbb_arbiter_lru.md) | 复杂件 |
| `cbb_arbiter_qrr` | CBB-ARB-005 | [`cbb_arbiter_qrr.md`](cbb_arbiter_qrr.md) | 复杂件 |
| `cbb_arbiter_wrapper` | CBB-ARB-006 | [`cbb_arbiter_wrapper.md`](cbb_arbiter_wrapper.md) | 复杂件 |
| `cbb_arbmux` | CBB-ARB-007 | [`cbb_arbmux.md`](cbb_arbmux.md) | 复杂件 |
| `cbb_strmux` | CBB-ARB-008 | [`cbb_strmux.md`](cbb_strmux.md) | 复杂件（已发布） |
| `cbb_idpool` | CBB-ORDER-002 | [`cbb_idpool.md`](cbb_idpool.md) | 已发布 v0.1.0 |
| `cbb_link_list` | CBB-ORDER-001 | [`cbb_link_list.md`](cbb_link_list.md) | 已发布 v0.1.0 |
| `cbb_shared_buffer` | CBB-MEM-003 | [`cbb_shared_buffer.md`](cbb_shared_buffer.md) | 已发布 v0.1.0 |
| `cbb_mo_fifo_top` | CBB-STREAM-007 | [`cbb_mo_fifo_top.md`](cbb_mo_fifo_top.md) | 已发布 v0.1.1（定向 TB） |
| `cbb_reg_slice` | CBB-STREAM-002 | [`cbb_reg_slice.md`](cbb_reg_slice.md) | 复杂件 |
| `cbb_fifo_sync_af` | CBB-MEM-002 | [`cbb_fifo_sync_af.md`](cbb_fifo_sync_af.md) | 复杂件 |
| `cbb_width_conv` | CBB-STREAM-003 | [`cbb_width_conv.md`](cbb_width_conv.md) | 复杂件 |
| `cbb_flow_shaper` | CBB-STREAM-006 | [`cbb_flow_shaper.md`](cbb_flow_shaper.md) | 复杂件 |
| `cbb_crc` | CBB-UTIL-001 | [`cbb_crc.md`](cbb_crc.md) | 复杂件 |
