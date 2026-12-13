`timescale 1ns/1ps

module axi_concurrent_tb;

    parameter ADDR_WIDTH = 32;
    parameter DATA_WIDTH = 32;

    reg ACLK;
    reg ARESETn;

    reg [ADDR_WIDTH-1:0] S_AXI_AWADDR;
    reg S_AXI_AWVALID;
    wire S_AXI_AWREADY;

    reg [DATA_WIDTH-1:0] S_AXI_WDATA;
    reg [DATA_WIDTH/8-1:0] S_AXI_WSTRB;
    reg S_AXI_WVALID;
    wire S_AXI_WREADY;

    wire [1:0] S_AXI_BRESP;
    wire S_AXI_BVALID;
    reg S_AXI_BREADY;

    reg [ADDR_WIDTH-1:0] S_AXI_ARADDR;
    reg S_AXI_ARVALID;
    wire S_AXI_ARREADY;

    wire [DATA_WIDTH-1:0] S_AXI_RDATA;
    wire [1:0] S_AXI_RRESP;
    wire S_AXI_RVALID;
    reg S_AXI_RREADY;

    integer errors;

    axi4_lite_slave DUT (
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

    // Clock generation
    initial begin
        ACLK = 0;
        forever #5 ACLK = ~ACLK;
    end

    // Main verification
    initial begin

        errors = 0;

        ARESETn = 0;

        S_AXI_AWADDR = 0;
        S_AXI_AWVALID = 0;

        S_AXI_WDATA = 0;
        S_AXI_WSTRB = 0;
        S_AXI_WVALID = 0;

        S_AXI_BREADY = 0;

        S_AXI_ARADDR = 0;
        S_AXI_ARVALID = 0;

        S_AXI_RREADY = 0;

        $dumpfile("waveforms/axi_concurrent.vcd");
        $dumpvars(0, axi_concurrent_tb);

        $display("====================================");
        $display("AXI4-LITE CONCURRENT VERIFICATION");
        $display("====================================");

        // Reset
        repeat (3) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1;

        repeat (2) @(posedge ACLK);

        // TEST 1: Simultaneous read and write
        $display("\nTEST 1: SIMULTANEOUS READ AND WRITE");

        @(negedge ACLK);

        S_AXI_AWADDR = 32'h00000004;
        S_AXI_AWVALID = 1;

        S_AXI_WDATA = 32'h12345678;
        S_AXI_WSTRB = 4'b1111;
        S_AXI_WVALID = 1;

        S_AXI_ARADDR = 32'h00000008;
        S_AXI_ARVALID = 1;

        fork
            begin
                wait (S_AXI_AWREADY);
                @(posedge ACLK);
                @(negedge ACLK);
                S_AXI_AWVALID = 0;
            end

            begin
                wait (S_AXI_WREADY);
                @(posedge ACLK);
                @(negedge ACLK);
                S_AXI_WVALID = 0;
            end

            begin
                wait (S_AXI_ARREADY);
                @(posedge ACLK);
                @(negedge ACLK);
                S_AXI_ARVALID = 0;
            end
        join

        // Accept write response
        wait (S_AXI_BVALID);
        if (S_AXI_BRESP !== 2'b00) begin
            $display("FAIL: Write response incorrect");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Concurrent write response");
        end

        // Accept read response
        wait (S_AXI_RVALID);
        if (S_AXI_RRESP !== 2'b00) begin
            $display("FAIL: Read response incorrect");
            errors = errors + 1;
        end
        else if (S_AXI_RDATA !== 32'h00000000) begin
            $display("FAIL: Unexpected read data = %h", S_AXI_RDATA);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Concurrent read response");
        end

        @(negedge ACLK);
        S_AXI_BREADY = 1;
        S_AXI_RREADY = 1;

        @(posedge ACLK);
        @(negedge ACLK);

        S_AXI_BREADY = 0;
        S_AXI_RREADY = 0;

        // TEST 2: Verify written register
        $display("\nTEST 2: VERIFY CONCURRENT WRITE");

        @(negedge ACLK);
        S_AXI_ARADDR = 32'h00000004;
        S_AXI_ARVALID = 1;

        wait (S_AXI_ARREADY);
        @(posedge ACLK);
        @(negedge ACLK);
        S_AXI_ARVALID = 0;

        wait (S_AXI_RVALID);

        if (S_AXI_RDATA !== 32'h12345678) begin
            $display("FAIL: Expected 12345678, got %h",
                     S_AXI_RDATA);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Written register contains correct data");
        end

        @(negedge ACLK);
        S_AXI_RREADY = 1;

        @(posedge ACLK);
        @(negedge ACLK);
        S_AXI_RREADY = 0;

        // TEST 3: Consecutive writes
        $display("\nTEST 3: CONSECUTIVE WRITE TRANSACTIONS");

        // First write
        @(negedge ACLK);
        S_AXI_AWADDR = 32'h0000000C;
        S_AXI_AWVALID = 1;
        S_AXI_WDATA = 32'hAABBCCDD;
        S_AXI_WSTRB = 4'b1111;
        S_AXI_WVALID = 1;

        wait (S_AXI_AWREADY && S_AXI_WREADY);
        @(posedge ACLK);
        @(negedge ACLK);

        S_AXI_AWVALID = 0;
        S_AXI_WVALID = 0;

        wait (S_AXI_BVALID);

        @(negedge ACLK);
        S_AXI_BREADY = 1;
        @(posedge ACLK);
        @(negedge ACLK);
        S_AXI_BREADY = 0;

        // Second write
        S_AXI_AWADDR = 32'h00000010;
        S_AXI_AWVALID = 1;
        S_AXI_WDATA = 32'hDEADBEEF;
        S_AXI_WSTRB = 4'b1111;
        S_AXI_WVALID = 1;

        wait (S_AXI_AWREADY && S_AXI_WREADY);
        @(posedge ACLK);
        @(negedge ACLK);

        S_AXI_AWVALID = 0;
        S_AXI_WVALID = 0;

        wait (S_AXI_BVALID);

        if (S_AXI_BRESP !== 2'b00) begin
            $display("FAIL: Second write response incorrect");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Consecutive writes completed");
        end

        @(negedge ACLK);
        S_AXI_BREADY = 1;
        @(posedge ACLK);
        @(negedge ACLK);
        S_AXI_BREADY = 0;

        // Final result
        $display("\n====================================");

        if (errors == 0)
            $display("ALL CONCURRENT TESTS PASSED");
        else
            $display("CONCURRENT TESTS FAILED: %0d errors", errors);

        $display("====================================");

        $finish;
    end

    // Global timeout
    initial begin
        #10000;
        $fatal(1, "GLOBAL TESTBENCH TIMEOUT");
    end

endmodule
