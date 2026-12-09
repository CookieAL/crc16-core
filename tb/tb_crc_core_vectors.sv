`timescale 1ns/1ps

module tb_crc_core_vectors;

    logic clk = 0;
    logic rst = 0;
    logic start = 0;

    logic [7:0] data_in = 0;
    logic [23:0] error_mask = 0;

    logic busy;
    logic done;
    logic error;

    integer vector_file;
    integer fields_read;

    integer category;
    integer total_tests = 0;

    integer passed [0:5];

    logic [7:0] vector_payload;
    logic [23:0] vector_mask;
    logic [15:0] expected_tx_crc;
    logic [23:0] expected_rx_frame;
    logic [15:0] expected_calc_crc;
    logic expected_error;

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

    task automatic run_vector;

        logic previous_error;

        wait (busy == 0);

        @(negedge clk);

        previous_error = error;

        data_in = vector_payload;
        error_mask = vector_mask;
        start = 1;

        // Accept transaction.
        @(posedge clk);
        #1;

        if ({busy, done} !== 2'b10)
            $fatal(1, "FAIL: Transaction acceptance");

        if (error !== previous_error)
            $fatal(1, "FAIL: Premature error update");

        if (dut.u_controller.state !== 3'd1)
            $fatal(1, "FAIL: Expected GENERATE state");

        @(negedge clk);
        start = 0;

        // Check all 18 transaction processing cycles.
        for (int cycle = 1; cycle <= 18; cycle++) begin

            @(posedge clk);
            #1;

            if (busy !== 1'b1)
                $fatal(1, "FAIL: Unexpected busy behavior");

            if (done !== (cycle == 18))
                $fatal(1, "FAIL: Incorrect done timing");

            if ((cycle < 18) &&
                (error !== previous_error))
                $fatal(1, "FAIL: Error changed during processing");

            case (cycle)

                // Generation completed.
                8: begin

                    if (dut.u_controller.state !== 3'd2)
                        $fatal(1, "FAIL: Expected INJECT state");

                    if (dut.u_datapath.crc_value
                        !== expected_tx_crc)
                        $fatal(1,
                            "FAIL: TX CRC at vector %0d",
                            total_tests + 1
                        );

                    if (dut.u_datapath.injected_frame
                        !== expected_rx_frame)
                        $fatal(1,
                            "FAIL: Error injection at vector %0d",
                            total_tests + 1
                        );

                end

                // Received frame stored.
                9: begin

                    if (dut.u_controller.state !== 3'd3)
                        $fatal(1, "FAIL: Expected VERIFY state");

                    if ({
                        dut.u_datapath.payload_reg,
                        dut.u_datapath.received_crc
                    } !== expected_rx_frame)
                        $fatal(1,
                            "FAIL: RX frame at vector %0d",
                            total_tests + 1
                        );

                    if (dut.u_datapath.crc_value !== 16'hFFFF)
                        $fatal(1, "FAIL: CRC reinitialization");

                end

                // Verification completed.
                17: begin

                    if (dut.u_controller.state !== 3'd4)
                        $fatal(1, "FAIL: Expected COMPARE state");

                    if (dut.u_datapath.crc_value
                        !== expected_calc_crc)
                        $fatal(1,
                            "FAIL: Recalculated CRC at vector %0d",
                            total_tests + 1
                        );

                    if (dut.crc_mismatch !== expected_error)
                        $fatal(1, "FAIL: Comparator result");

                end

                // Transaction completed.
                18: begin

                    if (dut.u_controller.state !== 3'd5)
                        $fatal(1, "FAIL: Expected DONE state");

                    if (error !== expected_error)
                        $fatal(1,
                            "FAIL: Payload=%02h Mask=%06h Expected=%b Actual=%b",
                            vector_payload,
                            vector_mask,
                            expected_error,
                            error
                        );

                end

                default: begin
                end

            endcase

        end

        // Return to IDLE.
        @(posedge clk);
        #1;

        if ({busy, done} !== 2'b00)
            $fatal(1, "FAIL: Return to IDLE");

        if (dut.u_controller.state !== 3'd0)
            $fatal(1, "FAIL: Expected IDLE state");

        if (error !== expected_error)
            $fatal(1, "FAIL: Error result not retained");

        passed[category]++;
        total_tests++;

        if ((total_tests % 1000) == 0)
            $display(
                "Progress: %0d vectors passed",
                total_tests
            );

    endtask

    initial begin

        for (int i = 0; i < 6; i++)
            passed[i] = 0;

        rst = 1;

        repeat (2) @(posedge clk);
        #1;

        if ({busy, done, error} !== 3'b000)
            $fatal(1, "FAIL: Reset");

        @(negedge clk);
        rst = 0;

        vector_file = $fopen(
            "build/crc_vectors.txt", "r"
        );

        if (vector_file == 0)
            $fatal(1, "FAIL: Cannot open test vectors");

        $display("CRC-16 COMPREHENSIVE VERIFICATION");
        $display("--------------------------------");

        fields_read = $fscanf(
            vector_file,
            "%d %h %h %h %h %h %b",
            category,
            vector_payload,
            vector_mask,
            expected_tx_crc,
            expected_rx_frame,
            expected_calc_crc,
            expected_error
        );

        while (fields_read == 7) begin

            if (category < 0 || category > 5)
                $fatal(1, "FAIL: Invalid category");

            run_vector();

            fields_read = $fscanf(
                vector_file,
                "%d %h %h %h %h %h %b",
                category,
                vector_payload,
                vector_mask,
                expected_tx_crc,
                expected_rx_frame,
                expected_calc_crc,
                expected_error
            );

        end

	    if ((fields_read != -1) &&
		!((fields_read == 0) && $feof(vector_file))) begin
		$fatal(1,
			"FAIL: Invalid vector format. Fields=%0d Tests=%0d",
			fields_read, total_tests
);
	end

        $fclose(vector_file);

        if (total_tests != 8172)
            $fatal(1, "FAIL: Unexpected test count");

        if (passed[0] != 256  ||
            passed[1] != 6144 ||
            passed[2] != 276  ||
            passed[3] != 217  ||
            passed[4] != 255  ||
            passed[5] != 1024)
            $fatal(1, "FAIL: Category count mismatch");

        $display("");
        $display("VERIFICATION SUMMARY");
        $display("--------------------------------");
        $display("Clean payloads    : %0d", passed[0]);
        $display("Single-bit errors : %0d", passed[1]);
        $display("Double-bit errors : %0d", passed[2]);
        $display("Burst errors      : %0d", passed[3]);
        $display("Undetectable      : %0d", passed[4]);
        $display("Randomized errors : %0d", passed[5]);
        $display("--------------------------------");
        $display("Total passed      : %0d", total_tests);
        $display("Total failed      : 0");
        $display("PASS: All comprehensive vector tests");

        $finish;

    end

    // Global simulation timeout: 20 ms.
    initial begin
        #20000000;
        $fatal(1, "FAIL: Global simulation timeout");
    end

endmodule
