`timescale 1ns/1ps

module tb_crc_core_control;

    logic clk = 0;
    logic rst = 0;
    logic start = 0;

    logic [7:0] data_in = 0;
    logic [23:0] error_mask = 0;

    logic busy;
    logic done;
    logic error;

    localparam int IDLE     = 0;
    localparam int GENERATE = 1;
    localparam int INJECT   = 2;
    localparam int VERIFY   = 3;
    localparam int COMPARE  = 4;
    localparam int DONE     = 5;

    // Functional coverage registers.
    logic [5:0] state_seen = 0;
    logic [35:0] transition_seen = 0;
    logic [5:0] reset_seen = 0;

    integer previous_state = -1;
    integer transition_count = 0;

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

    // Convert numerical FSM state to readable text.
    function automatic string state_name(input int s);

        case (s)
            IDLE:     return "IDLE";
            GENERATE: return "GENERATE";
            INJECT:   return "INJECT";
            VERIFY:   return "VERIFY";
            COMPARE:  return "COMPARE";
            DONE:     return "DONE";
            default:  return "UNKNOWN";
        endcase

    endfunction

    // Sample one rising clock edge and collect coverage.
    task automatic tick;

        integer current_state;
        integer transition_id;

        @(posedge clk);
        #1;

        if (^dut.u_controller.state === 1'bx)
            $fatal(1, "FAIL: Unknown FSM state");

        current_state = int'(dut.u_controller.state);

        if (current_state < 0 || current_state > 5)
            $fatal(1, "FAIL: Illegal FSM state");

        state_seen[current_state] = 1'b1;

        if (previous_state >= 0) begin

            if (rst) begin

                if (current_state != IDLE)
                    $fatal(1, "FAIL: Reset transition");

                reset_seen[previous_state] = 1'b1;

            end
            else begin

                transition_id =
                    previous_state * 6 + current_state;

                case (transition_id)

                    0, 1, 7, 8, 15,
                    21, 22, 29, 30: begin

                        transition_seen[transition_id] = 1'b1;

                    end

                    default:
                        $fatal(1,
                            "FAIL: Illegal transition %s -> %s",
                            state_name(previous_state),
                            state_name(current_state)
                        );

                endcase

            end

        end

        previous_state = current_state;

    endtask

    // Verify the current FSM state.
    task automatic check_state(input int expected);

        if (int'(dut.u_controller.state) != expected)
            $fatal(1,
                "FAIL: Expected state %s, actual %s",
                state_name(expected),
                state_name(int'(dut.u_controller.state))
            );

    endtask

    // Apply reset with a simultaneous start request.
    task automatic reset_core;

        @(negedge clk);

        rst = 1;
        start = 1;
        data_in = 8'hFF;
        error_mask = 24'hFFFFFF;

        tick();

        check_state(IDLE);

        if ({busy, done, error} !== 3'b000)
            $fatal(1, "FAIL: Reset status outputs");

        if (dut.u_controller.bit_index !== 3'd7)
            $fatal(1, "FAIL: Reset bit counter");

        if (dut.u_datapath.payload_reg !== 8'h00)
            $fatal(1, "FAIL: Reset payload register");

        if (dut.u_datapath.mask_reg !== 24'h000000)
            $fatal(1, "FAIL: Reset mask register");

        if (dut.u_datapath.received_crc !== 16'h0000)
            $fatal(1, "FAIL: Reset received CRC");

        if (dut.u_datapath.crc_value !== 16'hFFFF)
            $fatal(1, "FAIL: Reset CRC engine");

        @(negedge clk);

        rst = 0;
        start = 0;

        tick();

        check_state(IDLE);

        if ({busy, done, error} !== 3'b000)
            $fatal(1, "FAIL: Reset recovery");

    endtask

    // Start a transaction using the known A5 payload.
    task automatic launch(input logic [23:0] mask);

        @(negedge clk);

        data_in = 8'hA5;
        error_mask = mask;
        start = 1;

        tick();

        check_state(GENERATE);

        if ({busy, done} !== 2'b10)
            $fatal(1, "FAIL: Transaction acceptance");

        if (dut.u_datapath.payload_reg !== 8'hA5)
            $fatal(1, "FAIL: Payload capture");

        if (dut.u_datapath.mask_reg !== mask)
            $fatal(1, "FAIL: Mask capture");

    endtask

    // Expected state after each transaction cycle.
    function automatic int expected_state(input int cycle);

        if (cycle <= 7)
            return GENERATE;

        if (cycle == 8)
            return INJECT;

        if (cycle <= 16)
            return VERIFY;

        if (cycle == 17)
            return COMPARE;

        if (cycle == 18)
            return DONE;

        return IDLE;

    endfunction

    // Complete a transaction with optional input interference.
    task automatic run_transaction(
        input logic [23:0] mask,
        input logic expected_error,
        input bit stress_inputs
    );

        logic previous_error;

        previous_error = error;

        launch(mask);

        if (error !== previous_error)
            $fatal(1, "FAIL: Error changed at acceptance");

        for (int cycle = 1; cycle <= 19; cycle++) begin

            @(negedge clk);

            if (stress_inputs) begin

                // Attempt additional requests while busy.
                start = 1;

                // Change inputs after the original request.
                data_in = 8'h00;
                error_mask = ~mask;

            end
            else begin

                start = 0;

            end

            tick();

            check_state(expected_state(cycle));

            if (busy !== (cycle < 19))
                $fatal(1, "FAIL: Busy timing");

            if (done !== (cycle == 18))
                $fatal(1, "FAIL: Done timing");

            if (cycle < 18) begin

                if (error !== previous_error)
                    $fatal(1, "FAIL: Premature error update");

            end
            else begin

                if (error !== expected_error)
                    $fatal(1, "FAIL: Final error result");

            end

            // External mask changes must not affect the core.
            if (dut.u_datapath.mask_reg !== mask)
                $fatal(1, "FAIL: Stored mask changed");

            // Verify generated CRC before injection.
            if (cycle == 8) begin

                if (dut.u_datapath.crc_value !== 16'h04BF)
                    $fatal(1, "FAIL: Generated CRC");

                if (dut.u_datapath.payload_reg !== 8'hA5)
                    $fatal(1, "FAIL: Stored payload changed");

            end

            // Verify the stored received frame.
            if (cycle == 9) begin

                if ({
                    dut.u_datapath.payload_reg,
                    dut.u_datapath.received_crc
                } !== (24'hA504BF ^ mask))
                    $fatal(1, "FAIL: Received frame");

            end

            // Verify the recalculated CRC.
            if (cycle == 17) begin

                if (mask == 24'h010000) begin

                    if (dut.u_datapath.crc_value !== 16'h149E)
                        $fatal(1, "FAIL: Verification CRC");

                end
                else begin

                    if (dut.u_datapath.crc_value !== 16'h04BF)
                        $fatal(1, "FAIL: Verification CRC");

                end

            end

        end

        // Remove start before another IDLE acceptance edge.
        @(negedge clk);
        start = 0;

        // Ensure no busy-time request was queued.
        repeat (3) begin

            tick();

            check_state(IDLE);

            if ({busy, done} !== 2'b00)
                $fatal(1, "FAIL: Unexpected queued transaction");

            if (error !== expected_error)
                $fatal(1, "FAIL: Error retention");

        end

        $display(
            "PASS: Transaction Mask=%06h Stress=%b Error=%b",
            mask, stress_inputs, error
        );

    endtask

    // Test reset from a selected FSM state.
    task automatic test_reset_from(input int target);

        integer offset;

        // Establish a completed error result before reset.
        run_transaction(24'h010000, 1'b1, 1'b0);

        if (target != IDLE) begin

            launch(24'h010000);

            case (target)
                GENERATE: offset = 0;
                INJECT:   offset = 8;
                VERIFY:   offset = 9;
                COMPARE:  offset = 17;
                DONE:     offset = 18;
                default:  offset = 0;
            endcase

            for (int i = 1; i <= offset; i++) begin

                @(negedge clk);
                start = 0;

                tick();

            end

        end

        check_state(target);

        reset_core();

        $display(
            "PASS: Reset from %s",
            state_name(target)
        );

        // Confirm the core operates correctly after reset.
        run_transaction(24'h000000, 1'b0, 1'b0);

        $display(
            "PASS: Recovery after reset from %s",
            state_name(target)
        );

    endtask

    initial begin

        $dumpfile("build/crc_core_control.vcd");
        $dumpvars(0, tb_crc_core_control);

        $display("CRC-16 CONTROLLER VERIFICATION");
        $display("--------------------------------");

        // Initial reset.
        reset_core();

        $display("PASS: Initial reset");

        // Normal transactions.
        run_transaction(24'h000000, 1'b0, 1'b0);
        run_transaction(24'h010000, 1'b1, 1'b0);

        // Busy protection and input latching.
        run_transaction(24'h010000, 1'b1, 1'b1);
        run_transaction(24'h000000, 1'b0, 1'b1);

        $display("PASS: Busy request protection");
        $display("PASS: Input latching protection");

        // Reset from all six legal FSM states.
        for (int s = 0; s < 6; s++)
            test_reset_from(s);

        // Verify state coverage.
        if (state_seen !== 6'b111111)
            $fatal(1, "FAIL: Incomplete state coverage");

        // Count observed normal transitions.
        for (int i = 0; i < 36; i++) begin

            if (transition_seen[i])
                transition_count++;

        end

        if (transition_count != 9)
            $fatal(1, "FAIL: Incomplete transition coverage");

        if (reset_seen !== 6'b111111)
            $fatal(1, "FAIL: Incomplete reset coverage");

        $display("");
        $display("FSM COVERAGE SUMMARY");
        $display("--------------------------------");
        $display("States covered      : 6/6");
        $display("Normal transitions  : %0d/9",
                 transition_count);
        $display("Reset transitions   : 6/6");
        $display("State coverage      : 100%%");
        $display("Transition coverage : 100%%");
        $display("Reset coverage      : 100%%");
        $display("--------------------------------");
        $display("PASS: All controller verification tests");

        $finish;

    end

    initial begin

        #200000;
        $fatal(1, "FAIL: Global simulation timeout");

    end

endmodule
