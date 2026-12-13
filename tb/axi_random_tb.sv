`timescale 1ns/1ps

module axi_random_tb;

    reg ACLK = 0;
    reg ARESETn = 0;

    reg [31:0] S_AXI_AWADDR = 0;
    reg S_AXI_AWVALID = 0;
    wire S_AXI_AWREADY;

    reg [31:0] S_AXI_WDATA = 0;
    reg [3:0] S_AXI_WSTRB = 0;
    reg S_AXI_WVALID = 0;
    wire S_AXI_WREADY;

    wire [1:0] S_AXI_BRESP;
    wire S_AXI_BVALID;
    reg S_AXI_BREADY = 0;

    reg [31:0] S_AXI_ARADDR = 0;
    reg S_AXI_ARVALID = 0;
    wire S_AXI_ARREADY;

    wire [31:0] S_AXI_RDATA;
    wire [1:0] S_AXI_RRESP;
    wire S_AXI_RVALID;
    reg S_AXI_RREADY = 0;

    reg [31:0] expected [0:15];

    integer i;
    integer j;
    integer errors = 0;

    reg [31:0] random_data;
    reg [3:0] random_strb;
    reg [3:0] random_addr;
    reg [31:0] expected_value;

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

    task automatic write_transaction;
        input [31:0] address;
        input [31:0] data;
        input [3:0] strobe;
        begin

            // Write address
            @(negedge ACLK);
            S_AXI_AWADDR = address;
            S_AXI_AWVALID = 1;

            do @(posedge ACLK);
            while (!S_AXI_AWREADY);

            @(negedge ACLK);
            S_AXI_AWVALID = 0;

            // Write data
            S_AXI_WDATA = data;
            S_AXI_WSTRB = strobe;
            S_AXI_WVALID = 1;

            do @(posedge ACLK);
            while (!S_AXI_WREADY);

            @(negedge ACLK);
            S_AXI_WVALID = 0;

            // Write response
            S_AXI_BREADY = 1;

            do @(posedge ACLK);
            while (!S_AXI_BVALID);

            if (S_AXI_BRESP !== 2'b00) begin
                $display("FAIL: Write response error");
                errors = errors + 1;
            end

            @(negedge ACLK);
            S_AXI_BREADY = 0;

        end
    endtask

    task automatic read_transaction;
        input [31:0] address;
        output [31:0] data;
        begin

            @(negedge ACLK);
            S_AXI_ARADDR = address;
            S_AXI_ARVALID = 1;

            do @(posedge ACLK);
            while (!S_AXI_ARREADY);

            @(negedge ACLK);
            S_AXI_ARVALID = 0;

            S_AXI_RREADY = 1;

            do @(posedge ACLK);
            while (!S_AXI_RVALID);

            data = S_AXI_RDATA;

            if (S_AXI_RRESP !== 2'b00) begin
                $display("FAIL: Read response error");
                errors = errors + 1;
            end

            @(negedge ACLK);
            S_AXI_RREADY = 0;

        end
    endtask

    initial begin

        $dumpfile("waveforms/axi_random.vcd");
        $dumpvars(0, axi_random_tb);

        $display("====================================");
        $display("AXI4-LITE RANDOMIZED VERIFICATION");
        $display("====================================");

        for (i = 0; i < 16; i = i + 1)
            expected[i] = 0;

        repeat (3) @(posedge ACLK);

        @(negedge ACLK);
        ARESETn = 1;

        $display("Reset released");

        // Run 100 randomized transactions
        for (i = 0; i < 100; i = i + 1) begin

            random_addr = $urandom_range(0, 15);
            random_data = $urandom;
            random_strb = $urandom_range(1, 15);

            expected_value = expected[random_addr];

            for (j = 0; j < 4; j = j + 1) begin
                if (random_strb[j])
                    expected_value[j*8 +: 8] =
                        random_data[j*8 +: 8];
            end

            write_transaction(
                {24'b0, random_addr, 2'b00},
                random_data,
                random_strb
            );

            expected[random_addr] = expected_value;

            read_transaction(
                {24'b0, random_addr, 2'b00},
                random_data
            );

            if (random_data !== expected[random_addr]) begin
                $display(
                    "FAIL: Transaction %0d Address=%h Expected=%h Actual=%h",
                    i,
                    {24'b0, random_addr, 2'b00},
                    expected[random_addr],
                    random_data
                );

                errors = errors + 1;
            end
            else begin
                $display(
                    "PASS: Transaction %0d Address=%h Data=%h",
                    i,
                    {24'b0, random_addr, 2'b00},
                    random_data
                );
            end

        end

        $display("------------------------------------");
        $display("TOTAL TRANSACTIONS = 100");
        $display("TOTAL ERRORS       = %0d", errors);
        $display("------------------------------------");

        if (errors == 0)
            $display("ALL RANDOMIZED TESTS PASSED");
        else
            $display("RANDOMIZED TEST FAILED");

        $finish;

    end

    initial begin
        #200000;
        $fatal(1, "FAIL: Randomized testbench timeout");
    end

endmodule
