# Asynchronous FIFO: RTL to GDSII (SKY130)

An 8-bit, 8-entry asynchronous FIFO in Verilog that moves data safely between two unrelated clock domains. It uses Gray-code pointers and 2-flop synchronizers, and it was taken through a complete RTL-to-GDSII flow on the open SKY130A process with LibreLane / OpenROAD.

![Final layout](screenshots/async_fifo.png)

## At a glance

| | |
|---|---|
| Data width / depth | 8 bits / 8 entries |
| Clock domains | `wclk` (write) and `rclk` (read), fully independent |
| Pointer scheme | 4-bit binary pointers (3 address bits + 1 lap bit), Gray-coded across the crossing |
| Synchronizers | 2 flip-flops per pointer bit |
| Reset | Active-low, one per domain (`wrst_n`, `rrst_n`) |
| Technology | SKY130A, `sky130_fd_sc_hd` |
| Flow | Yosys, OpenROAD, Magic, KLayout, Netgen via LibreLane |
| Layout result | DRC, LVS and antenna clean; positive setup and hold slack |

## How it works

A FIFO between two clocks has one problem to solve: each side needs to know how full the FIFO is, but the other side's pointer lives in a different clock domain. Sampling a multi-bit binary value across clocks can capture a value that never existed (for example, `011 -> 100` caught halfway as `111`).

The design avoids this in four steps:

1. **Binary pointers address the memory.** Each pointer has one extra "lap" bit, so the FIFO can tell *empty* (pointers identical) from *full* (same address, different lap).
2. **Pointers are converted to Gray code** (`gray = bin ^ (bin >> 1)`) before they cross. Only one bit changes per increment, so a sample taken mid-change is either the old or the new value, never a wrong one.
3. **Each Gray pointer passes through a 2-flop synchronizer** in the other domain. The second flop gives a metastable first flop a full clock cycle to settle.
4. **Flags are computed against the synchronized (delayed) pointer.**
   - `empty` (read side): next Gray read pointer equals the synchronized write pointer.
   - `full` (write side): next Gray write pointer equals the synchronized read pointer with its top two bits inverted.

Because the synchronized pointer is always a little old, the flags are *pessimistic*: `full` and `empty` can stay set a few cycles longer than strictly necessary, but the FIFO can never overflow or underflow.

### Block diagram

```text
        wclk domain                                         rclk domain
 ┌───────────────────────────┐                       ┌───────────────────────────┐
 │                           │   wptr (gray)         │                           │
 │   wptr_full               ├──────►┌──────────┐───►─┤   rptr_empty              │
 │   (write pointer,         │       │ sync_2ff │     │   (read pointer,          │
 │    full flag)             │       │ (w -> r) │     │    empty flag)            │
 │                           │       └──────────┘     │                           │
 │                           │       ┌──────────┐     │                           │
 │                           ├◄──────┤ sync_2ff ├◄────┤                           │
 │                           │       │ (r -> w) │ rptr (gray)                     │
 └──────┬──────────▲─────────┘       └──────────┘     └──────┬──────────▲─────────┘
        │ waddr    │ wfull                                   │ raddr    │ rempty
        │ winc     │                                         │ rinc     │
        ▼                    ┌────────────────┐                ▼
   write enable ────────────►│    fifomem     │◄─────────── read address
   wdata[7:0]  ─────────────►│   8 x 8 bits   ├──────────►  rdata[7:0]
                             └────────────────┘
```

## Interface

| Port | Dir | Width | Description |
|---|---|---|---|
| `wclk` | in | 1 | Write clock |
| `wrst_n` | in | 1 | Write-domain reset, active low |
| `winc` | in | 1 | Write request |
| `wdata` | in | 8 | Write data |
| `wfull` | out | 1 | FIFO full (write side) |
| `rclk` | in | 1 | Read clock |
| `rrst_n` | in | 1 | Read-domain reset, active low |
| `rinc` | in | 1 | Read request |
| `rdata` | out | 8 | Read data |
| `rempty` | out | 1 | FIFO empty (read side) |

## Modules

| File | Module | Role |
|---|---|---|
| `rtl/async_fifo.v` | `async_fifo` | Top level, connects everything |
| `rtl/fifomem.v` | `fifomem` | 8 x 8 storage, written on `wclk` |
| `rtl/fifo_wptr.v` | `wptr_full` | Write pointer, Gray conversion, `full` flag |
| `rtl/rptr_empty.v` | `rptr_empty` | Read pointer, Gray conversion, `empty` flag |
| `rtl/sync_2ff.v` | `sync_2ff` | 2-flop synchronizer for one pointer |
| `rtl/alternatives/fifomem_decoder.v` | `fifomem` | Alternative memory, same module name: compile only one |

Note: `fifo_wptr.v` contains the module `wptr_full`.

## Simulation

Testbenches are in `tb/`. `async_fifo_tb.v` (module `tb_async_fifo`) runs two rounds of 8 writes, checks that a 9th write is blocked when full, reads the data back in order, and checks that `empty` is set at the end. It uses unrelated clock periods (10 ns write, 14 ns read).

With ModelSim:

```bash
vlib work
vlog rtl/*.v tb/async_fifo_tb.v
vsim -c tb_async_fifo -do "run -all; quit -f"
```

Expected output ends with `*** PASS ***`.

The other testbenches (`bin2gray_tb.v`, `fifomem_tb.v`, `rptr_empty_tb.v`, `wptr_full_tb.v`, `sync_fifo_tb.v`) test single blocks.

