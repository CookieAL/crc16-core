# Technical Specification v1.0

## CRC Parameters

| Parameter | Value |
|---|---|
| Algorithm | CRC-16/IBM-3740 |
| Width | 16 |
| Polynomial | 0x1021 |
| Initial value | 0xFFFF |
| RefIn | False |
| RefOut | False |
| XorOut | 0x0000 |
| Check value | 0x29B1 |
| Bit order | MSB first |

## Architecture

A single bit-serial CRC engine is reused for CRC
generation and verification.

The transmitted frame consists of an 8-bit payload
and a 16-bit CRC.

Frame TX = {payload, generated CRC}
Frame RX = Frame TX XOR error mask

The CRC is recalculated from the received payload
and compared with the received CRC.

## Interface

| Signal | Direction | Width |
|---|---|---|
| clk | Input | 1 |
| rst | Input | 1 |
| start | Input | 1 |
| data_in | Input | 8 |
| error_mask | Input | 24 |
| busy | Output | 1 |
| done | Output | 1 |
| error | Output | 1 |

## FSM

IDLE -> GENERATE -> INJECT -> VERIFY -> COMPARE -> DONE -> IDLE

## Control Behavior

- Active-high synchronous reset.
- Inputs are latched when start is accepted in IDLE.
- New requests are ignored outside IDLE.
- CRC generation requires 8 processing cycles.
- CRC verification requires 8 processing cycles.
- Done is asserted for one clock cycle.
- Busy is asserted outside IDLE.
- Error retains the latest completed result until
  reset or the next completed transaction.

## Implementation Targets

- Target clock: 10 MHz
- Clock period: 100 ns
- Single clock domain
- Synthesizable SystemVerilog
- Enum-based FSM
- Zero unintended latches
- Clean Verilator lint
- Complete defined FSM state and transition coverage
- Zero DRC violations
- Zero LVS mismatches
- Zero setup and hold timing violations

## Revision History

v1.0 - Initial development specification.
