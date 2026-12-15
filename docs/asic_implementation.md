# CRC-16 ASIC Implementation

## Implementation Configuration

- Selected run: CRC_160_BUFFEROPT (Run 07)
- Technology: SKY130A, 130 nm
- Standard cell library: sky130_fd_sc_hd
- LibreLane version: 3.0.17
- Target frequency: 10 MHz
- Clock period: 100 ns
- Synthesis strategy: AREA 0
- Die dimensions: 160 x 160 um
- Placement slew repair margin: 60%
- Excluded cell: sky130_fd_sc_hd__clkdlybuf4s25_1
- RTL reference commit: a565299

## Performance

| Metric | Result |
|---|---:|
| Target clock frequency | 10 MHz |
| Estimated internal Fmax | 147.65 MHz |
| Minimum internal period | 6.7727 ns |
| Transaction latency | 18 cycles |
| Transaction interval | 20 cycles |
| Latency at target clock | 1.8 us |
| Maximum payload throughput | 4 Mbps |
| Setup worst slack | +73.732582 ns |
| Hold worst slack | +0.112277 ns |
| Setup WNS | 0 ns |
| Setup TNS | 0 ns |
| Hold WNS | 0 ns |
| Hold TNS | 0 ns |

## Power

| Metric | Result |
|---|---:|
| Internal power | 63.2739 uW |
| Switching power | 21.0186 uW |
| Leakage power | 0.0205 uW |
| Total estimated power | 84.3129 uW |

Power values are tool estimates, not measured silicon
power consumption.

## Area

| Metric | Result |
|---|---:|
| Die area | 25600 um2 |
| Core area | 20206.90 um2 |
| Standard cell area | 5426.45 um2 |
| Standard cell count | 741 |
| Sequential cells | 74 |
| Timing repair buffers | 133 |
| Clock buffers | 23 |
| Tap cells | 286 |
| Filler cells | 4168 |
| Total physical instances | 4909 |
| Core utilization | 26.8545% |
| Routed wire length | 10588 um |
| Routing vias | 2804 |

## Verification

- RTL simulation: 8172/8172 vectors passed.
- Gate-level simulation: 8172/8172 vectors passed.
- FSM state coverage: 6/6.
- FSM normal transition coverage: 9/9.
- FSM reset coverage: 6/6.
- Static timing analysis: 9/9 corners analyzed.
- Setup violations: 0.
- Hold violations: 0.
- Magic DRC errors: 0.
- KLayout DRC errors: 0.
- LVS errors: 0.
- Antenna violations: 0.
- Maximum capacitance violations: 0.
- VPWR power-grid connectivity: PASS.
- VGND power-grid connectivity: PASS.

## Critical Path

Worst setup corner:
max_ss_100C_1v60

Launch register:
_517_ (u_controller.state[0])

Capture register:
_486_ (u_datapath.received_crc[1])

Register-to-register setup slack:
93.227295 ns

The limiting internal timing path involves controller
to datapath control-signal distribution.

## Optimization

Ten physical implementation experiments were completed.

Run 07 was selected based on electrical violation
count, transition severity, physical efficiency,
timing performance and configuration simplicity.

Compared with the original 200 x 200 um baseline:

- Die area reduced by 36.00%.
- Standard cell area reduced by 3.84%.
- Routed wire length reduced by 11.33%.
- Estimated total power reduced by 0.84%.
- Maximum slew violation count reduced by 65.63%.

## Known Limitations

- 22 maximum slew violations remain across two
  driver networks in the worst slow corner.
- One maximum fanout violation remains at the root
  clock buffer.
- The general floating-net checker reports VPWR and
  VGND. Dedicated power-grid connectivity checks
  confirm that all shapes on both nets are connected.
- Six unannotated drivers correspond to dummy clock
  loads with unconnected output pins.
- LibreLane reports 446 TIMESCALEMOD warnings.
  Inspected warnings originate from generated
  black-box modules.
- External I/O timing uses generic assumed delays.
- Fmax is an internal post-route STA estimate,
  not a measured operating frequency.
- Gate-level simulation uses functional cell models
  without SDF timing back-annotation.
- Exhaustive formal RTL-to-netlist equivalence
  has not been performed.
- Complete production-level electrical signoff
  has not been achieved.

## Conclusion

The CRC-16 core was successfully implemented from RTL
to GDSII using LibreLane and SKY130A. The implementation
satisfies the current 10 MHz setup and hold timing
constraints, physical verification checks and tested
functional requirements.

The selected implementation is suitable for academic
evaluation with the documented electrical limitations.

## Evidence

Final implementation artifacts and verification reports:

docs/evidence/asic_final/

Optimization configurations:

librelane/

Analysis scripts:

scripts/
