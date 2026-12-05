// FP16 divider, combinational
// each step tries to subtract the divisor
module fp16_div (
    input  logic [15:0] a,
    input  logic [15:0] b,
    output logic [15:0] result
);
    //unpacked operands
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

    //quotient, one spare bit for the shift
    logic        [11:0] r;
    logic        [11:0] q;

    //result
    logic               sign_r;
    logic signed [ 6:0] exp_r;
    logic        [10:0] frac_r;
    logic               zero_r;
    logic               inf_r;
    logic               nan_r;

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

        r = {1'b0, frac_a};
        q = 12'b0;

        for (int i = 0; i <= 11; i++) begin
            if (r >= {1'b0, frac_b}) begin
                q[11-i] = 1'b1;
                r    = r - {1'b0, frac_b};
            end
            r = r << 1;
        end

        //q[11] set high means the quotient is 1.0 or more
        //exp = ea - eb + 15 (-1 when the quotient is below 1)
        if (q[11]) begin
            frac_r = q[11:1];
            exp_r  = exp_a - exp_b + 7'sd15;
        end else begin
            frac_r = q[10:0];
            exp_r  = exp_a - exp_b + 7'sd14;
        end

        //special cases, 0/0 and inf/inf are nan, x/0 is inf, x/inf is 0
        nan_r  = nan_a || nan_b || (zero_a && zero_b) || (inf_a && inf_b);
        inf_r  = inf_a || zero_b;
        zero_r = zero_a || inf_b;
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
