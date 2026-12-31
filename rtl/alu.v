`timescale 1ns / 1ps


module alu(
    input  wire [31:0] SrcAE,
    input  wire [31:0] SrcBE,
    input  wire [3:0] ALUControlE,
    output reg  [31:0] ALUResultE,
    output wire ZeroE,
    output wire LessE,
    output wire LessUE
);

    
    localparam ADD =4'b0000;   //Naming the operations we are going to perform
    localparam SUB=4'b0001;
    localparam AND=4'b0010;
    localparam OR=4'b0011;
    localparam XOR=4'b0100;
    localparam SLT=4'b0101;
    localparam SLTU=4'b0110;
    localparam SLL=4'b0111;
    localparam SRL=4'b1000;
    localparam SRA=4'b1001;

    always @(*) begin
        case(ALUControlE)
            ADD: ALUResultE = SrcAE+SrcBE; // addition
            SUB: ALUResultE = SrcAE-SrcBE; // subtraction
            AND: ALUResultE = SrcAE&SrcBE; // bitwise AND
            OR: ALUResultE = SrcAE|SrcBE; // bitwise OR
            XOR: ALUResultE = SrcAE^SrcBE; // bitwise XOR
            SLT: ALUResultE = ($signed(SrcAE)<$signed(SrcBE))? 32'd1:32'd0; //signed less than
            SLTU: ALUResultE = (SrcAE<SrcBE)? 32'd1:32'd0; //unsigned less than
            SLL: ALUResultE = (SrcAE<<SrcBE[4:0]); // logical left shift 
            SRL: ALUResultE = (SrcAE>>SrcBE[4:0]); // logical right shift 
            SRA: ALUResultE = ($signed(SrcAE)>>>SrcBE[4:0]); // arithmetic right shift
            default:  ALUResultE = 32'd0;
        endcase
    end

    // Branch flags
    assign ZeroE =(ALUResultE==32'd0); //zero flag for BE,BNE
    assign LessE=($signed(SrcAE)< $signed(SrcBE)); //less than flag for BLT and BGE
    assign LessUE=(SrcAE<SrcBE); //less than flag for BGEU and BLTU

endmodule

    
    

