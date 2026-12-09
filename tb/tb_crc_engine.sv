`timescale 1ns/1ps

module tb_crc_engine;

    logic        clk = 0;
    logic        rst = 0;
    logic        init = 0;
    logic        enable = 0;
    logic        data_bit = 0;
    logic [15:0] crc_out;

    // 10 MHz clock, 100 ns period.
    always #50 clk = ~clk;

    crc_engine dut (
        .clk      (clk),
        .rst      (rst),
        .init     (init),
        .enable   (enable),
        .data_bit (data_bit),
        .crc_out  (crc_out)
    );

    task automatic initialize_crc;

        @(negedge clk);
        init = 1;
        enable = 0;

        @(posedge clk);
        #1;

        if (crc_out !== 16'hFFFF)
            $fatal(1, "FAIL: CRC initialization");

        @(negedge clk);
        init = 0;

    endtask

    task automatic test_byte(
        input logic [7:0] payload,
        input logic [15:0] expected_crc
    );

        initialize_crc();

        // Process data from MSB to LSB.
        for (int i = 7; i >= 0; i--) begin

            @(negedge clk);
            enable = 1;
            data_bit = payload[i];

            @(posedge clk);
            #1;

        end

        // Compare actual and expected CRC.
        if (crc_out !== expected_crc)
            $fatal(1,
                "FAIL: Payload=%02h Expected=%04h Actual=%04h",
                payload, expected_crc, crc_out);

        $display(
            "PASS: Payload=%02h Expected=%04h Actual=%04h",
            payload, expected_crc, crc_out);

        // Disable processing and verify register hold.
        @(negedge clk);
        enable = 0;

        repeat (3) @(posedge clk);
        #1;

        if (crc_out !== expected_crc)
            $fatal(1, "FAIL: CRC register hold");

    endtask

    initial begin

        $dumpfile("build/crc_engine.vcd");
        $dumpvars(0, tb_crc_engine);

        // Test synchronous reset.
        rst = 1;

        repeat (2) @(posedge clk);
        #1;

        if (crc_out !== 16'hFFFF)
            $fatal(1, "FAIL: Reset");

        @(negedge clk);
        rst = 0;

        $display("PASS: Reset");

        // Expected values verified by the Python golden model.
        test_byte(8'h00, 16'hE1F0);
        test_byte(8'hFF, 16'hFF00);
        test_byte(8'hA5, 16'h04BF);
        test_byte(8'hA4, 16'h149E);

        $display("PASS: Register hold");
        $display("PASS: All CRC engine unit tests");

        $finish;

    end

    // Prevent an indefinitely running simulation.
    initial begin
        #100000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
