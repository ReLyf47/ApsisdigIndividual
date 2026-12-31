`timescale 1ns/1ps
module tb_mul_serial;
    reg clk = 0, rst_n = 0, start = 0;
    reg signed [16:0] a;
    reg [7:0] b;
    wire done;
    wire signed [24:0] p;
    integer i, j, n = 0;
    reg exhaustive;
    reg signed [24:0] want;

    always #40.69 clk = ~clk;
    mul_serial #(.AW(17)) dut (.clk(clk), .rst_n(rst_n), .start(start),
        .a(a), .b(b), .done(done), .p(p));

    // Use vvp -N so $stop returns a failing exit status.
    task check;
        input ok;
        input [8*48-1:0] test;
        begin
            if (ok !== 1'b1) begin
                $display("FAIL %0s at %0t: done=%b p=%0d", test, $time, done, p);
                $stop;
                $finish;
            end
        end
    endtask

    task check_product;
        input retry_busy;
        integer cycle;
        reg signed [16:0] lhs;
        reg [7:0] rhs;
        begin
            lhs = a;
            rhs = b;
            want = a * $signed({1'b0, b});
            start = 1;
            // Sample after each rising edge. Cycle 5 is also the timeout.
            for (cycle = 1; cycle <= 5; cycle = cycle + 1) begin
                @(negedge clk);
                if (done !== (cycle == 5) || (cycle == 5 && p !== want)) begin
                    $display("%0d x %0d = %0d, cycle %0d", lhs, rhs, want, cycle);
                    check(0, "product or latency");
                end
                start = retry_busy && (cycle == 2);
                if (cycle == 1) begin
                    a = retry_busy ? 17'd7 : $random;
                    b = retry_busy ? 8'd3 : $random;
                end
            end
        end
    endtask

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("mul_serial.vcd");
            $dumpvars(0, dut);
        end
        a = 0;
        b = 0;
        repeat (3) @(negedge clk);
        check(!done && p == 0, "initial reset");
        rst_n = 1;

        // Pulse start on cycle 3 with new operands. Accept the next job on cycle 6.
        a = -12345; b = 200; check_product(1);
        a = 65535;  b = 255; check_product(1);
        $display("PASS back-to-back products, ignored start while busy");

        rst_n = 0;
        start = 1;
        #1;
        check(done && p == want, "synchronous reset before clock");
        @(negedge clk);
        check(!done && p == 0, "reset overrides start");
        rst_n = 1;
        a = -65536; b = 255;
        @(negedge clk);
        start = 0;
        @(negedge clk);
        rst_n = 0;
        @(negedge clk);
        check(!done && p == 0, "reset during operation");
        rst_n = 1;
        repeat (5) begin
            @(negedge clk);
            check(!done && p == 0, "cancelled operation");
        end
        $display("PASS synchronous reset, cancellation and idle");
        if ($test$plusargs("vcd")) $dumpoff;

        // Default: original 256 x 24 regression. +exhaustive: all 17-bit patterns.
        exhaustive = $test$plusargs("exhaustive");
        for (i = 0; i < 256; i = i + 1) begin
            for (j = 0; j < (exhaustive ? 131072 : 24); j = j + 1) begin
                if (exhaustive)
                    a = j[16:0];
                else case (j)
                    0: a = 17'h0ffff;
                    1: a = 17'h10000;
                    2: a = 0;
                    3: a = 1;
                    4: a = -1;
                    default: a = $random;
                endcase
                b = i;
                check_product(0);
                @(negedge clk);
                check(!done && p == want, "one-cycle done and result hold");
                n = n + 1;
            end
        end
        $display("PASS mul_serial: %0d products, 0 wrong, each 5 clk", n);
        $finish;
    end
endmodule
