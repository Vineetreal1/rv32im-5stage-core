`timescale 1ns / 1ps

module branch_unit(
    input wire BranchE,
    input wire JumpE,
    input wire [2:0] funct3E,
    input wire ZeroE,
    input wire LessE,
    input wire LessUE,

    output wire PCSrcE
);

    reg branch_taken;

    always @(*) begin
        case(funct3E)
            3'b000: branch_taken=ZeroE; //BEQ
            3'b001: branch_taken= ~ZeroE; //BNE
            3'b100: branch_taken=LessE; //BLT
            3'b101: branch_taken= ~LessE; //BGE
            3'b110: branch_taken=LessUE; //BLTU
            3'b111: branch_taken= ~LessUE; //BGEU
            default: branch_taken=1'b0;
        endcase
    end

    assign PCSrcE=JumpE|(BranchE&branch_taken);

endmodule
