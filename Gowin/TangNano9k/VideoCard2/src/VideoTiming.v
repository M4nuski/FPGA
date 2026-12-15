`default_nettype wire

// on negedge update counters and states
// on posedge latch values to outputs

// VGA video interface timing
// 640x480 pixels

module video_timing_480DMT (
    input Resetn,
    input PixelClk,

    output reg HSYNC,
    output reg VSYNC,
    output HPOL,
    output VPOL,    

    output reg DE,
    output reg HDE,
    output reg VDE,

    output reg [9:0] COL, // 0-639
    output reg [8:0] LINE, // 0-479

    output reg [6:0] COLd5, // 0-127
    output reg [6:0] LINEd5 // 0-95
);

    assign HPOL = 1'b1; // neg
    assign VPOL = 1'b1; // neg

    parameter H_Sync        = 10'd96;
    parameter H_BackPorch   = 10'd48;   // 40BackPorch + 8LeftBlank
    parameter H_Valid       = 10'd640;
    parameter H_FrontPorch  = 10'd16;   // 8RightBlank + 8FrontPorch
    parameter H_Total       = H_Sync + H_BackPorch + H_Valid + H_FrontPorch - 10'd1; // 800-1

    parameter V_Sync        = 10'd2;
    parameter V_BackPorch   = 10'd33;   // 25BackPorch + 8TopBlank
    parameter V_Valid       = 10'd480; 
    parameter V_FrontPorch  = 10'd10;   // 8BottomBlank + 2FrontPorch  
    parameter V_Total       = V_Sync + V_BackPorch + V_Valid + V_FrontPorch - 10'd1; // 525-1

    reg [9:0] H_Count;
    reg [9:0] V_Count;

    reg [6:0] COLd5_a; // 0-127
    reg [6:0] LINEd5_a; // 0-95

    reg [2:0] COLd5_count;
    reg [2:0] LINEd5_count;

    wire hde = (H_Count >= (H_Sync + H_BackPorch)) & (H_Count < (H_Sync + H_BackPorch + H_Valid));
    wire vde = (V_Count >= (V_Sync + V_BackPorch)) & (V_Count < (V_Sync + V_BackPorch + V_Valid));

    wire [9:0] COL_w = H_Count - (H_Sync + H_BackPorch);
    wire [9:0] LINE_w = V_Count[8:0] - (V_Sync + V_BackPorch);

   always @( negedge PixelClk  ) begin
        VSYNC <= (V_Count < V_Sync);
        HSYNC <= (H_Count < H_Sync);

        HDE <= hde;
        VDE <= vde;
        DE  <= hde & vde;

        COL  <= COL_w[9:0];
        LINE <= LINE_w[8:0];

        COLd5 <= COLd5_a;
        LINEd5 <= LINEd5_a;
    end

    always @( posedge PixelClk or negedge Resetn ) begin
        if (!Resetn) begin
            H_Count <= 10'd0;
            V_Count <= 10'd0;

            COLd5_a <= 0;
            LINEd5_a <= 0;
            COLd5_count <= 0;
            LINEd5_count <= 0;
        end else begin            
            if (H_Count != H_Total) begin
                H_Count <= H_Count + 10'd1;
                if (HDE & (COLd5_count == 4)) begin
                    COLd5_a <= COLd5_a + 7'd1;
                    COLd5_count <= 0;
                end else if (HDE) COLd5_count <= COLd5_count + 3'd1;
                
            end else begin
                H_Count <= 10'd0;
                COLd5_a <= 0;
                COLd5_count <= 0;
                if (V_Count != V_Total) begin
                    V_Count <= V_Count + 10'd1;

                    if (VDE & (LINEd5_count == 4)) begin
                        LINEd5_a <= LINEd5_a + 7'd1;
                        LINEd5_count <= 0;
                    end else if (VDE) LINEd5_count <= LINEd5_count + 3'd1;

                end else begin
                    V_Count <= 10'd0;
                    LINEd5_a <= 0;
                    LINEd5_count <= 0;
                end
            end 
        end
    end

endmodule



// VGA video interface timing
// 1280x720 pixels
module video_timing_720DMT (
    input Resetn,
    input PixelClk,

    output reg HSYNC,
    output reg VSYNC,
    output HPOL,
    output VPOL,    

    output reg DE,
    output reg HDE,
    output reg VDE,

    output reg [10:0] COL, // 0-1279
    output reg [ 9:0] LINE, // 0-719

    output reg [7:0] COLd5, // 0-255
    output reg [7:0] LINEd5 // 0-143
);
    assign HPOL = 1'b0; // pos
    assign VPOL = 1'b1; // neg

    parameter H_Sync        = 11'd40;
    parameter H_BackPorch   = 11'd220;   // BackPorch + LeftBlank
    parameter H_Valid       = 11'd1280;
    parameter H_FrontPorch  = 11'd110;   // RightBlank + FrontPorch
    parameter H_Total       = H_Sync + H_BackPorch + H_Valid + H_FrontPorch - 11'd1;

    parameter V_Sync        = 10'd5;
    parameter V_BackPorch   = 10'd20;   // BackPorch + TopBlank
    parameter V_Valid       = 10'd720; 
    parameter V_FrontPorch  = 10'd5;    // BottomBlank + FrontPorch  
    parameter V_Total       = V_Sync + V_BackPorch + V_Valid + V_FrontPorch - 10'd1;

    reg [10:0] H_Count;
    reg [ 9:0] V_Count;

    reg [7:0] COLd5_a; // 0-255
    reg [7:0] LINEd5_a; // 0-143

    reg [2:0] COLd5_count;
    reg [2:0] LINEd5_count;

    wire hde = (H_Count >= (H_Sync + H_BackPorch)) & (H_Count < (H_Sync + H_BackPorch + H_Valid));
    wire vde = (V_Count >= (V_Sync + V_BackPorch)) & (V_Count < (V_Sync + V_BackPorch + V_Valid));

   always @( negedge PixelClk  ) begin
        VSYNC <= (V_Count < V_Sync);
        HSYNC <= (H_Count < H_Sync);

        HDE <= hde;
        VDE <= vde;
        DE  <= hde & vde;

        COL  <= H_Count - (H_Sync + H_BackPorch);
        LINE <= V_Count - (V_Sync + V_BackPorch);

        COLd5 <= COLd5_a;
        LINEd5 <= LINEd5_a;
    end

    always @( posedge PixelClk or negedge Resetn ) begin
        if (!Resetn) begin
            H_Count <= 11'b0;
            V_Count <= 10'b0;

            COLd5_a <= 0;
            LINEd5_a <= 0;
            COLd5_count <= 0;
            LINEd5_count <= 0;

        end else begin            
            if (H_Count != H_Total) begin
                H_Count <= H_Count + 11'd1;

                if (HDE & (COLd5_count == 4)) begin
                    COLd5_a <= COLd5_a + 8'd1;
                    COLd5_count <= 0;
                end else if (HDE) COLd5_count <= COLd5_count + 3'd1;
                
            end else begin
                H_Count <= 11'd0;

                COLd5_a <= 0;
                COLd5_count <= 0;
                if (V_Count != V_Total) begin
                    V_Count <= V_Count + 10'd1;
     
                    if (VDE & (LINEd5_count == 4)) begin
                        LINEd5_a <= LINEd5_a + 8'd1;
                        LINEd5_count <= 0;
                    end else if (VDE) LINEd5_count <= LINEd5_count + 3'd1;

                end else begin
                    V_Count <= 11'd0;

                    LINEd5_a <= 0;
                    LINEd5_count <= 0;
                end
            end 
        end
    end

endmodule