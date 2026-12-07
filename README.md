# SystemVerilog Memory System

![Language](https://img.shields.io/badge/Language-SystemVerilog-blue)
![Design](https://img.shields.io/badge/Design-RTL-purple)
![Data Bus](https://img.shields.io/badge/Data_Bus-256--bit-orange)
![Simulator](https://img.shields.io/badge/Simulator-Vivado-red)
![Verification](https://img.shields.io/badge/Verification-Self--Checking-green)

## Overview

A SystemVerilog implementation of separate instruction
and main memory modules for a custom processor architecture.

The system uses a 256-bit data interface and a 16-bit
address bus to support memory-mapped communication,
instruction retrieval, and data transfers.

A self-checking testbench controls memory operations
and verifies the stored data.

## Features

- Separate instruction and main memory modules
- 256-bit data interface
- 32-bit instruction encoding
- 4096 memory locations per module
- 128 KiB storage per module
- Memory-mapped address decoding
- Active-low read, write, and reset controls
- Latched read operations
- High-impedance outputs when inactive
- Self-checking testbench
- Automatic error and timeout detection
- VCD waveform generation

## Project Structure

```text
sv-memory-system/
├── src/
│   ├── InstructionMemory.sv
│   ├── MainMemory.sv
│   ├── TestMem.sv
│   └── top.sv
├── images/
│   └── vivado_output.png
├── .gitignore
└── README.md
```

## System Architecture

```mermaid
flowchart TD
    TB["Testbench / Execution Controller"]
    IM["Instruction Memory - 4096 × 256 bits"]
    MM["Main Memory - 4096 × 256 bits"]

    TB -->|"Address and Control"| IM
    TB -->|"Address and Control"| MM

    IM -->|"InstructDataOut - 256 bits"| TB
    MM -->|"MemDataOut - 256 bits"| TB
    TB -->|"TestDataOut - 256 bits"| MM
```

| Module | Description |
|--------|-------------|
| `InstructionMemory` | Stores and retrieves predefined instructions |
| `MainMemory` | Supports data read and write operations |
| `TestMem` | Generates memory transactions and verifies results |
| `top` | Integrates all modules and generates waveforms |

## Memory Architecture

Each memory module contains 4096 words of 256 bits.

```systemverilog
logic [255:0] mem [0:4095];
```

| Specification | Value |
|---------------|-------|
| Data Width | 256 bits |
| Address Width | 16 bits |
| Instruction Width | 32 bits |
| Memory Depth | 4096 words per module |
| Storage per Module | 128 KiB |
| Combined Logical Storage | 256 KiB |
| Reset | Active-Low |

## Memory Map

The upper four address bits select the hardware module.
The lower twelve bits select an internal memory location.

```text
 15           12 11                        0
+---------------+---------------------------+
| Module Select |       Local Address       |
+---------------+---------------------------+
      4 bits              12 bits
```

| Address Range | Component |
|---------------|-----------|
| `0x0000–0x0FFF` | Main Memory |
| `0x1000–0x1FFF` | Instruction Memory |
| `0x2000–0x2FFF` | Reserved for Matrix ALU |
| `0x3000–0x3FFF` | Reserved for Integer ALU |
| `0x4000–0x4FFF` | Reserved for Internal Registers |
| `0x5000–0x5FFF` | Reserved for Execution Engine |

## Instruction Memory

Ten predefined 32-bit instructions are loaded during
reset. Each instruction occupies the lower 32 bits of
a 256-bit memory word, with the remaining bits set to zero.

| Address | Instruction |
|---------|-------------|
| `0x1000` | `0x01020001` |
| `0x1001` | `0x10800809` |
| `0x1002` | `0x02030300` |
| `0x1003` | `0x030401FF` |
| `0x1004` | `0x04050380` |
| `0x1005` | `0x00060403` |
| `0x1006` | `0x120A0001` |
| `0x1007` | `0x110A0181` |
| `0x1008` | `0x130B0A81` |
| `0x1009` | `0xFFFFFFFF` |

## Memory Operations

Read operations capture the selected memory word on
the falling edge of `nRead`. The captured data remains
stable until the read operation ends, even if the
address changes.

Write operations occur on the falling edge of `nWrite`
when main memory is selected.

Inactive data outputs are placed in a high-impedance
state (`Z`).

## Testbench and Verification

The testbench implements reusable tasks for memory
access and automatic result checking.

| Task | Purpose |
|------|---------|
| `do_reset()` | Initializes the memory system |
| `read_instrmem()` | Reads instruction memory |
| `read_mainmem()` | Reads main memory |
| `write_mainmem()` | Writes data into main memory |
| `check()` | Compares actual and expected values |

The verification sequence checks:

- All ten predefined instruction values
- Main memory initialization
- Instruction-to-memory data transfers
- Arithmetic result storage and read-back
- Independence of instruction and main memory
- Simulation timeout detection

The simulation terminates with `$fatal` if a data
comparison fails or the timeout is reached.

## Expected Results

The first instruction is copied into main memory
location 0. The testbench then adds the second
instruction and stores the result in location 1.

```text
  0x01020001
+ 0x10800809
------------
  0x1182080A
```

| Main Memory Address | Expected Value |
|---------------------|----------------|
| `0x0000` | `0x01020001` |
| `0x0001` | `0x1182080A` |
| `0x0002` | `0xDEADBEEF` |

The value `0xDEADBEEF` is used to exercise independent
memory addressing.

## Simulation Results

### Vivado Output

![Vivado Output](images/vivado_output.png)

### GTKWave Output

![GTKWave Output](images/gtk_output.png)

The waveforms show:

- instruction memory reads from addresses `0x1000` through `0x1009`
- main memory accesses at `0x0000`, `0x0001`, and `0x0002`
- active-low `nRead` and `nWrite` behavior
- correct data movement between instruction memory and main memory

The GTKWave result also confirms the address transitions and data activity during the self-checking testbench sequence.

## Build and Run

### Install Dependencies

For Ubuntu or Debian-based Linux distributions:

```bash
sudo apt update
sudo apt install -y iverilog gtkwave
```

### Compile

Run from the project root:

```bash
mkdir -p build

iverilog -g2012 -Wall \
    -s top \
    -o build/memory_simulation \
    src/*.sv
```

### Run Simulation

```bash
vvp build/memory_simulation
```

### View Waveforms

```bash
gtkwave dump.vcd
```

### Clean Generated Files

```bash
rm -rf build/
rm -f dump.vcd
```

## Current Limitations

- Instruction decoding and execution are not implemented.
- Arithmetic is performed by the testbench.
- Memory read and write operations use control signal edges.
- FPGA synthesis and timing analysis have not been performed.

## Acknowledgments

Originally developed as part of EE 4321 at Texas State
University. Course-provided interfaces, instruction values,
and top-level architecture are credited to the instructor,
Professor Mark W. Welker.


## Author

**Samrakshan Rijal**

Electrical and Computer Engineering | Texas State University

[GitHub](https://github.com/therijalsam)