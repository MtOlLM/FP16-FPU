`timescale 1ns / 1ps

module fp16_fpu_tb;
    logic [ 1:0] op;
    logic [15:0] a;
    logic [15:0] b;
    logic [15:0] y;
    logic [15:0] expected;

    int errors = 0;
    int tests = 0;
    int cycles;
    int fd;

    fp16_fpu dut (
        .op    (op),
        .a     (a),
        .b     (b),
        .result(y)
    );

    initial begin
        if ($test$plusargs("wave")) begin
            $dumpfile("vcds/fp16_fpu_tb_wave.vcd");
            $dumpvars(0, fp16_fpu_tb);
        end

        fd = $fopen("txts/fp16_fpu_vectors.txt", "r");
        if (fd == 0) begin
            $display("ERROR: cannot open txts/fp16_fpu_vectors.txt");
            $finish;
        end

        while ($fscanf(
            fd, "%h %h %h %h\n", op, a, b, expected
        ) == 4) begin
            #1; // let the combinational logic settle
            tests++;

            if (y !== expected) begin
                errors++;
                if (errors <= 100)
                    $display("MISMATCH op=%0d a=%04h b=%04h y=%04h expected=%04h", op, a, b, y, expected);
            end

            if (tests == 2000) $dumpoff;
        end
        $fclose(fd);

        if (errors == 0) $display("PASS: %0d tests", tests);
        else $display("FAIL: %0d mismatches out of %0d tests", errors, tests);
        $finish;
    end
endmodule
