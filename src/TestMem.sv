// ============================================================
// TestMem.sv
//
// Testbench driver that generates memory operations and checks results for the
// top-level simulation.
// ============================================================

module TestMem (
    output logic         Clk,
    output logic         nRead,
    output logic         nWrite,
    output logic         nReset,
    output logic [15:0]  address,
    output logic [255:0] TestDataOut,
    input  logic [255:0] InstructDataOut,
    input  logic [255:0] MemDataOut
);

    initial Clk = 1'b0;
    always #5 Clk = ~Clk;

    task automatic do_reset();
        nReset      = 1'b0;
        nRead       = 1'b1;
        nWrite      = 1'b1;
        address     = 16'h0000;
        TestDataOut = 256'hZ;
        repeat (2) @(posedge Clk);
        #1;
        nReset = 1'b1;
        repeat (2) @(posedge Clk);
        #1;
    endtask

    task automatic read_instrmem(
        input  logic [11:0]  laddr,
        output logic [255:0] out_reg
    );
        address = {4'h1, laddr};
        nRead   = 1'b0;
        nWrite  = 1'b1;
        @(posedge Clk);
        #1;
        out_reg = InstructDataOut;
        nRead   = 1'b1;
        address = 16'h0000;
        @(posedge Clk);
        #1;
    endtask

    task automatic write_mainmem(
        input logic [11:0]   laddr,
        input logic [255:0]  wdata
    );
        address     = {4'h0, laddr};
        TestDataOut = wdata;
        nRead       = 1'b1;
        nWrite      = 1'b0;
        @(posedge Clk);
        #1;
        nWrite      = 1'b1;
        TestDataOut = 256'hZ;
        address     = 16'h0000;
        @(posedge Clk);
        #1;
    endtask

    task automatic read_mainmem(
        input  logic [11:0]  laddr,
        output logic [255:0] out_reg
    );
        address = {4'h0, laddr};
        nRead   = 1'b0;
        nWrite  = 1'b1;
        @(posedge Clk);
        #1;
        out_reg = MemDataOut;
        nRead   = 1'b1;
        address = 16'h0000;
        @(posedge Clk);
        #1;
    endtask

    task automatic check(
        input logic [255:0] got,
        input logic [255:0] expected
    );
        if (got !== expected)
            $fatal(1, "FAIL got=0x%064h expected=0x%064h", got, expected);
    endtask

    initial begin
        logic [255:0] tmp;
        logic [255:0] first_instruction;
        logic [255:0] second_instruction;
        logic [255:0] mem_word0;
        logic [255:0] add_result;

        do_reset();

        // Confirm that reset loads all ten expected instruction words.
        read_instrmem(12'h000, tmp);
        check(tmp, {{224{1'b0}}, 32'h01_02_00_01});
        read_instrmem(12'h001, tmp);
        check(tmp, {{224{1'b0}}, 32'h10_80_08_09});
        read_instrmem(12'h002, tmp);
        check(tmp, {{224{1'b0}}, 32'h02_03_03_00});
        read_instrmem(12'h003, tmp);
        check(tmp, {{224{1'b0}}, 32'h03_04_01_ff});
        read_instrmem(12'h004, tmp);
        check(tmp, {{224{1'b0}}, 32'h04_05_03_80});
        read_instrmem(12'h005, tmp);
        check(tmp, {{224{1'b0}}, 32'h00_06_04_03});
        read_instrmem(12'h006, tmp);
        check(tmp, {{224{1'b0}}, 32'h12_0A_00_01});
        read_instrmem(12'h007, tmp);
        check(tmp, {{224{1'b0}}, 32'h11_0A_01_81});
        read_instrmem(12'h008, tmp);
        check(tmp, {{224{1'b0}}, 32'h13_0B_0A_81});
        read_instrmem(12'h009, tmp);
        check(tmp, {{224{1'b0}}, 32'hff_ff_ff_ff});

        // Exercise the specified data transfer and arithmetic sequence:
        // 1. Copy instruction zero into main memory word zero.
        // 2. Add instruction one to that word and save the sum in word one.
        read_mainmem(12'h000, mem_word0);
        check(mem_word0, 256'h0);

        read_instrmem(12'h000, first_instruction);
        write_mainmem(12'h000, first_instruction);
        read_mainmem(12'h000, mem_word0);
        check(mem_word0, {{224{1'b0}}, 32'h01_02_00_01});

        read_instrmem(12'h001, second_instruction);
        add_result = mem_word0 + second_instruction;
        write_mainmem(12'h001, add_result);
        read_mainmem(12'h001, tmp);
        check(tmp, add_result);

        // Check that other memory locations remain independent.
        read_mainmem(12'h000, mem_word0);
        check(mem_word0, {{224{1'b0}}, 32'h01_02_00_01});

        write_mainmem(12'h002, 256'hDEAD_BEEF);
        read_instrmem(12'h002, tmp);
        check(tmp, {{224{1'b0}}, 32'h02_03_03_00});

        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "Simulation timed out.");
    end

endmodule
