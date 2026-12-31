`timescale 1ns / 1ps

module tb_alu;

    reg [31:0] SrcAE; //connect signals
    reg [31:0] SrcBE;
    reg [3:0] ALUControlE;
    wire [31:0] ALUResultE;
    wire ZeroE;
    wire LessE;
    wire LessUE;

    
    alu uut(  //instantiate the module
        .SrcAE(SrcAE),
        .SrcBE(SrcBE),
        .ALUControlE(ALUControlE),
        .ALUResultE(ALUResultE),
        .ZeroE(ZeroE),
        .LessE(LessE),
        .LessUE(LessUE)
    );

    
initial begin
        // Case1:ADD
        SrcAE=32'd15; SrcBE=32'd10;
        ALUControlE=4'b0000;
        #10;

        // Case2: ADD overflow wraparound
        SrcAE = 32'h7FFF_FFFF; SrcBE = 32'd1;
        ALUControlE = 4'b0000; // ALUResultE = 0x8000_0000
        #10;

        // Case3: SUB & ZeroE check
        SrcAE = 32'd20; SrcBE = 32'd20;
        ALUControlE = 4'b0001; // ALUResultE = 0, ZeroE = 1
        #10;

        // Case4: SUB negative result
        SrcAE = 32'd5; SrcBE = 32'd10;
        ALUControlE = 4'b0001; // ALUResultE = 0xFFFF_FFFB (-5)
        #10;

        // Case5: AND
        SrcAE = 32'hAAAA_5555; SrcBE = 32'h0F0F_F0F0;
        ALUControlE = 4'b0010; // ALUResultE = 0x0A0A_5050
        #10;

        // Case6: OR
        SrcAE = 32'hAAAA_5555; SrcBE = 32'h0F0F_F0F0;
        ALUControlE = 4'b0011; // ALUResultE = 0xAFAF_F5F5
        #10;

        // Case7: XOR
        SrcAE = 32'hAAAA_5555; SrcBE = 32'hFFFF_FFFF;
        ALUControlE = 4'b0100; // ALUResultE = 0x5555_AAAA
        #10;

        // Case8: Signed vs Unsigned (-5 vs 3)
        SrcAE = -32'sd5; SrcBE = 32'd3;
        ALUControlE = 4'b0101; // SLT = 1, LessE = 1, LessUE = 0
        #10;
        ALUControlE = 4'b0110; // SLTU = 0, LessE = 1, LessUE = 0
        #10;

        // Case9: Signed vs Unsigned equal values
        SrcAE = 32'd7; SrcBE = 32'd7;
        ALUControlE = 4'b0101; // SLT = 0, LessE = 0, LessUE = 0
        #10;
        ALUControlE = 4'b0110; // SLTU = 0, LessE = 0, LessUE = 0
        #10;

        // Case10: SLL (normal & shift > 31 masking)
        SrcAE = 32'h0000_0001; SrcBE = 32'd4;
        ALUControlE = 4'b0111; // ALUResultE = 0x0000_0010
        #10;
        SrcAE = 32'h0000_0003; SrcBE = 32'd33;
        ALUControlE = 4'b0111; // shamt = 33[4:0] = 1 -> 0x0000_0006
        #10;

        // Case11: SRL (logical right shift, zero-fill)
        SrcAE = 32'h8000_0000; SrcBE = 32'd4;
        ALUControlE = 4'b1000; // ALUResultE = 0x0800_0000
        #10;
        SrcAE = 32'hF000_0000; SrcBE = 32'd36;
        ALUControlE = 4'b1000; // shamt = 36[4:0] = 4 -> 0x0F00_0000
        #10;

        // Case12: SRA (arithmetic right shift, sign-fill)
        SrcAE = 32'h8000_0000; SrcBE = 32'd4;
        ALUControlE = 4'b1001; // ALUResultE = 0xF800_0000
        #10;
        SrcAE = 32'h7000_0000; SrcBE = 32'd4;
        ALUControlE = 4'b1001; // ALUResultE = 0x0700_0000
        #10;
        SrcAE = -32'sd5; SrcBE = 32'd1;
        ALUControlE = 4'b1001; // ALUResultE = 0xFFFF_FFFD (-3)
        #10;

        // Case13: Default / unused ALUControlE
        SrcAE = 32'h1234_5678; SrcBE = 32'h9ABC_DEF0;
        ALUControlE = 4'b1111; // ALUResultE = 0, ZeroE = 1
        #10;

        $finish;
    end

endmodule
