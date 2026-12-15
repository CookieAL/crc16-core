`timescale 1ns/1ps

module crc_fpga_demo #(
    parameter integer DEBOUNCE_CYCLES = 100000
)(
    input  logic       clk,
    input  logic       rst,
    input  logic [7:0] sw,
    input  logic [2:0] key_n,

    output wire  [2:0] led,
    output wire  [6:0] hex0,
    output wire  [6:0] hex1,
    output wire  [6:0] hex2
);

    localparam integer COUNT_W =
        (DEBOUNCE_CYCLES > 1) ?
        $clog2(DEBOUNCE_CYCLES) : 1;

    // Input synchronization
    logic [7:0] sw_meta, sw_sync;
    logic [2:0] key_meta, key_sync;

    always_ff @(posedge clk) begin
        if (rst) begin
            sw_meta  <= 8'h00;
            sw_sync  <= 8'h00;
            key_meta <= 3'b111;
            key_sync <= 3'b111;
        end else begin
            sw_meta  <= sw;
            sw_sync  <= sw_meta;
            key_meta <= key_n;
            key_sync <= key_meta;
        end
    end

    // Active-low button debounce
    logic [2:0] key_stable;
    logic [2:0] key_previous;

    logic [COUNT_W-1:0] debounce_count [0:2];

    wire [2:0] key_pressed;

    assign key_pressed = key_stable & ~key_previous;

    always_ff @(posedge clk) begin
        if (rst) begin
            key_stable   <= 3'b000;
            key_previous <= 3'b000;

            for (integer i = 0; i < 3; i++) begin
                debounce_count[i] <= '0;
            end
        end else begin
            key_previous <= key_stable;

            for (integer i = 0; i < 3; i++) begin

                if ((~key_sync[i]) == key_stable[i]) begin
                    debounce_count[i] <= '0;

                end else if (
                    debounce_count[i] ==
                    COUNT_W'(DEBOUNCE_CYCLES - 1)
                ) begin

                    key_stable[i] <= ~key_sync[i];
                    debounce_count[i] <= '0;

                end else begin
                    debounce_count[i] <=
                        debounce_count[i] + 1'b1;
                end

            end
        end
    end

    // Error-mode selection
    logic [2:0] mode;
    logic [23:0] error_mask;

    wire core_start;
    wire core_busy;
    wire core_done;
    wire core_error;

    always_ff @(posedge clk) begin
        if (rst) begin
            mode <= 3'd0;

        end else if (!core_busy) begin

            case (key_pressed)

                3'b010: begin
                    if (mode == 3'd0)
                        mode <= 3'd5;
                    else
                        mode <= mode - 1'b1;
                end

                3'b100: begin
                    if (mode == 3'd5)
                        mode <= 3'd0;
                    else
                        mode <= mode + 1'b1;
                end

                default: begin
                    mode <= mode;
                end

            endcase

        end
    end

    // Error-mask decoder
    always_comb begin
        case (mode)
            3'd0: error_mask = 24'h000000;
            3'd1: error_mask = 24'h010000;
            3'd2: error_mask = 24'h000001;
            3'd3: error_mask = 24'h010001;
            3'd4: error_mask = 24'h00FFFF;
            3'd5: error_mask = 24'h011021;

            default:
                error_mask = 24'h000000;
        endcase
    end

    // Start only on a debounced button press
    // Ignore simultaneous button commands
    assign core_start =
        !rst &&
        !core_busy &&
        (key_pressed == 3'b001);

    // Original portable CRC core
    crc_core u_crc_core (
        .clk        (clk),
        .rst        (rst),
        .start      (core_start),
        .data_in    (sw_sync),
        .error_mask (error_mask),
        .busy       (core_busy),
        .done       (core_done),
        .error      (core_error)
    );

    // Retain completed results for human observation
    logic done_latched;
    logic error_latched;

    always_ff @(posedge clk) begin
        if (rst) begin
            done_latched  <= 1'b0;
            error_latched <= 1'b0;

        end else if (core_start) begin
            done_latched  <= 1'b0;
            error_latched <= 1'b0;

        end else if (core_done) begin
            done_latched  <= 1'b1;
            error_latched <= core_error;
        end
    end

    // LED outputs
    assign led[0] = core_busy;
    assign led[1] = done_latched;
    assign led[2] = error_latched;

    // Active-low seven-segment decoder
    function automatic logic [6:0] hex_decode(
        input logic [3:0] value
    );
        case (value)
            4'h0: hex_decode = 7'b1000000;
            4'h1: hex_decode = 7'b1111001;
            4'h2: hex_decode = 7'b0100100;
            4'h3: hex_decode = 7'b0110000;
            4'h4: hex_decode = 7'b0011001;
            4'h5: hex_decode = 7'b0010010;
            4'h6: hex_decode = 7'b0000010;
            4'h7: hex_decode = 7'b1111000;
            4'h8: hex_decode = 7'b0000000;
            4'h9: hex_decode = 7'b0010000;
            4'hA: hex_decode = 7'b0001000;
            4'hB: hex_decode = 7'b0000011;
            4'hC: hex_decode = 7'b1000110;
            4'hD: hex_decode = 7'b0100001;
            4'hE: hex_decode = 7'b0000110;
            4'hF: hex_decode = 7'b0001110;

            default:
                hex_decode = 7'b1111111;
        endcase
    endfunction

    assign hex0 = hex_decode(sw_sync[3:0]);
    assign hex1 = hex_decode(sw_sync[7:4]);
    assign hex2 = hex_decode({1'b0, mode});

endmodule
