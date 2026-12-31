`timescale 1ns / 1ps

module tb_hazard_unit;

    reg  [4:0] Rs1D, Rs2D;
    reg  [4:0] Rs1E, Rs2E, RdE;
    reg  [4:0] RdM, RdW;
    reg        RegWriteM, RegWriteW;
    reg  [1:0]      ResultSrcE;
    reg        PCSrcE;
    reg        muldiv_busy;

    wire [1:0] ForwardAE, ForwardBE;
    wire       StallF, StallD, StallE;
    wire       FlushD, FlushE, FlushM;

    hazard_unit dut (
        .Rs1D        (Rs1D),
        .Rs2D        (Rs2D),
        .Rs1E        (Rs1E),
        .Rs2E        (Rs2E),
        .RdE         (RdE),
        .RdM         (RdM),
        .RdW         (RdW),
        .RegWriteM   (RegWriteM),
        .RegWriteW   (RegWriteW),
        .ResultSrcE (ResultSrcE),
        .PCSrcE      (PCSrcE),
        .muldiv_busy (muldiv_busy),
        .ForwardAE   (ForwardAE),
        .ForwardBE   (ForwardBE),
        .StallF      (StallF),
        .StallD      (StallD),
        .StallE      (StallE),
        .FlushD      (FlushD),
        .FlushE      (FlushE),
        .FlushM      (FlushM)
    );

    initial begin
        // Default: clear all inputs
        Rs1D = 5'd0; Rs2D = 5'd0;
        Rs1E = 5'd0; Rs2E = 5'd0; RdE = 5'd0;
        RdM  = 5'd0; RdW  = 5'd0;
        RegWriteM = 1'b0; RegWriteW = 1'b0;
        ResultSrcE = 2'b0; PCSrcE = 1'b0; muldiv_busy = 1'b0;
        
        #10;

        // Case1: Forward from M to A (ForwardAE=10, ForwardBE=00)
        Rs1E = 5'd5; Rs2E = 5'd6;
        RdM = 5'd5; RegWriteM = 1'b1;
        #10;

        // Case2: Forward from W to B (ForwardAE=00, ForwardBE=01)
        RdM = 5'd0; RegWriteM = 1'b0;
        RdW = 5'd6; RegWriteW = 1'b1;
        #10;

        // Case3: Priority M over W (ForwardAE=10)
        Rs1E = 5'd5;
        RdM = 5'd5; RegWriteM = 1'b1;
        RdW = 5'd5; RegWriteW = 1'b1;
        #10;

        // Case4: x0 guard - no forwarding when Rd=0 (ForwardAE=00, ForwardBE=00)
        Rs1E = 5'd0; Rs2E = 5'd0;
        RdM = 5'd0; RegWriteM = 1'b1;
        RdW = 5'd0; RegWriteW = 1'b1;
        #10;

        // Case5: Load-use stall (StallF=1, StallD=1, FlushE=1)
        Rs1D = 5'd7; Rs2D = 5'd2; RdE = 5'd7;
        ResultSrcE = 2'b01;
        RegWriteM = 1'b0; RegWriteW = 1'b0;
        #10;

        // Case6: Branch/Jump taken flush (FlushD=1, FlushE=1)
        ResultSrcE = 2'b0;
        PCSrcE = 1'b1;
        #10;

        // Case7: muldiv_busy (StallF=1, StallD=1, StallE=1, FlushM=1, FlushE=0)
        PCSrcE = 1'b0;
        ResultSrcE = 2'b1; // verify FlushE stays 0 even with lwStall active
        muldiv_busy = 1'b1;
        #10;

        $finish;
    end

endmodule
