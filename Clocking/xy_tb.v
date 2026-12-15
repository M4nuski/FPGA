//PS C:\Dropbox\Prog\FPGA\Clocking> C:/Apps/oss-cad-suite/bin/iverilog.exe -o xy_tb.sim  xy_tb.v
//PS C:\Dropbox\Prog\FPGA\Clocking> C:/Apps/oss-cad-suite/bin/vvp xy_tb.sim     

module test ();

    reg [12:0] c = 0;
    wire [6:0] x;
    wire [5:0] y;

xy XY (
    c,
    x,
    y
);

    reg [5:0] line;
    wire [12:0] offset;

LUT_test luttest (
    line,
    offset
);

initial begin
     c = 0; #1; $display("CL %d, XL %d, Y: %d", c, x, y);
    c = 79; #1; $display("CL %d, XL %d, Y: %d", c, x, y);
    c = 80; #1; $display("CL %d, XL %d, Y: %d", c, x, y);
    c = 81; #1; $display("CL %d, XL %d, Y: %d", c, x, y);
    c = 159; #1; $display("CL %d, XL %d, Y: %d", c, x, y);
    c = 160; #1; $display("CL %d, XL %d, Y: %d", c, x, y);
    c = 161; #1; $display("CL %d, XL %d, Y: %d", c, x, y);

    line = 0; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 1; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 2; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 3; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 9; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 10; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 11; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 59; #1; $display("Line: %d, Offset: %d", line, offset);
    line = 60; #1; $display("Line: %d, Offset: %d", line, offset); // 1 0010 1100 0000

    $finish;
end

initial begin
    //$dumpfile("xy_tb.vcd");
    //$dumpvars(0, test);
end

endmodule


module xy 
( 
    input  [12:0] cursor,
    output [6:0] X,
    output [5:0] Y
);

assign X = cursor - (Y * 80);
assign Y = cursor / 80;

endmodule

module LUT_test
(
    input [5:0] line,
    output [12:0] offset
);
wire [12:0] LUT [63:0];

assign offset = LUT[line];

generate
genvar i;
    for (i = 0; i < 64; i = i + 1) begin
        assign LUT[i] = 15'd80 * i;
    end
endgenerate

endmodule

