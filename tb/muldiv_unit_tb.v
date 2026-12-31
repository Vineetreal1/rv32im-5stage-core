`timescale 1ns / 1ps

module tb_muldiv_unit;

    reg         clk;
    reg         rst_n;
    reg         start;
    reg  [2:0]  funct3;
    reg  [31:0] rs1;
    reg  [31:0] rs2;

    wire [31:0] result;
    wire        busy;
    wire        done;

    muldiv_unit dut (
        .clk    (clk),
        .rst_n  (rst_n),
        .start  (start),
        .funct3E (funct3),
        .SrcAE    (rs1),
        .SrcBE  (rs2),
        .result (result),
        .busy   (busy),
        .done   (done)
    );

    // 10ns clock period (100 MHz)
    always #5 clk = ~clk;

    initial begin
        clk    = 1'b0;
        rst_n  = 1'b0;
        start  = 1'b0;
        funct3 = 3'b000;
        rs1    = 32'd0;
        rs2    = 32'd0;

        // Release synchronous active-low reset
        #12;
        rst_n = 1'b1;
        #10;

        // Case1: MUL (7 * 6 = 42)
        rs1 = 32'd7; rs2 = 32'd6; funct3 = 3'b000;
        start = 1'b1; #10; start = 1'b0;
        #20;

        // Case2: MULH (signed x signed upper 32 bits: -2 * 3 = -6 -> upper = 0xFFFF_FFFF)
        rs1 = -32'sd2; rs2 = 32'd3; funct3 = 3'b001;
        start = 1'b1; #10; start = 1'b0;
        #20;

        // Case3: MULHSU (signed x unsigned upper 32 bits: -1 * 2 -> upper = 0xFFFF_FFFF)
        rs1 = -32'sd1; rs2 = 32'd2; funct3 = 3'b010;
        start = 1'b1; #10; start = 1'b0;
        #20;

        // Case4: MULHU (unsigned x unsigned upper 32 bits: 0xFFFF_FFFF * 2 -> upper = 1)
        rs1 = 32'hFFFF_FFFF; rs2 = 32'd2; funct3 = 3'b011;
        start = 1'b1; #10; start = 1'b0;
        #20;

        // Case5: DIV signed (-20 / 3 = -6, truncates toward zero)
        rs1 = -32'sd20; rs2 = 32'd3; funct3 = 3'b100;
        start = 1'b1; #10; start = 1'b0;
        #450;

        // Case6: DIVU unsigned (20 / 3 = 6)
        rs1 = 32'd20; rs2 = 32'd3; funct3 = 3'b101;
        start = 1'b1; #10; start = 1'b0;
        #350;

        // Case7: REM signed (-20 % 3 = -2)
        rs1 = -32'sd20; rs2 = 32'd3; funct3 = 3'b110;
        start = 1'b1; #10; start = 1'b0;
        #350;

        // Case8: REMU unsigned (20 % 3 = 2)
        rs1 = 32'd20; rs2 = 32'd3; funct3 = 3'b111;
        start = 1'b1; #10; start = 1'b0;
        #350;

        // Case9: Edge case - DIV by zero (result = 0xFFFF_FFFF)
        rs1 = 32'd42; rs2 = 32'd0; funct3 = 3'b100;
        start = 1'b1; #10; start = 1'b0;
        #30;

        // Case10: Edge case - REM by zero (result = rs1 = 42)
        rs1 = 32'd42; rs2 = 32'd0; funct3 = 3'b110;
        start = 1'b1; #10; start = 1'b0;
        #30;

        // Case11: Edge case - Signed overflow (-2^31 / -1 -> DIV = 0x8000_0000)
        rs1 = 32'h8000_0000; rs2 = -32'sd1; funct3 = 3'b100;
        start = 1'b1; #10; start = 1'b0;
        #30;

        // Case12: Edge case - Signed overflow (-2^31 % -1 -> REM = 0)
        rs1 = 32'h8000_0000; rs2 = -32'sd1; funct3 = 3'b110;
        start = 1'b1; #10; start = 1'b0;
        #30;

        $finish;
    end

endmodule
