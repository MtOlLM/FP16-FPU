`timescale 1ns / 1ps

// FP16 unit, top level, combinational divider
// op: 00 add, 01 sub, 10 mul, 11 div
module fp16_fpu (
    input  logic [ 1:0] op,
    input  logic [15:0] a,
    input  logic [15:0] b,
    output logic [15:0] result
);
    //unit results
    logic [15:0] res_addsub;
    logic [15:0] res_mul;
    logic [15:0] res_div;

    fp16_addsub u_addsub (
        .a     (a),
        .b     (b),
        .sub   (op[0]),
        .result(res_addsub)
    );

    fp16_mul u_mul (
        .a     (a),
        .b     (b),
        .result(res_mul)
    );

    fp16_div u_div (
        .a     (a),
        .b     (b),
        .result(res_div)
    );

    always_comb
        case (op)
            2'b00, 2'b01: result = res_addsub;
            2'b10:        result = res_mul;
            2'b11:        result = res_div;
            default:      result = res_addsub;
        endcase
endmodule
