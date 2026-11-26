module sync_2ff #(parameter N = 4) (
    input  wire         clk,
    input  wire         rst_n,
    input  wire [N-1:0] d_in,
    (* ASYNC_REG = "TRUE" *)output reg  [N-1:0] q_out
);
    (* ASYNC_REG = "TRUE" *)reg [N-1:0] q1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q1    <= 0;
            q_out <= 0;
        end else begin
            q1    <= d_in;
            q_out <= q1;
        end
    end
endmodule
