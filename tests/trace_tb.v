`timescale 1ns/1ps

// Diagnostic only. Print the first nonzero register write after reset.
module trace_tb;
    reg clk = 0;
    reg resetn = 0;
    reg [31:0] instr = 0;
    wire fetch;
    wire [31:0] pc, wb_pc, wb_data;
    wire [3:0] wb_wen;
    wire [4:0] wb_reg;

    mycpu_top dut (
        .clk(clk), .resetn(resetn), .ext_int(6'b0),
        .inst_sram_en(fetch), .inst_sram_addr(pc), .inst_sram_rdata(instr),
        .data_sram_rdata(32'b0),
        .debug_wb_pc(wb_pc), .debug_wb_rf_wen(wb_wen),
        .debug_wb_rf_wnum(wb_reg), .debug_wb_rf_wdata(wb_data)
    );

    always #5 clk = ~clk;
    always @(posedge clk) if (fetch)
        instr <= pc == 32'hbfc00000 ? 32'h24010007 : 0; // addiu $1, $0, 7

    initial begin
        repeat (3) @(negedge clk);
        resetn <= 1;
        repeat (12) begin
            @(negedge clk);
            if (wb_wen && wb_reg != 0) begin
                $display("First write: pc=%h reg=%0d data=%h", wb_pc, wb_reg, wb_data);
                if ({wb_pc, wb_wen, wb_reg, wb_data} !== {32'hbfc00000, 4'hf, 5'd1, 32'd7})
                    $finish_and_return(1);
                $finish;
            end
        end
        $display("No write observed");
        $finish_and_return(1);
    end
endmodule
