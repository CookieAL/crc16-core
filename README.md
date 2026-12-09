# CRC-16 Error Detection Core

Tugas Besar Aplikasi Sistem Digital

## Project Overview

Design and implementation of a portable digital core
for data error detection using CRC-16, targeting
FPGA and ASIC implementation.

## Initial Specification

- Algorithm: CRC-16/IBM-3740
- Architecture: Bit-serial
- Polynomial: 0x1021
- Initial value: 0xFFFF
- Payload width: 8 bits
- CRC width: 16 bits
- Frame width: 24 bits
- Error injection: 24-bit XOR mask
- Target clock: 10 MHz
- FSM: 6 states
- ASIC PDK: SKY130A
- PPA priority: Low area

## Toolchain

- WSL2 Ubuntu
- Python 3
- Icarus Verilog
- GTKWave
- Verilator
- LibreLane 3.0.17
- Yosys 0.62
- OpenROAD
- OpenSTA
- KLayout

## Project Structure

- src/: Synthesizable RTL
- tb/: Golden model and testbench
- fpga/: FPGA implementation
- librelane/: ASIC implementation
- docs/: Documentation and evidence
- scripts/: Development automation
- build/: Temporary build outputs

## Development Status

Initial specification and environment verification completed.
RTL implementation pending.

Specifications may evolve during development and verification.
