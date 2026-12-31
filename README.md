# DSD-8 — Comprehensive Project Report

## 8-Bit Multi-Cycle Processor with 8-Waveform DDS Generator

[Project website](https://silver-dsd.netlify.app/) · [Project video](https://drive.google.com/file/d/16eWq7kuUrdhI_Wbx1Vy2ZpiMnyOAcdlT/view?usp=drive_link)

| Item | Detail |
| --- | --- |
| Project | DSD-8 — 8-bit multi-cycle Verilog processor |
| Add-on | DDS (Direct Digital Synthesis) generator, 8 waveforms |
| Team | Member A — Toufique Ahmed; Member B — Nadir; Member C — Junaid |
| Target board | Basys 3 FPGA board (board top: `dsd8_top`) |
| Tools | ModelSim, Visual Studio Code (VS Code), EDA Playground, Yosys (synthesis) |
| Clock | 100 MHz board clock, divided to 25 MHz CPU clock |
| Data width | 8 bits (values 0 to 255) |
| Instruction | 16 bits wide, 512 instructions maximum |
| Source | Verilog design and testbenches submitted with this project |

## Abstract

This report presents the design, implementation and verification of the DSD-8, an 8-bit multi-cycle processor described in Verilog, together with its additional subsystem, an eight-waveform Direct Digital Synthesis (DDS) generator. The processor executes a 16-bit instruction set with a fixed three-cycle fetch–execute–write-back sequence (CPI = 3 for all non-stalling instructions), eight general-purpose registers, a 512 × 16 instruction memory, a 256 × 8 data memory and port-based input/output. The DDS subsystem is configured through I/O ports `0x50`–`0x54` and generates sine, square, triangle, rising sawtooth, falling sawtooth, 25 % pulse, staircase and noise waveforms from a 16-bit phase accumulator. The report documents the system architecture, the hardware realised on the Basys 3 FPGA board, module-by-module implementation, timing diagrams for every instruction class, reported defects and their resolutions, and the test bench strategy. Verification results are stated quantitatively: the demonstration test bench retired 77 instructions in 231 cycles with 0 errors, and the full test bench retired 405 instructions in 1,215 cycles, captured 384 DDS samples and reported 0 errors.

> **Note on graphics:** Every figure in this README is embedded below as a real rendered image file stored alongside this README, so the relative image links work on GitHub and in any Markdown viewer. Figures 1-23 are listed in the List of Figures. Figures 21-23 are the Yosys synthesis schematics (combined, processor separate and DDS separate) in Section 8.24. The text diagrams in code blocks are kept only as a supplement for plain-text viewing; they do not replace the images. Hardware photographs (Basys 3 board, oscilloscope captures, FPGA + oscilloscope bench, DAC module) are credited reference images, not the team's own photographs, and are embedded in Sections 8.17 and 8.23.

## Contents

- [1. Introduction](#1-introduction)
- [2. Team — delegation of tasks](#2-team-delegation-of-tasks)
- [3. Project implementation Gantt chart](#3-project-implementation-gantt-chart)
- [4. Tools being used — ModelSim, VS Code, EDA Playground](#4-tools-being-used-modelsim-vs-code-eda-playground)
- [5. System design requirements](#5-system-design-requirements)
- [6. Introduction to the additional part — the DDS generator](#6-introduction-to-the-additional-part-the-dds-generator)
- [7. Process of development](#7-process-of-development)
- [8. Module-by-module implementation and gradual integration](#8-module-by-module-implementation-and-gradual-integration)
  - [8.1 System architecture — start to end](#81-system-architecture-start-to-end)
  - [8.2 Every component in detail](#82-every-component-in-detail)
  - [8.3 Registers — complete list](#83-registers-complete-list)
  - [8.4 Memory types](#84-memory-types)
  - [8.5 Buses and ports](#85-buses-and-ports)
  - [8.6 I/O port map — complete](#86-io-port-map-complete)
  - [8.7 Instruction format](#87-instruction-format)
  - [8.8 How to read the timing diagrams](#88-how-to-read-the-timing-diagrams)
  - [8.9 Every instruction — working and its commit cycle](#89-every-instruction-working-and-its-commit-cycle)
  - [8.10 Control unit — the 5 states, cycle by cycle](#810-control-unit-the-5-states-cycle-by-cycle)
  - [8.11 Read and write — step by step](#811-read-and-write-step-by-step)
  - [8.12 DDS waveforms — all 8 graphic waves](#812-dds-waveforms-all-8-graphic-waves)
  - [8.13 Board helpers, timer and SLOW_ECHO](#813-board-helpers-timer-and-slow_echo)
  - [8.14 Worked example — the DDS demo program, traced end to end](#814-worked-example-the-dds-demo-program-traced-end-to-end)
  - [8.15 Gradual integration — the order the modules were joined](#815-gradual-integration-the-order-the-modules-were-joined)
  - [8.16 Which is hardware — in detail, the three kinds of things](#816-which-is-hardware-in-detail-the-three-kinds-of-things)
  - [8.17 The real board in detail — Basys 3](#817-the-real-board-in-detail-basys-3)
  - [8.18 What each Verilog module becomes inside the FPGA](#818-what-each-verilog-module-becomes-inside-the-fpga)
  - [8.19 Clock and reset — clock tree and reset path](#819-clock-and-reset-clock-tree-and-reset-path)
  - [8.20 Full architecture graph — every signal, start to end](#820-full-architecture-graph-every-signal-start-to-end)
  - [8.21 Deep timing diagrams — every remaining pattern](#821-deep-timing-diagrams-every-remaining-pattern)
  - [8.22 Hardware versus simulation — summary](#822-hardware-versus-simulation-summary)
  - [8.23 External hardware for an analog DDS output — DAC and oscilloscope](#823-external-hardware-for-an-analog-dds-output-dac-and-oscilloscope)
  - [8.24 Yosys synthesis — combined, processor separate and DDS separate](#824-yosys-synthesis-combined-processor-separate-and-dds-separate)
- [9. Reported bugs and how they were resolved](#9-reported-bugs-and-how-they-were-resolved)
- [10. Test bench design strategy](#10-test-bench-design-strategy)
- [11. Performance on our own test bench](#11-performance-on-our-own-test-bench)
- [12. Performance on others' designed test bench](#12-performance-on-others-designed-test-bench)
- [13. Reflection — cycles per instruction, bottlenecks and possible improvements](#13-reflection-cycles-per-instruction-bottlenecks-and-possible-improvements)
- [14. Key takeaways — development cycle, challenges and how they were overcome](#14-key-takeaways-development-cycle-challenges-and-how-they-were-overcome)
- [15. Lessons learned in detail](#15-lessons-learned-in-detail)
- [16. References](#16-references)
- [Appendix — Component summary](#appendix-component-summary)

---

## List of Figures

| Figure | Title |
| --- | --- |
| Figure 1 | System block diagram — processor, memory, I/O bus, peripherals and DDS (Section 8.1) |
| Figure 2 | Project implementation Gantt chart (Section 3) |
| Figure 3 | Timing diagram — normal instruction, ADD (Section 8.8) |
| Figure 4 | Timing diagram — stalled IN / OUT transfer (Section 8.9) |
| Figure 5 | Timing diagram — CMP followed by a taken branch (Section 8.9) |
| Figure 6 | Timing diagram — HLT and the HALTED state (Section 8.9) |
| Figure 7 | Timing diagram — programming the DDS in six instructions (Section 8.9) |
| Figure 8 | Control unit state diagram — five states (Section 8.10) |
| Figure 9 | All eight DDS waveforms (Section 8.12) |
| Figure 10 | Hardware classification map — board, in-FPGA circuit and simulation only (Section 8.16) |
| Figure 11 | Basys 3 board map, annotated with DSD-8 use (Section 8.17) |
| Figure 12 | FPGA resource map — module to physical resource (Section 8.18) |
| Figure 13 | Clock tree and reset path (Section 8.19) |
| Figure 14 | Layered architecture and signal-flow graph (Section 8.20) |
| Figure 15 | Timing diagram — LDI, LD and ST compared (Section 8.21) |
| Figure 16 | Timing diagram — JMP and branch, taken and not taken (Section 8.21) |
| Figure 17 | Timing diagram — reset, instant IN and OUT to the LED latch (Section 8.21) |
| Figure 18 | Timing diagram — DDS phase advance and sample read (Section 8.21) |
| Figure 19 | Timing diagrams — button debounce and seven-segment multiplexing (Section 8.21) |
| Figure 20 | Timing diagram — SLOW_ECHO full stall sequence (Section 8.21) |
| Figure 21 | Yosys netlist schematic — combined processor + DDS, start to end (Section 8.24) |
| Figure 22 | Yosys netlist schematic — processor only, separate (Section 8.24) |
| Figure 23 | Yosys netlist schematic — DDS only, separate (Section 8.24) |

## 1. Introduction

DSD-8 is a very small computer built in Verilog. In simple words:

> It reads one order, does that order, saves the result, then reads the next order. It also has one extra machine, called DDS, which makes 8 types of waves.

The processor is deliberately simple so that every part can be explained, tested and defended by one team member:

- 8-bit datapath: one data number is 0 to 255.
- 16-bit instructions: an instruction says what to do, which registers to use, and sometimes a direct number or an address.
- Multi-cycle design: every normal instruction takes exactly 3 clock cycles — FETCH, EXECUTE, WRITEBACK. Cycles per instruction (CPI) = 3.
- IN / OUT instructions take 3 cycles plus waiting (stall) cycles for a slow device.
- 8 general-purpose registers, R0 to R7.
- 256-byte data memory and 512-word instruction memory.
- Input/output (I/O) through IN / OUT instructions and port numbers, in the style of memory-mapped I/O.
- A Direct Digital Synthesis (DDS) add-on on ports `0x50` to `0x54`, producing sine, square, triangle, rising sawtooth, falling sawtooth, 25% pulse, staircase and noise.

Why multi-cycle? One datapath is shared across 3 cycles. That makes the hardware small and easy to understand: no pipeline, no hazard logic, and no instruction register, because the Program Counter (PC) is held still for all 3 cycles so the instruction stays stable.

This report follows the required structure: team and plan first, then tools and requirements, then the additional DDS part, the development process, module-by-module implementation with illustrations and timing diagrams, bugs, test bench strategy, performance on our own and on others' test benches, and finally reflection, quantified performance, lessons learned and references.

---

## 2. Team — delegation of tasks

The work was split by module, so each member owned complete files, was responsible for testing them, and is individually examined on them at the oral defence. The delegation below is the corrected split from the team's 18-file submission: 13 files are owned by one member and 5 files are shared by all three members — 18 distinct files in total.

| Member | Role | Own files (count) |
| --- | --- | --- |
| A — Toufique Ahmed | Fetch, decode and CPU integration | `prog_counter.v`, `instr_memory.v`, `instr_decoder.v`, `dsd8_cpu.v` (4) |
| B — Nadir | Datapath and board top | `register_file.v`, `alu.v`, `flags_reg.v`, `dsd8_top.v` (4) |
| C — Junaid | Control, memory, I/O and board helpers | `control_unit.v`, `data_memory.v`, `io_bus.v`, `seg7_driver.v`, `btn_debounce.v` (5) |
| Shared — all three | DDS, peripherals and system test benches | `dds_generator.v`, `peripherals.v`, `design.sv`, `tb_dsd8_dds_8wave.v`, `testbench.sv` (5) |

What each role means in practice:

- **Member A — Toufique Ahmed (fetch, decode and CPU integration):** the program counter that holds and advances the address, the 512 × 16 read-only instruction memory, the decoder that cuts each 16-bit instruction into its fields, and `dsd8_cpu.v` itself — the CPU integration with its four glue rules (write-back mux, ST / OUT read-port select, IN / OUT direction qualification, and retire-trace shaping).
- **Member B — Nadir (datapath and board top):** the 8 × 8 register file (2 read + 1 write port), the ALU with its shared 9-bit adder for ADD / SUB / CMP, the Z, N, C, V flags register, and `dsd8_top.v` — the Basys 3 board top with clock division and reset synchronisation.
- **Member C — Junaid (control, memory, I/O and board helpers):** the 5-state control unit FSM, the 256 × 8 data memory, the I/O bus with port decoding and the `io_ready` stall handshake, and the two board helpers — the multiplexed 7-segment driver and the button debouncer.
- **Shared by all three (5 files):** the DDS generator and the reference peripherals (the additional part, developed and checked together), the `design.sv` wrapper, and the two system test benches, `tb_dsd8_dds_8wave.v` and `testbench.sv`.

Rules that made the delegation work:

- **Frozen port lists.** Every module header states that its port list is frozen. Once agreed, a port name or width could not be changed without telling the whole team, because the test benches bind to those exact names.
- **One owner per bug.** A bug found in a member's own file went first to that member; bugs in the five shared files were fixed together.
- **Integration had a named owner.** CPU integration is Member A's file, so wiring questions had one decision-maker — but the integrated CPU was always reviewed and tested by the other two members, which is how the ST / OUT and IN / OUT glue issues in Section 9 were caught.

---

## 3. Project implementation Gantt chart

The plan below is shown in project weeks. Replace the week columns with your actual calendar dates before submission — the real start and finish dates were not supplied with the code.

### Figure 2 — Gantt chart

![Figure 2 - Project implementation Gantt chart](images/gantt.png)

*Figure 2 - Project implementation Gantt chart.*

```text
Task                              | Wk1 | Wk2 | Wk3 | Wk4 | Wk5 | Wk6 |
----------------------------------+-----+-----+-----+-----+-----+-----+
Specification and instruction set | ### |     |     |     |     |     |
Datapath: ALU, registers, PC      |     | ### | ### |     |     |     |
Decoder and instruction memory    |     | ### | ### |     |     |     |
Control unit FSM                  |     |     | ### | ### |     |     |
Data memory and I/O bus           |     |     |     | ### |     |     |
DDS generator (additional part)   |     |     |     | ### | ### |     |
CPU integration (dsd8_cpu)        |     |     | ### | ### | ### |     |
Module test benches               |     | ### | ### | ### | ### |     |
System test benches and debug     |     |     |     |     | ### | ### |
Cross-testing with others' TBs    |     |     |     |     | ### | ### |
Basys 3 board bring-up            |     |     |     |     |     | ### |
Report writing                    |     |     |     | ### | ### | ### |
```

How to read it: specification came first and finished before coding started in earnest. Datapath, decoder and control were built in parallel by the three members in weeks 2–4. Integration began in week 3, as soon as the first modules existed — it was not left to the end. The DDS add-on, system testing and cross-testing overlapped in weeks 4–6, and board bring-up and the report closed the project.

The main planning lesson is visible in the chart: test bench work starts in week 2, at the same time as the first module, not in week 5. Writing the test for a module while writing the module is what kept integration short.

---

## 4. Tools being used — ModelSim, VS Code, EDA Playground

Three tools were used, each for a different job. No single tool did everything.

### 4.1 ModelSim — main simulation and waveform debugging

ModelSim (Siemens EDA) is a hardware description language (HDL) simulator for Verilog, SystemVerilog and VHDL. In this project it was the main simulator:

- Compiling all design and test bench files together and checking for errors and width mismatches.
- Running the full system test benches to completion and reading the PASS / FAIL result and the cycle, instruction and sample counts.
- Opening the wave window to inspect signals cycle by cycle — state, PC, `rf_we`, `flags_we`, `io_rd` / `io_wr`, `io_ready` and `retire` — which is how the timing diagrams in Section 8 were checked and how the stall and retire bugs in Section 9 were found.
- Re-running the same test after every fix, so a fix could be proved rather than assumed.

ModelSim's strength for this project is debug visibility: when an instruction retired twice, or not at all, the wave window showed exactly which cycle and which control signal was wrong.

### 4.2 Visual Studio Code (VS Code) — writing and organising the code

VS Code is the code editor in which all Verilog and test bench files were written and organised:

- One folder for `design/` and one for `testbench/`, matching the submitted project layout, so file ownership (Section 2) was visible from the folder structure.
- Syntax highlighting and search across all files, which matters when a signal such as `wb_sel` or `io_ready` is produced in one module and used in three others.
- Integrated terminal for running compile and simulation commands without leaving the editor, and source control for sharing work between members and keeping earlier versions to compare against when a change broke a test.

VS Code does not simulate by itself. Its job was writing, navigating and versioning the code; simulation always happened in ModelSim or EDA Playground.

### 4.3 EDA Playground — quick runs and sharing without installation

EDA Playground is a browser-based HDL simulation environment. Nothing needs to be installed, which made it useful for:

- Quick single-module checks, for example pasting the ALU or the decoder with a small test bench and running it immediately.
- Sharing a working example with a team member or tutor as a link, instead of sending files and installation instructions.
- Running the DDS demo test bench: that test bench deliberately embeds its small program ROM in the test bench itself, so EDA Playground needs no separate `program.hex` upload.

Its limit is project size and file handling, so final full-system verification was always repeated in ModelSim. A result was only reported in Section 11 after the ModelSim run agreed.

### Tool summary

| Tool | Used for | Not used for |
| --- | --- | --- |
| ModelSim | Full simulation, wave debug, final PASS / FAIL | Writing code |
| VS Code | Writing, searching, organising and versioning code | Simulation |
| EDA Playground | Quick module checks, sharing runnable examples | Final full-system sign-off |

---

## 5. System design requirements

### 5.1 Functional requirements

- Execute arithmetic: ADD, SUB, CMP.
- Execute logic: AND, OR, XOR.
- Execute shifts: SHL, SHR (by 1 place only).
- Load a direct number: LDI.
- Load and store data memory: LD, ST.
- Jump always: JMP. Branch on a flag: BEQ, BNE, BCS, BCC, BMI, BPL, BVS, BVC.
- Talk to outside devices: IN, OUT, with waiting for slow devices.
- Do nothing: NOP. Stop: HLT.
- Maintain 4 flags — Z (zero), N (negative), C (carry), V (overflow) — changed only by ADD, SUB, AND, OR, XOR, SHL, SHR and CMP. Every other instruction, including LD, must leave all four flags unchanged.
- Read switches and buttons, drive LEDs and a 4-digit 7-segment display on the Basys 3 board.
- Generate 8 DDS waveforms, set speed (frequency tuning word, FTW) and waveform from software, and let software read back a live sample and the DDS status.

### 5.2 Non-functional requirements

- Synchronous design, one CPU clock domain: 25 MHz on the board, from the 100 MHz board clock divided by 4.
- Active-low reset: `rst_n = 0` means reset is ON.
- Exactly one `retire` pulse per finished instruction, for checking and grading — never zero, never two for the same instruction.
- Instructions retire in program order.
- No I/O port may hold `io_ready` low forever; every transfer must complete.
- Reads of an unmapped port return `0x00` and writes to one are discarded.
- Module port lists are frozen, so external test benches can bind to the design by name.
- Data memory reads as `0x00` at a never-written location, not as unknown (X).

Section 8 shows how each requirement is implemented, Section 10 shows how each is tested, and Sections 11 and 12 report the measured results.

---

## 6. Introduction to the additional part — the DDS generator

The additional part of this project is a Direct Digital Synthesis (DDS) waveform generator, in `dds_generator.v`, reached by the CPU only through I/O ports `0x50` to `0x54` in `peripherals.v`. The CPU has no special DDS instruction: ordinary LDI and OUT instructions set it up, ordinary IN instructions read it, and after that it runs by itself.

In simple words:

> FTW decides speed, waveform number decides shape, phase is the spinning wheel.

How it works, start to end:

1. The CPU writes the FTW low byte to port `0x51` and the FTW high byte to port `0x52`. Together they form the 16-bit frequency tuning word.
2. The CPU writes control to port `0x50`: bit 7 = enable, bits [2:0] = waveform number. For example `0x80` = ON + sine, `0x81` = ON + square, `0x82` = ON + triangle.
3. Every clock tick while enabled, a 16-bit phase register advances: `phase = phase + FTW`. When phase passes 65535 it wraps to a small value, and one wrap is one full wave period.
4. The output sample (0–255) is produced combinationally from phase — or from a separate linear feedback shift register (LFSR) for noise. The CPU reads the live sample with IN from port `0x53`. Port `0x54` bit 0 reports whether the DDS is enabled.
5. If enable becomes 0, phase and LFSR hold and the sample freezes. Changing the waveform while running switches the shape instantly, using the current phase — phase does not restart.

Frequency formula:

```text
f_out = FTW x f_clock / 65536
```

![DDS phase accumulator - FTW from ports 0x51/0x52, 16-bit adder and phase register, wave logic, sample on port 0x53, LFSR for noise](images/dds_accumulator.png)

*DDS phase accumulator diagram. FTW decides speed, waveform number decides shape, phase is the spinning wheel.*

Demo example: FTW = `0x0810` = 2064. At a 100 MHz clock, `f_out = 2064 x 100,000,000 / 65,536`, which is approximately 3.149 MHz, and phase wraps about every 32 ticks (65536 / 2064).

The eight waveforms are: 0 sine (16-entry look-up table), 1 square, 2 triangle, 3 rising sawtooth, 4 falling sawtooth, 5 pulse at 25% duty, 6 staircase (8 levels) and 7 noise (8-bit LFSR, seed `0xA5`, new bit = bit7 XOR bit5 XOR bit4 XOR bit3). All eight are drawn in Figure 9 in Section 8.12, the timing diagram for programming the DDS is Figure 7, and the measured sample for each wave is reported in Section 11.

Why this add-on fits the processor: it exercises the whole machine at once. Setting it up tests LDI and OUT, waiting tests NOP, reading it back tests IN and the stall handshake, and its continuous background running proves that a peripheral can work in parallel with the CPU instead of blocking it.

---

## 7. Process of development

The project was developed in stages, and no stage was skipped to save time:

1. **Understand the specification.** The instruction set, instruction format, flag rules, port map and retire rules were read first and turned into the requirements in Section 5. Questions such as "does LD set flags?" were settled here — it does not, by deliberate specification decision — before any code depended on the answer.
2. **Freeze the interfaces.** Module names, port names, port widths and the `wb_sel` encoding (0 = ALU, 1 = data memory, 2 = imm8, 3 = I/O data) were agreed and frozen. This is the single decision that later made parallel work and cross-testing possible.
3. **Build one module at a time.** Each member built their own modules (Section 2) in VS Code, in the order: datapath blocks first, then control, then memory and I/O.
4. **Test each module alone.** A module was not integrated because it compiled; it was integrated after its own small test bench passed in ModelSim or EDA Playground.
5. **Integrate gradually.** CPU integration in `dsd8_cpu.v`, then the I/O bus, then the peripherals and DDS, then the board top. One new connection at a time, with a re-run of the previous tests after each step. Section 8.15 lists the integration order.
6. **Test the whole system.** The two system test benches in Section 10 ran complete programs and checked every retired instruction, not just the final answer.
7. **Cross-test.** The design was run against test benches written by others, and ours were given to them. Section 12 reports this honestly, including what is still to be pasted in.
8. **Board bring-up and report.** The same design was placed in `dsd8_top.v` with clock division, reset synchronisers, debounce and the 7-segment driver for the Basys 3, and the results were written up in this report.

Two working habits ran through all eight stages: re-run every earlier test after any change, and record every bug and its fix (Section 9) instead of fixing silently — the recorded fix is what the next member, and the examiner, can learn from.

---

## 8. Module-by-module implementation and gradual integration

This is the technical core of the report: the whole system first, then every module, then registers, memories, buses and ports, then the instruction set with a timing diagram for each execution pattern, then the control FSM and the DDS, and finally the order in which the modules were integrated.

### 8.1 System architecture — start to end

#### Figure 1 — System block diagram

![Figure 1 - System block diagram: processor, memory, I/O bus, peripherals and DDS generator](images/system_block.png)

*Figure 1 - System block diagram: processor, memory, I/O bus, peripherals and DDS generator.*

```text
                         +-------------------+
        program.hex ---> | INSTRUCTION       |
                         | MEMORY  512 x 16  |
                         | (ROM, read-only)  |
                         +---------+---------+
                                   | imem_data [15:0]
              imem_addr [8:0]      v
  +--------+   ------------> +-----------+      +-------------------------+
  |   PC   |                 | DECODER   |----> | CONTROL UNIT      |
  | 9-bit  |                 +-----------+      | FETCH/EXECUTE/WRITEBACK |
  +--------+                 | fields           | MEM_IO / HALTED         |
       ^                          |             +--+-----+------+---------+
       | pc_en / pc_load          v                v     v      v enables
  +----+---------------------------------------------------------------+
  |                         CPU  (dsd8_cpu)                            |
  |   +-------------+      +-----------+      +------------------+     |
  |   | REGISTER    | rd1  |           |      | FLAGS REGISTER   |     |
  |   | FILE 8 x 8  |----> |    ALU    |----> | Z  N  C  V       |     |
  |   | 2R + 1W     | rd2  +-----------+      +------------------+     |
  |   +-------------+----> write-back mux: ALU / DMEM / imm8 / IO      |
  |   +-------------+      address = value in R[rs1]                   |
  |   | DATA MEMORY | <--- read instant / write on commit tick         |
  |   | RAM 256 x 8 |                                                  |
  |   +-------------+                                                  |
  +----------------------------+---------------------------------------+
                               | io_port / io_wdata / io_rdata
                               | io_rd / io_wr / io_ready
                               v
                         +-----------+-----------+
                         | I/O BUS (receptionist)|
                         +--+--------+--------+--+
                            |        |        |
                 Switches   |  LEDs  | 7-Seg  |  Ports 0x20 and above
                 0x00, Btn  |  0x02  | 0x10/  v
                 0x01       |        |  0x11  +----------------------+
                                            | PERIPHERALS (model)  |
                                            | UART  Timer  SLOW_   |
                                            | ECHO                 |
                                            |   +---------------+  |
                                            |   | DDS GENERATOR |  |
                                            |   | 8 waveforms   |  |
                                            |   +---------------+  |
                                            +----------------------+
```

Start-to-end journey of one instruction:

- **Step 0 — Clock:** board 100 MHz, divided by 4 in `dsd8_top` to a 25 MHz CPU clock.
- **Step 1 — Reset:** PC = 0, R0–R7 = 0, flags = 0, DDS phase = 0, control and FTW registers = 0. Data memory was made 0 at start-up by its initial block.
- **Step 2 — PC points:** PC sends its 9-bit address to instruction memory.
- **Step 3 — Instruction memory reads:** it instantly returns the 16-bit instruction.
- **Step 4 — Decoder cuts:** instantly into opcode, rd/cond, rs1, rs2, imm8/port, addr9, io_dir.
- **Step 5 — Control sequence:** the control unit runs FETCH (cycle 1), EXECUTE (cycle 2), then WRITEBACK or MEM_IO (cycle 3). All write enables are 0 in cycles 1 and 2, and PC is held, so the instruction stays stable.
- **Step 6 — Registers give numbers:** the register file instantly gives two numbers, `rd1 = R[rs1]` and `rd2 = R[rs2]` — or `R[rd]` for ST and OUT.
- **Step 7 — Work is prepared instantly:** ALU result, data-memory byte, imm8 or I/O data — but nothing is saved yet.
- **Step 8 — Save cycle:** at the ending clock tick, at the same moment, the chosen register, data memory or flags are written, PC moves to PC+1 or to addr9, and `retire` pulses 1 for exactly one cycle.
- **Step 9 — Repeat** from Step 2 at the new PC, or stop if HLT was executed. The DDS keeps spinning in the background the whole time.

### 8.2 Every component in detail

#### `dsd8_top.v` — board top (Member B)

Connects the CPU system to real Basys 3 pins. No maths. It divides the 100 MHz board clock by 4 to 25 MHz (the divider is deliberately not reset — see Bug 1 in Section 9), synchronises reset with two flip-flops in the board-clock domain and two more in the CPU-clock domain, and instantiates the CPU, instruction memory, I/O bus, debounced buttons and the 7-segment driver.

#### `prog_counter.v` — Program Counter, PC (Member A)

9-bit synchronous register, holding 0 to 511. Reset: PC = 0. If `pc_en = 0` it holds (FETCH, EXECUTE, stalls, HALTED). If `pc_en = 1` and `pc_load = 0`, PC = PC + 1. If `pc_en = 1` and `pc_load = 1`, PC = addr9 (jump or taken branch).

#### `instr_memory.v` — instruction memory (Member A)

512 words × 16 bits, read-only memory (ROM). Loaded at start with `$readmemh("program.hex")`. Read is combinational: address in, instruction out, same cycle. There is no write port and no reset.

#### `instr_decoder.v` — decoder (Member A)

Pure combinational. Always cuts the instruction the same way (Section 8.7), even when a field is unused, and never looks at the opcode to decide what to output. It decides nothing; the control unit decides which fields matter for each opcode.

#### `control_unit.v` — control unit (Member C)

Combinational outputs driven by a 3-bit synchronous state register. Five states: FETCH, EXECUTE, WRITEBACK, MEM_IO, HALTED (Section 8.10). It generates `pc_en`, `pc_load`, `rf_we`, `mem_we`, `io_rd`, `io_wr`, `flags_we`, `wb_sel[1:0]`, `retire` and `halted`.

#### `register_file.v` — register file (Member B)

8 registers × 8 bits, built from flip-flops, not a RAM macro. Two combinational read ports and one synchronous write port (Section 8.4).

#### `alu.v` — ALU, the calculator (Member B)

Pure combinational. Inputs A and B (8-bit), opcode in, result and 4 flags out. ADD, SUB and CMP share one 9-bit adder: ADD is `sum9 = A + B`; SUB / CMP is `sum9 = A + (~B) + 1`, because A − B = A + ~B + 1. `result = sum9[7:0]` and carry-out = `sum9[8]`. AND / OR / XOR are bit-wise. SHL = `{A[6:0], 1'b0}`. SHR = `{1'b0, A[7:1]}`. B is ignored for SHL / SHR; only A is shifted, by exactly 1 place.

#### `flags_reg.v` — flags register (Member B)

4-bit synchronous register: bit 3 = Z, bit 2 = N, bit 1 = C, bit 0 = V. Written only when `flags_we = 1` at a commit tick. Reset to `0000`. Z = (result == 0); N = result[7]; C = carry-out for ADD / SUB / CMP, old A[7] for SHL, old A[0] for SHR, 0 for AND / OR / XOR; V = signed overflow for ADD / SUB / CMP, 0 for all other operations.

#### `data_memory.v` — data memory (Member C)

256 bytes × 8 bits RAM. Combinational read, synchronous write. The address is the value inside R[rs1], not the register number (Section 8.4).

#### `dsd8_cpu.v` — CPU top, wiring and glue (Member A)

Connects PC, decoder, control, register file, ALU, flags and data memory, plus four glue jobs that belong to no single module: (1) the write-back mux, `wb_sel` 0 = ALU, 1 = DMEM, 2 = imm8, 3 = I/O data; (2) for ST and OUT, the second register read port address is changed to rd, because rd holds the data to store or send out; (3) for IN / OUT, the control unit asks for both read and write because it cannot see io_dir, and the CPU keeps only the correct one; (4) the retire / trace outputs — `retire_pc`, `retire_ir`, `retire_rf_*`, `retire_mem_*`, `retire_flags` — used for checking and grading only.

#### `io_bus.v` — I/O bus, the door (Member C)

Decodes ports `0x00`–`0x1F` locally (they never stall) and forwards ports `0x20` and above to the peripherals. Holds the LED latch (8-bit) and the segment value and enable latches (8-bit each). Unknown ports: read = `0x00`, write = discarded, ready = instant.

#### `peripherals.v` — reference peripherals, simulation model only (shared)

UART (`0x20`–`0x22`), timer (`0x30`–`0x31`), SLOW_ECHO (`0x40`) and the DDS register interface (`0x50`–`0x54`). Not synthesised onto the board; on the board, ports `0x20` and above behave as unmapped ports.

#### `dds_generator.v` — DDS generator (shared)

16-bit phase accumulator, combinational waveform logic, an 8-bit LFSR for noise, and a 16 × 8 sine look-up table. Full detail in Sections 6 and 8.12.

#### `btn_debounce.v` — button debounce, board only (Member C)

Per button (5 buttons): two synchroniser flip-flops and a 20-bit counter. The output changes only if the input stays different for a full 2^20 board ticks, about 10 ms. Early bounce resets the counter to 0.

#### `seg7_driver.v` — 7-segment driver, board only (Member C)

A 17-bit refresh counter; its top 2 bits select digit 0, 1, 2, 3 in rotation, about 1.3 ms per digit, so all 4 digits look ON together. Digit 0 shows the low nibble, digit 1 the high nibble, digits 2 and 3 show 0. Segment patterns are active-low, as Basys 3 requires, and a digit lights only if its enable bit is 1.

### 8.3 Registers — complete list

Programmer-visible registers:

- **R0–R7:** 8 registers, 8 bits each, general purpose. No register is special; R0 is not forced to zero.
- **PC:** 1 register, 9 bits, instruction address 0–511.
- **FLAGS:** 1 register, 4 bits: [3] = Z, [2] = N, [1] = C, [0] = V.

Internal registers, which the programmer cannot use directly:

| Register | Size | Purpose |
| --- | ---: | --- |
| FSM state | 3 bits | Control unit, 5 of 8 codes used |
| DDS phase | 16 bits | DDS accumulator |
| DDS control | 8 bits | Port `0x50`: bit 7 enable, bits [2:0] waveform |
| DDS FTW low / high | 8 + 8 bits | Ports `0x51` / `0x52`, together a 16-bit FTW |
| Timer count | 8 bits | Peripheral timer |
| SLOW_ECHO value | 8 bits | Stored echo byte; delay counter 3 bits |
| LED latch | 8 bits | In io_bus |
| Segment latches | 8 + 8 bits | Value + enable, in io_bus |
| Clock divider | 16 bits | In dsd8_top |
| Reset synchronisers | 2 + 2 flip-flops | Board + CPU clock domains |
| Debounce counters | 5 × 20 bits | One per button |
| Segment refresh counter | 17 bits | 7-segment multiplexing |
| DDS LFSR | 8 bits | Noise state, seed `0xA5` |

### 8.4 Memory types

![Memory and address-space map - types, sizes and read/write rules](images/memory_map.png)

*Memory map diagram. Instruction memory, data memory, register file, DDS sine table, flags/PC and the I/O port space, with read and write rules for each.*
 — read and write rules

**Instruction memory — ROM type.** 512 × 16 = 1,024 bytes, 9-bit address bus, 16-bit data bus. Read: combinational, address = PC, data out instantly, no enable. Write: never — there is no write port, and the content is loaded once from `program.hex`. Reset: none.

**Data memory — RAM type.** 256 × 8 = 256 bytes, 8-bit address and data. Read: combinational, address = value in R[rs1], data out instantly; used by LD. Write: synchronous, only at the tick ending WRITEBACK, only when `mem_we = 1` (ST only); address = R[rs1], data written = R[rd]. Reset: no reset pin — an initial block sets all bytes to 0 at time 0, so a mid-run reset does not clear it again (a known limitation, see Section 13).

**Register file — flip-flop registers, not a RAM.** 8 × 8 = 64 bits total. Read: 2 ports at the same time, both combinational, no enable — port 1 address = rs1; port 2 address = rs2, or rd for ST / OUT. Write: 1 port, synchronous, only at a commit tick, only when `rf_we = 1`; address = rd, data = write-back mux output. If the same register is read and written in one cycle, the read gives the old value; the new value is visible from the next cycle. There is no forwarding, and the multi-cycle design never needs it.

**Sine table inside the DDS — small ROM.** 16 × 8, address = phase[15:12], read combinational, never written. Values: 128, 176, 218, 245, 255, 245, 218, 176, 128, 80, 38, 11, 0, 11, 38, 80.

**Flags and PC — single registers.** Read combinationally from their outputs. Written synchronously only when `flags_we` / `pc_en` is 1 at a commit tick.

| Memory | Type | Size | Read | Write | Reset |
| --- | --- | --- | --- | --- | --- |
| Instruction memory | ROM | 512 × 16 | Instant | Never | None |
| Data memory | RAM | 256 × 8 | Instant | Commit tick | Initial 0 |
| Register file | Flip-flops | 8 × 8 | Instant ×2 | Commit tick | Synchronous, 0 |
| Sine table | ROM | 16 × 8 | Instant | Never | Initial |
| Flags / PC | Flip-flops | 4 / 9 bits | Instant | Enable tick | Synchronous, 0 |

### 8.5 Buses and ports

A bus is a group of wires used together. The word "port" has three different meanings in this project, and they must not be mixed up: a module port is a pin of a Verilog module; a register port is an access way (2 read ports + 1 write port); an I/O port is a number, or address, for an outside device.

Buses between CPU and outside:

- Instruction bus: `imem_addr [8:0]` CPU to memory, `imem_data [15:0]` memory to CPU.
- I/O bus: `io_port [7:0]`, `io_wdata [7:0]`, `io_rdata [7:0]`, `io_rd`, `io_wr`, `io_ready`.
- Peripheral bus: `periph_port [7:0]`, `periph_wdata [7:0]`, `periph_rdata [7:0]`, `periph_rd`, `periph_wr`, `periph_ready`.
- Retire bus: `retire`, `retire_pc [8:0]`, `retire_ir [15:0]`, `retire_rf_we`, `retire_rf_addr [2:0]`, `retire_rf_data [7:0]`, `retire_mem_we`, `retire_mem_addr [7:0]`, `retire_mem_data [7:0]`, `retire_flags [3:0]`.

Buses inside the CPU: `rd1 [7:0]` (register port 1 to ALU input A and to the DMEM address), `rd2 [7:0]` (register port 2 to ALU input B, DMEM write data and `io_wdata`), `wd [7:0]` (write-back mux output to the register file write data), and `alu_result`, `dmem_rdata`, `imm8` and `io_rdata`, each feeding the write-back mux. Control signals, 1-bit unless noted: `pc_en`, `pc_load`, `rf_we`, `mem_we`, `io_rd`, `io_wr`, `flags_we`, `wb_sel [1:0]`, `retire`, `halted`.

Board buses in `dsd8_top`: `switches [7:0]` in, `buttons [4:0]` in, `leds [7:0]` out, `seg [6:0]` out, `an [3:0]` out, `clk` in, `rst_n` in, `halted` out.

### 8.6 I/O port map — complete

The address space is 256 ports, `0x00`–`0xFF`, because the port is 8 bits. Only 16 ports are real. All other ports read as `0x00`, discard writes, and are ready instantly.

| Port | Name | Access | Working |
| --- | --- | --- | --- |
| `0x00` | Switches | Read | IN gives live switch values |
| `0x01` | Buttons | Read | IN gives {3'b000, 5 debounced buttons} |
| `0x02` | LEDs | Write | OUT saves the value in the LED latch; IN reads 0 |
| `0x10` | Segment value | Write | OUT saves the byte to display in hex |
| `0x11` | Segment enable | Write | OUT saves which digits are ON |
| `0x20` | UART TX | Write | Accepted instantly, data discarded (model) |
| `0x21` | UART RX | Read | Always `0x00` in the model |
| `0x22` | UART status | Read | Always `0x00`: tx_busy = 0, rx_valid = 0 |
| `0x30` | Timer count | Read | Current 8-bit timer count |
| `0x31` | Timer control | Write | Bit 0 = count ON / OFF, bit 1 = clear to 0 |
| `0x40` | SLOW_ECHO | Read + write | Echoes the written byte, after 0–7 stalls |
| `0x50` | DDS control | Read + write | Bit 7 enable, bits [2:0] waveform select |
| `0x51` | DDS FTW low | Read + write | Low 8 bits of the 16-bit frequency word |
| `0x52` | DDS FTW high | Read + write | High 8 bits of the 16-bit frequency word |
| `0x53` | DDS sample | Read | Current live waveform sample; writes ignored |
| `0x54` | DDS status | Read | Bit 0 = 1 if DDS enabled, else 0 |

Ports `0x00`–`0x1F` are decoded inside io_bus and never stall. Ports `0x20` and above are forwarded to the peripherals, and `io_ready` comes from there.

### 8.7 Instruction format

![Instruction format - every DSD-8 instruction is 16 bits: opcode, rd/cond, rs1, rs2, imm8/port, addr9, io_dir](images/instruction_format.png)

*Instruction format diagram. The decoder cuts every 16-bit instruction into the same fields; which fields are used depends on the opcode.*

Every instruction is 16 bits. The decoder always cuts it the same way:

```text
Bits:    15-12     11-9      8-6     5-3     7-0       8-0      8
Field:   opcode    rd/cond   rs1     rs2     imm/port  addr9    io_dir
```

Formats by opcode:

- ALU (ADD–SHR): opcode | rd | rs1 | rs2 | bits [2:0] unused.
- CMP: opcode | unused | rs1 | rs2.
- LDI: opcode = 1 | rd | imm8 in bits [7:0].
- LD: opcode = 2 | rd = destination | rs1 = register that holds the memory address.
- ST: opcode = 3 | rd = register that holds the data | rs1 = register that holds the address.
- JMP: opcode = C | addr9 in bits [8:0].
- Branch: opcode = D | cond in bits [11:9] | addr9 in bits [8:0].
- IN / OUT: opcode = E | rd | io_dir in bit [8] (0 = IN, 1 = OUT) | port in bits [7:0].
- NOP / HLT: only the opcode matters; other bits are normally 0.

Branch conditions (cond = bits [11:9]):

| Cond | Branch | Jump if | Cond | Branch | Jump if |
| --- | --- | --- | --- | --- | --- |
| 000 | BEQ | Z = 1 | 100 | BMI | N = 1 |
| 001 | BNE | Z = 0 | 101 | BPL | N = 0 |
| 010 | BCS | C = 1 | 110 | BVS | V = 1 |
| 011 | BCC | C = 0 | 111 | BVC | V = 0 |

Opcode map:

| Opcode | Instruction | Opcode | Instruction | Opcode | Instruction | Opcode | Instruction |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | NOP | 4 | ADD | 8 | XOR | C | JMP |
| 1 | LDI | 5 | SUB | 9 | SHL | D | Branch |
| 2 | LD | 6 | AND | A | SHR | E | IN / OUT |
| 3 | ST | 7 | OR | B | CMP | F | HLT |

### 8.8 How to read the timing diagrams

Time goes left to right and each column is 1 clock cycle. 0 means OFF and nothing happens; 1 means ON and the change happens at the ending tick of that cycle. There is no instruction register: PC is held for all 3 cycles, so the instruction from memory stays the same for all 3 cycles. The golden rule is that FETCH and EXECUTE save nothing — everything is saved in the commit cycle only, which is WRITEBACK, or the ready cycle of MEM_IO.

#### Figure 3 — Timing diagram: a normal instruction (ADD)

![Figure 3 - Timing diagram: a normal instruction (ADD), exactly 3 cycles](images/timing_add.png)

*Figure 3 - Timing diagram: a normal instruction (ADD), exactly 3 cycles.*

```text
Cycle :     1        |     2        |     3
State : FETCH        | EXECUTE      | WRITEBACK
PC    : A            | A            | A -> A+1 at end tick
IR    : ADD code     | ADD code     | ADD code
rd1/rd2: R[rs1]/R[rs2]| same        | same
ALU   : result ready | result ready | result ready (combinational)
rf_we : 0            | 0            | 1
flags_we: 0          | 0            | 1 (ALU instructions only)
mem_we: 0            | 0            | 0 (1 only for ST)
pc_en : 0            | 0            | 1
retire: 0            | 0            | 1
```

Worked cycle-by-cycle — ADD R1, R2, R3 with R2 = 10, R3 = 20, PC = 5. Cycle 1, FETCH: rd1 = 10, rd2 = 20 and the ALU result 30 is already ready, but every enable is 0, so at the end tick only the state changes. Cycle 2, EXECUTE: identical values, all enables still 0; only the state changes. Cycle 3, WRITEBACK: `rf_we=1, flags_we=1, wb_sel=0, pc_en=1, retire=1`, so at the end tick, all at the same moment, R1 = 30, flags = Z0 N0 C0 V0, PC = 6, and the state returns to FETCH.

### 8.9 Every instruction — working and its commit cycle

Cycles 1 and 2 are identical for every instruction: all enables 0, PC holds, retire 0, and the datapath answer is prepared combinationally. Only cycle 3 differs, as listed here. State in cycle 3 is WRITEBACK unless MEM_IO is stated.

- **NOP (`0x0`) — do nothing.** Cycle 3: `pc_en=1, pc_load=0, rf_we=0, mem_we=0, flags_we=0, retire=1`. Only PC+1 happens and time passes. Used to wait for the DDS. 3 cycles.
- **LDI Rd, imm8 (`0x1`) — Rd = the direct number in the instruction.** Cycle 3: `pc_en=1, rf_we=1, wb_sel=2 (imm8), flags_we=0, retire=1`. No ALU, no memory, flags not changed. Example: `LDI R1, 0x10` encodes as `0x1210`. 3 cycles.
- **LD Rd, [R[rs1]] (`0x2`) — Rd = data memory at the address held in rs1.** The DMEM address is R[rs1] and `dmem_rdata` is ready instantly. Cycle 3: `pc_en=1, rf_we=1, wb_sel=1 (DMEM), mem_we=0, flags_we=0, retire=1`. Flags not changed. 3 cycles.
- **ST [R[rs1]], R[rd] (`0x3`) — data memory = a register value.** Read port 2 is switched to rd, so the address is R[rs1] on rd1 and the write data is R[rd] on rd2. Cycle 3: `pc_en=1, rf_we=0, mem_we=1, flags_we=0, retire=1`. Only that one RAM byte changes, at the end tick. 3 cycles.
- **ADD Rd, Rs1, Rs2 (`0x4`) — Rd = Rs1 + Rs2.** Cycle 3: `pc_en=1, rf_we=1, wb_sel=0 (ALU), flags_we=1, retire=1`. Z = (result == 0), N = result[7], C = sum9[8], V = 1 when the operands have the same sign and the result sign is different. 3 cycles.
- **SUB Rd, Rs1, Rs2 (`0x5`) — Rd = Rs1 − Rs2.** Same diagram as ADD. The ALU computes `sum9 = A + (~B) + 1`. C = 1 means no borrow (A >= B unsigned); C = 0 means borrow. V = 1 when the operands have different signs and the result sign differs from A's sign. 3 cycles.
- **AND / OR / XOR (`0x6` / `0x7` / `0x8`).** Same diagram as ADD: `rf_we=1, wb_sel=0, flags_we=1` in cycle 3. Result = A & B / A | B / A ^ B, bit by bit. Z and N come from the result; C = 0 and V = 0 always. 3 cycles each.
- **SHL Rd, Rs1 (`0x9`) — shift left by 1, like multiply by 2.** The ALU uses only A; B is ignored. Result = `{A[6:0], 0}`. C = old A[7], the bit that fell out; V = 0; Z and N from the result. 3 cycles.
- **SHR Rd, Rs1 (`0xA`) — logical shift right by 1, like unsigned divide by 2.** Result = `{0, A[7:1]}`. C = old A[0]; V = 0; Z and N from the result. 3 cycles.
- **CMP Rs1, Rs2 (`0xB`) — compare only.** The ALU performs Rs1 − Rs2 exactly like SUB and the result is thrown away. Cycle 3: `pc_en=1, rf_we=0, mem_we=0, flags_we=1, retire=1`. Only the flags change. CMP exists to set up the next branch. 3 cycles.
- **JMP addr9 (`0xC`) — jump always.** Cycle 3: `pc_en=1, pc_load=1, rf_we=0, mem_we=0, flags_we=0, retire=1`. PC = addr9 instead of PC+1. Nothing else changes. 3 cycles.
- **Branch cond, addr9 (`0xD`) — jump only if the selected flag matches.** Taken: cycle 3 `pc_en=1, pc_load=1, retire=1`, so PC = addr9. Not taken: cycle 3 `pc_en=1, pc_load=0, retire=1`, so PC = PC+1. Timing is 3 cycles in both cases, and no register, memory or flag is written — flags are read here, never written.
- **IN Rd, port (`0xE`, io_dir = 0) and OUT Rd, port (`0xE`, io_dir = 1)** use MEM_IO, not WRITEBACK. See Figure 4.
- **HLT (`0xF`) — stop.** See Figure 6. HLT retires exactly once in cycle 3, then the FSM stays in HALTED until reset.

#### Figure 4 — Timing diagram: stalled IN / OUT

![Figure 4 - Timing diagram: stalled IN / OUT transfer, CPI = 3 + stall cycles](images/timing_io.png)

*Figure 4 - Timing diagram: stalled IN / OUT transfer, CPI = 3 + stall cycles.*

```text
Cycle :   1     |   2     |   3      |  4...k     |  k+1 (ready)
State : FETCH   | EXECUTE | MEM_IO   | MEM_IO     | MEM_IO
io_rd : 0       | 0       | 1        | 1          | 1
io_ready: -     | -       | 0        | 0          | 1
rf_we : 0       | 0       | 0        | 0          | io_ready (=1, IN only)
pc_en : 0       | 0       | 0        | 0          | 1
retire: 0       | 0       | 0        | 0          | 1
PC    : A       | A       | A        | A          | A -> A+1
```

While `io_ready = 0` the state stays in MEM_IO, the port, io_rd / io_wr and io_wdata are held stable, and nothing is saved — which is why a slow device can never give wrong data: the CPU simply waits. Total time is 3 + stall cycles. Local, DDS, UART and timer ports stall 0 cycles (3 total). SLOW_ECHO stalls 0–7 cycles (3 to 10 total). For IN, the destination register is written only in the ready cycle and flags are never changed. For OUT, the diagram is the same with `io_wr=1` instead of `io_rd=1`, read port 2 is switched to rd so `io_wdata = R[rd]`, `rf_we` is always 0, and the outside latch or register is written only at the tick of the ready cycle, never during a stall cycle.

#### Figure 5 — Timing diagram: CMP followed by a taken branch

![Figure 5 - Timing diagram: CMP followed by a taken branch](images/timing_branch.png)

*Figure 5 - Timing diagram: CMP followed by a taken branch.*

```text
Instr : CMP Rs1,Rs2              | Branch BEQ, target
Cycle : 1      | 2      | 3      | 1      | 2      | 3
State : FETCH  | EXEC   | WB     | FETCH  | EXEC   | WB
rf_we : 0      | 0      | 0      | 0      | 0      | 0
flags_we: 0    | 0      | 1      | 0      | 0      | 0
pc_load: 0     | 0      | 0      | 0      | 0      | 1 (taken, Z=1)
retire: 0      | 0      | 1      | 0      | 0      | 1
PC    : A      | A      | A->A+1 | A+1    | A+1    | -> target
```

The only link between CMP and the branch is the flags register, written at the end tick of CMP cycle 3 and read combinationally by the branch in all of its cycles.

#### Figure 6 — Timing diagram: HLT

![Figure 6 - Timing diagram: HLT and the HALTED state](images/timing_hlt.png)

*Figure 6 - Timing diagram: HLT and the HALTED state.*

```text
Cycle :   1     |   2     |   3        |  4, 5, ... forever
State : FETCH   | EXECUTE | WRITEBACK  | HALTED
pc_en : 0       | 0       | 0          | 0
retire: 0       | 0       | 1          | 0
halted: 0       | 0       | 0          | 1
PC    : A       | A       | A (frozen) | A (frozen)
```

#### Figure 7 — Timing diagram: programming the DDS (6 instructions)

![Figure 7 - Timing diagram: programming the DDS in six instructions](images/timing_dds.png)

*Figure 7 - Timing diagram: programming the DDS in six instructions.*

```text
Instr : LDI R1,0x10 | OUT R1,0x51 | LDI R1,0x08 | OUT R1,0x52 |
        LDI R0,0x80|w | OUT R0,0x50
Each LDI : FETCH -> EXECUTE -> WRITEBACK   (3 cycles)
Each OUT : FETCH -> EXECUTE -> MEM_IO      (3 cycles, ready at once)
Effect of the last OUT, at its commit tick: the DDS control register
is written; from the NEXT tick the phase advances on its own every
tick, with no further CPU help. The CPU then uses NOPs to wait, and
IN R2, 0x53 to read a live sample.
```

### 8.10 Control unit — the 5 states, cycle by cycle

#### Figure 8 — Control unit state diagram

![Figure 8 - Control unit state diagram: five states](images/fsm_states.png)

*Figure 8 - Control unit state diagram: five states.*

```text
                    +---------+
          reset --> |  FETCH  |
                    +----+----+
                         | always, next tick
                         v
                    +---------+
                    | EXECUTE |
                    +----+----+
                         |
              +----------+-----------+
              | opcode = IN/OUT      | otherwise
              v                      v
         +---------+           +-----------+
         | MEM_IO  |           | WRITEBACK |
         +----+----+           +-----+-----+
              |                      |
   io_ready=0 | stay in MEM_IO       | HLT: -> HALTED
   io_ready=1 | commit, -> FETCH     | else: -> FETCH
                                      v
                                 +---------+
                                 | HALTED  | loops forever until reset
                                 +---------+
```

State register behaviour at every clock tick: FETCH → EXECUTE always; EXECUTE → WRITEBACK if not IN / OUT, else → MEM_IO; WRITEBACK → FETCH, or → HALTED if the instruction was HLT; MEM_IO → MEM_IO if `io_ready = 0`, else → FETCH; HALTED → HALTED always.

Outputs by state: in FETCH and EXECUTE all write enables are 0 and retire is 0, while the datapath prepares. In WRITEBACK the per-opcode enables of Section 8.9 apply, retire is 1, and pc_en is 1 except for HLT. In MEM_IO, io_rd / io_wr are held; for IN, rf_we, pc_en and retire all equal io_ready; for OUT, rf_we = 0 and pc_en = retire = io_ready. In HALTED, halted = 1, all enables are 0, retire is 0 and PC is frozen.

### 8.11 Read and write — step by step

Reading a register: give rs1 / rs2 and the register file instantly outputs rd1 / rd2 in the same cycle for the ALU, DMEM or I/O to use. Reading never changes the value, and it can be read any number of times. Writing a register: only in the commit cycle, with `rf_we=1`, address = rd and data from the write-back mux; at the rising tick ending that cycle that one register changes, and reads see the new value from the next cycle.

Reading data memory (LD): the address bus gets the value in R[rs1], memory instantly puts the byte on `dmem_rdata`, the mux selects it in WRITEBACK, and the destination register is written at the end tick; the memory itself does not change. Writing data memory (ST): address = R[rs1] and data = R[rd], held stable for all 3 cycles because PC is held; in WRITEBACK `mem_we=1`, and at the end tick only that one byte in RAM changes.

Reading instruction memory: PC held means the address is stable, so the instruction and the decoder fields are stable for all 3 cycles — this is why the design needs no instruction register. Reading an I/O port (IN): in MEM_IO, `io_rd=1` and the port is stable, the device puts data on `io_rdata` (io_bus forces rdata to 0 while a device is not ready), and in the ready cycle the register is written at the end tick. Writing an I/O port (OUT): in MEM_IO, `io_wr=1` with port and wdata held stable through any stalls, and the device latch or register is written only at the completing tick.

Small waves inside the machine: the clock wave `___|^^^|___|^^^|___` has a rising edge that is the only moment registers, PC, flags, state, DMEM write, DDS phase and LFSR can change. The retire wave is low, low, then high for exactly 1 cycle per instruction, so counting retire highs counts finished instructions — the demo program gives 77 highs in 231 cycles. The io_ready wave is low when not asked, low while the device is busy, and high for the 1 cycle that completes the transfer. The state wave repeats FETCH → EXECUTE → WRITEBACK → FETCH, ending in a flat HALTED, HALTED, HALTED after HLT.

### 8.12 DDS waveforms — all 8 graphic waves

#### Figure 9 — All 8 DDS waveforms

![Figure 9 - All eight DDS waveforms, FTW = 0x0810](images/waveforms.png)

*Figure 9 - All eight DDS waveforms, FTW = 0x0810.*

In each plot the X-axis is phase, from 0 through one full period into the next, and the Y-axis is the sample, 0–255. These plots follow the exact equations in `dds_generator.v`.

Wave 0 — Sine, from the 16-entry table (128, 176, 218, 245, 255, 245, 218, 176, 128, 80, 38, 11, 0, 11, 38, 80):

```text
 255 |                    ******
     |                 ***      ***
 176 |              ***            ***
 128 |---*-------***------------------***-------*---
  80 |      ***                            ***
   0 |        ******                    ******
     +------------------------------------------------ phase
```

Wave 1 — Square: top bit of phase, first half 0, second half 255:

```text
 255 |                +----------------+
     |                |                |
   0 |  --------------+                +----------------
     +------------------------------------------------ phase
```

Wave 2 — Triangle: first half ramp up, second half ramp down:

```text
 255 |                /\
     |               /  \
 128 |              /    \
     |             /      \
   0 |  ----------/        \----------------------------
     +------------------------------------------------ phase
```

Wave 3 — Rising sawtooth: sample = phase[15:8]:

```text
 255 |                   /|                   /|
     |                 /  |                 /  |
 128 |               /    |               /    |
     |             /      |             /      |
   0 |  ----------/       +------------/       +--------
     +------------------------------------------------ phase
```

Wave 4 — Falling sawtooth: sample = 255 − phase[15:8]:

```text
 255 |  ----------\       +------------\       +--------
     |             \      |             \      |
 128 |               \    |               \    |
     |                 \  |                 \  |
   0 |                   \|                   \|
     +------------------------------------------------ phase
```

Wave 5 — Pulse, 25% duty: 255 only when phase[15:14] = 00, ON for 1/4 of the period and OFF for 3/4:

```text
 255 |  ------+              ------+              ------+
     |        |                   |                   |
   0 |        +-----------------+                   +---
     +------------------------------------------------ phase
```

Wave 6 — Staircase: 8 fixed levels from phase[15:13] — 0, 36, 73, 109, 146, 182, 219, 255:

```text
 255 |                                      +--------
 219 |                              +-------+
 182 |                      +-------+
 146 |              +-------+
 109 |      +-------+
  73 |   +--+
  36 | +-+
   0 | +
     +------------------------------------------------ phase
```

Wave 7 — Noise: the LFSR value, not a function of phase, so there is no repeating shape in a short window:

```text
 255 |     *        *              *     *
     |  *     *        *     *           *        *
 128 |        *  *        *        *        *
     | *           *           *     *  *
   0 |                 *              *        *
     +------------------------------------------------ time
```

| Wave | Name | How the sample is made |
| ---: | --- | --- |
| 0 | Sine | Top 4 bits of phase into a 16-entry look-up table |
| 1 | Square | Top 1 bit gives 0 or 255 |
| 2 | Triangle | Top bit plus ramp bits, up then down |
| 3 | Saw up | Top 8 bits directly |
| 4 | Saw down | 255 − top 8 bits |
| 5 | Pulse 25% | Top 2 bits == 00 gives 255, else 0 |
| 6 | Staircase | Top 3 bits give 1 of 8 fixed levels |
| 7 | Noise | LFSR register value |

### 8.13 Board helpers, timer and SLOW_ECHO

Button debounce: a real button bounces for a few milliseconds and would otherwise look like many presses, so the counter must reach 2^20 stable ticks, about 10 ms at 100 MHz, before the clean output follows the input. The 7-segment driver shows the 4 digits one at a time — digit 0, 1, 2, 3, 0, 1 — at about 1.3 ms each, so the eye sees all 4 ON together; the hex digit to segment pattern conversion is combinational and the outputs are active-low for Basys 3.

The timer peripheral's count register increments every tick only while its enable bit (port `0x31` bit 0) is 1, and writing bit 1 clears it to 0. The SLOW_ECHO peripheral, on a request, latches the byte, loads a delay of 0–7 from a free-running 3-bit counter, and holds `periph_ready = 0` while counting down — this is what stalls the CPU in MEM_IO — then raises ready for the completing cycle.

### 8.14 Worked example — the DDS demo program, traced end to end

1. `LDI R1, 0x10` — R1 = low FTW byte.
2. `OUT R1, 0x51` — FTW low = 0x10.
3. `LDI R1, 0x08` — R1 = high FTW byte.
4. `OUT R1, 0x52` — FTW high = 0x08, so FTW = 0x0810 is complete.
5. `LDI R0, 0x80` — ON plus waveform 0 (sine).
6. `OUT R0, 0x50` — the DDS starts.
7. `NOP × 5` — wait while phase advances.
8. `IN R2, 0x53` — R2 = live sample.
9. Repeat steps 5–8 with `0x81, 0x82, … 0x87` for all 8 waveforms.
10. `HLT` — stop.

The captured samples, one per waveform, are reported in Section 11.

### 8.15 Gradual integration — the order the modules were joined

Integration was done in this order, re-running all earlier tests after each step:

1. PC + instruction memory + decoder alone: correct fields for a known instruction at a known address.
2. Add the register file and ALU: correct result and flags for ADD, SUB and CMP, with no control unit yet (enables driven by the test bench).
3. Add the control unit and flags register: a full 3-cycle instruction, with retire pulsing exactly once.
4. Add data memory inside `dsd8_cpu.v`, including the write-back mux and the ST / OUT read-port glue.
5. Add the I/O bus: local ports first (switches, LEDs, segments), which never stall.
6. Add the peripherals: UART and timer models, then SLOW_ECHO to prove the stall path, then the DDS interface.
7. Add the DDS generator and run the demo program of Section 8.14 end to end.
8. Wrap the system in `dsd8_top.v` for the Basys 3: clock divider, reset synchronisers, debounce and 7-segment driver.

Each step added exactly one new failure surface. When a test failed, the failing step was the newest one, so debugging never had to search the whole system at once.

### 8.16 Which is hardware — in detail, the three kinds of things

The design comprises three distinct categories of component. These categories are defined here, before the associated diagrams, because the distinction determines what is synthesised, what is physical and what exists only in simulation.

**Kind 1 — Physical board hardware.** The Basys 3 board and everything on it, the USB cable, the computer, and — for measuring a real analog wave — a DAC module and an oscilloscope. These exist whether or not any Verilog is loaded.

**Kind 2 — Hardware created inside the FPGA chip.** The CPU, ALU, registers, memories, control unit and DDS. They are not separate chips and they are not software. When the bitstream is loaded, the FPGA's own lookup tables (LUTs), flip-flops and Block RAMs are connected up to *become* these circuits. Remove the bitstream and they stop existing.

**Kind 3 — Simulation-only components (not hardware).** Test benches (`testbench.sv`, `tb_dsd8_dds_8wave.v`), the model devices in `peripherals.v` (UART model, timer model, SLOW_ECHO), and the waveform windows in ModelSim and EDA Playground. These exist only inside the computer, to test Kind 2 before it is loaded into Kind 1. `peripherals.v` is never synthesised onto the board: on the board, ports `0x20` and above behave as unmapped ports.

#### Figure 10 — Hardware classification map

![Figure 10 - Hardware classification map: board, in-FPGA circuit and simulation only](images/hw_classification.png)

*Figure 10 - Hardware classification map: board, in-FPGA circuit and simulation only.*

```text
KIND 1: PHYSICAL BOARD HARDWARE          KIND 2: CIRCUIT INSIDE FPGA (load it)
+-------------------------------+      +-------------------------------+
| Basys 3 board                 |      | Made from LUTs / FFs / BRAM:  |
|  Artix-7 FPGA chip (blank)    | load |  PC, decoder, control FSM,    |
|  100 MHz crystal              | ===> |  register file, ALU, flags,   |
|  16 switches, 5 buttons       | bit- |  instr ROM, data RAM, I/O bus,|
|  16 LEDs, 4-digit 7-seg       | stream| DDS phase + wave logic       |
|  USB, power, Pmod sockets     |      | Debounce + seg7 driver        |
+-------------------------------+      +-------------------------------+
        ^                                        ^
        | measured by                            | tested before loading by
+-------+--------+                      +--------+--------+
| KIND 1b: TEST  |                      | KIND 3: SIM ONLY |
| EQUIPMENT      |                      | ModelSim / EDA   |
| DAC module     |                      | Playground, test |
| Oscilloscope   |                      | benches,         |
| Probes, wires  |                      | peripherals.v    |
+----------------+                      +------------------+
```

It is essential to distinguish the two representations: **simulated waveforms are signal values changing over time, whereas oscilloscope waveforms are physical voltages changing over time.** The timing diagrams in this report describe the circuit's behaviour, which is the same in both — but only the board + DAC + scope chain produces a real voltage.

### 8.17 The real board in detail — Basys 3

#### Figure 11 — Basys 3 board map, annotated with DSD-8 use

![Figure 11 - Basys 3 board map, annotated with DSD-8 use](images/basys3_board_map.png)

*Figure 11 - Basys 3 board map, annotated with DSD-8 use.*

![Photo 1 - Digilent Basys 3 Artix-7 FPGA board, the target hardware (reference photograph, source: Digilent)](images/hw_basys3.png)

*Photo 1. The real Basys 3 board. Slide switches = port 0x00, push-buttons = port 0x01, LEDs = port 0x02, seven-segment display = ports 0x10/0x11, 100 MHz clock divided to 25 MHz in dsd8_top. Reference photograph (Digilent), not the team's own photograph.*

```text
+------------------------------------------------------------------+
| BASYS 3  (Artix-7 FPGA)                                          |
|                                                                  |
|  [4-digit 7-SEG DISPLAY]  <- seg7_driver, ports 0x10 / 0x11      |
|                                                                  |
|  [16 LEDs]                <- LED latch in io_bus, port 0x02      |
|                                                                  |
|        [ 5 PUSH BUTTONS ] <- btn_debounce -> port 0x01           |
|                                                                  |
|  [ ARTIX-7 FPGA CHIP ]    <- the whole DSD-8 circuit lives here  |
|     LUTs = logic   FFs = registers   Block RAM = memories        |
|                                                                  |
|  [100 MHz CRYSTAL]        -> divided by 4 -> 25 MHz CPU clock    |
|                                                                  |
|  [16 SLIDE SWITCHES]      -> port 0x00                           |
|                                                                  |
|  [USB] loads bitstream + power    [Pmod sockets] -> future DAC   |
+------------------------------------------------------------------+
```

The principal board components are as follows:

- **Artix-7 FPGA chip (centre):** a reprogrammable chip. Its LUTs become combinational logic (decoder, ALU, control outputs, DDS wave logic), its flip-flops become registers (PC, R0–R7, flags, FSM state, DDS phase and LFSR), and its Block RAM becomes the memories (instruction ROM 512 × 16, data RAM 256 × 8).
- **100 MHz crystal:** a real oscillator. It generates 100,000,000 cycles per second independently of the design state. `dsd8_top` divides it to 25 MHz for the CPU (Section 8.19).
- **16 slide switches:** real inputs. The CPU reads 8 of them with `IN Rd, 0x00`.
- **5 push buttons:** real inputs that bounce mechanically for a few milliseconds, so `btn_debounce` (Kind 2 hardware) conditions them over an interval of approximately 10 ms before the CPU reads them at port `0x01`.
- **16 LEDs:** real outputs. `OUT Rd, 0x02` writes the LED latch inside the FPGA; the latch holds the value, so an LED stays on after the OUT retires.
- **4-digit 7-segment display:** real output, written via ports `0x10` (value) and `0x11` (enable). `seg7_driver` lights one digit at a time in rotation, fast enough that the eye sees all four together (Figure 19).
- **USB and power:** the USB cable carries the bitstream from the computer into the FPGA and supplies power.
- **Pmod sockets:** expansion connectors. A DAC module for the analog output extension specified in Section 8.23 would be connected at this location.

In simulation, the board is not used: `dsd8_top` is skipped and the test bench supplies clock and reset directly to `dsd8_cpu`.

### 8.18 What each Verilog module becomes inside the FPGA

#### Figure 12 — FPGA resource map: module → physical resource

![Figure 12 - FPGA resource map: module to physical resource](images/fpga_resource_map.png)

*Figure 12 - FPGA resource map: module to physical resource.*

```text
Module            Becomes inside FPGA        Why / note
------------------+--------------------------+----------------------------
prog_counter.v    9 flip-flops + adder + mux PC+1 or jump target
register_file.v   64 flip-flops + 2 muxes    8 regs x 8 bits, 2 read ports
flags_reg.v       4 flip-flops               Z, N, C, V
control_unit.v    3 FFs (state) + LUT logic  5 states, all enable signals
alu.v             LUTs only, NO flip-flops   combinational arithmetic and logic
instr_decoder.v   Wires only, ~no resource   cutting a bus costs nothing
instr_memory.v    Block RAM                  512 x 16, loaded at config
data_memory.v     Block / distributed RAM    256 x 8
dds_generator.v   16 FFs phase + 16 FF adder Phase advances every tick
                  + LUT ROM (sine) + 8 FFs   LFSR for noise wave
io_bus.v          LUTs (decode/mux) + FFs    LED + segment latches
dsd8_cpu.v        Wires + muxes (LUTs)       glue, write-back mux
dsd8_top.v        Divider FFs + sync FFs     100 -> 25 MHz, reset sync
btn_debounce.v    2 sync FFs + 20-bit ctr    per button, x5 buttons
seg7_driver.v     17-bit counter FFs + LUTs  digit rotation + patterns
peripherals.v     NOTHING on board           simulation model only
testbench*.sv/.v  NOTHING on board           simulation only, no ports
```

The mapping follows a consistent principle: **state-retaining elements are implemented in flip-flops or RAM, combinational computation is implemented in LUTs, and interconnection is implemented as wiring.** The ALU contains no sequential elements because it retains no state. The decoder consumes negligible resources because it only partitions an existing bus into named fields.

### 8.19 Clock and reset — clock tree and reset path

#### Figure 13 — Clock tree and reset path

![Figure 13 - Clock tree and reset path: 100 MHz divided to 25 MHz](images/clock_tree.png)

*Figure 13 - Clock tree and reset path: 100 MHz divided to 25 MHz.*

```text
100 MHz crystal (real hardware, on board)
      |
      v
+------------------+   cpu_clk    +-----------------------------+
| Clock divider /4 | -----------> | Every CPU register, PC,     |
| in dsd8_top      |   25 MHz     | flags, FSM, DMEM write,     |
| NOT reset (Bug 1)|              | DDS phase, LFSR             |
+------------------+              +-----------------------------+
      |
      +---- board-clock domain: debounce counters, seg7 refresh,
            reset synchronisers (2 FFs board domain + 2 FFs CPU
            domain) — rst_n is active-low: 0 = reset ON

One CPU clock period = 40 ns. One normal instruction = 3 periods
= 120 ns. DDS phase and the timer advance on the same ticks the
CPU runs on — that is why the DDS keeps working during NOP waits.
```

Reset behaviour, start to end: with `rst_n = 0`, PC = 0, R0–R7 = 0, flags = 0, FSM = FETCH, DDS phase / control / FTW = 0. Data memory is *not* cleared by reset — it was set to 0 once by its initial block at configuration / time zero (Bug 2, Section 9). The divider is deliberately not reset, otherwise the CPU clock would stop while reset is held and the CPU could never see reset at all.

### 8.20 Full architecture graph — every signal, start to end

#### Figure 14 — Layered architecture and signal-flow graph

![Figure 14 - Layered architecture and signal-flow graph](images/signal_flow.png)

*Figure 14 - Layered architecture and signal-flow graph.*

```text
LAYER 1 BOARD:   switches  buttons   crystal        LEDs   7-seg
                    |         |          |             ^       ^
LAYER 2 BOARD    debounce  seg7 drv   divider/4       |       |
  HELPERS:           |         |          | 25MHz      |       |
LAYER 3 I/O:      io_bus decodes 0x00-0x1F, latches ---+-------+
                    | io_port/io_wdata/io_rdata, io_rd/io_wr/ready
LAYER 4 CPU:   PC -> IMEM -> DECODER -> CONTROL (FSM, 5 states)
                                          | enables
                    RF (2R+1W) -> ALU -> FLAGS     DMEM (256x8)
                                          \   |   /
                                           write-back mux
                                     wb_sel: 0 ALU 1 DMEM
                                             2 imm8 3 IO
LAYER 5 PERIPH:  ports >=0x20 -> UART / timer / SLOW_ECHO / DDS
  (sim model)    DDS: FTW -> phase accumulator -> wave logic
                              -> sample on port 0x53
```

Read the graph top-down for inputs (switch → port → IN → register) and bottom-up for the DDS (CPU programs FTW and control with OUT, then the DDS runs alone, then the CPU reads samples back with IN). Every layer only talks to the layer next to it — the CPU never touches a switch, LED or DDS register directly; it always goes through a port number. That single rule is what lets the same CPU run unchanged in simulation (Kind 3 peripherals) and on the board (Kind 1 devices) for ports `0x00`–`0x1F`.

### 8.21 Deep timing diagrams — every remaining pattern

Figures 3–7 (Sections 8.8–8.9) cover ADD, stalled IN / OUT, CMP + branch, HLT and DDS programming. The following figures complete the set. In all figures, a value is committed only at the rising clock edge that ends the cycle in which its enable is asserted.

#### Figure 15 — Timing diagram: LDI, LD and ST compared

![Figure 15 - Timing diagram: LDI, LD and ST compared](images/timing_ldi_ld_st.png)

*Figure 15 - Timing diagram: LDI, LD and ST compared.*

```text
LDI Rd,imm8   C1 FETCH   C2 EXECUTE  C3 WRITEBACK: rf_we=1,
              wb_sel=2 (imm8), flags_we=0, pc_en=1, retire=1
              -> Rd = imm8; flags unchanged; 3 cycles

LD Rd,[Rrs1]  C1 FETCH   C2 EXECUTE  C3 WRITEBACK: rf_we=1,
              wb_sel=1 (DMEM), addr=R[rs1] stable all 3 cycles,
              dmem_rdata valid combinationally from C1
              -> Rd = DMEM[R[rs1]]; flags unchanged; 3 cycles

ST [Rrs1],Rrd C1 FETCH   C2 EXECUTE  C3 WRITEBACK: mem_we=1,
              rf_we=0, read port 2 switched to rd so
              wdata = R[rd], addr = R[rs1]
              -> DMEM[R[rs1]] = R[rd] at end of C3 only; 3 cycles
```

*Figure 15. The three data-movement instructions differ only in the write-back source (`wb_sel`) and, for ST, in the destination of the commit. None modifies the flags.*

#### Figure 16 — Timing diagram: JMP and branch not taken

![Figure 16 - Timing diagram: JMP and branch, taken and not taken](images/timing_jmp_branch.png)

*Figure 16 - Timing diagram: JMP and branch, taken and not taken.*

```text
Cycle :      1        |      2        |      3
State : FETCH         | EXECUTE       | WRITEBACK
JMP   : pc_load=0     | pc_load=0     | pc_load=1, pc_en=1
        retire=0      | retire=0      | retire=1 -> PC = addr9
Branch: pc_load=0     | pc_load=0     | pc_load = condition result
  taken               |               |   -> PC = addr9
  not taken           |               |   -> PC = PC + 1
```

*Figure 16. Control-transfer instructions write no register, memory or flag. Taken and not-taken branches have identical timing (3 cycles); only the next PC value differs. The condition is evaluated combinationally from the current flags register throughout all three cycles.*

#### Figure 17 — Timing diagram: reset, instant IN and OUT to the LED latch

![Figure 17 - Timing diagram: reset, instant IN and OUT to the LED latch](images/timing_reset_io.png)

*Figure 17 - Timing diagram: reset, instant IN and OUT to the LED latch.*

```text
RESET   rst_n: 0 0 0 0 | 1 1 1 1   (released off the clock edge
        PC=0, R0-R7=0, flags=0, FSM=FETCH while rst_n=0;
        first instruction fetches from PC=0 after release.
        Data memory is NOT cleared by reset (initial block only).

IN Rd,0x00  C1 FETCH C2 EXEC  C3 MEM_IO: io_rd=1, io_ready=1
  (switches)                  rf_we=1, pc_en=1, retire=1
                              -> Rd = switch value; 3 cycles, 0 stalls

OUT Rrd,0x02 C1 FETCH C2 EXEC C3 MEM_IO: io_wr=1, io_ready=1,
  (LEDs)                      rf_we=0, retire=1
                              -> LED latch = R[rd] at end of C3;
                                 latch holds the value thereafter
```

*Figure 17. Reset, and the zero-stall I/O case: local ports (`0x00`–`0x1F`) assert `io_ready` in the first MEM_IO cycle, so IN / OUT to board devices complete in 3 cycles, as specified in Section 8.6.*

#### Figure 18 — Timing diagram: DDS phase advance and sample read

![Figure 18 - Timing diagram: DDS phase advance and sample read](images/timing_dds_phase.png)

*Figure 18 - Timing diagram: DDS phase advance and sample read.*

```text
Tick :      n        |     n+1       |     n+2       | ...
phase :     P        | P + FTW       | P + 2*FTW     | (mod 65536)
sample: f(P)         | f(P + FTW)    | f(P + 2*FTW)  | combinational
enable=0: phase and LFSR hold; sample is frozen.
wave change: sample function f changes immediately at the new
             control value; phase does NOT restart.
wrap  : when P + FTW exceeds 65535, phase wraps — one wrap is
        one complete output period; f_out = FTW * f_clk / 65536.
CPU read: IN Rd,0x53 in its MEM_IO cycle samples the live
        combinational sample of the current phase (Figure 4 rules).
```

*Figure 18. The DDS is a free-running synchronous accumulator in parallel with the CPU. The CPU configures it through ports `0x50`–`0x52` (Figure 7) and observes it through ports `0x53`–`0x54`; it does not clock it instruction by instruction.*

#### Figure 19 — Timing diagrams: debounce and 7-segment multiplexing (board clock domain)

![Figure 19 - Timing diagrams: button debounce and seven-segment multiplexing](images/timing_board_helpers.png)

*Figure 19 - Timing diagrams: button debounce and seven-segment multiplexing.*

```text
DEBOUNCE (per button, 100 MHz board clock)
raw    : _/‾\_/‾‾\____/‾‾‾‾‾‾‾‾‾‾‾‾   (bounce, then stable)
counter: resets to 0 on every raw change; counts while stable
clean  : __________________/‾‾‾‾‾‾‾‾   changes only after 2^20
                                        stable ticks (~10 ms)

7-SEGMENT MULTIPLEXING (17-bit refresh counter, board clock)
digit  :   0   |   1   |   2   |   3   |   0   |   1   | ...
an[3:0]: 1110  | 1101  | 1011  | 0111  | 1110  | ... (active-low)
seg    : hex   | hex   |  0    |  0    | hex   | ...
         low   | high  |       |       | low   |
         nibble| nibble|       |       | nibble|
         ~1.3 ms per digit; persistence of vision shows all 4 on.
```

*Figure 19. Both board helpers run in the 100 MHz board-clock domain, independently of the CPU clock. Debounce trades approximately 10 ms of latency for a single clean transition per press; multiplexing trades four digit periods for a single shared segment bus.*

#### Figure 20 — Timing diagram: SLOW_ECHO, full stall sequence

![Figure 20 - Timing diagram: SLOW_ECHO, full stall sequence](images/timing_slow_echo.png)

*Figure 20 - Timing diagram: SLOW_ECHO, full stall sequence.*

```text
Cycle :  1     |  2     |  3       | 4..(3+d)  | 4+d (ready)
State : FETCH  | EXEC   | MEM_IO   | MEM_IO    | MEM_IO
io_wr :  0     | 0      | 1        | 1         | 1
ready :  -     | -      | 0        | 0         | 1
effect: request|        | byte     | delay ctr | byte committed,
        held   |        | latched, | counts    | retire=1, PC+1
        stable |        | d loaded | down      |
Total cycles = 3 + d, where d is in 0..7, hence 3 to 10 cycles.
No register, memory or device state changes during stall cycles.
```

*Figure 20. SLOW_ECHO (port `0x40`) is the reference model of a slow peripheral. It demonstrates the handshake property stated in Section 5.2: a transfer completes exactly once, in the first cycle in which `io_ready` is asserted, regardless of the delay.*

### 8.22 Hardware versus simulation — summary

| Item | On the Basys 3 board | In simulation |
| --- | --- | --- |
| Clock source | 100 MHz crystal, divided to 25 MHz | Test bench clock generator |
| Reset source | Board reset input, synchronised (2 + 2 flip-flops) | Test bench, released off the clock edge |
| Switches / buttons / LEDs / 7-segment | Real devices, ports `0x00`–`0x11` | Modelled values in the test bench |
| Ports `0x20` and above | Unmapped: read `0x00`, write discarded | `peripherals.v` models (UART, timer, SLOW_ECHO, DDS interface) |
| DDS output | Digital samples inside the FPGA, read at port `0x53` | Same samples, checked by the test benches (Section 11) |
| Analog waveform | Requires an external DAC on a Pmod connector (not part of the submitted design) | Not applicable — simulated waves are signal values, not voltages |
| Verification instrument | Oscilloscope on a DAC output or FPGA pin | ModelSim / EDA Playground wave window |

### 8.23 External hardware for an analog DDS output — DAC and oscilloscope

The submitted design produces digital samples (0–255) only; no DAC driver is included in the Verilog, and no analog signal leaves the board in the design as submitted. The following chain is therefore specified as the extension required for a physical analog output, and is not claimed as implemented:

1. Each DDS sample is transferred to an external digital-to-analogue converter (DAC) connected to a Pmod connector.
2. The DAC converts each sample value to a proportional voltage: 0 to 0 V, 128 to mid-scale, and 255 to full-scale.
3. At the sample rate, the sequence of voltages reproduces the selected waveform shape as a continuous-time signal.
4. An oscilloscope, connected to the DAC output, displays voltage against time and provides the measurement evidence for the analog waveform.

Reference photographs of this hardware class are embedded in this section below (Photos 1-4, also in Section 8.17). They are reference images of the hardware class, not measurements of the submitted design and not the team's own photographs.

![Photo 2 - Oscilloscope display showing four DDS waveform shapes: triangle, pulse, square and sine (reference image, source: Hantek)](images/hw_scope4.png)

*Photo 2. Oscilloscope display showing four of the eight DDS waveform shapes as analogue traces - triangle, pulse, square and sine (DDS codes 2, 5, 1 and 0). Inside the FPGA the same shapes are the 8-bit sample values in Figure 9; they become traces like these only after a DAC. Reference image (Hantek), not a measurement of the submitted design.*

![Photo 3 - FPGA board and oscilloscope bench setup displaying a triangle wave (reference photograph, source: aisuneko.moe project retrospective)](images/hw_lab.jpg)

*Photo 3. A typical bench setup for validating a waveform generator in hardware: an FPGA development board probed by an oscilloscope displaying a triangle wave, the DDS code-2 shape. The test bench checks sample values and counts; the oscilloscope checks a real output voltage. Reference photograph, not the team's own bench.*

![Photo 4 - DAC8563 digital-to-analogue converter module (reference product image)](images/hw_dac.jpg)

*Photo 4. A DAC module of the class required for the analog extension in this section. The submitted Verilog contains no DAC driver and the DDS sample is read by the CPU on port 0x53 in simulation, so no analog wave leaves the board in the design as submitted. Reference product image, not the team's own hardware.*


### 8.24 Yosys synthesis — combined, processor separate and DDS separate

Simulation (ModelSim) proves the design *behaves* correctly. Synthesis proves the design can become *real hardware*. For this check the design was run through **Yosys**, the open-source synthesis tool, using all 15 design modules (the testbenches are excluded, because testbenches are simulation only and are never synthesised):

```text
read_verilog  (all 15 design modules)
proc
opt_expr
write_json    (save the netlist)
```

How it works, step by step:

1. **`read_verilog`** — Yosys reads and parses the Verilog. Result: 15/15 modules parsed, **0 errors**, one harmless warning in `btn_debounce.v` (a memory replaced by a list of registers).
2. **`proc`** — every `always` block becomes real hardware parts: flip-flops (`$dff` cells) for stored values and multiplexers (`$mux` cells) for choices. This is the moment code becomes a circuit.
3. **`opt_expr`** — Yosys simplifies the logic and removes useless gates.
4. **`write_json`** — the finished netlist (cells and wires) is saved and counted.

**Result: synthesis succeeded. The complete netlist contains 692 cells.** One Yosys cell can be multi-bit: for example `prog_counter` contains one `$dff` cell, and that single cell is the full 9-bit PC register.

| Module | Cells | What this shows |
| --- | ---: | --- |
| `data_memory` | 264 | RAM still expanded; FPGA mapping turns it into block RAM |
| `control_unit` | 71 | Mostly `$eq` comparisons — opcode and state decoding |
| `peripherals` | 71 | Simulation model, including the DDS registers |
| `btn_debounce` | 57 | Counters and synchronisers |
| `dds_generator` | 47 | The whole 8-waveform DDS is very small hardware |
| `register_file` | 42 | 8 x 8-bit registers plus two read ports |
| `alu` | 36 | No flip-flops — purely combinational, answer ready in cycle 1 |
| `io_bus` | 30 | Port decoding plus LED / 7-segment latches |
| `dsd8_cpu` | 27 | Glue logic only; 7 sub-modules inside |
| `seg7_driver` | 18 | Refresh counter and segment decoding |
| `dsd8_top` | 17 | Glue logic, clock divider and reset synchroniser |
| `prog_counter` | 6 | One adder, muxes and one flip-flop cell = 9-bit PC |
| `flags_reg` | 4 | One flip-flop cell = Z, N, C, V |
| `instr_memory` | 2 | One memory read port plus initialisation = 512 x 16 ROM |
| `instr_decoder` | 0 | **Zero cells — pure wiring.** The decoder decides nothing |

The three schematics below are drawn from this real netlist. In each one, **every box is a real Yosys cell and every line is a real wire**. They are presented as synthesis proof; they are not meant to be explained wire by wire. The clear connection diagram at the end of this section is the diagram to explain from.

#### Figure 21 — Yosys netlist schematic: combined processor + DDS, start to end

![Figure 21 - Yosys netlist schematic, combined processor and DDS from start to end](images/yosys_combined_processor_dds.png)

*Figure 21. The complete DSD-8 system in one Yosys schematic: 424 boxes and 771 connections drawn (692 cells total, memory-initialisation cells grouped). Columns follow the signal journey left to right: board inputs, `dsd8_top`, instruction ROM, PC, control unit, register file, ALU, flags, data memory, I/O bus, button debounce and 7-segment driver on the processor side; simulation peripherals and the DDS generator on the right. The hierarchy in this picture also proves an important honesty point: the DDS sits inside the simulation peripherals, not inside `dsd8_top`, which is why no analog wave leaves the board in the submitted design (Section 8.23).*

#### Figure 22 — Yosys netlist schematic: processor only, separate

![Figure 22 - Yosys netlist schematic, processor only](images/yosys_processor_separate.png)

*Figure 22. The processor alone (`dsd8_cpu`): 209 boxes and 351 connections. Columns are the modules inside the CPU in signal order — `prog_counter`, `control_unit`, `register_file`, `alu`, `flags_reg`, `data_memory` and the CPU glue logic — with CPU inputs (`clk`, `rst_n`, `imem_data`, `io_rdata`, `io_ready`) and outputs (`imem_addr`, `io_port`/`io_wdata`/`io_rd`/`io_wr`, `retire`, `halted`) on the right. `instr_decoder` has no column at all: synthesis confirms it is zero cells, only wiring. The tall `control_unit` column of `$eq` comparisons is the FSM decoding opcode and state; the ALU column contains no flip-flops, confirming the answer is ready inside the cycle and only saved at the cycle-3 edge.*

#### Figure 23 — Yosys netlist schematic: DDS only, separate

![Figure 23 - Yosys netlist schematic, DDS only](images/yosys_dds_separate.png)

*Figure 23. The DDS alone (`dds_generator`, 47 cells). Inputs on the left: `clk`, `rst_n`, `enable`, `waveform[2:0]` and `frequency_word[15:0]`. Only two boxes are flip-flops (gold): the 16-bit phase register and the 8-bit noise LFSR. Everything else is combinational — the phase adder (`phase + FTW`), the sine-table memory read (purple), the waveform-decoding comparisons and the output mux (teal) that selects one of the eight waveforms into `sample[7:0]` on the right. Trace the main path: frequency word, adder, phase register, wave logic, output mux, sample. That one path is the whole DDS.*

#### How to read these schematics

1. **Box = one cell** (a flip-flop, mux, adder, comparison, memory port, and so on). The label inside is the Yosys cell type, for example `$dff[9]` is a 9-bit flip-flop register.
2. **Arrow direction = where data travels.** The arrow head points to the receiver.
3. **Column = one module**, arranged left to right in signal order, so the journey can be followed across the page.

For explaining connections to a human reader, use this clear version of the same connections — one box per module, numbered arrows, and the signal name and width on every arrow:

![Clear connection diagram - DSD-8 start to end with numbered arrows](images/clear_connections_diagram.png)

*Clear connection diagram. The same connections as Figures 21-23, simplified for explanation: follow arrows 1 to 10 from board clock to DDS sample. Blue = Member A (Toufique Ahmed), teal = Member B (Nadir), rose = Member C (Junaid), gold = shared modules.*

**Honest limit of this run.** The Yosys build used for this check contains the front-end commands above; it does not contain the full FPGA technology-mapping commands (`synth_xilinx`, `stat`, `show`). This run therefore proves that the code parses, that `always` blocks convert to flip-flops and muxes, and that the netlist hierarchy and cell counts are as reported. LUT / flip-flop / block-RAM counts, place-and-route and the bitstream are the next steps in a full Yosys or Vivado flow, and are not claimed here.

---

## 9. Reported bugs and how they were resolved

Each bug below is recorded in a comment or a design decision in the submitted code, so the symptom, cause and fix can all be checked in the source. The team's Git repository holds the commit-by-commit history of these fixes.

> Repository link: [PLACEHOLDER — paste your Git / GitHub repository link here. No repository link was supplied with the code, so none is invented in this report.]

### Bug 1 — Resetting the clock divider stopped the CPU clock completely

- **Symptom:** with reset held ON, the CPU never saw a clock edge, so it never saw reset at all and simulation hung at the start.
- **Cause:** the clock divider in `dsd8_top.v` was itself reset, which stopped `cpu_clk` toggling while `rst_n` was low.
- **Fix:** the divider is deliberately not reset. It runs from its initial values, which simulation and FPGA configuration both honour, so the core clock keeps running while reset is asserted. Recorded in the code as bug log item #6.

### Bug 2 — Data memory had to read as zero, but it has no reset pin

- **Symptom:** a read of a never-written location returned X in simulation, failing the check that an unwritten byte reads as `0x00`.
- **Cause:** `data_memory.v` has no `rst_n` port in its frozen port list, so no reset signal could clear the array.
- **Fix:** design decision (a) — an initial block sets all 256 bytes to `0x00` at time zero, which every simulator honours and which FPGA block / distributed RAM honours as its configuration value. The accepted limitation is recorded with the fix: a second, mid-run reset does not re-clear the memory (see Section 13).

### Bug 3 — ST and OUT read the wrong register as their data

- **Symptom:** ST stored, and OUT sent, the value of the wrong register.
- **Cause:** for ST and OUT the data register is named in the rd field (bits [11:9]), but the register file's second read port was always addressed by rs2 (bits [5:3]).
- **Fix:** glue 2 in `dsd8_cpu.v` — the read-port-2 address is rs2 for R-format instructions and rd for ST and OUT. This is now a permanent mux in the CPU, not a special case in the register file.

### Bug 4 — IN and OUT both appeared to read and write at the same time

- **Symptom:** an OUT could write a CPU register, and an IN asserted a write request to the device.
- **Cause:** the control unit's frozen port list has no io_dir input, so in MEM_IO it must request both directions.
- **Fix:** glue 3 in `dsd8_cpu.v` — the CPU qualifies the two requests with io_dir from the decoder, keeps only the correct one, and forces `rf_we = 0` for OUT, so no OUT can ever write a register.

### Bug 5 — The retire trace showed a write that never happened, and yesterday's flags

- **Symptom:** a checking test bench reported register and memory writes for instructions that made none, and reported the flags from before a CMP instead of after it.
- **Cause:** two separate trace problems in one place. Unused trace fields carried stale values instead of zero, and `flags_reg` updates at the same clock edge at which the trace is sampled, so the trace read the old flags.
- **Fix:** glue 4 in `dsd8_cpu.v` — zero-forcing of every retire field when its write enable is 0, and a flags bypass that shows the ALU's new flags in the trace in any cycle where `flags_we` is 1.

### Bug 6 — `io_ready` could be high with no transfer in progress

- **Symptom:** a transfer appeared to complete in a cycle in which the CPU had asked for nothing.
- **Cause:** ready was generated from the port decode alone, without checking that a request was active.
- **Fix:** in `io_bus.v`, `io_ready` is never asserted without an active io_rd or io_wr request. Local ports complete in the cycle they are requested, external ports complete only when the peripheral says so, and no local port ever stalls.

### Bug 7 — One button press was read as many presses

- **Symptom:** on the board, a single press of a push button was seen by IN from port `0x01` as a burst of presses.
- **Cause:** mechanical contact bounce — a real button does not change state cleanly, and the raw input was fed straight to the I/O bus even though port `0x01` is specified as already debounced.
- **Fix:** `btn_debounce.v` in the board top: two synchroniser flip-flops plus a counter per button, so the output follows the input only after it has been stable for 2^20 board ticks, about 10 ms. Any bounce restarts the count.

### Bug pattern worth naming

Five of the seven bugs are interface bugs, not logic bugs: a missing reset port, a field that means two things, a direction signal one module cannot see, a trace sampled at the wrong moment, and a handshake asserted without a request. The modules were mostly right in isolation; the system was wrong where two modules met. That observation drives Sections 14 and 15.

---

## 10. Test bench design strategy

Both system test benches are shared team files, and both follow the same strategy: do not watch the design and judge it by eye — make the test bench check the design itself and print PASS or FAIL with numbers.

### 10.1 Check the retire trace, not the final answer only

The test benches connect to the CPU's retire outputs and check, for every finished instruction, the retiring PC, the instruction word, whether a register was written and to which address with what data, whether memory was written and where, and the flags after the instruction. A design that reaches the right final answer by the wrong route — for example by retiring one instruction twice and skipping another — still fails.

### 10.2 Self-checking, with an error counter

Every failed check prints an ERROR line and increments an error counter. At the end the bench reports the halt state, total cycles, samples captured and total errors, and prints PASS only if the CPU halted, the expected number of samples was captured, and errors = 0. There is no result that has to be interpreted.

### 10.3 A timeout, so a hang is a failure and not a stuck simulation

Each bench waits for `halted` or for a cycle limit (2,000 cycles in the demo bench, 10,000 in the full bench). A design that never halts is reported as an error — "processor did not halt" — instead of simulating forever.

### 10.4 Reset released off the clock edge

Reset is held for 4 clock cycles and then released on the opposite edge (`@(negedge clk)` in the full bench), so the first active edge is unambiguous and the test does not depend on a race between reset release and the clock.

### 10.5 The program is built inside the test bench

Both benches build their program in an embedded ROM array inside the test bench, instruction by instruction, with the encoding of each instruction written in a comment (for example `16'h1210 // LDI R1, 0x10`). This has two benefits: the program being run can be read in the same file as the checks, and no separate `.hex` file is needed, which is what makes the same bench runnable on EDA Playground.

### 10.6 Sampling checked at the retire moment

DDS samples are captured only when an IN instruction from port `0x53` retires, and the bench checks at that same moment that the instruction really wrote register R2 (`retire_rf_we` = 1 and `retire_rf_addr` = 2). A correct sample value arriving in the wrong register, or by a route other than a retired IN, is counted as an error. The full bench also logs the DDS phase alongside each sample, so a wrong sample can be traced to a wrong phase, a wrong waveform select or a wrong read.

### 10.7 Waveform dumping for debug

Both benches dump a VCD file (`$dumpfile` / `$dumpvars`), so when a check fails, the same run can be opened in the wave viewer in ModelSim and the failing cycle inspected signal by signal, as in Section 4.1.

---

## 11. Performance on our own test bench

Both test benches in the submitted code were actually run, and both passed.

### 11.1 Demo test bench — `tb_dsd8_dds_8wave.v`

The program sets FTW = `0x0810`, then for each of the 8 waveforms it enables the DDS, waits 5 NOPs while the phase advances, and reads one sample with IN from port `0x53`, then halts.

| Measure | Result |
| --- | ---: |
| Instructions retired | 77 |
| Total cycles | 231 |
| Cycles per instruction | 231 / 77 = exactly 3 |
| DDS samples captured | 8 (one per waveform) |
| Errors | 0 |
| Result | PASS — `TESTBENCH: PASS` |

Captured samples, one per waveform, in waveform order 0 to 7:

| Wave | 0 Sine | 1 Square | 2 Triangle | 3 Saw up | 4 Saw down | 5 Pulse | 6 Staircase | 7 Noise |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sample | 128 | 0 | 120 | 22 | 16 | 0 | 182 | 232 |

The 231-cycle total is itself a check: 77 instructions at exactly 3 cycles each means no instruction stalled, none was lost and none retired twice, and the DDS ports completed in their first MEM_IO cycle as designed.

### 11.2 Full test bench — `testbench.sv` (`tb_dsd8_cpu_all_8waves`)

The program sets FTW = `0x0810`, then for each of the 8 waveforms it enables the DDS and reads 48 samples with IN from port `0x53` — 8 × 48 = 384 samples in total — then halts.

| Measure | Result |
| --- | ---: |
| Instructions retired | 405 |
| Total cycles | 1,215 |
| Cycles per instruction | 1,215 / 405 = exactly 3 |
| DDS samples captured | 384 |
| Errors | 0 |
| Result | PASS — `CPU + DDS TEST: PASS` |

### 11.3 What these results prove

- Every opcode in the exercised programs commits exactly once, with one retire pulse each.
- Flags are preserved by LDI, LD, ST and jumps, as the specification requires.
- The MEM_IO handshake completes DDS, local and peripheral transfers without losing or duplicating any of them.
- The DDS produces a distinct sample for each of the 8 waveforms at FTW = `0x0810`, and the phase reported with each sample advances as the formula in Section 6 predicts.
- Cycle counts are exactly 3 per instruction with no stalls on these programs, confirming the CPI claim in Section 13 by measurement rather than by argument.

---

## 12. Performance on others' designed test bench

Cross-testing means running our design on a test bench written by someone else, and running our test benches on their design. Its value is that another team's bench checks the behaviour they understood from the specification, not the behaviour we happened to implement — so it finds misunderstandings, not just mistakes.

### 12.1 Why our design can be cross-tested at all

- **Frozen port lists.** The external bench instantiates `dsd8_cpu` directly and binds to its exact port names, including all retire outputs. Those names were never changed after the freeze, so another team's bench compiles against our design without editing either side.
- **A published checking contract.** The retire protocol is the contract: instructions retire in program order, `retire` pulses exactly once per retired instruction, trace fields are zero when their write enable is 0, and `retire_flags` shows the flags after the instruction. Any bench written against that contract can grade any design that honours it.
- **Unit benches named in the source headers.** The module headers record the benches each module was verified against, including an exhaustive decoder check over all 65,536 instruction words against an arithmetic reference, and a constrained-random ALU check over 96,000 operand pairs with corner coverage, alongside directed unit benches for the ALU and the control unit. Those are the checks a cross-test is expected to reproduce or extend.

### 12.2 What a cross-test checks that our own bench cannot

- An instruction encoding we never used in our own programs, decoded their way.
- A flag case we considered too obvious to test — for example overflow on SUB, or carry after SHR.
- A stall pattern from a peripheral model with different timing from our SLOW_ECHO.
- Reset behaviour in the middle of a program, which is exactly where our data memory limitation (Bug 2) would be exposed.

### 12.3 Result — to be completed with the actual cross-test run

> [PLACEHOLDER — paste the result of the run on the other team's / course test bench here: bench name, date, tool, total cycles, instructions retired, errors and PASS / FAIL line, plus the log excerpt. No cross-test log was supplied with the submitted code, so this report does not claim a cross-test result that it cannot show. The two PASS results in Section 11 are from our own two test benches only.]

This gap is stated rather than hidden because the distinction matters: passing your own test bench proves the design does what you intended; passing someone else's proves it does what the specification said. The design is built and documented so that the cross-test can be run and pasted into this section without any change to the design or to this report's structure.

---

## 13. Reflection — cycles per instruction, bottlenecks and possible improvements

### 13.1 Quantified performance

| Quantity | Value | How it is known |
| --- | ---: | --- |
| CPI, normal instructions | Exactly 3 | By construction, and measured: 231 / 77 and 1,215 / 405 |
| CPI, IN / OUT on a ready port | Exactly 3 | MEM_IO completes in its first cycle |
| CPI, IN / OUT on SLOW_ECHO | 3 to 10 | 0–7 stall cycles while `io_ready = 0` |
| Instructions retired, demo / full bench | 77 / 405 | Retire pulses counted by the test benches |
| DDS samples checked, full bench | 384, 0 errors | Section 11.2 |
| CPU clock on Basys 3 | 25 MHz | 100 MHz board clock divided by 4 |
| Time per normal instruction on board | 3 / 25 MHz = 120 ns | From CPI and CPU clock |
| DDS output at FTW = `0x0810`, 100 MHz | Approx. 3.149 MHz | `f_out = FTW x f_clock / 65536` |
| Debounce delay | About 10 ms | 2^20 ticks at 100 MHz |
| 7-segment digit period | About 1.3 ms per digit | 17-bit refresh counter at board clock |

### 13.2 Bottlenecks

The bottleneck is not any single instruction — it is the fixed 3-cycle rhythm itself. FETCH and EXECUTE commit nothing, so two of every three cycles produce no architectural change; the idle EXECUTE cycle is the price paid for a datapath with no instruction register and no hazard logic. Two further limits sit behind it:

- **The combinational path sets the clock.** PC → instruction memory → decoder → register file → ALU → write-back mux is one long combinational path between registers, which is why the board top runs the core at 25 MHz rather than at the 100 MHz board clock.
- **Slow I/O stalls everything.** In MEM_IO the whole CPU waits, doing no other work, for up to 7 extra cycles on SLOW_ECHO. There is no interrupt, no DMA and no other instruction that could be executed meanwhile.
- **Memory sizes cap program size.** 512 instructions and 256 data bytes are enough for this coursework and for the DDS demo, and are the first limits a larger program would meet.

### 13.3 Possible design improvements we can foresee

- **Pipeline the design** — overlap FETCH, EXECUTE and WRITEBACK for three different instructions to approach CPI 1. Cost: an instruction register, forwarding paths and hazard detection, and the loss of the simple "PC held, instruction stable" property that makes the present design easy to verify.
- **Remove the idle cycle** — a 2-cycle variant that merges EXECUTE into WRITEBACK for combinational-ready instructions, keeping MEM_IO for I/O. This would give CPI 2 with far less change than a pipeline, and is the most realistic next step.
- **Raise the CPU clock** by registering the instruction memory output or splitting the write-back path, so the divider in `dsd8_top` could be reduced from 4 to 2.
- **Variable shift amount** — SHL and SHR currently shift by exactly 1; a barrel shifter using rs2 or an immediate would make the ALU generally useful for scaling.
- **A larger, smoother sine table** — 16 points is visibly stepped on a precise oscilloscope; 64 or 256 points, or interpolation between points, would improve waveform quality at the cost of ROM size.
- **Give data memory a real reset**, or a start-up clear sequence of 256 writes driven by the control unit, removing the Bug 2 limitation that a mid-run reset does not clear RAM.
- **A real UART** — the present model always succeeds on transmit and always returns 0 on receive; a baud-rate generator, transmit / receive shift registers and real status bits would make ports `0x20`–`0x22` functional on the board.
- **Interrupts instead of polling** — a timer or UART interrupt would remove the need for NOP waiting loops and IN polling around the DDS and peripherals.

None of these is a defect in what was required: the specification asked for a correct, explainable, verifiable multi-cycle processor, and every improvement above trades away some of that simplicity for speed or features.

---

## 14. Key takeaways — development cycle, challenges and how they were overcome

### 14.1 Understanding of the project development cycle

A hardware project runs the same loop as this one did: specify, freeze interfaces, design one module, test that module, integrate one step, test the system, then repeat. Two things about that cycle only became clear by doing it. First, the specification stage is real work, not paperwork: the decisions taken there — flags only from eight instructions, retire exactly once, ports frozen — were the decisions every later stage depended on, and changing any of them late would have meant re-testing everything. Second, verification is not a stage at the end. It is a parallel activity that starts with the first module; our Gantt chart (Section 3) shows test benches starting in week 2 for exactly that reason.

### 14.2 Challenges faced, and how each was overcome

- **Three people, one processor.** Work done in parallel only joins up if the interfaces agree exactly. Overcome by freezing port lists before coding, and by giving CPU integration a single owner, Member A, with review by the other two.
- **Timing that is invisible in the code.** Whether a value is old or new in the cycle it changes cannot be read off the source; it has to be seen. Overcome by living in the ModelSim wave window during integration, and by drawing the timing diagrams in Section 8 from waves we had actually inspected.
- **Bugs at the joins, not inside the modules.** Five of the seven bugs in Section 9 are interface bugs. Overcome by testing the joins deliberately — ST and OUT data routing, IN / OUT direction, the retire trace, the ready handshake — and not assuming that two passing modules make a passing system.
- **A specification requirement with no hardware to satisfy it.** Data memory had to read as zero but has no reset port. Overcome by making an explicit, recorded design decision (initialisation) and writing its limitation down, instead of quietly leaving X values in simulation.
- **Board behaviour that simulation does not show.** Button bounce and reset release do not exist in a clean test bench. Overcome with debounce counters and reset synchronisers in the board top, and by treating the board build as its own stage with its own checks.
- **Knowing when a result is real.** A PASS is only worth reporting if the bench checks itself. Overcome by building benches that count errors, time out on a hang, and print the numbers used in Section 11.

### 14.3 Key takeaways

- Freeze interfaces early, and treat a port change as a team event.
- One retire pulse per instruction is a small rule that makes an entire processor gradeable.
- Holding PC still for 3 cycles removes a whole class of problems — no instruction register, no stale decode, no forwarding — at the cost of CPI 3. Simplicity is a design feature with a measurable price.
- A peripheral that runs in parallel, like the DDS, is the best end-to-end test of a processor: it uses load, store, I/O, waiting and read-back in one short program.
- Record bugs with their cause and fix. The record is reusable knowledge; the silent fix is not.

---

## 15. Lessons learned in detail

**Lesson 1 — Read the specification for what it forbids, not only for what it asks.** The most important lines were negative ones: LD does not set flags, OUT never writes a register, `io_ready` is never asserted without a request, retire never fires zero or two times. Each of those lines became a test, and two of them became bugs we actually had (Bugs 4 and 6). A requirement that says what must not happen is as testable, and as valuable, as one that says what must.

**Lesson 2 — Combinational and synchronous logic are different jobs.** The decoder, ALU and memory reads prepare an answer instantly and change nothing; registers, PC, flags and memory writes change only on a clock edge, and only when their enable is 1. Almost every early confusion in this project — a result appearing "a cycle late", a flag that seemed to update early — was a mix-up between those two jobs. Drawing the timing diagram, with enables shown per cycle, settled each one.

**Lesson 3 — Flags are a contract between two instructions.** CMP produces nothing but flags, and a branch consumes nothing but flags, cycles later. That taught us that state shared between instructions has to be specified as precisely as a module port: which instructions write it, which read it, and what happens in between. "LDI in between must not destroy the flags" is a real requirement that follows from this, and our design honours it.

**Lesson 4 — Handshakes beat assumptions about speed.** The CPU never assumes a device is fast; it asks, holds its request stable, and waits for `io_ready`. That one discipline is why a device that takes 0 cycles and a device that takes 7 cycles both work with the same control unit and the same program. Designing for the slow case made the fast case free.

**Lesson 5 — A test bench is a design, not an afterthought.** Writing a bench that checks the retire trace forced us to decide what correct behaviour actually is, instruction by instruction — which is design work. The benches also had to be protected from their own bugs: a timeout so a hang fails loudly, an error counter so a partial pass cannot be mistaken for a pass, and checks placed at the retire moment so the bench measures the same event the grader measures.

**Lesson 6 — Numbers end arguments.** "The processor is slow" and "the processor is fast enough" are both opinions. "CPI is exactly 3, measured as 231 cycles for 77 instructions and 1,215 for 405; an instruction takes 120 ns at 25 MHz; a stalled IN costs up to 10 cycles" is a fact that a design decision can be based on. Section 13 is written that way deliberately, and it is the habit we would carry into any engineering project.

**Lesson 7 — Shared work needs an owner, and owned work needs a reviewer.** The five shared files in Section 2 could easily have become nobody's files. They worked because the DDS and test benches were scheduled as team tasks with named reviewers, while integration had one owner. Ownership and review are not opposites; this project needed both at the same time.

**Lesson 8 — Document the limitation with the fix.** Data memory not clearing on a mid-run reset, a 16-point sine table, shifts of exactly 1, a UART that is only a model — each is acceptable for this project and unacceptable to hide. Writing the limitation next to the design decision, as the code comments do, is what lets an examiner trust the rest of the report.

---

## 16. References

Project source and board documentation:

- [1] Project source: `DSD8_8bit_Processor_8Wave_DDS.zip` and the team's 18-file submission — Verilog design files and test benches listed in Section 2.
- [2] Digilent, *Basys 3 Reference Manual* — board clock, switches, buttons, LEDs and the active-low 7-segment display used by `dsd8_top.v`, `btn_debounce.v` and `seg7_driver.v`: https://assets.testequity.com/te1/Documents/pdf/digilent/Digilent_Basys-3-Reference-Manual_0525.pdf

> [PLACEHOLDER — add your course textbook, lecture notes and lab handout references here, with the exact editions your course used.]

---

## Appendix — Component summary

| Component | One line |
| --- | --- |
| `dsd8_top` | Board interface and clock division, 100 MHz to 25 MHz |
| PC | Address of the current instruction |
| Instruction memory | Read-only program storage, 512 × 16 |
| Decoder | Extraction of instruction fields |
| Control unit | Five-state control: fetch, execute, write-back, memory I/O and halted |
| Register file | Eight 8-bit registers, 2 read ports and 1 write port |
| ALU | Arithmetic, logic, shift and compare operations |
| Flags | Status register: Z, N, C and V |
| Data memory | Random-access data storage, 256 × 8 |
| `dsd8_cpu` | Wires plus the write-back mux that connect the CPU |
| I/O bus | Port-addressed interface to external devices |
| Peripherals | Model outside devices for simulation testing |
| DDS | Phase-accumulator generator for eight waveforms |
| Debounce | Button conditioning, approximately 10 ms stability interval |
| Seg7 driver | Multiplexed four-digit seven-segment display driver |

In summary, the control unit sequences each instruction over three cycles, the program counter and instruction memory supply the instruction, the decoder extracts its fields, the register file and ALU perform the operation, the result is committed in the write-back cycle, and the DDS generator operates concurrently under software configuration.
