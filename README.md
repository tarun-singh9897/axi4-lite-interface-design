# AXI4-Lite Slave Interface Design and RTL-to-GDSII Implementation

A parameterized AXI4-Lite Slave Interface designed using SystemVerilog, verified through simulation, synthesized using Yosys, and physically implemented using OpenROAD with the Sky130HD standard-cell library.

## Project Overview

This project implements a 32-bit AXI4-Lite slave interface with a memory-mapped register bank containing 16 configurable 32-bit registers.

The design supports independent AXI4-Lite read and write channels, byte-level write strobes, address validation, response generation, and reset functionality.

The complete design flow covers RTL development, functional verification, logic synthesis, physical design, timing analysis, and final GDSII generation.

## Key Features

- 32-bit address and data interfaces.
- 16 memory-mapped 32-bit registers.
- Independent AXI4-Lite read and write channels.
- Write address and write data handshaking.
- Byte-enable support through `WSTRB`.
- Read and write response generation.
- Address alignment and range validation.
- `OKAY` and `DECERR` response handling.
- Asynchronous active-low reset.
- Concurrent read and write verification.
- RTL-to-GDSII implementation using Sky130HD.

## Architecture

The design consists of four main RTL modules:

| Module | Description |
|---|---|
| `axi4_lite_slave.sv` | Top-level integration of the AXI4-Lite slave. |
| `axi_write_controller.sv` | Handles write address, write data, and write response channels. |
| `axi_read_controller.sv` | Handles read address and read data channels. |
| `axi_register_bank.sv` | Implements the 16 × 32-bit memory-mapped register bank. |

### AXI4-Lite Channels

The interface contains five independent logical channels:

1. **Write Address (AW):** Receives the write address.
2. **Write Data (W):** Receives write data and byte strobes.
3. **Write Response (B):** Returns the write response.
4. **Read Address (AR):** Receives the read address.
5. **Read Data (R):** Returns read data and the read response.

### Architecture Diagram

```text
                 AXI4-Lite Slave Interface
                           |
             +-------------+-------------+
             |                           |
      Write Controller             Read Controller
             |                           |
             +-------------+-------------+
                           |
                    Register Bank
                      16 x 32-bit
```

## Verification

Functional verification was performed using Icarus Verilog testbenches.

| Testbench | Verification objective | Result |
|---|---|---|
| `axi4_lite_slave_tb.sv` | Directed read and write transactions | PASS |
| `axi_reset_tb.sv` | Reset functionality | PASS |
| `axi_random_tb.sv` | 100 randomized valid transactions | PASS |
| `axi_invalid_addr_tb.sv` | Invalid and unaligned address handling | PASS |
| `axi_concurrent_tb.sv` | Concurrent read and write operations | PASS |

### Verification Highlights

- 100 randomized valid read/write transactions completed with zero errors.
- Invalid accesses generated `DECERR` responses.
- Invalid writes did not alias valid registers.
- Reset behavior was verified.
- Concurrent read and write operations were tested.

## Simulation Waveforms

GTKWave was used to inspect AXI4-Lite channel activity, handshake signals, addresses, data, strobes, and response signals.

### Full Waveform

![AXI4-Lite Full Waveform](docs/image/axi4_lite_slave_waveform.png)

### Zoomed Waveform

![AXI4-Lite Zoomed Waveform](docs/image/axi4_lite_slave_waveform1.png)

## Synthesis

Logic synthesis was performed using Yosys with the Sky130HD standard-cell library.

| Metric | Result |
|---|---:|
| Synthesized standard cells | 2,257 |
| Synthesis area | 30,807.0464 µm² |

## Physical Design: RTL-to-GDSII

The physical implementation was performed using the OpenROAD Flow Scripts (ORFS).

### Implementation Flow

```text
SystemVerilog RTL
       |
       v
   Yosys Synthesis
       |
       v
    Floorplanning
       |
       v
   Global Placement
       |
       v
 Clock Tree Synthesis
       |
       v
    Global Routing
       |
       v
   Detailed Routing
       |
       v
   Final GDSII
```

### Physical Design Configuration

| Parameter | Value |
|---|---|
| Platform | Sky130HD |
| Design name | axi4_lite_slave |
| Core utilization target | 40% |
| Final reported utilization | 46% |
| Clock signal | ACLK |

## Final PPA Results

The final physical-design reports provide the following results:

| Parameter | Result |
|---|---:|
| Final area | 34,866 µm² |
| Final utilization | 46% |
| Minimum clock period | 5.11 ns |
| Maximum frequency | 195.70 MHz |
| Worst slack | +4.89 ns |
| WNS | 0 ns |
| TNS | 0 ns |
| Total estimated power | 6.26 mW |

**Power estimation note:** The reported power is an OpenROAD vectorless estimate. It is not based on VCD-annotated simulation activity and should not be interpreted as measured or activity-based power.

## Physical Layout

The final GDSII layout was generated using the OpenROAD physical-design flow and inspected using KLayout.

### Full Layout

![AXI4-Lite Full Layout](docs/image/axi4_lite_slave_final_layout.png)

### Zoomed Layout

![AXI4-Lite Zoomed Layout](docs/image/axi4_lite_slave_final_layout1.png)

## Tools and Technologies

| Tool / Technology | Purpose |
|---|---|
| SystemVerilog | RTL design |
| Icarus Verilog | Functional simulation |
| GTKWave | Waveform visualization |
| Yosys | Logic synthesis |
| OpenROAD | Physical design |
| OpenROAD Flow Scripts | RTL-to-GDSII automation |
| Sky130HD | Standard-cell technology |
| KLayout | GDSII layout visualization |
| Docker | EDA tool environment |

## Repository Structure

```text
axi4-lite-interface-design/
|
+-- rtl/
|   +-- axi4_lite_slave.sv
|   +-- axi_write_controller.sv
|   +-- axi_read_controller.sv
|   +-- axi_register_bank.sv
|
+-- tb/
|   +-- axi4_lite_slave_tb.sv
|   +-- axi_concurrent_tb.sv
|   +-- axi_invalid_addr_tb.sv
|   +-- axi_random_tb.sv
|   +-- axi_reset_tb.sv
|
+-- waveforms/
|
+-- sim/
|
+-- synthesis/
|   +-- netlist/
|   +-- reports/
|
+-- physical_design/
|   +-- config.mk
|   +-- constraint.sdc
|
+-- docs/
|   +-- image/
|       +-- axi4_lite_slave_final_layout.png
|       +-- axi4_lite_slave_final_layout1.png
|       +-- axi4_lite_slave_waveform.png
|       +-- axi4_lite_slave_waveform1.png
|
+-- reports/
|
+-- scripts/
|
+-- README.md
```

## Future Improvements

- Add protocol assertions and formal verification.
- Extend verification with additional randomized scenarios.
- Perform activity-based power estimation using simulation VCD data.
- Explore area, timing, and power optimization.
- Extend the register interface with additional peripheral functionality.

## Project Status

**Completed:** RTL design, functional simulation, randomized verification, synthesis, physical implementation, timing analysis, and final GDSII generation.

---
