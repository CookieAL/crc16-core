`timescale 1ns/1ps

module tb_crc_core_smoke;

    logic        clk = 0;
    logic        rst = 0;
    logic        start = 0;
    logic [7:0]  data_in = 0;
    logic [23:0] error_mask = 0;

    logic busy;
    logic done;
    logic error;

    // 10 MHz clock.
    always #50 clk = ~clk;

    crc_core dut (
        .clk        (clk),
        .rst        (rst),
        .start      (start),
        .data_in    (data_in),
        .error_mask (error_mask),
        .busy       (busy),
        .done       (done),
        .error      (error)
    );

    task automatic test_transaction(
        input logic [7:0]  payload,
        input logic [23:0] mask,
        input logic        expected_error
    );

        int cycles;
        logic previous_error;

        // Wait until the core is ready.
        wait (busy == 0);

        @(negedge clk);

        previous_error = error;

        data_in = payload;
        error_mask = mask;
        start = 1;

        // Transaction accepted.
        @(posedge clk);
        #1;

        if (busy !== 1'b1)
            $fatal(1, "FAIL: Busy not asserted");

        if (done !== 1'b0)
            $fatal(1, "FAIL: Premature done");

        if (error !== previous_error)
            $fatal(1, "FAIL: Error changed before completion");

        @(negedge clk);
        start = 0;

        cycles = 0;

        // Wait for transaction completion.
        while (done !== 1'b1) begin

            @(posedge clk);
            #1;

            cycles++;

            if (cycles > 30)
                $fatal(1, "FAIL: Transaction timeout");

            if (busy !== 1'b1)
                $fatal(1, "FAIL: Busy deasserted prematurely");

            if ((done === 1'b0) &&
                (error !== previous_error))
                $fatal(1, "FAIL: Error changed during processing");

        end

        // Verify result.
        if (error !== expected_error)
            $fatal(1,
                "FAIL: Payload=%02h Mask=%06h Expected=%b Actual=%b",
                payload, mask, expected_error, error
            );

        // Verify transaction latency.
        if (cycles != 18)
            $fatal(1,
                "FAIL: Expected 18 cycles, Actual=%0d",
                cycles
            );

        $display(
            "PASS: Payload=%02h Mask=%06h Error=%b Cycles=%0d",
            payload, mask, error, cycles
        );

        // DONE must last exactly one clock cycle.
        @(posedge clk);
        #1;

        if (done !== 1'b0)
            $fatal(1, "FAIL: Invalid done pulse width");

        if (busy !== 1'b0)
            $fatal(1, "FAIL: Core did not return to IDLE");

        if (error !== expected_error)
            $fatal(1, "FAIL: Error result not retained");

    endtask

    initial begin

        $dumpfile("build/crc_core_smoke.vcd");
        $dumpvars(0, tb_crc_core_smoke);

        // Reset the complete core.
        rst = 1;

        repeat (2) @(posedge clk);
        #1;

        if ({busy, done, error} !== 3'b000)
            $fatal(1, "FAIL: Core reset");

        @(negedge clk);
        rst = 0;

        $display("PASS: Core reset");

        // No error.
        test_transaction(
            8'hA5, 24'h000000, 1'b0
        );

        // Single-bit payload error.
        test_transaction(
            8'hA5, 24'h010000, 1'b1
        );

        // Single-bit CRC error.
        test_transaction(
            8'hA5, 24'h000001, 1'b1
        );

        // Double-bit error.
        test_transaction(
            8'hA5, 24'h010001, 1'b1
        );

        // 16-bit burst error.
        test_transaction(
            8'hA5, 24'h00FFFF, 1'b1
        );

        // Undetectable error.
        test_transaction(
            8'hA5, 24'h011021, 1'b0
        );

        // Additional payload values.
        test_transaction(
            8'h00, 24'h000000, 1'b0
        );

        test_transaction(
            8'hFF, 24'h000000, 1'b0
        );

        $display("PASS: All CRC core smoke tests");

        $finish;

    end

    initial begin
        #200000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
