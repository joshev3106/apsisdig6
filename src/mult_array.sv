`timescale 1ns/1ps

module mult_array #(parameter N = 12) (
  input clk, rst, start, input signed [N-1:0] a, b,
  output done, output signed [2*N-1:0] p
);
  mult_top #(.N(N), .ARCH(0)) u (.clk(clk), .rst(rst), .start(start), .a(a), .b(b), .done(done), .p(p));
endmodule
