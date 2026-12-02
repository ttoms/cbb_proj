`timescale 1ns/1ps

module cbb_link_list_tb;

    localparam int ID_NUM  = 16;
    localparam int QID_NUM = 4;
    localparam int N       = 2;
    localparam int ID_W    = $clog2(ID_NUM);
    localparam int QID_W   = $clog2(QID_NUM);
    localparam int DST_W   = 4;

    logic                   clk         ;
    logic                   rst_n       ;
    logic                   push_vld    ;
    logic [QID_W   -1:0]    push_qid    ;
    logic [ID_W    -1:0]    push_id     ;
    logic [DST_W   -1:0]    push_dst    ;
    logic                   push_rdy    ;
    logic [N       -1:0]    pop_vld     ;
    logic [N*QID_W -1:0]    pop_qid     ;
    logic [N*ID_W  -1:0]    pop_id      ;
    logic [N       -1:0]    pop_rdy     ;
    logic [QID_NUM*ID_W  -1:0] head_id ;
    logic [QID_NUM*DST_W -1:0] head_dst;
    logic [QID_NUM -1:0]    empty       ;
    logic [QID_NUM -1:0]    full        ;

    int qdata [QID_NUM][ID_NUM];
    int ddata [QID_NUM][ID_NUM];
    int qlen  [QID_NUM];
    int errors;

    cbb_link_list #(
        .ID_NUM  (ID_NUM  ),
        .QID_NUM (QID_NUM ),
        .N       (N       ),
        .ID_W    (ID_W    ),
        .QID_W   (QID_W   ),
        .DST_W   (DST_W   )
    ) U_DUT (
        .clk        (clk        ),
        .rst_n      (rst_n      ),
        .push_vld   (push_vld   ),
        .push_qid   (push_qid   ),
        .push_id    (push_id    ),
        .push_dst   (push_dst   ),
        .push_rdy   (push_rdy   ),
        .pop_vld    (pop_vld    ),
        .pop_qid    (pop_qid    ),
        .pop_id     (pop_id     ),
        .pop_rdy    (pop_rdy    ),
        .head_id    (head_id    ),
        .head_dst   (head_dst   ),
        .empty      (empty      ),
        .full       (full       )
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task automatic err(input string msg);
        errors++;
        $display("[%m] FAIL: %s", msg);
    endtask

    function automatic int qhead(input int q);
        return qdata[q][0];
    endfunction

    task automatic model_push(input int q, input int id, input int dst);
        qdata[q][qlen[q]] = id;
        ddata[q][qlen[q]] = dst;
        qlen[q]++;
    endtask

    task automatic model_pop(input int q);
        for (int i = 1; i < qlen[q]; i++) begin
            qdata[q][i-1] = qdata[q][i];
            ddata[q][i-1] = ddata[q][i];
        end
        if (qlen[q] > 0) qlen[q]--;
    endtask

    task automatic check_heads(input string tag);
        for (int q = 0; q < QID_NUM; q++) begin
            if (qlen[q] == 0) begin
                if (empty[q] !== 1'b1) begin
                    err($sformatf("%s: q%0d empty", tag, q));
                end
                if (head_dst[q*DST_W +: DST_W] !== '0) begin
                    err($sformatf("%s: q%0d empty head_dst", tag, q));
                end
            end else begin
                if (empty[q] !== 1'b0) begin
                    err($sformatf("%s: q%0d not empty", tag, q));
                end
                if (head_id[q*ID_W +: ID_W] !== ID_W'(qdata[q][0])) begin
                    err($sformatf("%s: q%0d head_id=%0d exp=%0d",
                        tag, q, head_id[q*ID_W +: ID_W], qdata[q][0]));
                end
                if (head_dst[q*DST_W +: DST_W] !== DST_W'(ddata[q][0])) begin
                    err($sformatf("%s: q%0d head_dst=%0d exp=%0d",
                        tag, q, head_dst[q*DST_W +: DST_W], ddata[q][0]));
                end
            end
            if (full[q] !== 1'b0) begin
                err($sformatf("%s: q%0d full", tag, q));
            end
        end
    endtask

    task automatic push(input int q, input int id, input int dst);
        @(negedge clk);
        push_vld = 1'b1;
        push_qid = QID_W'(q);
        push_id  = ID_W'(id);
        push_dst = DST_W'(dst);
        #1;
        if (push_rdy !== 1'b1) err("push_rdy should be 1");
        @(posedge clk);
        model_push(q, id, dst);
        #1;
        push_vld = 1'b0;
        check_heads("after push");
    endtask

    task automatic pop(input int port, input int q, input int exp_id);
        @(negedge clk);
        pop_vld[port] = 1'b1;
        pop_qid[port*QID_W +: QID_W] = QID_W'(q);
        #1;
        if (pop_rdy[port] !== 1'b1) err("pop_rdy should be 1");
        if (pop_id[port*ID_W +: ID_W] !== ID_W'(exp_id)) begin
            err($sformatf("port%0d pop_id=%0d exp=%0d",
                port, pop_id[port*ID_W +: ID_W], exp_id));
        end
        @(posedge clk);
        model_pop(q);
        #1;
        pop_vld[port] = 1'b0;
        check_heads("after pop");
    endtask

    task automatic push_pop_same(input int q, input int id, input int dst);
        @(negedge clk);
        push_vld = 1'b1;
        push_qid = QID_W'(q);
        push_id  = ID_W'(id);
        push_dst = DST_W'(dst);
        pop_vld[0] = 1'b1;
        pop_qid[0*QID_W +: QID_W] = QID_W'(q);
        #1;
        if (!pop_rdy[0]) err("same push/pop: pop_rdy");
        @(posedge clk);
        model_pop(q);
        model_push(q, id, dst);
        #1;
        push_vld = 1'b0;
        pop_vld[0] = 1'b0;
        check_heads("after same push/pop");
    endtask

    initial begin
        rst_n    = 1'b0;
        push_vld = 1'b0;
        push_qid = '0;
        push_id  = '0;
        push_dst = '0;
        pop_vld  = '0;
        pop_qid  = '0;
        errors   = 0;
        for (int q = 0; q < QID_NUM; q++) begin
            qlen[q] = 0;
        end

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        #1;
        check_heads("reset");

        // Single-node queues.
        push(0, 4'h1, 4'hA);
        push(1, 4'h2, 4'hB);
        push(2, 4'h3, 4'hC);
        push(3, 4'h4, 4'hD);

        // Multi-node queue and head stability.
        push(0, 4'h5, 4'hE);
        push(0, 4'h6, 4'hF);
        if (head_id[0*ID_W +: ID_W] !== 4'h1) err("q0 head changed");

        // Pop advances; drain q1.
        pop(0, 0, 4'h1);
        pop(0, 1, 4'h2);
        pop(1, 2, 4'h3);
        pop(1, 3, 4'h4);

        // Same queue push+pop with one node: replace.
        push(1, 4'h7, 4'h1);
        push_pop_same(1, 4'h8, 4'h2);
        if (head_id[1*ID_W +: ID_W] !== 4'h8) err("same push/pop head");

        // Same queue push+pop with multiple nodes: advance and append.
        push_pop_same(0, 4'h9, 4'h3);
        if (head_id[0*ID_W +: ID_W] !== 4'h6) err("multi push/pop head");

        // Two pop ports on different queues in the same cycle.
        push(2, 4'hA, 4'h4);
        push(3, 4'hB, 4'h5);
        @(negedge clk);
        pop_vld = 2'b11;
        pop_qid[0*QID_W +: QID_W] = QID_W'(2);
        pop_qid[1*QID_W +: QID_W] = QID_W'(3);
        #1;
        if (pop_id[0*ID_W +: ID_W] !== 4'hA) err("two pop: port0 id");
        if (pop_id[1*ID_W +: ID_W] !== 4'hB) err("two pop: port1 id");
        @(posedge clk);
        model_pop(2);
        model_pop(3);
        #1;
        pop_vld = 2'b00;
        check_heads("after two pop");

        // Empty-queue pop_rdy; keep pop_vld low (no illegal pop request).
        @(negedge clk);
        pop_vld = 2'b00;
        pop_qid[0*QID_W +: QID_W] = QID_W'(3);
        #1;
        if (pop_rdy[0] !== 1'b0) err("empty pop_rdy should be 0");
        @(posedge clk);

        if (errors == 0) begin
            $display("[%m] PASS");
        end else begin
            $display("[%m] FAIL: %0d errors", errors);
        end
        $finish;
    end

endmodule
