// FP16 multiplier, combinational, round toward zero
module fp16_mul (
    input  logic [15:0] a,
    input  logic [15:0] b,
    output logic [15:0] result
);
    //operands
    logic               sign_a;
    logic signed [ 6:0] exp_a;
    logic        [10:0] frac_a;
    logic               zero_a;
    logic               inf_a;
    logic               nan_a;

    logic               sign_b;
    logic signed [ 6:0] exp_b;
    logic        [10:0] frac_b;
    logic               zero_b;
    logic               inf_b;
    logic               nan_b;

    //result
    logic               sign_r;
    logic signed [ 6:0] exp_r;
    logic        [10:0] frac_r;
    logic               zero_r;
    logic               inf_r;
    logic               nan_r;
    logic        [21:0] prod;

    fp16_unpack u_unpack_a (
        .x      (a),
        .sign   (sign_a),
        .exp    (exp_a),
        .frac   (frac_a),
        .is_zero(zero_a),
        .is_inf (inf_a),
        .is_nan (nan_a)
    );

    fp16_unpack u_unpack_b (
        .x      (b),
        .sign   (sign_b),
        .exp    (exp_b),
        .frac   (frac_b),
        .is_zero(zero_b),
        .is_inf (inf_b),
        .is_nan (nan_b)
    );

    always_comb begin
        sign_r = sign_a ^ sign_b;
        prod   = frac_a * frac_b;

        // prod[21] has weight 2, shift right by 1
        // exp = ea + eb - 15(offset), +1 when shifted
        if (prod[21]) begin
            frac_r = prod[21:11];
            exp_r  = exp_a + exp_b - 7'sd14;
        end else begin
            frac_r = prod[20:10];
            exp_r  = exp_a + exp_b - 7'sd15;
        end

        // special cases
        nan_r  = nan_a || nan_b || (inf_a && zero_b) || (zero_a && inf_b);
        inf_r  = inf_a || inf_b;
        zero_r = zero_a || zero_b;
    end

    fp16_pack u_pack (
        .sign   (sign_r),
        .exp_in (exp_r),
        .frac_in(frac_r),
        .is_zero(zero_r),
        .is_inf (inf_r),
        .is_nan (nan_r),
        .result (result)
    );
endmodule
