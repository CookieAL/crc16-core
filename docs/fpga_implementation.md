# CRC-16 FPGA Implementation

## 1. Implementation Overview

The FPGA implementation uses the original modular CRC-16 RTL
previously verified and archived under tag v1.0-rtl.

CRC configuration:
- CRC-16/IBM-3740
- Polynomial: 0x1021
- Initial value: 0xFFFF
- Payload width: 8 bits
- CRC width: 16 bits
- Frame width: 24 bits
- Architecture: Single bit-serial CRC engine
- Operating frequency: 10 MHz

Two separate Quartus projects are maintained:

1. crc16_fpga: Board-specific demonstration implementation.
2. crc16_benchmark: Standalone CRC-core performance benchmark.

The standalone benchmark preserves the unrestricted 24-bit
error-mask interface and excludes the PLL and demonstration
wrapper.

## 2. Development Environment

- FPGA family: Cyclone V
- Target device: 5CSEMA5F31C6
- Target board: Terasic DE1-SoC
- Quartus Prime Lite: 25.1std.0 Build 1129
- Questa Altera FPGA Starter Edition
- Icarus Verilog
- WSL Ubuntu

Physical board validation remains pending.

## 3. FPGA Architecture

The board-specific implementation includes:

- 50 MHz external reference clock
- PLL generating the 10 MHz system clock
- Three-stage reset synchronizer
- Two-stage switch and button synchronizers
- Push-button debounce logic
- Error-injection mode selection
- Original CRC core
- Retained transaction completion and error indicators
- Seven-segment hexadecimal display logic

The production debounce duration is 100,000 clock cycles,
equivalent to 10 ms at 10 MHz.

## 4. Physical Interface

| Interface | Function |
|---|---|
| CLOCK_50 | 50 MHz reference clock |
| SW[7:0] | Payload input |
| KEY[0] | System and PLL reset |
| KEY[1] | Start transaction |
| KEY[2] | Previous error mode |
| KEY[3] | Next error mode |
| LEDR[0] | Core busy |
| LEDR[1] | Latched completion |
| LEDR[2] | Latched error result |
| HEX0 | Lower payload digit |
| HEX1 | Upper payload digit |
| HEX2 | Selected error mode |

All 37 board-specific I/O pins are explicitly assigned.

Output electrical settings:
- I/O standard: 3.3-V LVTTL
- Current strength: 16 mA
- Slew rate setting: 1

## 5. Demonstration Error Modes

Reference payload: 0xA5.

| Mode | Error Mask | Expected Error |
|---|---|---|
| 0 | 0x000000 | 0 |
| 1 | 0x010000 | 1 |
| 2 | 0x000001 | 1 |
| 3 | 0x010001 | 1 |
| 4 | 0x00FFFF | 1 |
| 5 | 0x011021 | 0 |

Mode 5 demonstrates a deliberately selected undetectable
CRC error pattern, rather than a circuit malfunction.

The raw busy indication is too brief for reliable visual
observation at the 10 MHz operating frequency.

Payload switches should remain stable before starting a
transaction. The HEX displays show the current selection,
while the completion and error LEDs retain the last result.

## 6. Functional Verification

- Original comprehensive RTL verification: 8172 tests passed.
- FPGA demonstration verification using Icarus Verilog: PASS.
- FPGA demonstration verification using Questa: PASS.
- Complete top-level simulation with generated PLL model: PASS.
- PLL output period: 100 ns.
- PLL output frequency: 10 MHz.
- Error injection modes: 6/6 passed.
- Physical reset and PLL relock simulation: PASS.

The top-level testbench uses a reduced debounce parameter
to accelerate simulation.

Physical PLL acquisition time and hardware operation have
not been measured.

## 7. FPGA Resource Utilization

| Resource | Standalone CRC | Board Demonstration |
|---|---:|---:|
| ALMs | 43 | 104 |
| Registers | 84 | 162 |
| I/O pins | 38 | 37 |
| RAM blocks | 0 | 0 |
| DSP blocks | 0 | 0 |
| PLLs | 0 | 1 |

The standalone CRC occupies approximately 0.134 percent
of the available 32,070 ALMs.

The board demonstration occupies approximately 0.324 percent.

## 8. Timing Analysis

Target clock period: 100 ns.

### Standalone Internal Timing

| Timing Corner | Setup Slack (ns) | Hold Slack (ns) |
|---|---:|---:|
| Slow 1.1 V 85 C | 93.987 | 0.365 |
| Slow 1.1 V 0 C | 94.134 | 0.364 |
| Fast 1.1 V 85 C | 96.499 | 0.184 |
| Fast 1.1 V 0 C | 96.764 | 0.172 |

Estimated minimum internal period: 6.013 ns.
Estimated internal Fmax: 166.31 MHz.

The native Quartus Fmax report gives 35.01 MHz at the
worst reported slow corner. This is consistent with
the overall setup slack including external timing
assumptions.

The benchmark uses 20 ns input and output delays.

### Board Demonstration Timing

