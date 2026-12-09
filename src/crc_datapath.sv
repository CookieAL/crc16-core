`timescale 1ns/1ps

module crc_datapath (
    input  logic        clk,
    input  logic        rst,

    // Control signals
    input  logic        load_inputs,
    input  logic        inject,
    input  logic        crc_init,
    input  logic        crc_enable,
    input  logic [2:0]  bit_index,

    // External data inputs
    input  logic [7:0]  data_in,
    input  logic [23:0] error_mask,

    // Comparison result
    output logic        crc_mismatch
);

    logic [7:0]  payload_reg;
    logic [23:0] mask_reg;
    logic [15:0] received_crc;

    logic        data_bit;
    logic [15:0] crc_value;

    logic [23:0] tx_frame;
    logic [23:0] injected_frame;

    // Select one payload bit for serial processing.
    assign data_bit = payload_reg[bit_index];

    // Construct the transmitted frame.
    assign tx_frame = {payload_reg, crc_value};

    // Apply the stored error mask.
    assign injected_frame = tx_frame ^ mask_reg;

    // Compare the recalculated CRC with the received CRC.
    assign crc_mismatch = (crc_value != received_crc);

    // Shared CRC engine.
    crc_engine u_crc_engine (
        .clk      (clk),
        .rst      (rst),
        .init     (crc_init),
        .enable   (crc_enable),
        .data_bit (data_bit),
        .crc_out  (crc_value)
    );

    // Datapath registers.
    always_ff @(posedge clk) begin

        if (rst) begin
            payload_reg  <= 8'h00;
            mask_reg     <= 24'h000000;
            received_crc <= 16'h0000;
        end

        else if (load_inputs) begin
            payload_reg  <= data_in;
            mask_reg     <= error_mask;
            received_crc <= 16'h0000;
        end

        else if (inject) begin
            payload_reg  <= injected_frame[23:16];
            received_crc <= injected_frame[15:0];
        end

    end

endmodule
