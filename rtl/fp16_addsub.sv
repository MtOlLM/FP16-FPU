//FP16 adder / subtractor
module fp16_addsub (
    input  logic [15:0] a,
    input  logic [15:0] b,
    input  logic        sub,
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

    //operands ordered by magnitude
    logic               sign_bf;  // sign of b after the subtract flip
    logic               swap;  // swap if a is smaller than b
    logic               sign_x;
    logic signed [ 6:0] exp_x;
    logic        [10:0] frac_x;
    logic               sign_y;
    logic signed [ 6:0] exp_y;
    logic        [10:0] frac_y;
    logic               eff_sub;  // the magnitudes are acctually subtracted

    //aligned fractions, 11+1 bits
    logic        [11:0] x_ext;
    logic        [11:0] y_ext;
    logic        [11:0] y_sft;
    logic               last_sft;
    logic        [12:0] sum;
    logic        [11:0] dif;
    logic        [11:0] nrm;

    //result, ready for the packer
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
        int d;  // exponent difference
        int p;  // index of the leading one in dif
        int lz;  // leading zeros in dif

        sign_bf = sign_b ^ sub;

        //compare the magnitude of a and b
        if (zero_b) swap = 1'b0;
        else if (zero_a) swap = 1'b1;
        else swap = (exp_a < exp_b) || ((exp_a == exp_b) && (frac_a < frac_b));

        //do the swap, so mag(x) > mag(y)
        sign_x   = swap ? sign_bf : sign_a;
        exp_x    = swap ? exp_b : exp_a;
        frac_x   = swap ? frac_b : frac_a;
        sign_y   = swap ? sign_a : sign_bf;
        exp_y    = swap ? exp_a : exp_b;
        frac_y   = swap ? frac_a : frac_b;
        eff_sub  = sign_x ^ sign_y;

        //align y to x
        d        = exp_x - exp_y;
        x_ext    = {frac_x, 1'b0};
        y_ext    = {frac_y, 1'b0};
        y_sft    = y_ext >> d;
        last_sft = ((y_sft << d) != y_ext);

        sum      = x_ext + y_sft;
        dif      = x_ext - y_sft - last_sft;

        //first '1' the difference
        p        = -1;
        for (int i = 0; i <= 11; i++) if (dif[i]) p = i;
        lz = 11 - p;

        zero_r = 1'b0;
        sign_r = sign_x;
        nrm    = 12'b0;
        if (!eff_sub) begin
            //if the sum > 2
            if (sum[12]) begin
                frac_r = sum[12:2];
                exp_r  = exp_x + 7'sd1;
            end else begin
                frac_r = sum[11:1];
                exp_r  = exp_x;
            end
        end
        else if (p < 0) begin
            //result is always +0 for exact 0
            frac_r = 11'b0;
            exp_r  = 8'b0;
            sign_r = 1'b0;
            zero_r = 1'b1;
        end
        else begin
            //shift the leading one up if subnormal
            //unchanged if normalised already
            nrm    = dif << lz;
            frac_r = nrm[11:1];
            exp_r  = 7'(exp_x - lz);
        end

        // special cases
        nan_r = nan_a || nan_b || (inf_a && inf_b && (sign_a != sign_bf));
        inf_r = inf_a || inf_b;
        if (inf_r) sign_r = inf_a ? sign_a : sign_bf;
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
