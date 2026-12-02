# cbb_shared_buffer CBB 文档

## 1. 基本信息
| 项 | 内容 |
|---|---|
| CBB ID | `CBB-MEM-003` |
| 模块名 | `cbb_shared_buffer` |
| 类别 | `memory` |
| 状态 | RTL + TB + SVA 已实现 |
| 版本 | `v0.1.0` |
| 更新时间 | 2026-11-04 |

## 2. 功能与范围
- **功能**：cell-based 共享存储，1 个写端口、N 个独立组合读端口。
- **不包含**：不做分配/回收（`cbb_idpool`）；不做链表/队列（`cbb_link_list`）；
  不做读口仲裁；不做 ECC；不做跨时钟域。
- **典型场景**：NoC 共享缓冲 FIFO、多输出队列的集中式 cell 存储。

## 3. 端口表
| 端口 | 方向 | 位宽 | 说明 |
|---|---|---|---|
| `clk` / `rst_n` | in | 1 | 单时钟；存储体不复位，`rst_n` 仅保留接口 |
| `wr_vld` / `wr_rdy` | in/out | 1 | 写握手；`wr_rdy` 恒 1 |
| `wr_addr` | in | `ADDR_W` | 写 cell 编号 |
| `wr_data` | in | `DATA_W` | payload + metadata |
| `rd_vld[N]` | in | N | 每读口请求 |
| `rd_rdy[N]` | out | N | 每读口就绪，恒 1 |
| `rd_addr[N]` | in | N × `ADDR_W` | 每读口地址 |
| `rd_data[N]` | out | N × `DATA_W` | 每读口数据，组合读 |

## 4. 参数
| 参数 | 默认 | 约束 |
|---|---|---|
| `DATA_W` | 32 | ≥1 |
| `CELL_NUM` | 64 | 2 的幂，≥2 |
| `N` | 2 | ≥1 |
| `ADDR_W` | `$clog2(CELL_NUM)` | 与 `CELL_NUM` 匹配 |

## 5. 时序与语义
- 写：`wr_vld` 在 posedge 生效，`mem[wr_addr] <= wr_data`。
- 读：组合读，`rd_data[i] = rd_vld[i] ? mem[rd_addr[i]] : 0`。
- 同拍 1 写 + N 读允许；不同地址互不影响。
- 同地址读写为 **read-old-data**：读口在写边沿前拿到旧值，写边沿后
  `mem` 更新；`cbb_idpool` 同拍 free+alloc 复用 cell 时依赖该语义。
- 未写过的 cell 读出为 X（仿真）/未定义（综合）；上层必须先写后读。

## 6. 限制
- 不做读写冲突检测；上层必须保证地址生命周期正确。
- 组合读的 N 选一 mux 随时延随 N 增长；大 N 需上层加流水或分级 mux。
- `wr_rdy`/`rd_rdy` 恒 1；反压由上层 `cbb_idpool`/输出仲裁负责。
- 存储体不复位，复位不改变 cell 内容。

## 7. 验证状态
- `tb/cbb_shared_buffer_tb.sv`：全 cell 写后读、双读口、同拍不同地址读写、
  同地址 read-old-data、`rd_vld=0` 输出 0、`wr_rdy/rd_rdy` 检查。
- `sva/cbb_shared_buffer.sva`：参数检查、`wr_rdy/rd_rdy` 恒 1；
  使用 posedge 即时断言。
- 仿真：`iverilog -g2012 -DSVA_ON -I sva ...` 通过。
- `quality_gate.py` 0 error；`align.sh` 已执行。

## 8. 版本记录
- `v0.1.0`（2026-11-04）：首版 RTL/TB/SVA，1W N R 组合读，read-old-data。
