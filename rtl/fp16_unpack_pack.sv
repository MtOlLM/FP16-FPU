// FP16 unpacker with subnormal, Inf and NaN support.

// subnormals are normalised
// the fraction is shifted left until its hidden-bit position is 1 (same as normalised number)
// the exponent goes negative to compensate
module fp16_unpack (
    input  logic        [15:0] x,
    output logic               sign,
    output logic signed [ 6:0] exp,
    output logic        [10:0] frac,
    output logic               is_zero,
    output logic               is_inf,
    output logic               is_nan
);

    always_comb begin
        int p;  // index of the first '1'

        sign    = x[15];
        is_nan  = (& x[14:10]) && (| x[9:0]);
        is_inf  = (& x[14:10]) && (~| x[9:0]);
        is_zero = (~| x[14:0]);

        frac = 11'b0;
        exp  = 7'b0;
        p    = -1;

        //if zero or subnormal
        if (~|x[14:10]) begin
            for (int i = 0; i <= 9; i++) if (x[i]) p = i;
            if (p >= 0) begin
                frac = {1'b0, x[9:0]} << (10 - p);
                exp  = 7'(1 - (10 - p));
            end
        end  //if normal
        else if (~&x[14:10]) begin
            frac = {1'b1, x[9:0]};
            exp  = {2'b00, x[14:10]};
        end
    end
endmodule


// FP16 packer. Takes a normalised value (frac_in[10] = 1) with a wide signed exponent

// special cases:
// NaN: quiet NaN 0x7E00, canonical NaN implemented
// overflow: largest finite value (what IEEE says for round-to-zero)
// shift>=11: underflow to signed zero

module fp16_pack (
    input  logic               sign,
    input  logic signed [ 6:0] exp_in,
    input  logic        [10:0] frac_in,
    input  logic               is_zero,
    input  logic               is_inf,
    input  logic               is_nan,
    output logic        [15:0] result
);
    always_comb begin
        int sft;
        sft = 1 - exp_in;
        //NaN
        if (is_nan) result = 16'h7E00;
        //infinity
        else if (is_inf) result = {sign, 5'h1F, 10'h000};
        //signed zero
        else if (is_zero || (~|frac_in)) result = {sign, 15'h0000};
        //overflow
        else if (exp_in >= 7'sd31) result = {sign, 5'h1E, 10'h3FF};
        //normalised
        else if (exp_in >= 7'sd1) result = {sign, exp_in[4:0], frac_in[9:0]};
        //underflow
        else if (sft >= 11) result = {sign, 15'h0000};
        //subnormal
        else
            result = {sign, 5'b00000, 10'(frac_in >> sft)};
    end
endmodule
