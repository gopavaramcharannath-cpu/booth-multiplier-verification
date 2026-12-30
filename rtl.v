//====================================================
// TOP MODULE
//====================================================

module booth_multiplier(

    input clk,
    input reset,
    input start,

    input [15:0] multiplicand,
    input [15:0
    ] multiplier,

    output [31:0] Product,
    output done

);

wire ldA, clrA, sftA;
wire ldQ, clrQ, sftQ;
wire ldM;
wire clrff;
wire addsub;
wire decr;
wire ldcnt;

wire qm1;
wire q0;
wire eqz;

controller CTRL(

    ldA,
    clrA,
    sftA,

    ldQ,
    clrQ,
    sftQ,

    ldM,

    clrff,

    addsub,

    start,

    decr,
    ldcnt,

    done,

    clk,
    q0,
    qm1,
    eqz,
    reset
);

BOOTH DP(

    ldA,
    ldQ,
    ldM,

    clrA,
    clrQ,
    clrff,

    sftA,
    sftQ,

    addsub,

    decr,
    ldcnt,

    multiplicand,
    multiplier,

    clk,

    qm1,
    q0,
    eqz,

    Product
);

endmodule


//====================================================
// DATAPATH
//====================================================

module BOOTH(

    input ldA,
    input ldQ,
    input ldM,

    input clrA,
    input clrQ,
    input clrff,

    input sftA,
    input sftQ,

    input addsub,

    input decr,
    input ldcnt,

    input [15:0] multiplicand,
    input [15:0] multiplier,

    input clk,

    output qm1,
    output q0,
    output eqz,

    output [31:0] Product

);

wire [16:0] A;
wire [15:0] Q;
wire [16:0] M;
wire [16:0] Z;

wire [4:0] count;


// A Register
shiftreg #(.W(17)) AR(

    A,
    Z,
    A[16],
    clk,
    ldA,
    clrA,
    sftA

);


// Q Register
shiftreg QR(

    Q,
    multiplier,
    A[0],
    clk,
    ldQ,
    clrQ,
    sftQ

);


// Q(-1) Flip Flop
dff QM1(

    Q[0],
    qm1,
    clk,
    clrff

);


// M Register
PIPO MR(

    {multiplicand[15],multiplicand},
    M,
    clk,
    ldM

);


// ALU
ALU AS(

    Z,
    A,
    M,
    addsub

);


// Counter
counter CN(

    count,
    decr,
    ldcnt,
    clk

);


// Counter Zero Detect
assign eqz = ~|count;


// Product
assign Product = {A[15:0],Q};


// Current LSB of Q
assign q0 = Q[0];

endmodule

//====================================================
// SHIFT REGISTER
//====================================================

module shiftreg #(parameter W=16)(

    output reg [W-1:0] data_out,

    input [W-1:0] data_in,
    input s_in,

    input clk,
    input load,
    input clear,
    input shift

);

always @(posedge clk)
begin

    if(clear)
        data_out <= 16'b0;

    else if(load)
        data_out <= data_in;

    else if(shift)
        data_out <= {s_in,data_out[W-1:1]};

end

endmodule


//====================================================
// D FLIP FLOP (Q-1)
//====================================================

module dff(

    input d,
    output reg q,

    input clk,
    input clear

);

always @(posedge clk)
begin

    if(clear)
        q <= 1'b0;

    else
        q <= d;

end

endmodule


//====================================================
// PIPO REGISTER (M REGISTER)
//====================================================

module PIPO(

    input [16:0] data_in,
    output reg [16:0] data_out,

    input clk,
    input load

);

always @(posedge clk)
begin

    if(load)
        data_out <= data_in;

end

endmodule


//====================================================
// ALU
// addsub = 1 --> A + M
// addsub = 0 --> A - M
//====================================================

module ALU(

    output reg [16:0] out,

    input [16:0] A,
    input [16:0] M,

    input addsub

);

always @(*)
begin

    if(addsub)
        out = A + M;

    else
        out = A - M;

end

endmodule


//====================================================
// COUNTER
//====================================================

module counter(

    output reg [4:0] count,

    input decr,
    input ldcnt,

    input clk

);

always @(posedge clk)
begin

    if(ldcnt)
        count <= 5'd16;

    else if(decr)
        count <= count - 1;

end

endmodule


//====================================================
// CONTROLLER
//====================================================

module controller(

    output reg ldA,
    output reg clrA,
    output reg sftA,

    output reg ldQ,
    output reg clrQ,
    output reg sftQ,

    output reg ldM,

    output reg clrff,

    output reg addsub,

    input start,

    output reg decr,
    output reg ldcnt,

    output reg done,

    input clk,
    input q0,
    input qm1,
    input eqz,
    input reset

);

reg [2:0] state;

parameter S0 = 3'b000,   // Idle
          S1 = 3'b001,   // Load
          S2 = 3'b010,   // Check Q0,Q-1
          S3 = 3'b011,   // Add
          S4 = 3'b100,   // Sub
          S5 = 3'b101,   // Shift
          S6 = 3'b110;   // Done


//----------------------------------------------------
// State Register
//----------------------------------------------------

always @(posedge clk or posedge reset)
begin

    if(reset)
        state <= S0;

    else
    begin

        case(state)

        S0:
            if(start)
                state <= S1;
            else
                state <= S0;

        S1:
            state <= S2;

        S2:
        begin

            if(eqz)
                state <= S6;

            else if({q0,qm1} == 2'b01)
                state <= S3;

            else if({q0,qm1} == 2'b10)
                state <= S4;

            else
                state <= S5;

        end

        S3:
            state <= S5;

        S4:
            state <= S5;

        S5:
            state <= S2;

        S6:
            state <= S6;

        default:
            state <= S0;

        endcase

    end

end


//----------------------------------------------------
// Output Logic
//----------------------------------------------------

always @(*)
begin

    ldA    = 0;
    clrA   = 0;
    sftA   = 0;

    ldQ    = 0;
    clrQ   = 0;
    sftQ   = 0;

    ldM    = 0;

    clrff  = 0;

    addsub = 0;

    decr   = 0;
    ldcnt  = 0;

    done   = 0;

    case(state)

    //------------------------------------------------
    // LOAD
    //------------------------------------------------

    S1:
    begin

        clrA  = 1;
        clrff = 1;

        ldM   = 1;
        ldQ   = 1;

        ldcnt = 1;

    end


    //------------------------------------------------
    // ADD
    //------------------------------------------------

    S3:
    begin

        ldA    = 1;
        addsub = 1;      // ADD

    end


    //------------------------------------------------
    // SUB
    //------------------------------------------------

    S4:
    begin

        ldA    = 1;
        addsub = 0;      // SUB

    end


    //------------------------------------------------
    // SHIFT
    //------------------------------------------------

    S5:
    begin

        sftA = 1;
        sftQ = 1;

        decr = 1;

    end


    //------------------------------------------------
    // DONE
    //------------------------------------------------

    S6:
    begin

        done = 1;

    end

    endcase

end

endmodule
