`timescale 1ns/1ps

// DESim-only adapter. Not part of the Quartus or ASIC implementation.
module top #(
    parameter integer DEBOUNCE_CYCLES = 3
)(
    input  wire CLOCK_50,
    input  wire [3:0] KEY,
    input  wire [9:0] SW,
    output wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
    output wire [9:0] LEDR
);
    // Divide the virtual 50 MHz reference by five.
    // Rising-edge period is 100 ns; duty cycle is 40%.
    logic [2:0] div_count = 3'd0;
    always_ff @(posedge CLOCK_50) begin
        if (div_count == 3'd4) div_count <= 3'd0;
        else div_count <= div_count + 3'd1;
    end
    wire clk_10mhz = (div_count < 3'd2);

    // Active-low reset, asserted asynchronously and released synchronously.
    logic [2:0] reset_sync = 3'b111;
    always_ff @(posedge clk_10mhz or negedge KEY[0]) begin
        if (!KEY[0]) reset_sync <= 3'b111;
        else reset_sync <= {reset_sync[1:0], 1'b0};
    end
    wire system_reset = reset_sync[2];
    wire [2:0] demo_led;

    crc_fpga_demo #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) u_demo (
        .clk(clk_10mhz), .rst(system_reset), .sw(SW[7:0]),
        .key_n(KEY[3:1]), .led(demo_led),
        .hex0(HEX0), .hex1(HEX1), .hex2(HEX2)
    );

    assign LEDR = {7'b0, (system_reset ? 3'b000 : demo_led)};
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;
endmodule
