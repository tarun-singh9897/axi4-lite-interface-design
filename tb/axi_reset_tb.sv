`timescale 1ns/1ps

module axi_reset_tb;

    reg ACLK;
    reg ARESETn;

    reg [31:0] S_AXI_AWADDR;
    reg S_AXI_AWVALID;
    wire S_AXI_AWREADY;

    reg [31:0] S_AXI_WDATA;
    reg [3:0] S_AXI_WSTRB;
    reg S_AXI_WVALID;
    wire S_AXI_WREADY;

    wire [1:0] S_AXI_BRESP;
    wire S_AXI_BVALID;
    reg S_AXI_BREADY;

    reg [31:0] S_AXI_ARADDR;
    reg S_AXI_ARVALID;
    wire S_AXI_ARREADY;

    wire [31:0] S_AXI_RDATA;
    wire [1:0] S_AXI_RRESP;
    wire S_AXI_RVALID;
    reg S_AXI_RREADY;

    axi4_lite_slave dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .S_AXI_AWADDR(S_AXI_AWADDR),
        .S_AXI_AWVALID(S_AXI_AWVALID),
        .S_AXI_AWREADY(S_AXI_AWREADY),

        .S_AXI_WDATA(S_AXI_WDATA),
        .S_AXI_WSTRB(S_AXI_WSTRB),
        .S_AXI_WVALID(S_AXI_WVALID),
        .S_AXI_WREADY(S_AXI_WREADY),

        .S_AXI_BRESP(S_AXI_BRESP),
        .S_AXI_BVALID(S_AXI_BVALID),
        .S_AXI_BREADY(S_AXI_BREADY),

        .S_AXI_ARADDR(S_AXI_ARADDR),
        .S_AXI_ARVALID(S_AXI_ARVALID),
        .S_AXI_ARREADY(S_AXI_ARREADY),

        .S_AXI_RDATA(S_AXI_RDATA),
        .S_AXI_RRESP(S_AXI_RRESP),
        .S_AXI_RVALID(S_AXI_RVALID),
        .S_AXI_RREADY(S_AXI_RREADY)
    );

    always #5 ACLK = ~ACLK;

    task apply_reset;
    begin
        @(negedge ACLK);
        ARESETn = 0;

        repeat (2) @(posedge ACLK);
        #1;

        if (S_AXI_BVALID !== 0 || S_AXI_RVALID !== 0)
            $fatal(1, "FAIL: Response VALID not cleared by reset");

        @(negedge ACLK);
        ARESETn = 1;

        @(posedge ACLK);
        #1;

        if (S_AXI_AWREADY !== 1 ||
            S_AXI_WREADY !== 1 ||
            S_AXI_ARREADY !== 1)
            $fatal(1, "FAIL: READY signals not restored after reset");
    end
    endtask

    initial begin

        ACLK = 0;
        ARESETn = 0;

        S_AXI_AWADDR = 0;
        S_AXI_AWVALID = 0;

        S_AXI_WDATA = 0;
        S_AXI_WSTRB = 4'b1111;
        S_AXI_WVALID = 0;

        S_AXI_BREADY = 0;

        S_AXI_ARADDR = 0;
        S_AXI_ARVALID = 0;

        S_AXI_RREADY = 0;

        $dumpfile("waveforms/axi_reset.vcd");
        $dumpvars(0, axi_reset_tb);

        $display("----------------------------------");
        $display("AXI4-LITE RESET VERIFICATION");
        $display("----------------------------------");

        // Initial reset
        repeat (3) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1;

        @(posedge ACLK);
        #1;

        $display("TEST 1: RESET WHILE IDLE");

        if (S_AXI_AWREADY !== 1 ||
            S_AXI_WREADY !== 1 ||
            S_AXI_ARREADY !== 1)
            $fatal(1, "FAIL: Idle READY signals incorrect");

        if (S_AXI_BVALID !== 0 || S_AXI_RVALID !== 0)
            $fatal(1, "FAIL: Unexpected response VALID");

        $display("PASS: Idle reset behavior");


        // Test 2: Reset after accepting AW only
        $display("TEST 2: RESET AFTER ADDRESS ACCEPTANCE");

        @(negedge ACLK);
        S_AXI_AWADDR = 32'h00000004;
        S_AXI_AWVALID = 1;

        @(posedge ACLK);
        #1;

        if (S_AXI_AWREADY !== 0)
            $fatal(1, "FAIL: Address was not captured");

        @(negedge ACLK);
        S_AXI_AWVALID = 0;

        apply_reset();

        if (S_AXI_BVALID !== 0)
            $fatal(1, "FAIL: Unexpected write response");

        $display("PASS: Partial write transaction cleared");


        // Test 3: Reset while B response is pending
        $display("TEST 3: RESET DURING WRITE RESPONSE");

        @(negedge ACLK);
        S_AXI_AWADDR = 32'h00000008;
        S_AXI_AWVALID = 1;
        S_AXI_WDATA = 32'h12345678;
        S_AXI_WSTRB = 4'b1111;
        S_AXI_WVALID = 1;

        @(posedge ACLK);
        #1;

        @(negedge ACLK);
        S_AXI_AWVALID = 0;
        S_AXI_WVALID = 0;

        wait (S_AXI_BVALID === 1);

        $display("Write response became pending");

        apply_reset();

        if (S_AXI_BVALID !== 0)
            $fatal(1, "FAIL: BVALID not cleared");

        $display("PASS: Pending write response cleared");


        // Test 4: Reset while R response is pending
        $display("TEST 4: RESET DURING READ RESPONSE");

        @(negedge ACLK);
        S_AXI_ARADDR = 32'h00000008;
        S_AXI_ARVALID = 1;

        @(posedge ACLK);
        #1;

        @(negedge ACLK);
        S_AXI_ARVALID = 0;

        wait (S_AXI_RVALID === 1);

        $display("Read response became pending");

        apply_reset();

        if (S_AXI_RVALID !== 0)
            $fatal(1, "FAIL: RVALID not cleared");

        $display("PASS: Pending read response cleared");


        $display("----------------------------------");
        $display("ALL RESET TESTS PASSED");
        $display("----------------------------------");

        #20;
        $finish;

    end

endmodule
