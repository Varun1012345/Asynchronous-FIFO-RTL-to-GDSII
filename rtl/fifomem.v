module fifomem (
    input  wire       wclk,
    input  wire       wclken,
    input  wire [2:0] waddr,
    input  wire [2:0] raddr,
    input  wire [7:0] wdata,
    output wire [7:0] rdata
);

    reg [7:0] mem [7:0];

    always @(posedge wclk) begin
        if (wclken)
            mem[waddr] <= wdata;
    end

    assign rdata = mem[raddr];

endmodule
