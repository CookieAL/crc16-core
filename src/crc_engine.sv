`timescale 1ns/1ps

module crc_engine (
    input  logic        clk,
    input  logic        rst,
    input  logic        init,
    input  logic        enable,
    input  logic        data_bit,
    output logic [15:0] crc_out
);

    localparam logic [15:0] POLY     = 16'h1021;
    localparam logic [15:0] INIT_VAL = 16'hFFFF;

    logic        feedback;
    logic [15:0] crc_next;

    // Calculate feedback from the current CRC and input bit.
    assign feedback = crc_out[15] ^ data_bit;

    // Shift the CRC and apply the generator polynomial.
    assign crc_next = (crc_out << 1) ^
                      (feedback ? POLY : 16'h0000);

    // Update the CRC register on the rising clock edge.
    always_ff @(posedge clk) begin
        if (rst)
            crc_out <= INIT_VAL;
        else if (init)
            crc_out <= INIT_VAL;
        else if (enable)
            crc_out <= crc_next;
    end

endmodule
