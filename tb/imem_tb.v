`timescale 1ns / 1ps

module imem_tb;
    reg [31:0] PCF;
    wire [31:0] InstrF;
    integer k;

    imem #(
        .DEPTH(256),
        .ADDR_BITS(8),
        .HEX_FILE("imem_tb_program.hex")
    ) dut (
        .PCF(PCF),
        .InstrF(InstrF)
    );

    initial begin
        $monitor("t=%0t PCF=%h InstrF=%h", $time, PCF, InstrF);
        PCF=32'h0;
        #10;

        // read the 11 program instructions
        for(k=0;k<11;k=k+1) begin
            PCF=k*4;
            #10;
        end

        // unused addresses (should show NOP 00000013)
        PCF=32'h0000002c;
        #10;
        PCF=32'h00000100;
        #10;
        PCF=32'h000003fc;
        #10;

        // unaligned pc check (lower 2 bits ignored)
        PCF=32'h00000001;
        #10;
        PCF=32'h00000002;
        #10;
        PCF=32'h00000003;
        #10;

        // wrap around at depth*4
        PCF=32'h00000400;
        #10;
        PCF=32'h00000410;
        #10;

        $finish;
    end
endmodule


