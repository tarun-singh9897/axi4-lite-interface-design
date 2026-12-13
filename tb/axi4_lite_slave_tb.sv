`timescale 1ns/1ps

module axi4_lite_slave_tb;

    parameter ADDR_WIDTH = 32;
    parameter DATA_WIDTH = 32;

    reg ACLK;
    reg ARESETn;

    // Write Address Channel
    reg [ADDR_WIDTH-1:0] S_AXI_AWADDR;
    reg S_AXI_AWVALID;
    wire S_AXI_AWREADY;

    // Write Data Channel
    reg [DATA_WIDTH-1:0] S_AXI_WDATA;
    reg [DATA_WIDTH/8-1:0] S_AXI_WSTRB;
    reg S_AXI_WVALID;
    wire S_AXI_WREADY;

    // Write Response Channel
    wire [1:0] S_AXI_BRESP;
    wire S_AXI_BVALID;
    reg S_AXI_BREADY;

    // Read Address Channel
    reg [ADDR_WIDTH-1:0] S_AXI_ARADDR;
    reg S_AXI_ARVALID;
    wire S_AXI_ARREADY;

    // Read Data Channel
    wire [DATA_WIDTH-1:0] S_AXI_RDATA;
    wire [1:0] S_AXI_RRESP;
    wire S_AXI_RVALID;
    reg S_AXI_RREADY;

    integer errors;
    integer timeout;

    // DUT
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

    // Send write address
    task send_aw(input [31:0] addr);
        begin
            @(negedge ACLK);
            S_AXI_AWADDR = addr;
            S_AXI_AWVALID = 1;

            timeout = 0;

            while (!S_AXI_AWREADY && timeout < 20) begin
                @(posedge ACLK);
                timeout = timeout + 1;
            end

            if (!S_AXI_AWREADY)
                $fatal(1, "AW handshake timeout");

            @(posedge ACLK);
            @(negedge ACLK);
            S_AXI_AWVALID = 0;
        end
    endtask

    // Send write data
    task send_w(
        input [31:0] data,
        input [3:0] strb
    );
        begin
            @(negedge ACLK);
            S_AXI_WDATA = data;
            S_AXI_WSTRB = strb;
            S_AXI_WVALID = 1;

            timeout = 0;

            while (!S_AXI_WREADY && timeout < 20) begin
                @(posedge ACLK);
                timeout = timeout + 1;
            end

            if (!S_AXI_WREADY)
                $fatal(1, "W handshake timeout");

            @(posedge ACLK);
            @(negedge ACLK);
            S_AXI_WVALID = 0;
        end
    endtask

    // Complete write response
    task check_write_response;
        begin
            timeout = 0;

            while (!S_AXI_BVALID && timeout < 20) begin
                @(posedge ACLK);
                timeout = timeout + 1;
            end

            if (!S_AXI_BVALID)
                $fatal(1, "B response timeout");

            if (S_AXI_BRESP !== 2'b00)
                $fatal(1, "Incorrect write response");

            // Hold response until master is ready
            repeat (2) @(posedge ACLK);

            if (!S_AXI_BVALID)
                $fatal(1, "BVALID dropped before BREADY");

            @(negedge ACLK);
            S_AXI_BREADY = 1;

            @(posedge ACLK);
            @(negedge ACLK);

            S_AXI_BREADY = 0;

            $display("WRITE RESPONSE PASS");
        end
    endtask

    // Perform write with address first
    task write_aw_first(
        input [31:0] addr,
        input [31:0] data,
        input [3:0] strb
    );
        begin
            send_aw(addr);
            send_w(data, strb);
            check_write_response();
        end
    endtask

    // Perform write with data first
    task write_w_first(
        input [31:0] addr,
        input [31:0] data,
        input [3:0] strb
    );
        begin
            send_w(data, strb);
            send_aw(addr);
            check_write_response();
        end
    endtask

    // Read transaction
    task read_register(
        input [31:0] addr,
        input [31:0] expected_data
    );
        begin
            @(negedge ACLK);
            S_AXI_ARADDR = addr;
            S_AXI_ARVALID = 1;

            timeout = 0;

            while (!S_AXI_ARREADY && timeout < 20) begin
                @(posedge ACLK);
                timeout = timeout + 1;
            end

            if (!S_AXI_ARREADY)
                $fatal(1, "AR handshake timeout");

            @(posedge ACLK);
            @(negedge ACLK);

            S_AXI_ARVALID = 0;

            // Wait for read response
            timeout = 0;

            while (!S_AXI_RVALID && timeout < 20) begin
                @(posedge ACLK);
                timeout = timeout + 1;
            end

            if (!S_AXI_RVALID)
                $fatal(1, "Read response timeout");

            // Verify response
            if (S_AXI_RRESP !== 2'b00)
                $fatal(1, "Incorrect read response");

            if (S_AXI_RDATA !== expected_data)
                $fatal(1,
                    "READ FAIL: Address=%h Expected=%h Actual=%h",
                    addr, expected_data, S_AXI_RDATA
                );

            $display(
                "READ PASS: Address=%h Data=%h",
                addr, S_AXI_RDATA
            );

            // Test read response backpressure
            repeat (2) @(posedge ACLK);

            if (!S_AXI_RVALID)
                $fatal(1, "RVALID dropped before RREADY");

            @(negedge ACLK);
            S_AXI_RREADY = 1;

            @(posedge ACLK);
            @(negedge ACLK);

            S_AXI_RREADY = 0;
        end
    endtask

    // Main test sequence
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

        $dumpfile("waveforms/axi4_lite_slave.vcd");
        $dumpvars(0, axi4_lite_slave_tb);

        $display("----------------------------------");
        $display("AXI4-LITE SLAVE VERIFICATION");
        $display("----------------------------------");

        // Reset
        repeat (3) @(posedge ACLK);

        @(negedge ACLK);
        ARESETn = 1;

        repeat (2) @(posedge ACLK);

        $display("RESET RELEASED");

        // TEST 1: Address channel arrives first
        $display("\nTEST 1: AW BEFORE W");

        write_aw_first(
            32'h00000004,
            32'h12345678,
            4'b1111
        );

        // TEST 2: Data channel arrives first
        $display("\nTEST 2: W BEFORE AW");

        write_w_first(
            32'h00000008,
            32'hABCDEF12,
            4'b1111
        );

        // TEST 3: Simultaneous address and data
        $display("\nTEST 3: SIMULTANEOUS AW AND W");

        fork
            send_aw(32'h0000000C);
            send_w(32'h87654321, 4'b1111);
        join

        check_write_response();

        // TEST 4: Partial byte write
        $display("\nTEST 4: BYTE STROBE");

        write_aw_first(
            32'h00000004,
            32'hAABBCCDD,
            4'b0011
        );

        // TEST 5: Read back registers
        $display("\nTEST 5: READ BACK VERIFICATION");

        read_register(32'h00000004, 32'h1234CCDD);
        read_register(32'h00000008, 32'hABCDEF12);
        read_register(32'h0000000C, 32'h87654321);

        $display("\n----------------------------------");
        $display("ALL AXI4-LITE TESTS PASSED");
        $display("----------------------------------");

        $finish;

    end

    // Global timeout
    initial begin
        #10000;
        $fatal(1, "GLOBAL TESTBENCH TIMEOUT");
    end

endmodule
