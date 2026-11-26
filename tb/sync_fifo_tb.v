`timescale 1ns/1ps
module tb_sync_fifo;
    reg clk = 0, rst = 1, wr_en = 0, rd_en = 0;
    reg [7:0] wdata = 0;
    wire [7:0] rdata;
    wire full, empty;
    integer errors = 0;

    sync_fifo dut (.clk(clk), .rst(rst), .wr_en(wr_en), .rd_en(rd_en),
                   .wdata(wdata), .rdata(rdata), .full(full), .empty(empty));

    always #5 clk = ~clk;

    task write(input [7:0] d);
        begin
            @(negedge clk); wr_en = 1; wdata = d;
            @(negedge clk); wr_en = 0;
        end
    endtask

    task read;
        begin
            @(negedge clk); rd_en = 1;
            @(negedge clk); rd_en = 0;
        end
    endtask

    task check(input [7:0] expected);
        begin
            if (rdata !== expected) begin
                $display("FAIL: expected %h, got %h", expected, rdata);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("sim.vcd");
        $dumpvars(0, tb_sync_fifo);
        repeat (2) @(negedge clk);
        rst = 0;

        // fill the FIFO
        write(8'hA1); write(8'hA2); write(8'hA3); write(8'hA4);
        if (!full) begin $display("FAIL: should be full"); errors = errors + 1; end

        // read back, order must be A1..A4
        read; check(8'hA1);
        read; check(8'hA2);
        read; check(8'hA3);
        read; check(8'hA4);
        if (!empty) begin $display("FAIL: should be empty"); errors = errors + 1; end

        // your question 1: read and write together while full
        write(8'hB1); write(8'hB2); write(8'hB3); write(8'hB4);
        @(negedge clk); wr_en = 1; rd_en = 1; wdata = 8'hFF;
        @(negedge clk); wr_en = 0; rd_en = 0;
        check(8'hB1);
        if (full) begin $display("FAIL: read should have freed a slot"); errors = errors + 1; end

        if (errors == 0) $display("*** PASS ***");
        else             $display("*** %0d FAILURES ***", errors);
        $finish;
    end
endmodule