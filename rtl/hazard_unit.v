`timescale 1ns / 1ps

module hazard_unit (
    input wire [4:0] Rs1D, //IF-ID
    input wire [4:0] Rs2D,   
    
    
    input wire [4:0] Rs1E, //ID-EX
    input wire [4:0] Rs2E,
    input wire [4:0] RdE,
    input wire [1:0] ResultSrcE,
    input wire PCSrcE,

    input wire [4:0] RdM, //EX-MEM
    input wire RegWriteM,

    input wire [4:0] RdW, //MEM-WB
    input wire RegWriteW,

    output reg [1:0] ForwardAE,
    output reg [1:0] ForwardBE,
    output wire StallF,
    output wire StallD,
    output wire FlushD,
    output wire FlushE,
    
    input wire muldiv_busy,
    output StallE,
    output FlushM
);

    always @(*) begin
        //ForwardAE
        if((Rs1E==RdM)&&RegWriteM&&(RdM!=5'd0))
            ForwardAE=2'b10;  //Forward from M highest priority
        else if((Rs1E==RdW)&&RegWriteW&&(RdW!=5'd0))
            ForwardAE=2'b01; //Forward from W
        else
            ForwardAE=2'b00; //Normal value 

        //ForwardBE
        if((Rs2E==RdM)&&RegWriteM&&(RdM!=5'd0))
            ForwardBE = 2'b10; //Forward from M 
        else if((Rs2E==RdW)&&RegWriteW&&(RdW!=5'd0))
            ForwardBE = 2'b01; //Forward from W
        else
            ForwardBE=2'b00; //Normal value
    end

    //Load use stall
    wire isLoadE=(ResultSrcE==2'b01); //helper
    wire lwStall=isLoadE && (RdE!=5'd0) && ((Rs1D==RdE)||(Rs2D==RdE));

    //stall flush control
    assign StallF=lwStall|muldiv_busy;
    assign StallD=lwStall|muldiv_busy;
    assign FlushD=PCSrcE;
    assign FlushE=(lwStall | PCSrcE)& ~muldiv_busy;
    assign FlushM=muldiv_busy;
    assign StallE=muldiv_busy;
endmodule
