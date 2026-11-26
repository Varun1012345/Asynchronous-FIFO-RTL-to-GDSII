module rptr_empty (
    input  wire       rclk,
    input  wire       rrst_n,
    input  wire       rinc,
    input  wire [3:0] rq2_wptr,
    output reg        rempty,
    output wire [2:0] raddr,
    output reg  [3:0] rptr
);
    reg  [3:0] rbin;
    wire [3:0] rbin_next;
    wire [3:0] rgray_next;
    wire       rempty_val;

    assign raddr      = rbin[2:0];
    assign rbin_next = rbin + {{3{1'b0}}, (rinc & ~rempty)};
    assign rgray_next = rbin_next ^ (rbin_next >> 1);
    assign rempty_val = (rgray_next == rq2_wptr);

    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rbin   <= 4'b0000;
            rptr   <= 4'b0000;
            rempty <= 1'b1;
        end else begin
            rbin   <= rbin_next;
            rptr   <= rgray_next;
            rempty <= rempty_val;
        end
    end
endmodule
