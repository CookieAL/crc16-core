`timescale 1ns/1ps

module tb_crc_fpga_demo;

    logic clk = 0;
    logic rst = 1;

    logic [7:0] sw = 8'hA5;
    logic [2:0] key_n = 3'b111;

    wire [2:0] led;

    wire [6:0] hex0;
    wire [6:0] hex1;
    wire [6:0] hex2;

    integer passed = 0;
    integer transactions = 0;

    crc_fpga_demo #(
        .DEBOUNCE_CYCLES(3)
    ) dut (
        .clk   (clk),
        .rst   (rst),
        .sw    (sw),
        .key_n (key_n),
        .led   (led),
        .hex0  (hex0),
        .hex1  (hex1),
        .hex2  (hex2)
    );

    // 10 MHz clock
    always #50 clk = ~clk;

    always @(posedge led[0])
        transactions = transactions + 1;

    task automatic press_button(
        input integer button
    );
        @(negedge clk);
        key_n[button] = 1'b0;

        repeat (8) @(negedge clk);

        key_n[button] = 1'b1;

        repeat (8) @(negedge clk);
    endtask

    task automatic verify_mode(
        input logic [2:0] expected_mode
    );
        if (dut.mode !== expected_mode)
            $fatal(
                1,
                "Mode mismatch: expected=%0d actual=%0d",
                expected_mode,
                dut.mode
            );
    endtask

    task automatic verify_transaction(
        input logic expected_error
    );
        integer previous_transactions;

        previous_transactions = transactions;

        press_button(0);

        repeat (30) @(negedge clk);

        if (led !== {expected_error, 1'b1, 1'b0})
            $fatal(
                1,
                "LED mismatch: mode=%0d led=%b",
                dut.mode,
                led
            );

        if (transactions != previous_transactions + 1)
            $fatal(1, "Unexpected transaction count");

        passed++;

        $display(
            "PASS mode=%0d payload=%h mask=%h error=%b",
            dut.mode,
            sw,
            dut.error_mask,
            led[2]
        );
    endtask

    initial begin

        $display("CRC-16 FPGA DEMONSTRATION TEST");

        repeat (5) @(negedge clk);
        rst = 0;

        repeat (10) @(negedge clk);

        verify_mode(0);

        if (led !== 3'b000)
            $fatal(1, "Reset LED mismatch");

        if (
            hex1 !== 7'b0001000 ||
            hex0 !== 7'b0010010
        )
            $fatal(1, "Payload display mismatch");

        // Verify all six demonstration modes
        for (integer i = 0; i < 6; i++) begin

            verify_mode(3'(i));

            verify_transaction(
                (i != 0) && (i != 5)
            );

            press_button(2);

        end

        // Next-mode wraparound
        verify_mode(0);

        // Previous-mode wraparound
        press_button(1);
        verify_mode(5);

        press_button(2);
        verify_mode(0);

        $display("PASS mode wraparound");

        // Short button disturbance must be rejected
        @(negedge clk);
        key_n[2] = 0;

        @(negedge clk);
        key_n[2] = 1;

        repeat (10) @(negedge clk);

        verify_mode(0);

        $display("PASS debounce rejection");

        // Held Start button must trigger only once
        @(negedge clk);
        key_n[0] = 0;

        repeat (100) @(negedge clk);

        if (transactions != 7)
            $fatal(1, "Held Start retriggered");

        key_n[0] = 1;

        repeat (10) @(negedge clk);

        $display("PASS held Start protection");

        // Final reset
        rst = 1;

        repeat (5) @(negedge clk);

        if (led !== 3'b000)
            $fatal(1, "Final reset failed");

        verify_mode(0);

        $display("PASS final reset");

        $display("==============================");
        $display("Error modes passed: %0d/6", passed);
        $display("Transactions:       %0d", transactions);
        $display("FPGA DEMO TEST: PASS");
        $display("==============================");

        $finish;

    end

    initial begin
        #1_000_000;
        $fatal(1, "Simulation watchdog timeout");
    end

endmodule
