`timescale 1ns/1ps

module tb_crc_datapath;

    logic clk = 0;
    logic rst = 0;

    logic load_inputs = 0;
    logic inject = 0;
    logic crc_init = 0;
    logic crc_enable = 0;
    logic [2:0] bit_index = 0;

    logic [7:0] data_in = 0;
    logic [23:0] error_mask = 0;

    logic crc_mismatch;

    // 10 MHz clock.
    always #50 clk = ~clk;

    crc_datapath dut (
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

    task automatic process_byte;

        for (int i = 7; i >= 0; i--) begin
            @(negedge clk);

            crc_enable = 1;
            crc_init = 0;
            load_inputs = 0;
            inject = 0;
            bit_index = i[2:0];

            @(posedge clk);
            #1;
        end

    endtask

    task automatic test_transaction(
        input logic [7:0]  payload,
        input logic [23:0] mask,
        input logic [15:0] expected_tx_crc,
        input logic [23:0] expected_rx_frame,
        input logic [15:0] expected_rx_crc,
        input logic        expected_error
    );

        // Load inputs and initialize the CRC engine.
        @(negedge clk);

        data_in = payload;
        error_mask = mask;

        load_inputs = 1;
        crc_init = 1;
        crc_enable = 0;
        inject = 0;

        @(posedge clk);
        #1;

        // Generate original CRC.
        process_byte();

        if (dut.crc_value !== expected_tx_crc)
            $fatal(1, "FAIL: Generated CRC");

        // Inject errors and reinitialize CRC.
        @(negedge clk);

        crc_enable = 0;
        inject = 1;
        crc_init = 1;

        @(posedge clk);
        #1;

        if ({dut.payload_reg, dut.received_crc}
            !== expected_rx_frame)
            $fatal(1, "FAIL: Received frame");

        if (dut.crc_value !== 16'hFFFF)
            $fatal(1, "FAIL: CRC reinitialization");

        // Verify received payload.
        process_byte();

        if (dut.crc_value !== expected_rx_crc)
            $fatal(1, "FAIL: Recalculated CRC");

        if (crc_mismatch !== expected_error)
            $fatal(1, "FAIL: Error detection");

        $display(
            "PASS: Payload=%02h Mask=%06h RX=%06h Error=%b",
            payload,
            mask,
            {dut.payload_reg, dut.received_crc},
            crc_mismatch
        );

        @(negedge clk);
        crc_enable = 0;

    endtask

    initial begin

        $dumpfile("build/crc_datapath.vcd");
        $dumpvars(0, tb_crc_datapath);

        rst = 1;

        repeat (2) @(posedge clk);
        #1;

        @(negedge clk);
        rst = 0;

        // No error.
        test_transaction(
            8'hA5, 24'h000000,
            16'h04BF, 24'hA504BF,
            16'h04BF, 1'b0
        );

        // Single-bit payload error.
        test_transaction(
            8'hA5, 24'h010000,
            16'h04BF, 24'hA404BF,
            16'h149E, 1'b1
        );

        // Single-bit CRC error.
        test_transaction(
            8'hA5, 24'h000001,
            16'h04BF, 24'hA504BE,
            16'h04BF, 1'b1
        );

        // Double-bit error.
        test_transaction(
            8'hA5, 24'h010001,
            16'h04BF, 24'hA404BE,
            16'h149E, 1'b1
        );

        // 16-bit burst error.
        test_transaction(
            8'hA5, 24'h00FFFF,
            16'h04BF, 24'hA5FB40,
            16'h04BF, 1'b1
        );

        // Undetectable error pattern.
        test_transaction(
            8'hA5, 24'h011021,
            16'h04BF, 24'hA4149E,
            16'h149E, 1'b0
        );

        // Additional payload: 0x00.
        test_transaction(
            8'h00, 24'h000000,
            16'hE1F0, 24'h00E1F0,
            16'hE1F0, 1'b0
        );

        // Additional payload: 0xFF.
        test_transaction(
            8'hFF, 24'h000000,
            16'hFF00, 24'hFFFF00,
            16'hFF00, 1'b0
        );

        $display("PASS: All datapath unit tests");

        $finish;

    end

    initial begin
        #200000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
