`timescale 1ns/1ps
module tb_async_fifo;
    reg wclk = 0, rclk = 0;
    reg wrst_n = 0, rrst_n = 0;
    reg winc = 0, rinc = 0;
    reg  [7:0] wdata = 0;
    wire [7:0] rdata;
    wire       wfull, rempty;
    integer    errors = 0;
    integer    i;

    async_fifo dut (
        .wclk(wclk), .wrst_n(wrst_n), .winc(winc), .wdata(wdata), .wfull(wfull),
        .rclk(rclk), .rrst_n(rrst_n), .rinc(rinc), .rdata(rdata), .rempty(rempty));

    always #5 wclk = ~wclk;    // 10 ns period
    always #7 rclk = ~rclk;    // 14 ns period, unrelated to wclk

    task write;
        input [7:0] d;
        begin
            @(negedge wclk); winc = 1; wdata = d;
            @(negedge wclk); winc = 0;
        end
    endtask

    task read_check;
        input [7:0] expected;
        begin
            @(negedge rclk);
            if (rempty) begin
                $display("FAIL: FIFO empty but expected %0d", expected);
                errors = errors + 1;
            end else begin
                if (rdata !== expected) begin
                    $display("FAIL: expected %0d, got %0d", expected, rdata);
                    errors = errors + 1;
                end
                rinc = 1;
                @(negedge rclk); rinc = 0;
            end
        end
    endtask

    task round;
        input [7:0] base;       // first value of this round
        begin
            // fill all 8 slots
            for (i = 0; i < 8; i = i + 1) write(base + i);
            if (!wfull) begin $display("FAIL: should be full"); errors = errors + 1; end

            write(8'd99);       // 9th write, must be ignored

            // wait for the write pointer to reach the read side
            repeat (4) @(negedge rclk);
            if (rempty) begin $display("FAIL: still empty"); errors = errors + 1; end

            // read all 8 back, in order
            for (i = 0; i < 8; i = i + 1) read_check(base + i);
            if (!rempty) begin $display("FAIL: should be empty"); errors = errors + 1; end

            // the ignored 99 must not appear, FIFO must stay empty
            repeat (6) @(negedge rclk);
            if (!rempty) begin $display("FAIL: blocked write was stored"); errors = errors + 1; end

            // full must clear once the read pointer reaches the write side
            repeat (4) @(negedge wclk);
            if (wfull) begin $display("FAIL: full did not clear"); errors = errors + 1; end
        end
    endtask

    initial begin
        $dumpfile("sim.vcd");
        $dumpvars(0, tb_async_fifo);

        #40 wrst_n = 1; rrst_n = 1;
        repeat (3) @(negedge wclk);

        if (!rempty || wfull) begin
            $display("FAIL: bad state after reset"); errors = errors + 1;
        end

        round(8'd10);     // round 1: values 10..17
        round(8'd100);    // round 2: values 100..107, tests pointer wrap-around

        if (errors == 0) $display("*** PASS ***");
        else             $display("*** %0d FAILURES ***", errors);
        $finish;
    end
endmodule