`timescale 1ns / 1ps

module imem #(
    parameter DEPTH=256,
    parameter ADDR_BITS=8,
    parameter HEX_FILE="program.hex"
)(
    input wire [31:0] PCF,
    output wire [31:0] InstrF
);
    reg [31:0] rom[0:DEPTH-1];
    integer i;

    // preload NOPs and then load compiled machine code 
    initial begin
        for(i=0;i<DEPTH;i=i+1) begin
            rom[i]=32'h0000_0013; // risc v nop
        end
        $readmemh(HEX_FILE,rom);
    end

    // asynchronous word aligned instruction read
    assign InstrF=rom[PCF[ADDR_BITS+1:2]];


endmodule
