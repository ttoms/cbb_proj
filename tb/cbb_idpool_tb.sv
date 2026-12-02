`timescale 1ns/1ps

module cbb_idpool_tb;

    localparam int ID_NUM = 16;
    localparam int N_FREE = 2;
    localparam int ID_W   = $clog2(ID_NUM);
    localparam int CNT_W  = $clog2(ID_NUM + 1);

    logic                   clk         ;
    logic                   rst_n       ;
    logic                   alloc_req   ;
    logic                   alloc_rdy   ;
    logic [ID_W    -1:0]    alloc_id    ;
    logic [N_FREE  -1:0]    free_req    ;
    logic [N_FREE*ID_W -1:0] free_id    ;
    logic [N_FREE  -1:0]    free_err    ;
    logic                   empty       ;
    logic                   full        ;
    logic [CNT_W   -1:0]    count       ;

    logic [ID_NUM-1:0]  exp_free    ;
    int                 exp_count   ;
    int                 errors      ;

    cbb_idpool #(
        .ID_NUM (ID_NUM ),
        .N_FREE (N_FREE )
    ) U_DUT (
        .clk        (clk        ),
        .rst_n      (rst_n      ),
        .alloc_req  (alloc_req  ),
        .alloc_rdy  (alloc_rdy  ),
        .alloc_id   (alloc_id   ),
        .free_req   (free_req   ),
        .free_id    (free_id    ),
        .free_err   (free_err   ),
        .empty      (empty      ),
        .full       (full       ),
        .count      (count      )
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task automatic err(input string msg);
        errors++;
        $display("[%m] FAIL: %s", msg);
    endtask

    function automatic int lowest_free(input logic [ID_NUM-1:0] v);
        for (int i = 0; i < ID_NUM; i++) begin
            if (v[i]) begin
                return i;
            end
        end
        return -1;
    endfunction

    task automatic check_comb(input string tag);
        logic [ID_NUM-1:0] eff;
        logic [N_FREE-1:0] exp_err;
        int                 exp_id;
        logic               exp_rdy;
        logic               exp_empty;
        logic               exp_full;

        exp_err = '0;
        exp_err[0] = free_req[0] && exp_free[free_id[0*ID_W +: ID_W]];
        exp_err[1] = free_req[1] && exp_free[free_id[1*ID_W +: ID_W]];

        eff = exp_free;
        if (free_req[0] && !exp_err[0]) eff[free_id[0*ID_W +: ID_W]] = 1'b1;
        if (free_req[1] && !exp_err[1]) eff[free_id[1*ID_W +: ID_W]] = 1'b1;
        exp_rdy   = |eff;
        exp_id    = lowest_free(eff);
        exp_empty = ~exp_rdy;
        exp_full  = (exp_count == ID_NUM);

        if (free_err !== exp_err) begin
            err($sformatf("%s: free_err=%0b exp=%0b", tag, free_err, exp_err));
        end
        if (alloc_rdy !== exp_rdy) begin
            err($sformatf("%s: alloc_rdy=%0b exp=%0b", tag, alloc_rdy, exp_rdy));
        end
        if (exp_rdy && (alloc_id !== ID_W'(exp_id))) begin
            err($sformatf("%s: alloc_id=%0d exp=%0d", tag, alloc_id, exp_id));
        end
        if (empty !== exp_empty) begin
            err($sformatf("%s: empty=%0b exp=%0b", tag, empty, exp_empty));
        end
        if (full !== exp_full) begin
            err($sformatf("%s: full=%0b exp=%0b", tag, full, exp_full));
        end
    endtask

    task automatic cycle(
        input logic           do_alloc,
        input logic           do_free0,
        input logic [ID_W-1:0] fid0,
        input logic           do_free1,
        input logic [ID_W-1:0] fid1
    );
        logic [ID_NUM-1:0] eff;
        logic [N_FREE-1:0] exp_err;
        int                 aid;
        logic               aen;
        int                 free_n;

        @(negedge clk);
        alloc_req  = do_alloc;
        free_req[0] = do_free0;
        free_req[1] = do_free1;
        free_id[0*ID_W +: ID_W] = fid0;
        free_id[1*ID_W +: ID_W] = fid1;
        #1;
        check_comb("pre");

        exp_err[0] = do_free0 && exp_free[fid0];
        exp_err[1] = do_free1 && exp_free[fid1];
        eff = exp_free;
        if (do_free0 && !exp_err[0]) eff[fid0] = 1'b1;
        if (do_free1 && !exp_err[1]) eff[fid1] = 1'b1;
        aid = lowest_free(eff);
        aen = do_alloc && (aid >= 0);
        free_n = 0;
        for (int i = 0; i < ID_NUM; i++) begin
            if (eff[i] && !exp_free[i]) free_n++;
        end

        @(posedge clk);
        if (do_free0 && !exp_err[0]) exp_free[fid0] = 1'b1;
        if (do_free1 && !exp_err[1]) exp_free[fid1] = 1'b1;
        if (aen) exp_free[aid] = 1'b0;
        exp_count = exp_count + (aen ? 1 : 0) - free_n;

        #1;
        if (count !== CNT_W'(exp_count)) begin
            err($sformatf("post: count=%0d exp=%0d", count, exp_count));
        end
        if (full !== (exp_count == ID_NUM)) begin
            err($sformatf("post: full=%0b exp=%0b", full, exp_count == ID_NUM));
        end
    endtask

    task automatic cycle1(
        input logic do_alloc,
        input logic do_free,
        input logic [ID_W-1:0] fid
    );
        cycle(do_alloc, do_free, fid, 1'b0, '0);
    endtask

    initial begin
        rst_n     = 1'b0;
        alloc_req = 1'b0;
        free_req  = '0;
        free_id   = '0;
        exp_free  = '1;
        exp_count = 0;
        errors    = 0;

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        #1;
        if (alloc_rdy !== 1'b1) err("reset: alloc_rdy");
        if (alloc_id !== '0)    err("reset: alloc_id");
        if (count !== '0)       err("reset: count");
        if (empty !== 1'b0)     err("reset: empty");
        if (full !== 1'b0)      err("reset: full");

        for (int i = 0; i < ID_NUM; i++) begin
            cycle1(1'b1, 1'b0, '0);
        end
        if (alloc_rdy !== 1'b0) err("full: alloc_rdy");
        if (empty !== 1'b1)     err("full: empty");
        if (full !== 1'b1)      err("full: full");

        // Same-cycle free + alloc reuses the released ID.
        cycle1(1'b1, 1'b1, ID_W'(7));
        if (count !== CNT_W'(ID_NUM)) err("reuse: count");

        // Free 7, then allocate it back.
        cycle1(1'b0, 1'b1, ID_W'(7));
        if (count !== CNT_W'(15)) err("free7: count");
        cycle1(1'b1, 1'b0, '0);
        if (count !== CNT_W'(ID_NUM)) err("alloc7: count");

        // Two free ports, different IDs, same cycle.
        cycle(1'b0, 1'b1, ID_W'(3), 1'b1, ID_W'(9));
        if (count !== CNT_W'(14)) err("two free: count");
        cycle1(1'b1, 1'b0, '0);
        cycle1(1'b1, 1'b0, '0);
        if (count !== CNT_W'(ID_NUM)) err("two free alloc: count");

        // Two free ports on the same ID: only one free takes effect.
        cycle(1'b0, 1'b1, ID_W'(4), 1'b1, ID_W'(4));
        if (count !== CNT_W'(15)) err("dup free: count");
        cycle1(1'b1, 1'b0, '0);
        if (count !== CNT_W'(ID_NUM)) err("dup free alloc: count");

        // Two frees + one alloc: alloc picks the lowest freed ID.
        cycle(1'b1, 1'b1, ID_W'(3), 1'b1, ID_W'(9));
        if (alloc_id !== ID_W'(3)) err("free+alloc: alloc_id");
        if (count !== CNT_W'(15)) err("free+alloc: count");
        cycle1(1'b1, 1'b0, '0);
        if (count !== CNT_W'(ID_NUM)) err("free+alloc second: count");

        // One invalid free must not block the other port.
        cycle1(1'b0, 1'b1, ID_W'(5));          // 5 is free now
        cycle(1'b0, 1'b1, ID_W'(5), 1'b1, ID_W'(6));
        if (count !== CNT_W'(14)) err("invalid+valid: count");
        cycle1(1'b1, 1'b0, '0);
        cycle1(1'b1, 1'b0, '0);
        if (count !== CNT_W'(ID_NUM)) err("invalid+valid alloc: count");

        // Drain all allocated IDs.
        for (int i = 0; i < ID_NUM; i++) begin
            if (!exp_free[i]) begin
                cycle1(1'b0, 1'b1, ID_W'(i));
            end
        end
        if (count !== '0)   err("drain: count");
        if (empty !== 1'b0) err("drain: empty");
        if (full !== 1'b0)  err("drain: full");
        if (alloc_id !== '0) err("drain: alloc_id");

        if (errors == 0) begin
            $display("[%m] PASS");
        end else begin
            $display("[%m] FAIL: %0d errors", errors);
        end
        $finish;
    end

endmodule
