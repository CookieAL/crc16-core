`timescale 1ns/1ps

module tb_crc_core_gls;

    logic clk = 0;
    logic rst = 1;
    logic start = 0;

    logic [7:0] data_in = 0;
    logic [23:0] error_mask = 0;

    wire busy;
    wire done;
    wire error;

    integer vector_file;
    integer fields_read;
    integer passed = 0;
    integer cycle;

    logic [7:0] payload;
    logic [23:0] mask;
    logic expected_error;
    logic previous_error = 0;

    localparam integer TOTAL_VECTORS = 8172;

    crc_core dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .data_in(data_in),
        .error_mask(error_mask),
        .busy(busy),
        .done(done),
        .error(error)
    );

    // 10 MHz clock, 100 ns period
    always #50 clk = ~clk;

    task automatic check_outputs(
        input logic exp_busy,
        input logic exp_done,
        input logic exp_error
    );
        begin
            if (
                busy !== exp_busy ||
                done !== exp_done ||
                error !== exp_error
            ) begin
                $fatal(
                    1,
                    "FAIL vector=%0d time=%0t busy=%b done=%b error=%b expected=%b%b%b",
                    passed + 1,
                    $time,
                    busy, done, error,
                    exp_busy, exp_done, exp_error
                );
            end
        end
    endtask

    task automatic run_transaction;
        begin
            // Present inputs before acceptance edge E0
            @(negedge clk);

            data_in = payload;
            error_mask = mask;
            start = 1;

            // E0: transaction accepted
            @(posedge clk);
            #10;

            check_outputs(1, 0, previous_error);

            @(negedge clk);
            start = 0;

            // E1 to E17: processing
            for (cycle = 1; cycle <= 17; cycle++) begin
                @(posedge clk);
                #10;

                check_outputs(1, 0, previous_error);
            end

            // E18: completed result
            @(posedge clk);
            #10;

            check_outputs(1, 1, expected_error);

            previous_error = expected_error;

            // E19: return to IDLE
            @(posedge clk);
            #10;

            check_outputs(0, 0, previous_error);

            passed++;

            if (passed % 1000 == 0)
                $display(
                    "Progress: %0d/%0d",
                    passed, TOTAL_VECTORS
                );
        end
    endtask

    initial begin

        if ($test$plusargs("wave")) begin
            $dumpfile("build/crc_core_gls.vcd");
            $dumpvars(
                0,
                clk, rst, start,
                data_in, error_mask,
                busy, done, error
            );
        end

        $display("CRC-16 POST-ROUTE GATE-LEVEL TEST");

        // Synchronous reset
        repeat (2) @(posedge clk);
        #10;

        check_outputs(0, 0, 0);

        @(negedge clk);
        rst = 0;

        vector_file = $fopen(
            "build/gls_vectors.txt", "r"
        );

        if (vector_file == 0)
            $fatal(1, "Cannot open GLS vectors");

        for (integer i = 0; i < TOTAL_VECTORS; i++) begin

            fields_read = $fscanf(
                vector_file,
                "%h %h %d",
                payload,
                mask,
                expected_error
            );

            if (fields_read != 3)
                $fatal(1, "Invalid vector at index %0d", i);

            run_transaction();

        end

        fields_read = $fscanf(
            vector_file,
            "%h %h %d",
            payload,
            mask,
            expected_error
        );

        if (fields_read != -1 &&
            !(fields_read == 0 && $feof(vector_file)))
            $fatal(1, "Unexpected extra vector data");

        $fclose(vector_file);

        // Confirm reset after completed transactions
        @(negedge clk);
        rst = 1;

        @(posedge clk);
        #10;

        check_outputs(0, 0, 0);

        $display("==============================");
        $display("Total vectors: %0d", TOTAL_VECTORS);
        $display("Passed:        %0d", passed);
        $display("Failed:        0");
        $display("GATE-LEVEL SIMULATION: PASS");
        $display("==============================");

        $finish;

    end

    initial begin
        #20_000_000;
        $fatal(1, "Simulation watchdog timeout");
    end

endmodule
