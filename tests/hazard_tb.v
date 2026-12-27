`timescale 1ns/1ps

// Drive the four instruction slots directly. Each row is independent.
module hazard_tb;
    localparam [31:0] NOP   = 32'h00000000,
                      ADDIU = 32'h24010007, // addiu $1, $0, 7
                      LUI   = 32'h3c010001, // lui   $1, 1
                      LW    = 32'h8c010000, // lw    $1, 0($0)
                      ADDU  = 32'h00231021, // addu  $2, $1, $3
                      BEQ   = 32'h10200001, // beq   $1, $0, +1
                      SW    = 32'hac010000, // sw    $1, 0($0)
                      MFLO  = 32'h00001012; // mflo  $2

    reg [31:0] d, e, m, w;
    reg start, busy;
    wire stall, store_data;
    wire [2:0] rs_d, rs_e;
    integer checked = 0;

    HZD dut (
        .Instr_D(d), .Instr_E(e), .Instr_M(m), .Instr_W(w),
        .Start(start), .Busy(busy), .Stall(stall),
        .RS_D_Sel(rs_d), .RS_E_Sel(rs_e), .RT_M_Sel(store_data)
    );

    task check;
        input [31:0] decode, execute, memory, writeback;
        input [1:0] mdu; // {Start, Busy}
        input expected_stall;
        input [2:0] expected_d, expected_e;
        input expected_store;
        begin
            {d, e, m, w, start, busy} = {decode, execute, memory, writeback, mdu};
            #1;
            checked = checked + 1;
            if ({stall, rs_d, rs_e, store_data} !==
                {expected_stall, expected_d, expected_e, expected_store}) begin
                $display("FAIL case %0d: stall=%b rs_d=%d rs_e=%d store=%b",
                         checked, stall, rs_d, rs_e, store_data);
                $finish_and_return(1);
            end
        end
    endtask

    initial begin
        //    ID     EX     MEM    WB     MDU   hold  D  E  store
        check(NOP,   NOP,   NOP,   NOP,   2'b00, 0,   0, 0, 0);
        check(BEQ,   LUI,   NOP,   NOP,   2'b00, 0,   1, 0, 0);
        check(BEQ,   ADDIU, NOP,   NOP,   2'b00, 1,   0, 0, 0);
        check(BEQ,   NOP,   ADDIU, NOP,   2'b00, 0,   3, 0, 0);
        check(BEQ,   LW,    NOP,   NOP,   2'b00, 1,   0, 0, 0);
        check(BEQ,   NOP,   LW,    NOP,   2'b00, 1,   0, 0, 0);
        check(BEQ,   NOP,   NOP,   LW,    2'b00, 0,   6, 0, 0);
        check(ADDU,  LW,    NOP,   NOP,   2'b00, 1,   0, 0, 0);
        check(NOP,   ADDU,  NOP,   LW,    2'b00, 0,   0, 4, 0);
        check(NOP,   ADDU,  ADDIU, LW,    2'b00, 0,   0, 1, 0);
        check(SW,    LW,    NOP,   NOP,   2'b00, 0,   0, 0, 0);
        check(NOP,   SW,    LW,    NOP,   2'b00, 0,   0, 0, 1);
        check(MFLO,  NOP,   NOP,   NOP,   2'b10, 1,   0, 0, 0);
        check(MFLO,  NOP,   NOP,   NOP,   2'b01, 1,   0, 0, 0);
        check(MFLO,  NOP,   NOP,   NOP,   2'b00, 0,   0, 0, 0);
        $display("PASS: %0d hazard checks", checked);
        $finish;
    end
endmodule
