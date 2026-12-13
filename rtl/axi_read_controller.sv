module axi_read_controller #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter NUM_REGS   = 16
)(
    input wire ACLK,
    input wire ARESETn,

    input wire [ADDR_WIDTH-1:0] S_AXI_ARADDR,
    input wire S_AXI_ARVALID,
    output wire S_AXI_ARREADY,

    output reg [DATA_WIDTH-1:0] S_AXI_RDATA,
    output reg [1:0] S_AXI_RRESP,
    output reg S_AXI_RVALID,
    input wire S_AXI_RREADY,

    output reg [ADDR_WIDTH-1:0] rd_addr,
    input wire [DATA_WIDTH-1:0] rd_data
);

    localparam [1:0] OKAY   = 2'b00;
    localparam [1:0] DECERR = 2'b11;

    reg ar_pending;
    reg araddr_valid;

    wire ar_handshake;
    wire input_addr_valid;

    assign input_addr_valid =
        (S_AXI_ARADDR[ADDR_WIDTH-1:6] == 0) &&
        (S_AXI_ARADDR[5:2] < NUM_REGS) &&
        (S_AXI_ARADDR[1:0] == 2'b00);

    assign S_AXI_ARREADY = !ar_pending && !S_AXI_RVALID;

    assign ar_handshake = S_AXI_ARVALID && S_AXI_ARREADY;

    always @(posedge ACLK or negedge ARESETn) begin

        if (!ARESETn) begin
            ar_pending <= 1'b0;
            araddr_valid <= 1'b0;

            rd_addr <= {ADDR_WIDTH{1'b0}};

            S_AXI_RDATA <= {DATA_WIDTH{1'b0}};
            S_AXI_RRESP <= OKAY;
            S_AXI_RVALID <= 1'b0;
        end
        else begin

            if (ar_handshake) begin
                rd_addr <= S_AXI_ARADDR;
                araddr_valid <= input_addr_valid;
                ar_pending <= 1'b1;
            end

            if (ar_pending) begin

                if (araddr_valid) begin
                    S_AXI_RDATA <= rd_data;
                    S_AXI_RRESP <= OKAY;
                end
                else begin
                    S_AXI_RDATA <= {DATA_WIDTH{1'b0}};
                    S_AXI_RRESP <= DECERR;
                end

                S_AXI_RVALID <= 1'b1;
                ar_pending <= 1'b0;

            end
            else if (S_AXI_RVALID && S_AXI_RREADY) begin
                S_AXI_RVALID <= 1'b0;
            end

        end
    end

endmodule