![Waveform](screenshots/waveform.png)

## Physical design (RTL to GDSII)

| Item | Value |
|---|---|
| PDK / library | SKY130A / `sky130_fd_sc_hd` |
| Flow | LibreLane (Classic): Yosys, OpenROAD, Magic, KLayout, Netgen |
| Config | `physical_design/config.json` |
| Constraints | `physical_design/async_fifo.sdc` |
| Clock periods | 20 ns / 20 ns |

Flow stages: synthesis, floorplan, I/O placement, power grid, global and detailed placement, clock-tree synthesis (both clocks), global and detailed routing, timing analysis, DRC, LVS, antenna check, GDS stream-out.

### Constraints

`async_fifo.sdc` contains:

- One clock definition for `wclk` and one for `rclk`, both with a 20 ns period.
- `set_clock_groups -asynchronous` between them, because the crossing is handled by Gray code and synchronizers, not by timing closure.
- Assumed input and output delays of 2 ns.

The 2 ns I/O delays are placeholders (about 10% of the clock period). There is no real interface specification behind them.

The constraints were refined in two steps. The first SDC defined the two clocks and their asynchronous relationship. I then added the assumed 2 ns input and output delays so that the external interface paths are included in the analysis. The RTL stayed the same between the two runs.

### Results

| Metric | Result |
|---|---:|
| Total instances (including fill and tap cells) | 929 |
| Standard-cell instances | 370 |
| Standard-cell area | 4261.59 µm² |
| Placement utilization | 49.11% |
| Worst setup slack | +13.988 ns |
| Worst hold slack | +0.218 ns |
| Setup TNS / Hold TNS | 0 / 0 |
| Routing DRC errors | 0 |
| Magic DRC errors | 0 |
| KLayout DRC errors | 0 |
| LVS errors | 0 |
| Antenna violations | 0 |
| Max slew / max capacitance / max fanout violations | 0 / 0 / 0 |

Worst slack values are the global worst across the analysed corners (TT, SS, FF). Positive slack means the constraints are met. It does not show the maximum frequency of the design.

Full metrics: `results/metrics.csv`. Layout: `results/async_fifo.gds`.

## Issues I ran into

**1. Unrelated clocks were timed as if related.**

With no constraint between `wclk` and `rclk`, the tool timed paths across the two domains against a very small requirement and reported negative slack. Those paths are asynchronous by design. Declaring the clocks asynchronous with `set_clock_groups` fixed it, and I kept the same constraint in the ASIC SDC.

**2. Max-slew and max-capacitance violations (ASIC flow).**

An earlier run reported max-slew and max-capacitance violations in the slow corner (SS, 1.60 V, 100 °C). They were on the outputs of three gates in the memory write-address decoder, each driving 8 flip-flop enable pins. The RTL was not changed. I extended the SDC with assumed 2 ns input and output delays (see Timing constraints), and the final run reported zero max-slew, max-capacitance and max-fanout violations.

I have not proven that the SDC change is what removed the violations. The flow may place and repair differently when the constraints change, but I did not isolate that effect with a controlled experiment, so I only report what was observed.

**3. Lint warnings on pointer arithmetic.**

Verilator reported width-expansion warnings where a 1-bit increment was added to a 4-bit pointer. I made the extension explicit, for example `rbin + {3'b000, (rinc & ~rempty)}`. This was a width-consistency fix, not a functional bug.

## Limitations

- Input and output delays are assumed values, not from a real interface.
- The design is small (8 x 8). The flow has not been shown on a larger design.
- Clock-domain crossing is argued from the architecture (Gray code plus synchronizers). There is no formal CDC verification in this repository.
- Timing results depend on the PDK, libraries and constraints used.
- Not tested on hardware.

## Repository structure

```text
<repository-name>/
├── rtl/
│   ├── async_fifo.v
│   ├── fifomem.v
│   ├── fifo_wptr.v
│   ├── rptr_empty.v
│   ├── sync_2ff.v
│   └── alternatives/
│       └── fifomem_decoder.v
├── tb/
│   ├── async_fifo_tb.v
│   ├── bin2gray_tb.v
│   ├── fifomem_tb.v
│   ├── rptr_empty_tb.v
│   ├── sync_fifo_tb.v
│   └── wptr_full_tb.v
├── physical_design/
│   ├── config.json
│   └── async_fifo.sdc
├── results/
│   ├── async_fifo.gds
│   └── metrics.csv
├── screenshots/
│   ├── async_fifo.png
│   └── waveform.png
├── .gitignore
└── README.md
```

## What I learned

- Why a multi-bit value cannot be passed across clock domains directly, and how Gray code and a 2-flop synchronizer each solve a different part of the problem.
- How full and empty are derived from delayed pointers, and why delayed flags are safe.
- How to read setup and hold slack across process corners, and why the slow corner limits setup while the fast corner limits hold.
- How a constraint mistake (unrelated clocks) shows up as a timing failure, and how electrical violations (slew, capacitance) can appear at one corner only.
- To separate what I observed from what I proved: the violations disappeared after the SDC change, but I did not show that the SDC change caused it.
- The stages of RTL-to-GDSII and what each one checks.

## References

- C. E. Cummings, "Simulation and Synthesis Techniques for Asynchronous FIFO Design," SNUG 2002. The pointer and flag scheme follows this paper.
- LibreLane, OpenROAD, Yosys, Magic, KLayout, Netgen, and the SkyWater SKY130 PDK.
