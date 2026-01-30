// opcode:
//   0000 - Subtraction (A - B)
//   0001 - Addition (A + B)
//   0010 - Bitwise OR
//   0011 - Bitwise AND
//   0100 - Decrement (A - 1)
//   0101 - Increment (A + 1)
//   0110 - Invert (-A, two's complement negation)
//   1000 - Logical Shift Left
//   1010 - Logical Shift Right
//   1100 - Arithmetic Shift Left
//   1110 - Arithmetic Shift Right
//   1001 - Set on Less than or Equal (signed)

/*
  HELPERS
*/

// vector reduce
module zero_flag(input [15:0] in, output zero);
    nor(zero, in[0], in[1], in[2],  in[3],  in[4],  in[5],  in[6],  in[7],
              in[8], in[9], in[10], in[11], in[12], in[13], in[14], in[15]);
endmodule

// atomic mux
module mux2to1_1bit(
    input  in0,
    input  in1,
    input  sel,
    output out
);
    wire sel_n, and0, and1;
    
    not u_inv(sel_n, sel);
    and u_and0(and0, in0, sel_n);
    and u_and1(and1, in1, sel);
    or  u_or(out, and0, and1);
endmodule

// vectorized version of above
module mux2to1_16bit(input [15:0] in0, in1, input sel, output [15:0] out);
    mux2to1_1bit u_mux[15:0](.in0(in0), .in1(in1), .sel(sel), .out(out));
endmodule


/*
  ARITHMETIC UNIT
*/

// atomic adder
module full_adder(
    input  a,
    input  b,
    input  cin,
    output sum,
    output cout
);
    wire a_xor_b;
    wire a_and_b;
    wire axorb_and_cin;
    
    // sum = a XOR b XOR cin
    xor u1(a_xor_b, a, b);
    xor u2(sum, a_xor_b, cin);
    
    // cout = (a AND b) OR ((a XOR b) AND cin)
    and u3(a_and_b, a, b);
    and u4(axorb_and_cin, a_xor_b, cin);
    or  u5(cout, a_and_b, axorb_and_cin);
endmodule

// ripple carry adder
module adder_16bit(
    input  [15:0] a,
    input  [15:0] b,
    input         cin,
    output [15:0] sum,
    output        cout,
    output        overflow
);
    wire [16:0] carry;

    buf(carry[0], cin);
    
    // vectorize atomic adder
    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : fa_chain
            full_adder fa(
                .a(a[i]),
                .b(b[i]),
                .cin(carry[i]),
                .sum(sum[i]),
                .cout(carry[i+1])
            );
        end
    endgenerate
    
    buf(cout, carry[16]);
    
    // for signed arithmetic: overflow iff carry into MSB != carry out of MSB
    xor overflow_detect(overflow, carry[15], carry[16]);
endmodule

// ctrl[2:0]: 000=SUB, 001=ADD, 100=DEC, 101=INC, 110=INV
// RCA always performs following operation: out := in0 + in1 + cin. Thus:
// ADD: {in0, in1, cin} := {a,  b, 0}       (a + b) == (a + b + 0)
// SUB: {in0, in1, cin} := {a, ~b, 1}       (a - b) == (a + ~b + 1)
// INC: {in0, in1, cin} := {a,  0, 1}       (a + 1) == (a + 0 + 1)
// DEC: {in0, in1, cin} := {a, ~0, 0}       (a - 1) == (a + ~1 + 1) == (a + ~0) == (a + 16'hFFFF)
// INV: {in0, in1, cin} := {0, ~a, 1}       inv(a)  == (0 - a) == (0 + ~a + 1)
module adder_subtractor_unit(
    input  [15:0] a,
    input  [15:0] b,
    input  [2:0]  ctrl,
    output [15:0] result,
    output        overflow
);
    wire [15:0] a_inv, b_inv, op_a;
    wor  [15:0] op_b;
    wire [2:0]  ctrl_inv;
    wire is_add, is_sub, is_inv, is_inc, is_dec, cin;

    // ~A, ~B, ~ctrl
    not not_a[15:0](a_inv, a);
    not not_b[15:0](b_inv, b);
    not not_ctrl[2:0](ctrl_inv, ctrl);

    // decode opcode
    and (is_add, ctrl_inv[2], ctrl_inv[1],     ctrl[0]);  // 001=ADD
    and (is_sub, ctrl_inv[2], ctrl_inv[1], ctrl_inv[0]);  // 000=SUB
    and (is_inc,     ctrl[2], ctrl_inv[1],     ctrl[0]);  // 101=INC, 
    and (is_dec,     ctrl[2], ctrl_inv[1], ctrl_inv[0]);  // 100=DEC
    and (is_inv,     ctrl[2],     ctrl[1], ctrl_inv[0]);  // 110=INV

    // A
    nor nor_inv[15:0](op_a, is_inv, a_inv);  // INV ? 0 : A

    // B
    and and_add[15:0](op_b, b, is_add); 
    and and_sub[15:0](op_b, b_inv, is_sub);
    and and_inv[15:0](op_b, a_inv, is_inv);
    buf u_dec[15:0](op_b, is_dec); // is_dec wants b set at 0xFFFF, so sign-extend flag
    // INC wants b set at 0, so no explicit gate needed

    // carry-in =: SUB | INC | INV ? 1 : 0
    or(cin, is_sub, is_inc, is_inv);

    // finally, execute adder
    adder_16bit add(.a(op_a), .b(op_b), .cin(cin), .sum(result), .cout(), .overflow(overflow));
