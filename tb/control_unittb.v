`timescale 1ns / 1ps

module tb_control_unit;

    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg  [6:0] funct7;

    wire       RegWriteD;
    wire [1:0] ResultSrcD;
    wire       MemWriteD;
    wire       JumpD;
    wire       BranchD;
    wire [3:0] ALUControlD;
    wire       ALUSrcD;
    wire [2:0] ImmSrcD;
    wire       IsMulDivD;

    control_unit dut (
        .opcode      (opcode),
        .funct3      (funct3),
        .funct7      (funct7),
        .RegWriteD   (RegWriteD),
        .ResultSrcD  (ResultSrcD),
        .MemWriteD   (MemWriteD),
        .JumpD       (JumpD),
        .BranchD     (BranchD),
        .ALUControlD (ALUControlD),
        .ALUSrcD     (ALUSrcD),
        .ImmSrcD     (ImmSrcD),
        .IsMulDivD   (IsMulDivD)
    );

    initial begin
        // Case1: R-type ADD (RegWrite=1, ALUControl=0000, IsMulDiv=0)
        opcode = 7'b0110011; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        // Case2: R-type SUB (RegWrite=1, ALUControl=0001)
        opcode = 7'b0110011; funct3 = 3'b000; funct7 = 7'b0100000;
        #10;

        // Case3: R-type SLL (ALUControl=0111)
        opcode = 7'b0110011; funct3 = 3'b001; funct7 = 7'b0000000;
        #10;

        // Case4: R-type SLT (ALUControl=0101)
        opcode = 7'b0110011; funct3 = 3'b010; funct7 = 7'b0000000;
        #10;

        // Case5: R-type SLTU (ALUControl=0110)
        opcode = 7'b0110011; funct3 = 3'b011; funct7 = 7'b0000000;
        #10;

        // Case6: R-type XOR (ALUControl=0100)
        opcode = 7'b0110011; funct3 = 3'b100; funct7 = 7'b0000000;
        #10;

        // Case7: R-type SRL (ALUControl=1000)
        opcode = 7'b0110011; funct3 = 3'b101; funct7 = 7'b0000000;
        #10;

        // Case8: R-type SRA (ALUControl=1001)
        opcode = 7'b0110011; funct3 = 3'b101; funct7 = 7'b0100000;
        #10;

        // Case9: R-type OR (ALUControl=0011)
        opcode = 7'b0110011; funct3 = 3'b110; funct7 = 7'b0000000;
        #10;

        // Case10: R-type AND (ALUControl=0010)
        opcode = 7'b0110011; funct3 = 3'b111; funct7 = 7'b0000000;
        #10;

        // Case11: RV32M MUL (RegWrite=1, IsMulDiv=1)
        opcode = 7'b0110011; funct3 = 3'b000; funct7 = 7'b0000001;
        #10;

        // Case12: RV32M DIV (RegWrite=1, IsMulDiv=1)
        opcode = 7'b0110011; funct3 = 3'b100; funct7 = 7'b0000001;
        #10;

        // Case13: I-type ADDI (RegWrite=1, ALUSrc=1, ImmSrc=000, ALUControl=0000)
        opcode = 7'b0010011; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        // Case14: I-type ADDI with funct7[5]=1 (must stay ADD=0000, NOT SUB)
        opcode = 7'b0010011; funct3 = 3'b000; funct7 = 7'b0100000;
        #10;

        // Case15: I-type SRLI (ALUControl=1000)
        opcode = 7'b0010011; funct3 = 3'b101; funct7 = 7'b0000000;
        #10;

        // Case16: I-type SRAI (ALUControl=1001)
        opcode = 7'b0010011; funct3 = 3'b101; funct7 = 7'b0100000;
        #10;

        // Case17: LOAD (RegWrite=1, ResultSrc=01, ALUSrc=1, ImmSrc=000, ALUControl=0000)
        opcode = 7'b0000011; funct3 = 3'b010; funct7 = 7'b0000000;
        #10;

        // Case18: STORE (MemWrite=1, ALUSrc=1, ImmSrc=001, ALUControl=0000)
        opcode = 7'b0100011; funct3 = 3'b010; funct7 = 7'b0000000;
        #10;

        // Case19: BRANCH BEQ (Branch=1, ImmSrc=010, ALUControl=0001 SUB)
        opcode = 7'b1100011; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        // Case20: BRANCH BLT (Branch=1, ImmSrc=010, ALUControl=0001 SUB)
        opcode = 7'b1100011; funct3 = 3'b100; funct7 = 7'b0000000;
        #10;

        // Case21: JAL (RegWrite=1, ResultSrc=10, Jump=1, ImmSrc=100, ALUControl=0000)
        opcode = 7'b1101111; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        // Case22: JALR (RegWrite=1, ResultSrc=10, Jump=1, ALUSrc=1, ImmSrc=000, ALUControl=0000)
        opcode = 7'b1100111; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        // Case23: LUI (RegWrite=1, ALUSrc=1, ImmSrc=011, ALUControl=0000)
        opcode = 7'b0110111; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        // Case24: AUIPC (RegWrite=1, ALUSrc=1, ImmSrc=011, ALUControl=0000)
        opcode = 7'b0010111; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        // Case25: Default / Unknown opcode (all outputs 0)
        opcode = 7'b1111111; funct3 = 3'b000; funct7 = 7'b0000000;
        #10;

        $finish;
    end

endmodule



