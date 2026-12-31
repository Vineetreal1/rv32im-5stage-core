`timescale 1ns / 1ps


module imm_gen(
    input wire [31:0] InstrD,
    input wire [2:0] ImmSrcD,
    output reg [31:0] ImmExtD
);

    localparam I=3'b000;     // name each instruction where immediate is used
    localparam S=3'b001;
    localparam B=3'b010;
    localparam U=3'b011;
    localparam J=3'b100;

    always @(*) begin
        case (ImmSrcD)
            I: ImmExtD={{20{InstrD[31]}},InstrD[31:20]}; // signed immediate [31:20]
            S: ImmExtD={{20{InstrD[31]}},InstrD[31:25],InstrD[11:7]}; //signed immediate {[31:25],[11:7]}
            B: ImmExtD={{19{InstrD[31]}},InstrD[31],InstrD[7],InstrD[30:25],InstrD[11:8],1'b0}; //13 bit signed immediate(lsb=0) 
            U: ImmExtD={InstrD[31:12],12'b0}; // 20 bit upper immediate{[31:12],12'b0}
            J: ImmExtD={{11{InstrD[31]}},InstrD[31],InstrD[19:12],InstrD[20],InstrD[30:21],1'b0}; // 21 bit signed jump offset(lsb=1'b0)
            default: ImmExtD=32'd0;
        endcase
    end

endmodule
