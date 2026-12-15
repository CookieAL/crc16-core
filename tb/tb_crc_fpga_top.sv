`timescale 1ns/1ps

module tb_crc_fpga_top;

    logic CLOCK_50 = 0;
    logic [7:0] SW = 8'hA5;
    logic [3:0] KEY = 4'b1110;

    wire [2:0] LEDR;
    wire [6:0] HEX0;
    wire [6:0] HEX1;
    wire [6:0] HEX2;

    integer passed = 0;

    realtime previous_edge;
    realtime measured_period;

    crc_fpga_top #(
        .DEBOUNCE_CYCLES(3)
    ) dut (
        .CLOCK_50(CLOCK_50),
        .SW(SW),
        .KEY(KEY),
        .LEDR(LEDR),
        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2)
    );

    // Physical board oscillator: 50 MHz
    always #10 CLOCK_50 = ~CLOCK_50;

    task automatic press_button(
        input integer button
    );
        @(negedge dut.clk_10mhz);
        KEY[button] = 0;

        repeat (8) @(negedge dut.clk_10mhz);

        KEY[button] = 1;

        repeat (8) @(negedge dut.clk_10mhz);
    endtask

    task automatic verify_transaction(
        input integer expected_mode,
        input logic expected_error
    );
        if (dut.u_demo.mode !== 3'(expected_mode))
            $fatal(1, "Incorrect error mode");

        press_button(1);

        repeat (30) @(negedge dut.clk_10mhz);

        if (LEDR !== {expected_error, 1'b1, 1'b0})
            $fatal(
                1,
                "Mode %0d failed: LEDR=%b",
                expected_mode, LEDR
            );

        passed++;

        $display(
            "PASS mode=%0d payload=%h mask=%h error=%b",
            expected_mode,
            SW,
            dut.u_demo.error_mask,
            LEDR[2]
        );
    endtask

    initial begin

        $display("CRC-16 COMPLETE FPGA SYSTEM TEST");

        // Hold physical reset
        #1000;

        if (LEDR !== 3'b000)
            $fatal(1, "LED reset failed");

        // Release physical reset
        @(negedge CLOCK_50);
        KEY[0] = 1;

        // Wait for vendor PLL model
        wait (dut.pll_locked === 1'b1);

        $display("PASS PLL acquired lock");

        // Wait for synchronized reset release
        wait (dut.system_reset === 1'b0);

        $display("PASS synchronized reset release");

        // Verify generated clock period
        @(posedge dut.clk_10mhz);
        previous_edge = $realtime;

        repeat (10) begin

            @(posedge dut.clk_10mhz);

            measured_period =
                $realtime - previous_edge;

            if (
                measured_period < 99.99 ||
                measured_period > 100.01
            )
                $fatal(
                    1,
                    "Incorrect PLL period: %0.3f ns",
                    measured_period
                );

            previous_edge = $realtime;

        end

        $display(
            "PASS PLL output period: %0.3f ns",
            measured_period
        );

        $display(
            "PASS PLL output frequency: %0.3f MHz",
            1000.0 / measured_period
        );

        repeat (10) @(negedge dut.clk_10mhz);

        // Verify all six physical demonstration modes
        for (integer i = 0; i < 6; i++) begin

            verify_transaction(
                i,
                (i != 0) && (i != 5)
            );

            press_button(3);

        end

        // Verify physical reset and PLL relock
        @(negedge CLOCK_50);
        KEY[0] = 0;

        #1000;

        if (LEDR !== 3'b000)
            $fatal(1, "Physical reset failed");

        @(negedge CLOCK_50);
        KEY[0] = 1;

        wait (dut.pll_locked === 1'b1);
        wait (dut.system_reset === 1'b0);

        repeat (10) @(negedge dut.clk_10mhz);

        if (
            LEDR !== 3'b000 ||
            dut.u_demo.mode !== 3'd0
        )
            $fatal(1, "Reset recovery failed");

        $display("PASS physical reset and PLL relock");

        $display("==============================");
        $display("Error modes passed: %0d/6", passed);
        $display("FPGA TOP-LEVEL TEST: PASS");
        $display("==============================");

        $finish;

    end

    // Simulation watchdog: 5 ms
    initial begin
        #5_000_000;
        $fatal(1, "FPGA simulation timeout");
    end

endmodule
