module test ();

    reg tclk = 0;
    reg treset = 0;
    reg [12:0] c= 0;
    wire [6:0] x;
    wire [5:0] y;

top TOP (
     treset,
     tclk,
      clk2,
      clk4,
      clk5,
      clk8
);

xy XY (
    c,
    x,
    y
);

initial begin
    tclk = 0;
    treset = 1;#1;
    tclk = 1;#1;
    tclk = 0;#1;
    treset = 0;#1;
    repeat (50) begin tclk <= ~tclk; #1; end

    tclk = 1;
    treset = 1;#1;
    tclk = 0;#1;
    tclk = 1;#1;
    treset = 0;#1;
    repeat (50) begin tclk <= ~tclk; #1; end


    c = 0; #1;
    c = 79; #1;
    c = 80; #1;
    c = 81; #1;
    c = 159; #1;
    c = 160; #1;
    c = 161; #1;

    $finish;

end

initial begin
    $dumpfile("top_tb.vcd");
    $dumpvars(0, test);
end






endmodule