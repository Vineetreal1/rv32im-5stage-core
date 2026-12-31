`timescale 1ns / 1ps

module muldiv_unit(
    input wire clk,
    input wire rst_n,       
    input wire start,       
    input wire [2:0] funct3E, 
    input wire [31:0] SrcAE,
    input wire [31:0] SrcBE,
    output reg [31:0] result,
    output wire busy,
    output wire done  
);

    //Decode
    //000:MUL , 001:MULH , 010:MULHSU , 011:MULHU
    //100:DIV , 101:DIVU , 110:REM , 111:REMU
    
    wire is_div=funct3E[2];
    wire is_rem=funct3E[1];
    wire is_signed_d=~funct3E[0]; //DIV and REM are signed

    wire mul_a_signed=(funct3E==3'b001)||(funct3E==3'b010);//MULH,MULHSU
    wire mul_b_signed = (funct3E == 3'b001);//MULH only

    wire signed [32:0] mul_a={mul_a_signed & SrcAE[31],SrcAE}; //Prepend 1 bit and extend it
    wire signed [32:0] mul_b={mul_b_signed & SrcBE[31],SrcBE};
    wire signed [65:0] mul_prod=mul_a*mul_b;
    wire [31:0] mul_res=(funct3E==3'b000)?mul_prod[31:0]:mul_prod[63:32];

    //Division edge case
    wire div_zero =is_div&&(SrcBE==32'd0);
    wire div_overflow=is_div&&is_signed_d&&
                        (SrcAE==32'h8000_0000)&&(SrcBE==32'hFFFF_FFFF);

    wire [31:0] div_special_res=
        div_zero?(is_rem?SrcAE :32'hFFFF_FFFF) :
                       (is_rem?32'd0:32'h8000_0000);

   //FSM for iterative restoring divider
    localparam [1:0] IDLE=2'b00,RUN=2'b01,DONE=2'b11;
    reg [1:0] state;
    reg [5:0] count;
    reg [31:0] dividend;
    reg [31:0] divisor;
    reg [31:0] rem;
    reg [31:0] quot;

    reg op_signed;
    reg op_rem;
    reg sign_a;
    reg sign_b;

    //Absolute values for unsigned loop
    wire [31:0] abs_a=(is_signed_d&&SrcAE[31])?(~SrcAE+32'd1):SrcAE;
    wire [31:0] abs_b=(is_signed_d&&SrcBE[31])?(~SrcBE+32'd1):SrcBE;
    wire [32:0] rem_shifted={rem,dividend[31]};
    wire [32:0] sub_res=rem_shifted-{1'b0,divisor};

    always @(posedge clk) begin
        if(!rst_n) begin
            state<=IDLE;
            count<=6'd0;
            dividend<=32'd0;
            divisor<=32'd0;
            rem<=32'd0;
            quot<=32'd0;
            op_signed<=1'b0;
            op_rem<=1'b0;
            sign_a<=1'b0;
            sign_b<=1'b0;
        end else begin
            case(state)
                IDLE: begin
                    if(start&&is_div&&!div_zero&&!div_overflow) begin
                        state<=RUN;
                        count<=6'd32;
                        dividend<=abs_a;
                        divisor<=abs_b;
                        rem<=32'd0;
                        quot<=32'd0;
                        op_signed<=is_signed_d;
                        op_rem<=is_rem;
                        sign_a<=SrcAE[31];
                        sign_b<=SrcBE[31];
                    end
                end

                RUN: begin
                    if(!sub_res[32]) begin
                        //rem_shifted>=divisor
                        rem<=sub_res[31:0];
                        quot<={quot[30:0],1'b1};
                    end else begin
                        // rem_shifted<divisor
                        rem<=rem_shifted[31:0];
                        quot<={quot[30:0],1'b0};
                    end
                    dividend<={dividend[30:0],1'b0};
                    count<=count-6'd1;

                    if(count==6'd1)
                        state<=DONE;
                end

                DONE: begin
                    state<=IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end

    //Sign restoration for final quotient and remainder
    wire [31:0] final_quot=(op_signed&&(sign_a^sign_b))?(~quot+32'd1):quot;
    wire [31:0] final_rem=(op_signed&&sign_a)?(~rem+ 32'd1):rem;
    wire [31:0] div_res=op_rem?final_rem:final_quot;

    //Output for this
    wire normal_div_start=start&&is_div && !div_zero && !div_overflow;
    assign busy=(state==RUN)||(state==IDLE && normal_div_start);
    assign done=(state==DONE)||(state==IDLE && start && (!is_div||div_zero||div_overflow));

    always @(*) begin
        if(state == DONE)
            result=div_res;
        else if(!is_div)
            result=mul_res;
        else if(div_zero||div_overflow)
            result = div_special_res;
        else
            result=32'd0;
    end
endmodule
