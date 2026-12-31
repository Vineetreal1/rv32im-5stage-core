`timescale 1ns / 1ps

module control_unit(
    input wire [6:0] opcode,
    input wire [2:0] funct3,
    input wire [6:0] funct7,

    output reg RegWriteD,
    output reg [1:0] ResultSrcD,
    output reg MemWriteD,
    output reg JumpD,
    output reg BranchD,
    output reg [3:0] ALUControlD,
    output reg ALUSrcD,
    output reg [2:0] ImmSrcD,
    output reg IsMulDivD
);

    // opcodes
    localparam RTYPE=7'b0110011;
    localparam ITYPE=7'b0010011;
    localparam LOAD=7'b0000011;
    localparam STORE=7'b0100011;
    localparam BRANCH=7'b1100011;
    localparam JAL=7'b1101111;
    localparam JALR=7'b1100111;
    localparam LUI=7'b0110111;
    localparam AUIPC=7'b0010111;

    // resultsrcD end of WB
    localparam RES_ALU=2'b00;
    localparam RES_MEM=2'b01;
    localparam RES_PC4=2'b10;

    // Immediate type
    localparam I=3'b000;
    localparam S=3'b001;
    localparam B=3'b010;
    localparam U=3'b011;
    localparam J=3'b100;

    // ALUOp
    localparam ALUOP_ADD=2'b00;
    localparam ALUOP_BRANCH=2'b01;
    localparam ALUOP_FUNCT=2'b10;
    
    // ALU control from alu unit
    localparam ADD=4'b0000;
    localparam SUB=4'b0001;
    localparam AND=4'b0010;
    localparam OR=4'b0011;
    localparam XOR=4'b0100;
    localparam SLT=4'b0101;
    localparam SLTU=4'b0110;
    localparam SLL=4'b0111;
    localparam SRL=4'b1000;
    localparam SRA=4'b1001;

    reg [1:0] ALUOp; // internal helper
    
    
    //opcode decode
    always @(*) begin
        RegWriteD=1'b0;
        ResultSrcD=2'b00;
        MemWriteD=1'b0;
        JumpD=1'b0;
        BranchD=1'b0;
        ALUSrcD=1'b0;
        ImmSrcD=3'b000;
        IsMulDivD=1'b0;
        ALUOp=2'b00;

        case(opcode)
            RTYPE: begin
                RegWriteD=1'b1;
                ALUOp=ALUOP_FUNCT;
                IsMulDivD=(funct7==7'b0000001);
            end
            
            ITYPE: begin
                RegWriteD=1'b1;
                ALUSrcD=1'b1;
                ImmSrcD=I;
                ALUOp=ALUOP_FUNCT;
            end
                    
            LOAD: begin
                RegWriteD=1'b1;
                ResultSrcD=RES_MEM;
                ALUSrcD=1'b1;
                ImmSrcD=I;
                ALUOp=ALUOP_ADD;
            end

            STORE: begin
                MemWriteD=1'b1;
                ALUSrcD=1'b1;
                ImmSrcD=S;
                ALUOp=ALUOP_ADD;
            end

            BRANCH: begin
                BranchD=1'b1;
                ImmSrcD=B;
                ALUOp=ALUOP_BRANCH;
            end

            JAL: begin
                RegWriteD=1'b1;
                ResultSrcD=RES_PC4;
                JumpD=1'b1;
                ImmSrcD=J;
            end

            JALR: begin
                RegWriteD=1'b1;
                ResultSrcD=RES_PC4;
                JumpD=1'b1;
                ALUSrcD=1'b1;
                ImmSrcD=I;
                ALUOp=ALUOP_ADD;
            end

            LUI: begin
                RegWriteD=1'b1;
                ALUSrcD=1'b1;
                ImmSrcD=U;
                ALUOp=ALUOP_ADD;
            end

            AUIPC: begin
                RegWriteD=1'b1;
                ALUSrcD=1'b1;
                ImmSrcD=U;
                ALUOp=ALUOP_ADD;
            end

            default: ;   //NOP
        endcase
        end
        
        
     // ALU decode
     
     always @(*) begin
        case(ALUOp)
            ALUOP_ADD: ALUControlD=ADD;
            ALUOP_BRANCH: ALUControlD=SUB;

            ALUOP_FUNCT: begin
                case(funct3)
                    3'b000: ALUControlD =(opcode[5]&&funct7[5]) ? SUB:ADD; //SUB only when opcode[5]&&funct7[5]
                    3'b001: ALUControlD=SLL;
                    3'b010: ALUControlD=SLT;
                    3'b011: ALUControlD=SLTU;
                    3'b100: ALUControlD=XOR;
                    3'b101: ALUControlD=funct7[5] ?SRA:SRL;  
                    3'b110: ALUControlD=OR;
                    3'b111: ALUControlD=AND;
                    default: ALUControlD=ADD;
                endcase
            end

            default: ALUControlD=ADD;
        endcase
    end   
    

endmodule
