`timescale 1ns/1ps
module tb_fifomem;
    reg        wclk = 0;
    reg        wclken = 0;
    reg  [2:0] waddr = 0;
    reg  [2:0] raddr = 0;
    reg  [7:0] wdata = 0;
    wire [7:0] rdata;

    // TODO 1: create an instance of fifomem called dut,
    //         connect every port to the signal with the same name
    fifomem dut ( .wclk(wclk),
    .wclken(wclken),
    .waddr(waddr),
    .raddr(raddr),
    .wdata(wdata),
    .rdata(rdata)
     );

    // TODO 2: clock, toggles every 5 ns
    always #5 wclk = ~wclk;

    initial begin
        $dumpfile("sim.vcd");
        $dumpvars(0, tb_fifomem);

        // write A1 into slot 0
        @(negedge wclk);
        wclken = 1; waddr = 0; wdata = 8'd10;

        // TODO 3: write B2 into slot 1 and C3 into slot 2 (same pattern, wait one clock each)
        @(negedge wclk);
        waddr = 1; wdata = 8'd20;
        @(negedge wclk);
        waddr = 2; wdata = 8'd30;
        // stop writing
        @(negedge wclk);
        wclken = 0;

        // TODO 4: change wdata to 8'hFF while wclken is 0, wait one clock
        //         (this must NOT change anything in memory)
        wdata = 8'd99;
        @(negedge wclk);
        
        // read back
        raddr = 0; #1;
        if (rdata !== 8'd10) $display("FAIL: slot 0 = %0d, expected 10", rdata);
        else                 $display("OK: slot 0");

        // TODO 5: same check for slots 1 and 2
        raddr = 1; #1;
        if (rdata !== 8'd20) $display("FAIL: slot 1 = %0d, expected 20", rdata);
        else                 $display("OK: slot 1");

        raddr = 2; #1;
        if (rdata !== 8'd30) $display("FAIL: slot 2 = %0d, expected 30", rdata);
        else                 $display("OK: slot 2");
        $finish;
    end
endmodule