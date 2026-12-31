`timescale 1ns / 1ps

module dmem_tb;
    reg clk;
    reg MemWriteM;
    reg [2:0] funct3M;
    reg [31:0] ALUResultM;
    reg [31:0] WriteDataM;
    wire [31:0] ReadDataM;

    dmem #(
        .DEPTH(256),
        .ADDR_BITS(8)
    ) dut (
        .clk(clk),
        .MemWriteM(MemWriteM),
        .funct3M(funct3M),
        .ALUResultM(ALUResultM),
        .WriteDataM(WriteDataM),
        .ReadDataM(ReadDataM)
    );

    initial begin
        clk=0;
        forever #5 clk=~clk;
    end

    initial begin
        $monitor("t=%0t we=%b f3=%b addr=%h wdata=%h rdata=%h", $time, MemWriteM, funct3M, ALUResultM, WriteDataM, ReadDataM);
        MemWriteM=0;
        funct3M=3'b010;
        ALUResultM=32'h0;
        WriteDataM=32'h0;
        #10;

        // SW write and LW read
        MemWriteM=1;
        funct3M=3'b010;
        ALUResultM=32'h00000004;
        WriteDataM=32'h1234abcd;
        #10;

        MemWriteM=0;
        #10;

        // LB and LBU on all 4 byte offsets
        funct3M=3'b000;
        ALUResultM=32'h00000004; // cd (neg)
        #10;
        ALUResultM=32'h00000005; // ab (neg)
        #10;
        ALUResultM=32'h00000006; // 34 (pos)
        #10;
        ALUResultM=32'h00000007; // 12 (pos)
        #10;

        funct3M=3'b100;
        ALUResultM=32'h00000004;
        #10;
        ALUResultM=32'h00000005;
        #10;

        // LH and LHU on both halves
        funct3M=3'b001;
        ALUResultM=32'h00000004; // abcd (neg)
        #10;
        ALUResultM=32'h00000006; // 1234 (pos)
        #10;

        funct3M=3'b101;
        ALUResultM=32'h00000004;
        #10;
        ALUResultM=32'h00000006;
        #10;

        // SB overwrite byte 0 and byte 2 at addr 0x08
        MemWriteM=1;
        funct3M=3'b000;
        ALUResultM=32'h00000008;
        WriteDataM=32'h000000ff;
        #10;
        ALUResultM=32'h0000000a;
        WriteDataM=32'h00000055;
        #10;

        // SH overwrite upper half at addr 0x0c
        funct3M=3'b001;
        ALUResultM=32'h0000000e;
        WriteDataM=32'h00008001;
        #10;

        // read back both words with LW
        MemWriteM=0;
        funct3M=3'b010;
        ALUResultM=32'h00000008;
        #10;
        ALUResultM=32'h0000000c;
        #10;

        // write disabled check
        ALUResultM=32'h00000004;
        WriteDataM=32'hdeadbeef;
        #10;

        $finish;
    end
endmodule

