# cbb_binmux CBB 文档（简单件）

## 1. 基本信息
`CBB-UTIL-008` · `cbb_binmux` · `util` · 已发布

## 2. 功能与范围
- **功能**：用二进制选择信号从 N 路数据中选通一路输出。
- **不包含**：不做仲裁、不做数据寄存、不做越界自动钳位。
- **典型场景**：配置选择、寄存器堆读出、测试路径选择。

## 3. 端口表
| 端口 | 方向 | 位宽 | 时钟域 | 说明 |
|---|---|---|---|---|
| `sel` | input | `$clog2(N)`（`N=1` 时为 1） | - | 二进制选择，`0` 到 `N-1` 有效 |
| `data` | input | `N x W` | - | 输入数据，`data[i]` 为第 i 路 |
| `data_out` | output | `W` | - | 选中数据；`sel >= N` 时为 0 |
| `vld` | output | 1 | - | `sel < N` |

无时钟、无复位、无 valid-ready。

## 4. 参数表
| 参数 | 类型 | 默认值 | 合法范围 | 说明 |
|---|---|---|---|---|
| `N` | `int` | `4` | `N >= 1` | 输入路数 |
| `W` | `int` | `32` | `W >= 1` | 数据位宽 |

## 5. 使用说明
- **时钟/复位/初始化**：纯组合逻辑，无时钟和复位。
- **延迟/吞吐**：组合延迟；每拍可选通一个数据。
- **反压/握手**：无。

```systemverilog
cbb_binmux #(
    .N (4),
    .W (32)
) U_MUX (
    .sel      (sel_bin),
    .data     (mux_data),
    .data_out (mux_out),
    .vld      (mux_vld)
);
```

## 6. 限制
- `N` 不是 2 的幂时存在越界编码；`sel >= N` 输出 `data_out=0`、`vld=0`。
- 调用方必须检查 `vld`，不能直接用 `sel` 索引下游存储。

## 7. 验证状态
| 项 | 结果 |
|---|---|
| `quality_gate.py` | 0 error（PASSED） |
| 定向 TB | `tb/cbb_binmux_tb.sv` PASS（N=3/W=8：正常选择 0~2、`sel=3` 越界无选择；N=8/W=16：16 位数据 0/3/7 路选通） |
| SVA | `cbb_binmux.sva` 参数检查；需 Verilator 5.x（`--assert -DSVA_ON`） |
| 仿真器 | iverilog 11/12 均通过；SVA 需 Verilator 5.x |
| 未覆盖项 | 未覆盖 `N=1`（`sel` 位宽 1）与其他非 2 的幂 `N`；未做综合面积与时序评估 |
