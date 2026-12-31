`timescale 1ns/1ps

module mul_serial #(parameter AW = 17) (
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 start,
    input  wire signed [AW-1:0] a,
    input  wire [7:0]           b,
    output reg                  done,
    output reg signed [AW+7:0]  p
);
    reg signed [AW+7:0] multiplicand;
    reg [7:0] multiplier;
    reg [2:0] remaining;

    localparam signed [AW+7:0] ZERO = 0;
    wire signed [AW+7:0] add0 = multiplier[0] ? multiplicand : ZERO;
    wire signed [AW+7:0] add1 = multiplier[1] ? (multiplicand <<< 1) : ZERO;

    always @(posedge clk) begin
        if (!rst_n) begin
            multiplicand <= 0;
            multiplier <= 0;
            remaining <= 0;
            done <= 0;
            p <= 0;
        end else begin
            done <= (remaining == 3'd1);

            if (remaining != 0) begin
                p <= p + add0 + add1;
                multiplicand <= multiplicand <<< 2;
                multiplier <= multiplier >> 2;
                remaining <= remaining - 1'b1;
            end else if (start) begin
                multiplicand <= {{8{a[AW-1]}}, a};
                multiplier <= b;
                remaining <= 3'd4;
                p <= 0;
            end
        end
    end
endmodule
