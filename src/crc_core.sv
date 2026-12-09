`timescale 1ns/1ps

module crc_core (
    input  logic        clk,
    input  logic        rst,
    input  logic        start,
    input  logic [7:0]  data_in,
    input  logic [23:0] error_mask,

    output logic        busy,
    output logic        done,
    output logic        error
);

    // Internal control signals.
    logic       load_inputs;
    logic       inject;
    logic       crc_init;
    logic       crc_enable;
    logic [2:0] bit_index;

    // Datapath comparison result.
    logic crc_mismatch;

    // Control path.
    crc_controller u_controller (
        .clk          (clk),
        .rst          (rst),
        .start        (start),
        .crc_mismatch (crc_mismatch),

        .load_inputs  (load_inputs),
        .inject       (inject),
        .crc_init     (crc_init),
        .crc_enable   (crc_enable),
        .bit_index    (bit_index),

        .busy         (busy),
        .done         (done),
        .error        (error)
    );

    // Datapath.
    crc_datapath u_datapath (
        .clk          (clk),
        .rst          (rst),

        .load_inputs  (load_inputs),
        .inject       (inject),
        .crc_init     (crc_init),
        .crc_enable   (crc_enable),
        .bit_index    (bit_index),

        .data_in      (data_in),
        .error_mask   (error_mask),
        .crc_mismatch (crc_mismatch)
    );

endmodule
