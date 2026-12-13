`timescale 1ns/1ps

module axi_invalid_addr_tb;

    reg ACLK;
    reg ARESETn;

    reg [31:0] AWADDR;
    reg AWVALID;
    wire AWREADY;

    reg [31:0] WDATA;
    reg [3:0] WSTRB;
    reg WVALID;
    wire WREADY;

    wire [1:0] BRESP;
    wire BVALID;
    reg BREADY;

    reg [31:0] ARADDR;
    reg ARVALID;
    wire ARREADY;

    wire [31:0] RDATA;
    wire [1:0] RRESP;
    wire RVALID;
    reg RREADY;

    integer errors;

    axi4_lite_slave dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .S_AXI_AWADDR(AWADDR),
        .S_AXI_AWVALID(AWVALID),
        .S_AXI_AWREADY(AWREADY),

        .S_AXI_WDATA(WDATA),
        .S_AXI_WSTRB(WSTRB),
        .S_AXI_WVALID(WVALID),
        .S_AXI_WREADY(WREADY),

        .S_AXI_BRESP(BRESP),
        .S_AXI_BVALID(BVALID),
        .S_AXI_BREADY(BREADY),

        .S_AXI_ARADDR(ARADDR),
        .S_AXI_ARVALID(ARVALID),
        .S_AXI_ARREADY(ARREADY),

        .S_AXI_RDATA(RDATA),
        .S_AXI_RRESP(RRESP),
        .S_AXI_RVALID(RVALID),
        .S_AXI_RREADY(RREADY)
    );

    always #5 ACLK = ~ACLK;

    task write_transaction;
        input [31:0] address;
        input [31:0] data;
        input [1:0] expected_response;

        begin
            @(negedge ACLK);
            AWADDR = address;
            AWVALID = 1'b1;
            WDATA = data;
            WSTRB = 4'b1111;
            WVALID = 1'b1;

            wait (AWREADY && WREADY);
            @(posedge ACLK);

            @(negedge ACLK);
            AWVALID = 1'b0;
            WVALID = 1'b0;

            wait (BVALID);
            #1;

            if (BRESP !== expected_response) begin
                $display("FAIL WRITE: Addr=%h BRESP=%b Expected=%b",
                         address, BRESP, expected_response);
                errors = errors + 1;
            end
            else begin
                $display("PASS WRITE: Addr=%h BRESP=%b",
                         address, BRESP);
            end

            @(negedge ACLK);
            BREADY = 1'b1;
            @(posedge ACLK);
            @(negedge ACLK);
            BREADY = 1'b0;
        end
    endtask

    task read_transaction;
        input [31:0] address;
        input [31:0] expected_data;
        input [1:0] expected_response;

        begin
            @(negedge ACLK);
            ARADDR = address;
            ARVALID = 1'b1;

            wait (ARREADY);
            @(posedge ACLK);

            @(negedge ACLK);
            ARVALID = 1'b0;

            wait (RVALID);
            #1;

            if (RRESP !== expected_response ||
                RDATA !== expected_data) begin
                $display("FAIL READ: Addr=%h Data=%h RRESP=%b",
                         address, RDATA, RRESP);
                errors = errors + 1;
            end
            else begin
                $display("PASS READ: Addr=%h Data=%h RRESP=%b",
                         address, RDATA, RRESP);
            end

            @(negedge ACLK);
            RREADY = 1'b1;
            @(posedge ACLK);
            @(negedge ACLK);
            RREADY = 1'b0;
        end
    endtask

    initial begin

        ACLK = 0;
        ARESETn = 0;

        AWADDR = 0;
        AWVALID = 0;
        WDATA = 0;
        WSTRB = 0;
        WVALID = 0;
        BREADY = 0;

        ARADDR = 0;
        ARVALID = 0;
        RREADY = 0;

        errors = 0;

        $display("====================================");
        $display("AXI4-LITE INVALID ADDRESS TEST");
        $display("====================================");

        repeat (3) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1;

        // Valid write and read
        write_transaction(32'h0000003C, 32'h12345678, 2'b00);
        read_transaction(32'h0000003C, 32'h12345678, 2'b00);

        // Invalid out-of-range write
        write_transaction(32'h00000040, 32'hAAAAAAAA, 2'b11);

        // Invalid unaligned write
        write_transaction(32'h00000002, 32'hBBBBBBBB, 2'b11);

        // Invalid upper-address write
        write_transaction(32'h10000004, 32'hCCCCCCCC, 2'b11);

        // Verify invalid writes did not modify register 1
        read_transaction(32'h00000004, 32'h00000000, 2'b00);

        // Invalid reads
        read_transaction(32'h00000040, 32'h00000000, 2'b11);
        read_transaction(32'h00000002, 32'h00000000, 2'b11);
        read_transaction(32'h10000004, 32'h00000000, 2'b11);

        $display("====================================");

        if (errors == 0)
            $display("ALL INVALID ADDRESS TESTS PASSED");
        else
            $display("TEST FAILED: %0d ERRORS", errors);

        $display("====================================");

        $finish;
    end

endmodule
