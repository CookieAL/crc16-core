`timescale 1ns/1ps

module crc_fpga_top #(
    parameter integer DEBOUNCE_CYCLES = 100000
)(
    input  wire       CLOCK_50,
    input  wire [7:0] SW,
    input  wire [3:0] KEY,

    output wire [2:0] LEDR,
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2
);

    // PLL clock and lock status
    wire clk_10mhz;
    wire pll_locked;

    // Physical reset button is active-low
    wire pll_reset;

    assign pll_reset = ~KEY[0];

    // 50 MHz to 10 MHz PLL
    crc_pll u_pll (
        .refclk   (CLOCK_50),
        .rst      (pll_reset),
        .outclk_0 (clk_10mhz),
        .locked   (pll_locked)
    );

    // Reset request when button is pressed
    // or PLL has not acquired lock
    wire reset_request;

    assign reset_request =
        pll_reset | ~pll_locked;

    // Asynchronous assertion,
    // synchronous deassertion
    logic [2:0] reset_sync = 3'b111;

    always_ff @(posedge clk_10mhz
                or posedge reset_request) begin

        if (reset_request)
            reset_sync <= 3'b111;
        else
            reset_sync <= {
                reset_sync[1:0], 1'b0
            };

    end

    wire system_reset;

    assign system_reset = reset_sync[2];

    // Verified FPGA demonstration logic
    wire [2:0] demo_led;

    crc_fpga_demo #(
        .DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)
    ) u_demo (
        .clk   (clk_10mhz),
        .rst   (system_reset),
        .sw    (SW),
        .key_n (KEY[3:1]),
        .led   (demo_led),
        .hex0  (HEX0),
        .hex1  (HEX1),
        .hex2  (HEX2)
    );

    // Suppress stale LED results during reset
    assign LEDR =
        system_reset ? 3'b000 : demo_led;

endmodule
