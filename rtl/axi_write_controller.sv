module axi_write_controller #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter NUM_REGS   = 16
)(
    input wire ACLK,
    input wire ARESETn,

    // Write Address Channel
    input wire [ADDR_WIDTH-1:0] S_AXI_AWADDR,
    input wire S_AXI_AWVALID,
    output wire S_AXI_AWREADY,

    // Write Data Channel
    input wire [DATA_WIDTH-1:0] S_AXI_WDATA,
    input wire [DATA_WIDTH/8-1:0] S_AXI_WSTRB,
    input wire S_AXI_WVALID,
    output wire S_AXI_WREADY,

    // Write Response Channel
    output reg [1:0] S_AXI_BRESP,
    output reg S_AXI_BVALID,
    input wire S_AXI_BREADY,

    // Register Bank Interface
    output reg wr_en,
    output reg [ADDR_WIDTH-1:0] wr_addr,
    output reg [DATA_WIDTH-1:0] wr_data,
    output reg [DATA_WIDTH/8-1:0] wr_strb
);

    localparam [1:0] OKAY   = 2'b00;
    localparam [1:0] DECERR = 2'b11;

    reg aw_pending;
    reg w_pending;

    reg [ADDR_WIDTH-1:0] awaddr_reg;
    reg [DATA_WIDTH-1:0] wdata_reg;
    reg [DATA_WIDTH/8-1:0] wstrb_reg;

    wire aw_handshake;
    wire w_handshake;
    wire write_complete;

    wire [ADDR_WIDTH-1:0] selected_addr;
    wire selected_addr_valid;

    assign S_AXI_AWREADY = !aw_pending && !S_AXI_BVALID;
    assign S_AXI_WREADY  = !w_pending && !S_AXI_BVALID;

    assign aw_handshake = S_AXI_AWVALID && S_AXI_AWREADY;
    assign w_handshake  = S_AXI_WVALID && S_AXI_WREADY;

    assign write_complete =
        !S_AXI_BVALID &&
        (aw_pending || aw_handshake) &&
        (w_pending || w_handshake);

    // Select captured or current address
    assign selected_addr =
        aw_pending ? awaddr_reg : S_AXI_AWADDR;

    // Validate address
    assign selected_addr_valid =
        (selected_addr[ADDR_WIDTH-1:6] == 0) &&
        (selected_addr[5:2] < NUM_REGS) &&
        (selected_addr[1:0] == 2'b00);

    // Register bank interface
    always @(*) begin
        wr_en   = 1'b0;
        wr_addr = selected_addr;
        wr_data = w_pending ? wdata_reg : S_AXI_WDATA;
        wr_strb = w_pending ? wstrb_reg : S_AXI_WSTRB;

        if (write_complete && selected_addr_valid)
            wr_en = 1'b1;
    end

    // Sequential logic
    always @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            aw_pending <= 1'b0;
            w_pending <= 1'b0;

            awaddr_reg <= {ADDR_WIDTH{1'b0}};
            wdata_reg <= {DATA_WIDTH{1'b0}};
            wstrb_reg <= {(DATA_WIDTH/8){1'b0}};

            S_AXI_BVALID <= 1'b0;
            S_AXI_BRESP <= OKAY;
        end
        else begin

            if (aw_handshake) begin
                awaddr_reg <= S_AXI_AWADDR;
                aw_pending <= 1'b1;
            end

            if (w_handshake) begin
                wdata_reg <= S_AXI_WDATA;
                wstrb_reg <= S_AXI_WSTRB;
                w_pending <= 1'b1;
            end

            if (write_complete) begin
                aw_pending <= 1'b0;
                w_pending <= 1'b0;

                S_AXI_BVALID <= 1'b1;

                if (selected_addr_valid)
                    S_AXI_BRESP <= OKAY;
                else
                    S_AXI_BRESP <= DECERR;
            end
            else if (S_AXI_BVALID && S_AXI_BREADY) begin
                S_AXI_BVALID <= 1'b0;
            end
        end
    end

endmodule
