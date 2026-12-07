// ============================================================
// MainMemory.sv
// Read/write storage for addresses 0x0000–0x0FFF
// 256-bit wide data bus, 4096 locations (bits [11:0] used internally)
// nWrite = 0: DataIn is written into memory on the falling edge of nWrite
// nRead  = 0: DataOut is driven while nRead is low and address is correct
// nReset = 0: clear all memory to 0
// ============================================================

module MainMemory(Clk, DataOut, DataIn, address, nRead, nWrite, nReset);

    input  logic         nRead, nWrite, nReset, Clk;
    input  logic [15:0]  address;
    input  logic [255:0] DataIn;
    output logic [255:0] DataOut;

    // ----------------------------------------------------------------
    // Array containing 4096 words of 256 bits each
    // ----------------------------------------------------------------
    logic [255:0] mem [0:4095];

    // Address decode: this module responds only when address[15:12] == 4'h0
    logic cs;
    assign cs = (address[15:12] == 4'h0);

    // Local word address within this module
    logic [11:0] local_addr;
    assign local_addr = address[11:0];

    // ----------------------------------------------------------------
    // Clear memory when the active-low reset is asserted
    // ----------------------------------------------------------------
    always_ff @(negedge nReset) begin
        for (int i = 0; i < 4096; i++)
            mem[i] <= 256'h0;

        // Reset read-side latches to a known state.
        data_latch <= 256'h0;
        cs_latched <= 1'b0;
    end

    // ----------------------------------------------------------------
    // Store incoming data when a write starts and this memory is selected
    // ----------------------------------------------------------------
    always_ff @(negedge nWrite) begin
        if (cs && nReset)
            mem[local_addr] <= DataIn;
    end

    // ----------------------------------------------------------------
    // Capture a word when a read starts and this memory is selected.
    // Hold the captured word for the rest of the read cycle,
    // regardless of later address changes.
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
            DataOut = data_latch;
        else
            DataOut = 256'hZ;
    end

endmodule
