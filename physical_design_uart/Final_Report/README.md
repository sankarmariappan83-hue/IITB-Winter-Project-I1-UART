# IIT Bombay Winter Project — I-1
## Physical Design of UART using OpenROAD

### 1. Project Overview

This project implements and verifies a UART (Universal Asynchronous Receiver/Transmitter) design and completes its RTL-to-GDSII physical-design flow using the OpenROAD Flow Scripts (ORFS).

The design uses the SKY130HD standard-cell platform. The physical-design flow includes RTL synthesis, floorplanning, placement, clock-tree synthesis, global routing, detailed routing, filler-cell insertion, and final GDSII generation.

### 2. Tools and Environment

| Tool / Component | Version or Configuration |
|---|---|
| Operating System | Ubuntu 24.04.5 LTS |
| Physical-design flow | OpenROAD Flow Scripts |
| Technology platform | SKY130HD |
| OpenROAD | 26Q3-771-g7cfb2105c9 |
| Yosys | 0.71+230 |
| Icarus Verilog | 14.0 (development version) |
| KLayout | 0.28.16 |
| Crucible environment selection | uart-pd |

### 3. UART Design Description

The UART design contains transmitter and receiver functionality.

The main design features are:

- 8-bit parallel data transmission and reception.
- Serial transmission through the TX output.
- Serial reception through the RX input.
- 8N1 UART frame format.
- AXI-stream-style valid and ready handshaking.
- Transmitter busy and receiver busy status.
- Receive framing-error detection.
- Receive overrun-error detection.

The design source files are:

- `uart.v`
- `uart_tx.v`
- `uart_rx.v`

### 4. RTL Verification

The UART testbench was developed using Verilog and simulated using Icarus Verilog.

Six verification tests were completed successfully.

| Test ID | Verification Description | Result |
|---|---|---|
| F1 | Reset verification | PASS |
| F2 | UART transmitter test using 0xA5 | PASS |
| F3 | UART receiver test using 0x3C | PASS |
| F4 | 256-byte UART loopback test | PASS |
| F5 | UART framing-error detection | PASS |
| F6 | UART overrun-error detection | PASS |

The 256-byte loopback test completed with zero data mismatches.

**Overall RTL regression result: ALL SIX TESTS PASSED.**

The testbench and simulation output are available in the `RTL_Verification` directory.

### 5. Physical Design Configuration

The physical-design flow was executed using the SKY130HD platform.

The main configuration parameters were:

| Parameter | Value |
|---|---|
| Design name | uart |
| Platform | sky130hd |
| Clock period | 10 ns |
| Clock frequency corresponding to constraint | 100 MHz |
| Target placement utilization | 40% |
| Input delay | 2 ns |
| Output delay | 2 ns |

The clock and I/O timing constraints are defined in `constraint.sdc`.

### 6. Physical Design Flow

The following physical-design stages were completed:

1. RTL synthesis using Yosys.
2. Floorplanning.
3. Macro and tap-cell placement.
4. Power-distribution network generation.
5. Global placement.
6. I/O placement.
7. Placement optimization.
8. Detailed placement.
9. Clock-tree synthesis.
10. Global routing.
11. Detailed routing.
12. Filler-cell insertion.
13. GDS merging and final GDSII generation.
14. Final design reporting.

The final GDSII file was generated as:

`6_final.gds`

The layout was opened and inspected using KLayout.

### 7. Final Physical Design Results

The following values were collected from the final OpenROAD report.

| Metric | Result |
|---|---:|
| Standard-cell area | 5,534.06 µm² |
| Core area | 11,418.5 µm² |
| Die area | 12,167.2 µm² |
| Standard-cell utilization | 48.47% |
| Standard-cell instances | 724 |
| Total instances reported | 1,844 |
| Setup worst slack | +5.4532 ns |
| Hold worst slack | +0.469613 ns |
| Setup TNS | 0 |
| Hold TNS | 0 |
| Maximum reported frequency | 356.524 MHz |
| Setup clock skew | 4.753 ps |
| Estimated total power | 1.45704 mW |
| Final flow errors | 0 |

The power value is an estimate reported by the physical-design tool, not a measurement from fabricated hardware.

### 8. Timing and Warning Analysis

The final timing report shows positive setup and hold worst slack, with zero setup and hold total negative slack.

The flow reported the warning:

`STA-0450: virtual clock vclk_core_clock can not be propagated.`

The SDC defines a physical clock named `core_clock` and a virtual clock named `vclk_core_clock` for I/O delay constraints. A virtual clock does not have a physical clock-tree path inside the design, so it cannot be propagated like the physical clock.

This warning was retained in the project documentation rather than suppressing it by removing the virtual clock constraint.

The final report recorded zero flow errors and one warning.

### 9. Project Evidence

The project folder contains:

- Tool installation record.
- Tool version record.
- Day-0 environment and project validation log.
- UART RTL testbench.
- Passing RTL regression log.
- Physical-design configuration file.
- SDC timing constraints.
- Physical-design stage logs.
- Final OpenROAD metrics report.
- Final GDSII layout.
- KLayout layout screenshot.

### 10. Conclusion

The UART RTL design was successfully compiled and verified using Icarus Verilog. All six regression tests passed, including transmitter, receiver, loopback, framing-error, and overrun-error verification.

The UART design also completed the OpenROAD physical-design flow using the SKY130HD platform. The final GDSII file was generated and inspected using KLayout.

The project demonstrates the RTL verification and digital physical-design process, from RTL source preparation through final layout generation.