endmodule


/*
  SHIFTER UNIT
*/

module bus_reverser(
    input  [15:0] in,
    input         enable,
    output [15:0] out
);
    wire [0:15] reversed_wires;

    genvar i;
    generate
        for(i=0; i<16; i=i+1) begin : wiring
            buf(reversed_wires[i], in[i]);
        end
    endgenerate

    // out := enable ? reversed_wires : in
    mux2to1_16bit m(
        .in0(in), 
        .in1(reversed_wires), 
        .sel(enable), 
        .out(out)
    );
endmodule

// atomic shift stage
module shift_stage_left #(parameter SHIFT_AMT = 1) (
    input  [15:0] in,
    input         enable,
    input         fill_bit,
    output [15:0] out
);
    wire [15:0] shifted_in;

    // vectorized lambda map
    buf b_shift[15:SHIFT_AMT] (shifted_in[15:SHIFT_AMT], in[15-SHIFT_AMT:0]);

    // sign extend stacking
    buf b_fill [SHIFT_AMT-1:0](shifted_in[SHIFT_AMT-1:0], fill_bit);

    mux2to1_16bit mux(
        .in0(in), 
        .in1(shifted_in), 
        .sel(enable), 
        .out(out)
    );
endmodule

// ctrl[3:1]: 100=LSL, 101=LSR, 110=ASL, 111=ASR
module barrel_shifter(
    input  [15:0] data_in,
    input  [3:0]  shift_amt,
    input  [2:0]  ctrl,
    output [15:0] data_out,
    output        overflow
);
    wire [15:0] pre_shift, s0, s1, s2, post_shift, rev_out;
    wire shift_right, arithmetic, fill_bit;
    
    buf(shift_right, ctrl[0]); buf(arithmetic, ctrl[1]);

    // fill_bit = asr ? sign bit of input : 0
    and u_fill(fill_bit, arithmetic, shift_right, data_in[15]);

    // if shifting right, mirror bits along bus axis
    bus_reverser toggle_shift(.in(data_in), .enable(shift_right), .out(pre_shift));

    // only shift left
    shift_stage_left #(1) stage0(.in(pre_shift), .enable(shift_amt[0]), .fill_bit(fill_bit), .out(s0));
    shift_stage_left #(2) stage1(.in(s0),        .enable(shift_amt[1]), .fill_bit(fill_bit), .out(s1));
    shift_stage_left #(4) stage2(.in(s1),        .enable(shift_amt[2]), .fill_bit(fill_bit), .out(s2));
    shift_stage_left #(8) stage3(.in(s2),        .enable(shift_amt[3]), .fill_bit(fill_bit), .out(post_shift));

    // if we flipped at the start, then flip back
    bus_reverser toggle_unshift(.in(post_shift), .enable(shift_right), .out(data_out));

    // detect overflow
    wire sign_chg, is_al_shift, not_right;
    xor(sign_chg, data_in[15], data_out[15]);
    not(not_right, shift_right);
    and(is_al_shift, arithmetic, not_right);
    and(overflow, is_al_shift, sign_chg);
endmodule


/*
  CONTROL UNIT
*/

