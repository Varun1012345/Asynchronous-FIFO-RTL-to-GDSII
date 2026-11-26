module tb_bin2gray;
    reg  [2:0] bin;
    wire [2:0] gray;
    integer i;

    bin2gray #(.N(3)) dut (.bin(bin), .gray(gray));

    initial begin
        for (i = 0; i < 8; i = i + 1) begin
            bin = i;
            #10;
            $display("bin=%b  gray=%b", bin, gray);
        end
        $finish;
    end
endmodule