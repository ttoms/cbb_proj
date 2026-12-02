`timescale 1ns/1ps

module cbb_shared_buffer_tb;

    localparam int DATA_W   = 8;
    localparam int CELL_NUM = 8;
    localparam int N        = 2;
    localparam int ADDR_W   = $clog2(CELL_NUM);

    logic                 clk       ;
    logic                 rst_n     ;
    logic                 wr_vld    ;
    logic                 wr_rdy    ;
    logic [ADDR_W -1:0]   wr_addr   ;
    logic [DATA_W -1:0]   wr_data   ;
    logic [N      -1:0]   rd_vld    ;
    logic [N      -1:0]   rd_rdy    ;
    logic [N*ADDR_W -1:0] rd_addr   ;
    logic [N*DATA_W -1:0] rd_data   ;

    logic [DATA_W-1:0] mem [CELL_NUM];
    int errors;

    cbb_shared_buffer #(
        .DATA_W   (DATA_W   ),
        .CELL_NUM (CELL_NUM ),
        .N        (N        )
    ) U_DUT (
        .clk        (clk        ),
        .rst_n      (rst_n      ),
        .wr_vld     (wr_vld     ),
        .wr_rdy     (wr_rdy     ),
        .wr_addr    (wr_addr    ),
        .wr_data    (wr_data    ),
        .rd_vld     (rd_vld     ),
        .rd_rdy     (rd_rdy     ),
        .rd_addr    (rd_addr    ),
        .rd_data    (rd_data    )
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task automatic err(input string msg);
        errors++;
        $display("[%m] FAIL: %s", msg);
    endtask

    task automatic write_cell(input int addr, input logic [DATA_W-1:0] data);
        @(negedge clk);
        wr_vld  = 1'b1;
        wr_addr = ADDR_W'(addr);
        wr_data = data;
        #1;
        if (wr_rdy !== 1'b1) err("wr_rdy should be 1");
        @(posedge clk);
        #1;
        wr_vld = 1'b0;
        mem[addr] = data;
    endtask

    task automatic read_check(
        input int port,
        input int addr,
        input logic [DATA_W-1:0] exp
    );
        @(negedge clk);
        rd_vld[port] = 1'b1;
        rd_addr[port*ADDR_W +: ADDR_W] = ADDR_W'(addr);
        #1;
        if (rd_rdy[port] !== 1'b1) err("rd_rdy should be 1");
        if (rd_data[port*DATA_W +: DATA_W] !== exp) begin
            err($sformatf("port%0d addr%0d data=%0h exp=%0h",
                port, addr, rd_data[port*DATA_W +: DATA_W], exp));
        end
        @(posedge clk);
        #1;
        rd_vld[port] = 1'b0;
    endtask

    initial begin
        rst_n   = 1'b0;
        wr_vld  = 1'b0;
        wr_addr = '0;
        wr_data = '0;
        rd_vld  = '0;
        rd_addr = '0;
        errors  = 0;

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        #1;
        if (rd_rdy !== {N{1'b1}}) err("reset: rd_rdy");

        for (int i = 0; i < CELL_NUM; i++) begin
            write_cell(i, DATA_W'(8'h80 + i));
        end
        for (int i = 0; i < CELL_NUM; i++) begin
            read_check(0, i, DATA_W'(8'h80 + i));
            read_check(1, CELL_NUM - 1 - i, DATA_W'(8'h80 + CELL_NUM - 1 - i));
        end

        // Same-cycle write and read at different addresses.
        @(negedge clk);
        wr_vld  = 1'b1;
        wr_addr = 3'd0;
        wr_data = 8'hA0;
        rd_vld  = 2'b01;
        rd_addr[0 +: ADDR_W] = 3'd1;
        #1;
        if (rd_data[0 +: DATA_W] !== mem[1]) begin
            err("parallel write/read different address");
        end
        @(posedge clk);
        #1;
        wr_vld = 1'b0;
        rd_vld = 2'b00;
        mem[0] = 8'hA0;

        // Same address: read-old-data, write-new-data at the edge.
        @(negedge clk);
        wr_vld  = 1'b1;
        wr_addr = 3'd2;
        wr_data = 8'hB2;
        rd_vld  = 2'b01;
        rd_addr[0 +: ADDR_W] = 3'd2;
        #1;
        if (rd_data[0 +: DATA_W] !== mem[2]) begin
            err("same-address read should return old data");
        end
        @(posedge clk);
        #1;
        wr_vld = 1'b0;
        rd_vld = 2'b00;
        mem[2] = 8'hB2;
        read_check(0, 2, 8'hB2);

        // Disabled read returns zero.
        @(negedge clk);
        rd_vld = 2'b00;
        #1;
        if (rd_data !== '0) err("disabled read should return zero");
        @(posedge clk);

        if (errors == 0) begin
            $display("[%m] PASS");
        end else begin
            $display("[%m] FAIL: %0d errors", errors);
        end
        $finish;
    end

endmodule
