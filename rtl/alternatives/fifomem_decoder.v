
module fifomem (
    input  wire       wclk,
    input  wire       wclken,
    input  wire [2:0] waddr,
    input  wire [2:0] raddr,
    input  wire [7:0] wdata,
    output wire [7:0] rdata
);

    reg [7:0] mem [7:0];
    wire [7:0] word_en;

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : WRITE_DECODER
            assign word_en[i] = wclken && (waddr == i);

            always @(posedge wclk) begin
                if (word_en[i]) begin
                    mem[i] <= wdata;
                end
            end
        end
    endgenerate

    assign rdata = mem[raddr];

endmodule
