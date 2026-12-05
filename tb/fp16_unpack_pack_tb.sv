`timescale 1ns / 1ps

module tb_loopback;
    logic        [15:0] x;
    logic        [15:0] y;
    logic        [15:0] expected;
    logic               sign;
    logic signed [ 6:0] exp;
    logic        [10:0] frac;
    logic               is_zero;
    logic               is_inf;
    logic               is_nan;

    int                 errors = 0;
    int                 fd;

    fp16_unpack u_unpack (
        .x      (x),
        .sign   (sign),
        .exp    (exp),
        .frac   (frac),
        .is_zero(is_zero),
        .is_inf (is_inf),
        .is_nan (is_nan)
    );

    fp16_pack u_pack (
        .sign   (sign),
        .exp_in (exp),
        .frac_in(frac),
        .is_zero(is_zero),
        .is_inf (is_inf),
        .is_nan (is_nan),
        .result (y)
    );

    initial begin
        fd = $fopen("txts/unpack_dump.txt", "w");

        for (int i = 0; i < 65536; i++) begin
            x = i[15:0];
            #1;  // let the combinational logic settle

            // NaN -> canonical NaN, everything else unchanged
            expected = ((&x[14:10]) && (|x[9:0])) ? 16'h7E00 : x;

            if (y !== expected) begin
                errors++;
                if (errors <= 10) $display("MISMATCH x=%04h y=%04h expected=%04h", x, y, expected);
            end

            $fdisplay(fd, "%04h %0d %0d %03h %0d %0d %0d", x, sign, exp, frac, is_zero, is_inf, is_nan);
        end

        $fclose(fd);

        if (errors == 0) $display("PASS: all 65536 patterns round-trip correctly");
        else $display("FAIL: %0d mismatches", errors);
        $finish;
    end
endmodule
