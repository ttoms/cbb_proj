# cbb_link_list CBB 文档

## 1. 基本信息
| 项 | 内容 |
|---|---|
| CBB ID | `CBB-ORDER-001` |
| 模块名 | `cbb_link_list` |
| 类别 | `order` |
| 状态 | RTL + TB + SVA 已实现 |
| 版本 | `v0.1.0` |
| 更新时间 | 2026-11-04 |

## 2. 功能与范围
- **功能**：多队列链式 FIFO；每队列维护 head/tail 和 next 指针，节点为外部 ID。
- **支持**：1 个 push 端口 + N 个 pop 端口；不同队列可同拍 push/pop。
- **sideband**：每节点附带 `DST_W` 位 `dst`，供 `cbb_mo_fifo_top` 查询 head 目的地。
- **不包含**：不分配/释放 ID（`cbb_idpool` 负责）；不存储 payload；不做输出仲裁。
- **典型场景**：共享 buffer 的 per-VC 链、descriptor 链、保序队列。

## 3. 端口表
| 端口 | 方向 | 位宽 | 说明 |
|---|---|---|---|
| `clk` / `rst_n` | in | 1 | 单时钟，异步复位 |
| `push_vld` | in | 1 | 入队请求 |
| `push_qid` | in | `QID_W` | 队列号 |
| `push_id` | in | `ID_W` | 节点 ID |
| `push_dst` | in | `DST_W` | 节点目的 sideband |
| `push_rdy` | out | 1 | 恒 1（无每队列深度限制） |
| `pop_vld[N]` | in | N | 每 pop 端口请求 |
| `pop_qid[N]` | in | N × `QID_W` | 每 pop 端口队列号 |
| `pop_id[N]` | out | N × `ID_W` | 当前 head ID |
| `pop_rdy[N]` | out | N | 对应队列非空 |
| `head_id` | out | `QID_NUM × ID_W` | 各队列 head |
| `head_dst` | out | `QID_NUM × DST_W` | 各队列 head 的 sideband |
| `empty` | out | `QID_NUM` | 每队列空 |
| `full` | out | `QID_NUM` | 恒 0（由 `cbb_idpool` 反压） |

## 4. 参数
| 参数 | 默认 | 约束 |
|---|---|---|
| `ID_NUM` | 16 | 2 的幂，≥2 |
| `QID_NUM` | 4 | 2 的幂，≥2 |
| `N` | 2 | ≥1 |
| `ID_W` | `$clog2(ID_NUM)` | 与 `ID_NUM` 匹配 |
| `QID_W` | `$clog2(QID_NUM)` | 与 `QID_NUM` 匹配 |
| `DST_W` | 1 | ≥1 |

## 5. 微架构
- 每队列状态：`head_q`、`tail_q`、`ne_q`（nonempty），`cbb_dffr` 复位。
- 每节点数据：`next_ram[ID_NUM]`、`dst_ram[ID_NUM]`，不复位；push 时写入。
- 组合读：`pop_id[p] = head_q[pop_qid[p]]`；`head_dst[q] = dst_ram[head_q[q]]`。
- 同拍 push+pop：
  - 队列只有 1 个节点：pop 后直接令 head=tail=push_id，不读写 next；
  - 队列 ≥2 个节点：head 取 `next_ram[old_head]`，tail 更新为 push_id，
    并写 `next_ram[old_tail] = push_id`；
  - 不同队列：各自独立更新。
- 每队列每拍最多 1 个 pop；同一队列被两个 pop 端口选中为非法，SVA 报错。
- `next_write_en` 仅在 push 到非空队列且不是“单节点同拍替换”时有效。

## 6. 限制
- 不做 ID 分配/释放，也不检查 push ID 是否已被占用；上层 `cbb_idpool` 保证。
- `next_ram`/`dst_ram` 不复位；只保证已 push 的节点可读。
- 每队列无深度限制，`full` 恒 0；池满由 `cbb_idpool` 反压。
- 同一队列同拍 push+pop 仅支持上述单节点替换/多节点追尾语义；
  不支持同拍 pop 同一节点两次。
- `QID_NUM`/`ID_NUM` 要求 2 的幂，避免动态索引越界。

## 7. 验证状态
- `tb/cbb_link_list_tb.sv`：单节点/多节点、head 稳定、pop 推进、排空、
  单节点同拍 push+pop 替换、多节点同拍 push+pop 追尾、两个 pop 端口不同队列、
  空队列 `pop_rdy`、`head_dst` sideband。
- `sva/cbb_link_list.sva`：参数检查、`push_rdy`、空队列不得 pop、
  `pop_id` 与 head 一致、同一队列不得被两个 pop 端口选中、`empty/full` 一致性；
  使用 posedge 即时断言。
- 仿真：`iverilog -g2012 -DSVA_ON -I sva ...` 通过。
- `quality_gate.py` 0 error；`align.sh` 已执行。

## 8. 版本记录
- `v0.1.0`（2026-11-04）：首版 RTL/TB/SVA；1 push + N pop、sideband dst、
  同拍 push+pop 旁路。
