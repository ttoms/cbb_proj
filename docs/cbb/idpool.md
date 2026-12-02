# cbb_idpool CBB 文档

## 1. 基本信息
| 项 | 内容 |
|---|---|
| CBB ID | `CBB-ORDER-002` |
| 模块名 | `cbb_idpool` |
| 类别 | `order` |
| 状态 | RTL + TB + SVA 已实现 |
| 版本 | `v0.1.0` |
| 更新时间 | 2026-11-04 |

## 2. 功能与范围
- **功能**：固定数量 ID 的分配/回收池；位图 + 优先编码，输出最低空闲 ID。
- **支持**：同拍 alloc + free；本拍释放的 ID 可被本拍分配复用。
- **不包含**：不做队列顺序、不做链表节点顺序（`cbb_link_list` 负责）；不做配额。
- **典型场景**：共享 buffer cell 分配、descriptor/credit 管理。

## 3. 端口表
| 端口 | 方向 | 位宽 | 说明 |
|---|---|---|---|
| `clk` / `rst_n` | in | 1 | 单时钟，异步复位 |
| `alloc_req` | in | 1 | 申请一个 ID |
| `alloc_rdy` | out | 1 | 本拍有可用 ID（含同拍 free 释放） |
| `alloc_id` | out | `ID_W` | 分配结果，`alloc_rdy=1` 时有效；最低空闲 ID |
| `free_req[N_FREE]` | in | N_FREE | 每 free 端口回收请求 |
| `free_id[N_FREE]` | in | N_FREE × `ID_W` | 每 free 端口回收编号 |
| `free_err[N_FREE]` | out | N_FREE | 每端口重复回收报告；置 1 的端口不产生新的释放 |
| `empty` | out | 1 | 本拍无可用 ID（`~alloc_rdy`） |
| `full` | out | 1 | 当前所有 ID 均被占用 |
| `count` | out | `CNT_W` | 当前占用数 |

## 4. 参数
| 参数 | 默认 | 约束 |
|---|---|---|
| `ID_NUM` | 16 | 2 的幂，≥2 |
| `N_FREE` | 1 | ≥1；`cbb_mo_fifo_top` 用 N |
| `ID_W` | `$clog2(ID_NUM)` | 与 `ID_NUM` 匹配 |
| `CNT_W` | `$clog2(ID_NUM+1)` | 与 `ID_NUM` 匹配 |

## 5. 微架构
- 状态：`free_mask[ID_NUM]`（1=空闲）、`count[CNT_W]`，均为 `cbb_dffr`。
- 组合：
  - `free_err[p] = free_req[p] && free_mask[free_id[p]]`；
  - `free_bits_union = OR_p (free_req[p] ? 1<<free_id[p] : 0)`；
  - `free_mask_eff = free_mask | free_bits_union`；
  - `free_new_bits = free_bits_union & ~free_mask`；
  - `alloc_id = lowest_set(free_mask_eff)`，由 `cbb_ohot_pri_enc` 实现；
  - `alloc_rdy = |free_mask_eff`。
- 时序：同拍多个 free 先置位、alloc 后清位；若同一 ID 同拍释放并分配，
  最终保持占用，`count` 净变化为 0。
- 同一 ID 被多个 free 端口同拍释放时只释放一次；调用方应避免重复释放。
- `full` 是当前占用状态；同拍 `free_req` 时 `alloc_rdy` 仍可能为 1，
  因此 `full=1 && alloc_rdy=1` 是合法组合。

## 6. 限制
- 位图 + 优先编码为 O(ID_NUM) 组合逻辑；大 `ID_NUM` 时需评估时序/面积。
- 重复 free 只报告，不产生分配；调用方需丢弃或上报。
- `alloc_id` 在 `alloc_rdy=0` 时无意义。
- 不支持运行期改变 `ID_NUM`。

## 7. 验证状态
- `tb/cbb_idpool_tb.sv`：复位、全分配、全满、同拍 free+alloc 复用、
  释放后最低 ID 优先、重复 free、两个 free 端口不同 ID、同 ID 双端口、
  两 free + 一 alloc、无效 free 不阻塞另一端口、全释放、计数/空满标志。
- `sva/cbb_idpool.sva`：参数检查、`alloc_id` 必在空闲位图、`free_err`、
  `count == ID_NUM - popcount(free_mask)`、`full/empty` 一致性；使用
  posedge 即时断言（本地 iverilog 11 不支持并发 `assert property`）。
- 仿真：`iverilog -g2012 -DSVA_ON -I sva -I sva ...` 通过。
- `quality_gate.py` 0 error；`align.sh` 已执行。

## 8. 版本记录
- `v0.1.0`（2026-11-04）：首版 RTL/TB/SVA，位图 + 优先编码，1 alloc + N_FREE free，同拍 alloc/free。
