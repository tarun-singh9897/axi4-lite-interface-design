module axi_register_bank #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter NUM_REGS   = 16
)(
    input wire ACLK,
    input wire ARESETn,

    // Write interface
    input wire wr_en,
    input wire [ADDR_WIDTH-1:0] wr_addr,
    input wire [DATA_WIDTH-1:0] wr_data,
    input wire [DATA_WIDTH/8-1:0] wr_strb,

    // Read interface
    input wire [ADDR_WIDTH-1:0] rd_addr,
    output reg [DATA_WIDTH-1:0] rd_data
);

    reg [DATA_WIDTH-1:0] registers [0:NUM_REGS-1];

    integer i;
    integer byte_index;

    wire wr_addr_valid;
    wire rd_addr_valid;

    assign wr_addr_valid =
        (wr_addr[ADDR_WIDTH-1:6] == 0) &&
        (wr_addr[5:2] < NUM_REGS) &&
        (wr_addr[1:0] == 2'b00);

    assign rd_addr_valid =
        (rd_addr[ADDR_WIDTH-1:6] == 0) &&
        (rd_addr[5:2] < NUM_REGS) &&
        (rd_addr[1:0] == 2'b00);

    // Write operation
    always @(posedge ACLK or negedge ARESETn) begin

        if (!ARESETn) begin

            for (i = 0; i < NUM_REGS; i = i + 1)
                registers[i] <= {DATA_WIDTH{1'b0}};

        end
        else if (wr_en && wr_addr_valid) begin

            for (byte_index = 0;
                 byte_index < DATA_WIDTH/8;
                 byte_index = byte_index + 1) begin

                if (wr_strb[byte_index])
                    registers[wr_addr[5:2]][byte_index*8 +: 8]
                        <= wr_data[byte_index*8 +: 8];

            end
        end
    end

    // Asynchronous read
    always @(*) begin

        rd_data = {DATA_WIDTH{1'b0}};

        if (rd_addr_valid)
            rd_data = registers[rd_addr[5:2]];

    end

endmodule
