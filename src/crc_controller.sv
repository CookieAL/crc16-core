`timescale 1ns/1ps

module crc_controller (
    input  logic       clk,
    input  logic       rst,
    input  logic       start,
    input  logic       crc_mismatch,

    // Datapath control signals
    output logic       load_inputs,
    output logic       inject,
    output logic       crc_init,
    output logic       crc_enable,
    output logic [2:0] bit_index,

    // External status outputs
    output logic       busy,
    output logic       done,
    output logic       error
);

    // FSM state definitions.
    typedef enum logic [2:0] {
        IDLE     = 3'd0,
        GENERATE = 3'd1,
        INJECT   = 3'd2,
        VERIFY   = 3'd3,
        COMPARE  = 3'd4,
        DONE     = 3'd5
    } state_t;

    state_t state;
    state_t next_state;

    // Sequential logic.
    always_ff @(posedge clk) begin
        if (rst) begin
            state     <= IDLE;
            bit_index <= 3'd7;
            error     <= 1'b0;
        end
        else begin
            state <= next_state;

            case (state)

                IDLE: begin
                    if (start)
                        bit_index <= 3'd7;
                end

                GENERATE: begin
                    if (bit_index != 3'd0)
                        bit_index <= bit_index - 3'd1;
                end

                INJECT: begin
                    bit_index <= 3'd7;
                end

                VERIFY: begin
                    if (bit_index != 3'd0)
                        bit_index <= bit_index - 3'd1;
                end

                COMPARE: begin
                    error <= crc_mismatch;
                end

                default: begin
                    // Retain register values.
                end

            endcase
        end
    end

    // Combinational next-state and output logic.
    always_comb begin

        // Default assignments prevent unintended latches.
        next_state  = state;
        load_inputs = 1'b0;
        inject      = 1'b0;
        crc_init    = 1'b0;
        crc_enable  = 1'b0;
        busy        = 1'b0;
        done        = 1'b0;

        case (state)

            IDLE: begin
                if (start) begin
                    load_inputs = 1'b1;
                    crc_init    = 1'b1;
                    next_state  = GENERATE;
                end
            end

            GENERATE: begin
                busy       = 1'b1;
                crc_enable = 1'b1;

                if (bit_index == 3'd0)
                    next_state = INJECT;
            end

            INJECT: begin
                busy       = 1'b1;
                inject     = 1'b1;
                crc_init   = 1'b1;
                next_state = VERIFY;
            end

            VERIFY: begin
                busy       = 1'b1;
                crc_enable = 1'b1;

                if (bit_index == 3'd0)
                    next_state = COMPARE;
            end

            COMPARE: begin
                busy       = 1'b1;
                next_state = DONE;
            end

            DONE: begin
                busy       = 1'b1;
                done       = 1'b1;
                next_state = IDLE;
            end

            default: begin
                next_state = IDLE;
            end

        endcase

    end

endmodule
