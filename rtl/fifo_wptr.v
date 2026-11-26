module wptr_full (
    input  wire       wclk,
    input  wire       wrst_n,
    input  wire       winc,
    input  wire [3:0] wq2_rptr,
    output reg        wfull,
    output wire [2:0] waddr,
    output reg  [3:0] wptr
);
    reg  [3:0] wbin;
    wire [3:0] wbin_next;
    wire [3:0] wgray_next;
    wire       wfull_val;

    assign waddr      = wbin[2:0];
    assign wbin_next = wbin + {{3{1'b0}}, (winc & ~wfull)};
    assign wgray_next = wbin_next ^ (wbin_next >> 1);
    assign wfull_val  = (wgray_next == { ~wq2_rptr[3], ~wq2_rptr[2], wq2_rptr[1:0] });

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wbin  <= 4'b0000;
            wptr  <= 4'b0000;
            wfull <= 1'b0;
        end else begin
            wbin  <= wbin_next;
            wptr  <= wgray_next;
            wfull <= wfull_val;
        end
    end
endmodule
