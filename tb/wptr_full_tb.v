`timescale 1ns/1ps
module tb_wptr_full;
    reg wclk = 0, wrst_n = 0, winc = 0;
    reg  [2:0] wq2_rptr = 3'b000;
    wire       wfull;
    wire [1:0] waddr;
    wire [2:0] wptr;

    wptr_full #(.ASIZE(2)) dut (.wclk(wclk), .wrst_n(wrst_n), .winc(winc),
                                .wq2_rptr(wq2_rptr), .wfull(wfull),
                                .waddr(waddr), .wptr(wptr));

    always #5 wclk = ~wclk;

    initial begin
        #22 wrst_n = 1;
        @(negedge wclk) winc = 1;
        repeat (6) @(negedge wclk);     // try 6 writes, only 4 should be accepted
        winc = 0;
        @(negedge wclk) wq2_rptr = 3'b001;   // reader took one item (gray of 1 = 001)
        repeat (3) @(negedge wclk);
        $finish;
    end
endmodule