module alu_16bit(
    input  [15:0] A,
    input  [15:0] B,
    input  [3:0]  ALU_Ctrl,
    output [15:0] S,
    output        Zero,
    output        Overflow
);
    // control signals:
    wire [3:0] ALU_Ctrl_inv;
    wire [2:0] adder_ctrl; // opcode sent to ASU (after SLE trap)
    
    wire sel_logic, sel_shift, sel_sle, sel_addsub_pre, sel_addsub; 
    wire is_and, is_asl, not_sel_sle;

    // data signals:
    wire [15:0] addsub_res, logic_res, shift_res, sle_res;
    wire [15:0] mux_1, mux_2, alu_out;
    wire [15:0] and_res, or_res;
    wire        addsub_ovf, shift_ovf, ovf_addsub_masked, ovf_shift_masked, alu_ovf;
    wire        sle_zero, sle_n_xor_v, sle_bit;


    /* 
      DECODE
    */
    not u_inv[3:0](ALU_Ctrl_inv, ALU_Ctrl);

    // funcional group selects:

    // logic (001x): ~3 & ~2 & 1
    and(sel_logic, ALU_Ctrl_inv[3], ALU_Ctrl_inv[2], ALU_Ctrl[1]);

    // shift (1xx0): 3 & ~0
    and(sel_shift, ALU_Ctrl[3], ALU_Ctrl_inv[0]);

    // add/sub (0xxx except logic)
    or (sel_addsub_pre, ALU_Ctrl_inv[1], ALU_Ctrl[2]);
    and(sel_addsub, ALU_Ctrl_inv[3], sel_addsub_pre);

    // opcode-specific flags
    and(is_and, sel_logic, ALU_Ctrl[0]);  // 0011
    and(is_asl, ALU_Ctrl[3], ALU_Ctrl[2], ALU_Ctrl_inv[1], ALU_Ctrl_inv[0]);  // 1100
    and(sel_sle, ALU_Ctrl[3], ALU_Ctrl_inv[2], ALU_Ctrl_inv[1], ALU_Ctrl[0]);  // 1001
    
    // SLE trap forces ASU opcode to 000 (i.e. SUB)
    not(not_sel_sle, sel_sle);
    and u_mask[2:0](adder_ctrl, ALU_Ctrl[2:0], {3{not_sel_sle}}); 


    /* 
      EXECUTE
    */
    adder_subtractor_unit asu(
        .a(A), .b(B), .ctrl(adder_ctrl),
        .result(addsub_res), .overflow(addsub_ovf)
    );

    // pretend this is a logic unit
    and u_and[15:0](and_res, A, B);
    or  u_or [15:0](or_res,  A, B);

    barrel_shifter shifter(
        .data_in(A), .shift_amt(B[3:0]), .ctrl(ALU_Ctrl[3:1]),
        .data_out(shift_res), .overflow(shift_ovf)
    );

    // SLE := (Zero) OR (Sign XOR Overflow)
    zero_flag ZF_sub(.in(addsub_res), .zero(sle_zero));
    xor(sle_n_xor_v, addsub_res[15], addsub_ovf);
    or (sle_bit, sle_zero, sle_n_xor_v);
    // sign-extend result
    buf(sle_res[0], sle_bit);
    buf u_zero_pad[15:1](sle_res[15:1], 1'b0);


    /* 
      SELECT
    */
    // MUX cascade: SLE > shift > logic > arithmetic
    mux2to1_16bit m_logic(.in0(or_res), .in1(and_res), .sel(is_and), .out(logic_res));
    mux2to1_16bit m_asu(.in0(addsub_res), .in1(logic_res), .sel(sel_logic), .out(mux_1));
    mux2to1_16bit m_shift(.in0(mux_1), .in1(shift_res), .sel(sel_shift), .out(mux_2));
    mux2to1_16bit m_sle(.in0(mux_2), .in1(sle_res), .sel(sel_sle), .out(alu_out));


    /* 
      WRITE BACK
    */
    buf u_res[15:0](S, alu_out);
    zero_flag ZF_out(.in(S), .zero(Zero));

    // ovf muxing
    and(ovf_addsub_masked, sel_addsub, addsub_ovf);
    and(ovf_shift_masked, is_asl, shift_ovf);
    or (alu_ovf, ovf_addsub_masked, ovf_shift_masked);
    buf(Overflow, alu_ovf);

endmodule