| Timing Corner | Setup Slack (ns) | Hold Slack (ns) |
|---|---:|---:|
| Slow 1.1 V 85 C | 95.767 | 0.316 |
| Slow 1.1 V 0 C | 95.847 | 0.293 |
| Fast 1.1 V 85 C | 97.465 | 0.177 |
| Fast 1.1 V 0 C | 97.697 | 0.161 |

Worst reported internal Fmax: 236.24 MHz.

Both implementations satisfy their reported setup and
hold requirements at the 10 MHz operating frequency.

Setup and hold TNS are zero.

The board-specific asynchronous inputs and visual outputs
use explicit timing exceptions. Internal synchronous
register paths remain analyzed.

Recovery and removal reports contain no analyzed paths.
This is not equivalent to verified recovery/removal closure.

## 9. Power Estimation

Power Analyzer method: post-fit vectorless estimation.

| Component | Standalone (mW) | Demonstration (mW) |
|---|---:|---:|
| Core dynamic | 0.14 | 10.67 |
| Core static | 411.24 | 415.11 |
| I/O thermal | 10.86 | 11.85 |
| Total thermal | 422.24 | 437.63 |

Default input activity:
- Standalone: 12.5 percent.
- Demonstration: 10 transitions per second.

Estimated junction temperatures:
- Standalone: 26.9 C.
- Demonstration: 27.0 C.

Power estimation confidence: Low for both implementations.

Vectorless activity coverage:
- Standalone: 85.1 percent.
- Demonstration: 95.5 percent.

No simulation activity file was supplied.

The HPS power contribution is not established. These estimates
do not represent total measured DE1-SoC board consumption.

The demonstration hierarchy report attributes 10.58 mW
to the PLL subsystem. Hierarchical and overall power
accounting metrics are retained separately.

## 10. FPGA and ASIC Comparison

| Metric | ASIC Core | FPGA Core | FPGA Demo |
|---|---:|---:|---:|
| Operating Frequency (MHz) | 10 | 10 | 10 |
| Internal Fmax Estimate (MHz) | 147.65 | 166.31 | 236.24 |
| Minimum Internal Period (ns) | 6.773 | 6.013 | 4.233 |
| Worst Internal Setup Slack (ns) | 93.227 | 93.987 | 95.767 |
| Worst Hold Slack (ns) | 0.112 | 0.172 | 0.161 |
| Registers | 74 | 84 | 162 |
| Standard Cells | 741 | N/A | N/A |
| ALMs | N/A | 43 | 104 |
| Transaction Latency (cycles) | 18 | 18 | 18 |
| Processing Latency (us) | 1.8 | 1.8 | 1.8 |
| Sustained Payload Throughput (Mbps) | 4 | 4 | 4 |
| Estimated Total Power (mW) | 0.0843129 | 422.24 | 437.63 |

The standalone FPGA benchmark is the primary comparison
against the standalone ASIC implementation.

ALMs and standard cells are different resource units.

Power estimates have different physical scopes, device
conditions, and switching-activity assumptions. Their
ratio is not an equivalent circuit energy-efficiency
measurement.

Fmax values are post-implementation estimates, not
measured operating frequencies.

## 11. Compilation Warnings

Board-specific implementation:
- Warning 18236: Processor allocation unspecified.
- Warning 292013: LogicLock subscription unavailable.

Standalone benchmark:
- Warning 292013: LogicLock subscription unavailable.
- Warning 15714: Incomplete electrical assignments.
- Critical Warning 169085: Automatically allocated data pins.

The standalone benchmark is not intended for programming
onto the physical DE1-SoC board.

The initial PLL generator reported a failure despite
producing implementation and simulation files. Subsequent
Quartus compilation and PLL simulation passed. The original
generation failure message was not independently resolved.

## 12. Implementation Evidence

- fpga/quartus/: Board-specific Quartus project.
- fpga/benchmark/: Standalone benchmark project.
- fpga/rtl/: FPGA wrappers.
- fpga/constraints/: Board timing constraints.
- fpga/questa/: Simulation scripts and waveform configuration.
- fpga/scripts/: Timing analysis scripts.
- fpga/reports/baseline/: Initial compilation evidence.
- fpga/reports/final/: Final board implementation evidence.
- fpga/reports/benchmark/: Standalone benchmark evidence.
- tb/tb_crc_fpga_demo.sv: Demonstration testbench.
- tb/tb_crc_fpga_top.sv: Integrated FPGA testbench.

## 13. Programming Artifact

Use only the board-specific programming file:

fpga/reports/final/crc_fpga_top.sof

Confirm the actual board model and FPGA device before
programming.

The standalone benchmark programming file must not be
used for physical board operation.

## 14. Implementation Status

- RTL verification: Complete.
- ASIC implementation: Complete with documented limitations.
- FPGA functional simulation: Complete.
- FPGA synthesis and fitting: Complete.
- Internal timing verification: Complete.
- FPGA power estimation: Complete, low confidence.
- Physical FPGA demonstration: Pending.
- Measured hardware power: Not available.
- Post-fit functional simulation: Netlist archived, not executed.

The FPGA milestone represents a compiled and simulated
implementation, not a completed physical hardware test.
