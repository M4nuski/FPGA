module xy 
( 
    input  [12:0] cursor,
    output [6:0] X,
    output [5:0] Y
);

assign X = cursor - (Y * 80);
assign Y = cursor / 80;

endmodule