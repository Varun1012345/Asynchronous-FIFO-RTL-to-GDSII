`timescale 1ns/1ps
module tb_rptr_empty;
    reg rclk = 0, rrst_n = 0, rinc = 0;
    reg  [2:0] rq2_wptr = 3'b000;
    wire       rempty;
    wire [1:0] raddr;
    wire [2:0] rptr;

    rptr_empty #(.ASIZE(2)) dut (.rclk(rclk), .rrst_n(rrst_n), .rinc(rinc),
                                 .rq2_wptr(rq2_wptr), .rempty(rempty),
                                 .raddr(raddr), .rptr(rptr));

    always #5 rclk = ~rclk;

    initial begin
        #22 rrst_n = 1;
        repeat (2) @(negedge rclk);
        rq2_wptr = 3'b010;               // writer has written 3 items (gray of 3 = 010)
        @(negedge rclk) rinc = 1;
        repeat (6) @(negedge rclk);      // try 6 reads, only 3 should be accepted
        rinc = 0;
        repeat (3) @(negedge rclk);
        $finish;
    end
endmodule