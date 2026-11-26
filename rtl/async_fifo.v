module async_fifo (
    // write side
    input  wire       wclk,
    input  wire       wrst_n,
    input  wire       winc,
    input  wire [7:0] wdata,
    output wire       wfull,
    // read side
    input  wire       rclk,
    input  wire       rrst_n,
    input  wire       rinc,
    output wire [7:0] rdata,
    output wire       rempty
);
    wire [2:0] waddr, raddr;
    wire [3:0] wptr, rptr;           // gray pointers
    wire [3:0] wq2_rptr, rq2_wptr;   // gray pointers after the synchronizers

    // read pointer -> write clock domain
    sync_2ff #(.N(4)) sync_r2w (
        .clk(wclk), .rst_n(wrst_n), .d_in(rptr), .q_out(wq2_rptr));

    // write pointer -> read clock domain
    sync_2ff #(.N(4)) sync_w2r (
        .clk(rclk), .rst_n(rrst_n), .d_in(wptr), .q_out(rq2_wptr));

    fifomem u_mem (
        .wclk(wclk), .wclken(winc & ~wfull),
        .waddr(waddr), .raddr(raddr), .wdata(wdata), .rdata(rdata));

    wptr_full u_wptr_full (
        .wclk(wclk), .wrst_n(wrst_n), .winc(winc),
        .wq2_rptr(wq2_rptr), .wfull(wfull), .waddr(waddr), .wptr(wptr));

    rptr_empty u_rptr_empty (
        .rclk(rclk), .rrst_n(rrst_n), .rinc(rinc),
        .rq2_wptr(rq2_wptr), .rempty(rempty), .raddr(raddr), .rptr(rptr));
endmodule
