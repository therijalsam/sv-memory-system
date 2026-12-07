// ============================================================
// InstructionMemory.sv
// Stores preset instructions in the address range 0x1000–0x1FFF
// 256-bit wide data bus, 4096 locations (bits [11:0] used internally)
// nRead = 0: drive Dataout while address is valid, until nRead goes high
// nReset = 0: load instruction parameters into memory
// ============================================================

module InstructionMemory(Clk, Dataout, address, nRead, nReset);

    input  logic         nRead, nReset, Clk;
    input  logic [15:0]  address;
    output logic [255:0] Dataout;

    // ----------------------------------------------------------------
    // Instruction values loaded during reset
    // Each 32-bit instruction occupies the least significant bits of a memory word
    // ----------------------------------------------------------------
    parameter Instruct1  = 32'h01_02_00_01; // Add mem[8] + mem[9] -> tmp reg1
    parameter Instruct2  = 32'h10_80_08_09; // Subtract matrix from step-1 result
    parameter Instruct3  = 32'h02_03_03_00; // Transpose result of step 1
    parameter Instruct4  = 32'h03_04_01_ff; // Scale step-3 result by step-2 result
    parameter Instruct5  = 32'h04_05_03_80; // Multiply step-4 result by step-3 result
    parameter Instruct6  = 32'h00_06_04_03; // Multiply mem[0] * mem[1] -> mem[0A]
    parameter Instruct7  = 32'h12_0A_00_01; // Subtract mem[01] from mem[0A] -> register
    parameter Instruct8  = 32'h11_0A_01_81; // Divide mem[0A] by step-8 register -> mem[B]
    parameter Instruct9  = 32'h13_0B_0A_81; // STOP
    parameter Instruct10 = 32'hff_ff_ff_ff; // STOP sentinel

    // ----------------------------------------------------------------
    // Storage for 4096 instruction words
    // ----------------------------------------------------------------
    logic [255:0] mem [0:4095];

    // Address decode: this module responds only when address[15:12] == 4'h1
    logic cs; // chip select
    assign cs = (address[15:12] == 4'h1);

    // Local word address within this module
    logic [11:0] local_addr;
    assign local_addr = address[11:0];

    // ----------------------------------------------------------------
    // Initialize the instruction memory when reset is asserted
    // ----------------------------------------------------------------
    always_ff @(negedge nReset) begin
        // Zero all memory first
        for (int i = 0; i < 4096; i++)
            mem[i] <= 256'h0;

        // Reset read-side latches to a known state.
        data_latch <= 256'h0;
        cs_latched <= 1'b0;

        // Load the 10 instructions into the first 10 locations
        // Instructions are placed in the low 32 bits of each 256-bit word
        mem[0]  <= {{224{1'b0}}, Instruct1};
        mem[1]  <= {{224{1'b0}}, Instruct2};
        mem[2]  <= {{224{1'b0}}, Instruct3};
        mem[3]  <= {{224{1'b0}}, Instruct4};
        mem[4]  <= {{224{1'b0}}, Instruct5};
        mem[5]  <= {{224{1'b0}}, Instruct6};
        mem[6]  <= {{224{1'b0}}, Instruct7};
        mem[7]  <= {{224{1'b0}}, Instruct8};
        mem[8]  <= {{224{1'b0}}, Instruct9};
        mem[9]  <= {{224{1'b0}}, Instruct10};
    end

    // ----------------------------------------------------------------
    // Capture the selected instruction when a read begins.
    // Keep the captured value stable throughout the read,
    // even if the address changes before the read ends.
    // ----------------------------------------------------------------
    logic [255:0] data_latch;
    logic         cs_latched;

    always_ff @(negedge nRead) begin
        if (nReset) begin
            cs_latched <= cs;
            if (cs)
                data_latch <= mem[local_addr];
        end
    end

    always_comb begin
        if (!nRead && cs_latched)
            Dataout = data_latch;
        else
            Dataout = 256'hZ;
    end

endmodule
