`default_nettype wire

// Hybrid mode video card 
// VGA 640x480 / HD 1280x720 (div to at most 640x360)

// CPU8 interface

// 4 step pipeline

// Text Layer, 8x8 and 8x16
// Bitmap Layer, 4bpp, double buffered

module top
(
    // clock
    input XTAL_IN, // 27Mhz

    // VGA signals with RGB565 colors
    output reg [4:0] RGB_R_out,
    output reg [5:0] RGB_G_out,
    output reg [4:0] RGB_B_out,
    output reg SYNC_H_out,
    output reg SYNC_V_out,

    // CPU8 interface
    inout [7:0] data,
    input [4:0] address,
    input WRn,
    input RDn,

    // debug
    output reg led,
    output busy,
    input test0,
    input test1,
    input debug0, 
    input debug1

);

assign data = (RDn == 0) ? outputData : 8'bzzzzzzzz;

// Clock generation

wire clkout126, lock126;
Gowin_rPLL_126 pll_27_126( // 27MHz to 126MHz
    .clkout(clkout126), //output clkout
    .lock(lock126), //output lock
    .clkin(XTAL_IN) //input clkin
);

wire clock25;
Gowin_CLKDIV div_126_25( // 126MHz to 25.2MHz
    .clkout(clock25), //output clkout
    .hclkin(clkout126), //input hclkin
    .resetn(lock126) //input resetn
);

wire clock74, lock74;
Gowin_rPLL_74p25 pll_27_74( // 27MHz to 74.25MHz
    .clkout(clock74), //output clkout
    .lock(lock74), //output lock
    .clkin(XTAL_IN) //input clkin
);

wire pllLocked = lock74 & lock126;


reg videoMode = 0;
//wire videoMode = debug0;


// Clock selection


wire videoClock = videoMode ? clock74 : clock25;
wire textRAMClock = videoMode ? ~clock74 : clock25;


// Video Signal and Timing


wire HSYNC_480, VSYNC_480, HPOL_480, VPOL_480;
wire DE_480, HDE_480, VDE_480;
wire [ 9:0] COL_480;
wire [ 8:0] LINE_480;
wire [ 6:0] COLd5_480;
wire [ 6:0] LINEd5_480;
video_timing_480DMT video_VGA(
    pllLocked,
    clock25,

    HSYNC_480,
    VSYNC_480,
    HPOL_480,
    VPOL_480, 

    DE_480,
    HDE_480,
    VDE_480,

    COL_480,
    LINE_480,
    COLd5_480,
    LINEd5_480
);

wire HSYNC_720, VSYNC_720, HPOL_720, VPOL_720;
wire DE_720, HDE_720, VDE_720;
wire [10:0] COL_720;
wire [ 9:0] LINE_720;
wire [ 7:0] COLd5_720;
wire [ 7:0] LINEd5_720;
video_timing_720DMT video_HD (
    pllLocked,
    clock74,

    HSYNC_720,
    VSYNC_720,
    HPOL_720,
    VPOL_720, 

    DE_720,
    HDE_720,
    VDE_720,

    COL_720,
    LINE_720,
    COLd5_720,
    LINEd5_720
);

wire HSYNC = videoMode ? HSYNC_720 : HSYNC_480;
wire VSYNC = videoMode ? VSYNC_720 : VSYNC_480;
wire HPOL  = videoMode ? HPOL_720  : HPOL_480;
wire VPOL  = videoMode ? VPOL_720  : VPOL_480;
wire DE    = videoMode ? DE_720    : DE_480;
wire HDE   = videoMode ? HDE_720   : HDE_480;
wire VDE   = videoMode ? VDE_720   : VDE_480;
wire [10:0] COL  = videoMode ? COL_720  : { 1'b0, COL_480 };
wire [ 9:0] LINE = videoMode ? LINE_720 : { 1'b0, LINE_480};
wire [ 7:0] COLd5  = videoMode ? COLd5_720  : { 1'b0, COLd5_480 };
wire [ 7:0] LINEd5 = videoMode ? LINEd5_720 : { 1'b0, LINEd5_480};


wire [6:0] widthMux [7:0];
assign widthMux[0] = 7'd79;
assign widthMux[1] = 7'd39;
assign widthMux[2] = 7'd19;
assign widthMux[3] = 7'd15;
assign widthMux[4] = 7'd79;
assign widthMux[5] = 7'd39;
assign widthMux[6] = 7'd31;
assign widthMux[7] = 7'd19;

localparam fixedTextWidth = 13'd80; // Text RAM Y length is always fixed at 80
wire [6:0] lineTextWidthMinus1 = widthMux[{videoMode, textResolution}]; // for cursor calculations


// X/Y resolution selectors


reg  [1:0] textResolution = 0;
reg        bitmapResolution = 0;
wire [1:0] expBitmapResolution = {1'b1, bitmapResolution};

wire [9:0] xMux [4:0]; // 1024 max
assign xMux[0] = COL[ 9:0]; // div 1
assign xMux[1] = COL[10:1]; // div 2
assign xMux[2] = { 1'b0, COL[10:2]}; // div 4
assign xMux[3] = { 2'b0, COLd5};     // div 5
assign xMux[4] = { 2'b0, COL[10:3]}; // div 8

wire [8:0] yMux [4:0]; // 512 max
assign yMux[0] = LINE[8:0]; // div 1
assign yMux[1] = LINE[9:1]; // div 2
assign yMux[2] = { 1'b0, LINE[9:2]}; // div 4
assign yMux[3] = { 1'b0, LINEd5};    // div 5
assign yMux[4] = { 2'b0, LINE[9:3]}; // div 8

wire [9:0] textX   = videoMode ? xMux[     textResolution+1] : xMux[     textResolution];
wire [8:0] textY   = videoMode ? yMux[     textResolution+1] : yMux[     textResolution];
wire [9:0] bitmapX = videoMode ? xMux[expBitmapResolution+1] : xMux[expBitmapResolution];
wire [8:0] bitmapY = videoMode ? yMux[expBitmapResolution+1] : yMux[expBitmapResolution];


// Video compositon


reg fontBit = 0;
wire [15:0] RGB_out = fontBit ? fontColor : (bitmapColor | testColor);


// Video pipelining and output


reg SYNC_HDElay1, SYNC_HDElay2, SYNC_HDElay3;
reg SYNC_VDElay1, SYNC_VDElay2, SYNC_VDElay3;
reg DE_out, DE_delay1, DE_delay2;

always @(posedge videoClock) begin
    SYNC_H_out   <= SYNC_HDElay3;
    SYNC_HDElay3 <= SYNC_HDElay2;
    SYNC_HDElay2 <= SYNC_HDElay1;
    SYNC_HDElay1 <= HSYNC ^ HPOL; // apply sync polarity

    SYNC_V_out   <= SYNC_VDElay3;
    SYNC_VDElay3 <= SYNC_VDElay2;
    SYNC_VDElay2 <= SYNC_VDElay1;
    SYNC_VDElay1 <= VSYNC ^ VPOL; // apply sync polarity
    
    RGB_B_out <= !DE_out ? 5'd0 : RGB_out[ 4: 0]; // apply blanking
    RGB_G_out <= !DE_out ? 6'd0 : RGB_out[10: 5];
    RGB_R_out <= !DE_out ? 5'd0 : RGB_out[15:11];
    DE_out    <= DE_delay2;
    DE_delay2 <= DE_delay1;
    DE_delay1 <= DE;
end


// Test pattern generation


wire test_en = test0 | test1;
wire test_checker_en = ~test0 & test1;
wire test_grid_en = test0 & test1;

wire [9:0] xLast = 10'd639;
wire [8:0] yLast = videoMode ? 9'd359 : 9'd479;
wire [9:0] testX = videoMode ?  COL[10:1] :  COL[9:0];
wire [8:0] testY = videoMode ? LINE[ 9:1] : LINE[8:0];

wire test_checker = test_checker_en & (testX[4] ^ testY[4]);
wire test_grid = test_grid_en & ((testX[3:0] == 4'd0) | (testY[3:0] == 4'd0));
wire test_R = ((testX == 0) | (testX == xLast));
wire test_G = ((testY[7:0] == yLast[8:1]) | (testX[8:0] == xLast[9:1]));
wire test_B = ((testY == 0) | (testY == yLast));
reg [15:0] testColor, RGB_delay1, RGB_delay2;

always @(posedge videoClock) begin
    // step 1
    RGB_delay1[ 4: 0] <= (test_en & test_R) ?  5'b11111 : ((test_checker | test_grid) ?  5'b00111 :0);
    RGB_delay1[10: 5] <= (test_en & test_G) ? 6'b111111 : ((test_checker | test_grid) ? 6'b001111 :0);
    RGB_delay1[15:11] <= (test_en & test_B) ?  5'b11111 : ((test_checker | test_grid) ?  5'b00111 :0);
    // step 2
    RGB_delay2 <= RGB_delay1;
    // step 3
    testColor <= RGB_delay2;
    // step 4 is output composer

// Text Layer
// step 1 charIndex = textRAM[displaylocation]
// step 2 bitmap = fontROM[charIndex + displaylocation]
// step 3 fontBit = carret ^ bitmap[displaylocation]

// Bitmap Layer
// step 1 bitmapIndex = bitmapRAM[displaylocation] 
// step 2 bufferRGB = palette[bitmapIndex]
// step 3 bitmapRGB = bufferRGB

// Composition and timing
// step 1 sync1 = sync
// step 2 sync2 = sync1
// step 3 sync3 = sync2
// step 4 outputRGB = DE & (fontBit ? fontcolor : bitmapRGB) 
//        outputsync = sync3

end


// CPU8 interface


reg [4:0] inputAddress;
reg [7:0] inputData;
reg [7:0] outputData;
reg [3:0] WRnSR = 4'b1111;
//reg [3:0] RDnSR = 4'b1111;
reg       Busy = 0;
reg [15:0] newColor;
reg textClearing = 0;
reg [7:0] textDataIn;
reg bitmapClearing = 0;
assign busy = textClearing | bitmapClearing | textScrolling;

reg [1:0] bitmapBufferMode = 0;
reg       bitmapWriteIfHigher = 0;
reg [3:0] bitmapCursorMode = 0;
//	b2 Auto posX
//	b3 Auto posY
//	b4 Inc/Dec posX
//	b5 Inc/Dec posY
wire [15:0] bitmapCursorNext = { bitmapCursorNextY, bitmapCursorNextX } ;
wire [ 7:0] bitmapCursorNextX = bitmapCursorMode[0] ? bitmapCursorNextAutoX : bitmapCursor[ 7:0];
wire [ 7:0] bitmapCursorNextY = bitmapCursorMode[1] ? bitmapCursorNextAutoY : bitmapCursor[15:8];
wire [ 7:0] bitmapCursorNextAutoX = bitmapCursorMode[2] ? bitmapCursor[ 7:0] - 8'd1 : bitmapCursor[ 7:0] + 8'd1;
wire [ 7:0] bitmapCursorNextAutoY = bitmapCursorMode[3] ? bitmapCursor[15:8] - 8'd1 : bitmapCursor[15:8] + 8'd1;

reg bitmapConditionalWrite = 0;



always @(posedge XTAL_IN) begin
    WRnSR <= { WRnSR[2:0], WRn };
    //RDnSR <= { RDnSR[2:0], RDn };
    inputAddress <= address;
    inputData <= data;

    if (WRnSR == 4'b0001) begin
        case (inputAddress)


        // Global register


        5'h00: videoMode <= inputData[0];//VideoControl
        //5'h01:


        // Text mode registers 


        5'h02: begin //TextControl       
            fontSize       <= inputData[0];  //	b0 Font type 8x8 / 16x8    
            caretInc       <= inputData[1]; //	b1 Auto Inc Off / Auto Inc On     
            caretBlink     <= inputData[2]; //	b2 Blink Off / Blink On      
            caretMode      <= inputData[4:3];
            // b5
            textResolution <= inputData[7:6];//	b6 B7 Text Resolution
        end
        5'h03: begin // TextCommand
            if (inputData == 8'h00) begin //	00 Clear Screen   0.19ms at 27MHz
                textClearing <= 1;
                textCounter <= 0;
                textCursor <= 0;
                textDataIn <= 0;
            end else if (inputData == 8'h01) begin //	01 Home
                textCursor <= 0;
            end else if (inputData == 8'h02) begin //	02 Scroll Screen 1 line
                textScrolling <= 1;
                textCounter <= 0;
                textDataIn <= 0;
                textCursorLast <= fixedTextWidth;
                if (textCursor >= fixedTextWidth) textCursor <= textCursor - fixedTextWidth;
            end
        end
        5'h04: begin
            textRAMwrite <= 1;
            textDataIn <= inputData;
            if (caretInc) begin
                if (textCursorX == lineTextWidthMinus1) textCursor <= textCursor - lineTextWidthMinus1 + fixedTextWidth; else textCursor <= textCursor + 13'd1; 
            end
            textCursorLast <= textCursor;
        end
        5'h05: begin // same as 0x04
            textRAMwrite <= 1;
            textDataIn <= inputData;
            if (caretInc) begin
                if (textCursorX == lineTextWidthMinus1) textCursor <= textCursor - lineTextWidthMinus1 + fixedTextWidth; else textCursor <= textCursor + 13'd1; 
            end
            textCursorLast <= textCursor;
        end

        5'h06: textCursor <= (textCursorY * fixedTextWidth) + inputData; // CursorX            
        5'h07: textCursor <= (inputData * fixedTextWidth) + textCursorX; // CursorY 
        5'h08: fontColor[15:8] <= inputData;
        5'h09: fontColor[ 7:0] <= inputData;
        //5'h0A:
        //5'h0B:
        5'h0C: fontAddressIn[12:8] <= inputData[4:0];  // FontAddressHigh
        5'h0D: fontAddressIn[ 7:0] <= inputData;  // FontAddressLow
        5'h0E: begin // FontData (duplicated to allow 6301 Double Accumulator Store)
            fontDataIn <= inputData;  
            fontRAMwrite <= 1;
        end
        5'h0F: begin // FontData
            fontDataIn <= inputData;  
            fontRAMwrite <= 1;
        end


        // Bitmap registers


        5'h10: begin // BitmapControl
            bitmapBufferMode <= inputData[1:0];
            bitmapCursorMode <= inputData[5:2];
            bitmapWriteIfHigher <= inputData[6];
            bitmapResolution <= inputData[7]; 
        end

        5'h11: begin // BitmapCommand
            if (inputData == 8'h00) begin  //	00 Clear display buffer   1.4ms at 27MHz               
                bitmapClearing <= 1;
                bitmapCounter <= 0;
                bitmapCursor <= 0;
                bitmapDataIn <= 0;
                bitmapClearSelector <= 0;
            end else if (inputData == 8'h01) begin  //	01 Clear write buffer               
                bitmapClearing <= 1;
                bitmapCounter <= 0;
                bitmapCursor <= 0;
                bitmapDataIn <= 0;
                bitmapClearSelector <= 1;
            end else if (inputData == 8'h02) begin  //	02 Swap buffers immediate             
                bitmapBufferSelector <= ~bitmapBufferSelector;
            end else if (inputData == 8'h03) begin  //  03 Swap buffers next VSync            
                bitmapSwapNext <= 1;
            end
        end 

        5'h12: begin // BitmapData            
            bitmapCursorLast <=  bitmapCursor;
            bitmapCursor <= bitmapCursorNext;
            bitmapDataIn <= inputData[3:0]; 
            if (bitmapWriteIfHigher == 0) bitmapRAMwrite <= 1; else bitmapConditionalWrite <= 1;
        end
        5'h13: begin // BitmapData same as 0x12
            bitmapCursorLast <=  bitmapCursor;
            bitmapCursor <= bitmapCursorNext;
            bitmapDataIn <= inputData[3:0]; 
            if (bitmapWriteIfHigher == 0) bitmapRAMwrite <= 1; else bitmapConditionalWrite <= 1;
        end

        //5'h14:
        5'h15: bitmapCursor[ 7:0] <= inputData; // BitmapPositionX
        //5'h16:
        5'h17: bitmapCursor[15:8] <= inputData; // BitmapPositionY

        5'h18: newColor[15:8] <= inputData; //BitmapPaletteHigh (565)
        5'h19: newColor[ 7:0] <= inputData; //BitmapPaletteLow
        5'h1A: palette[inputData[3:0]] <= newColor;//BitmapPaletteIndex writes will set palette colors at Index per High and Low values

        //5'h1B:
        //5'h1C:
        //5'h1D:
        //5'h1E:
        //5'h1F:
        endcase

    end else if (RDn == 0) begin // BUS READ
        case (inputAddress)
        5'h00: outputData <= { busy, 1'b0, VSYNC, HSYNC, 1'b0, 1'b0, 1'b0, videoMode };

        5'h02: begin //TextControl       
            outputData[0]   <= fontSize;  //	 b0 Font type 8x8 / 16x8       
            outputData[1]   <= caretInc;   // 	 b1 Auto Inc Off / Auto Inc On     
            outputData[2]   <= caretBlink; // 	 b2 Blink Off / Blink On      
            outputData[4:3] <= caretMode;  //    b3 b4 Caret Mode
            outputData[7:6] <= textResolution;// b6 b7 Text Resolution
        end

        5'h06: outputData <= textCursorX; // CursorX
        5'h07: outputData <= textCursorY; // CursorY     

        5'h08: outputData <= fontColor[15:8];
        5'h09: outputData <= fontColor[ 7:0]; 

        5'h10: begin // BitmapControl
            outputData[1:0] <= bitmapBufferMode;
            outputData[5:2] <= bitmapCursorMode;
            outputData[6]   <= bitmapWriteIfHigher;
            outputData[7]   <= bitmapResolution; 
        end

        //5'h14:
        5'h15: outputData <= bitmapCursor[ 7:0]; // BitmapPositionX
        //5'h16:
        5'h17: outputData <= bitmapCursor[15:8]; // BitmapPositionY

        endcase
        

    end else begin // end RD

        if (textClearing) begin
            if (textCounter != 4800) textCounter <= textCounter + 13'd1; else textClearing <= 0;
        end 

        if (textScrolling) begin
            if (textCounter != 4800-80) begin
                textCounter <= textCounter + 13'd1;
                textCursorLast <= textCursorLast + 13'd1;
            end else begin
                textScrolling <= 0;
                textClearing <= 1; // clear the last line
            end
        end

        if (bitmapClearing) begin
            if (bitmapCounter != 36864) bitmapCounter <= bitmapCounter + 16'd1; else begin
                bitmapClearing <= 0;
                bitmapCursor <= 0;
            end
        end

        if (bitmapConditionalWrite) begin
            if (bitmapDataReadBack[3:0] < bitmapDataIn[3:0]) bitmapRAMwrite <= 1;
            bitmapConditionalWrite <= 0;
        end else bitmapRAMwrite <= 0;

        textRAMwrite <= 0;        
        fontRAMwrite <= 0;
        if (bitmapSwapNext & VSYNC) begin
            bitmapBufferSelector <= ~bitmapBufferSelector;
            bitmapSwapNext <= 0;
        end
    end


//textResolution <= {debug2, debug1};
end


// Text generator


reg [23:0] blinkCount = 0;
always @(posedge XTAL_IN) begin
    led <= blinkCount[23];
    blinkCount <= blinkCount + 24'd1;
end

reg         fontSize = 1; // 0:8x8, 1:8x16
reg  [12:0] textOutAddress; // max 4799
reg  [12:0] fontAddressIn;
wire [ 7:0] textDataOut; // max 255
//reg [ 7:0] textDataOut ;
reg  [ 7:0] textCharIndex = 0;
reg  [15:0] fontColor = 16'b1111111111111111; //16'b0111101111101111;
reg  [ 2:0] fontBitAddress, fontBitAddress2, fontBitAddress3, fontBitAddress4;
reg  [12:0] fontRAMaddress;
wire [ 7:0] fontDataOut;
reg  [ 7:0] fontDataIn;
reg         fontRAMwrite = 0;
reg  [ 7:0] fontDataOut2, fontDataOut3;
reg  [ 2:0] textX20;
reg  [ 3:0] textY30;

reg  [1:0] caretMode = 0;
// 00 Off
// 01 Horizontal
// 10 Vertical
// 11 Block
wire caretVisible = caretMode != 2'b00;
reg  caretBlink = 1;
reg  caretInc = 1;


reg  [12:0] textCursor;
reg  [12:0] textCursorLast;
wire [12:0] textCursorXCalc = textCursor - (textCursorY * fixedTextWidth);
wire [ 6:0] textCursorX = textCursorXCalc[6:0];
wire [12:0] textCursorYCalc = textCursor / fixedTextWidth;
wire [ 5:0] textCursorY = textCursorYCalc[5:0];
reg  [12:0] textCounter = 4800;
reg         textRAMwrite = 0;
reg         textScrolling = 0;

//reg [0:63] font = 64'b1000100001000001101000000001000110001000000001011000001000010001;
//10001000
//01000001
//10100000
//00010001
//10001000
//00000101
//10000010
//00010001
// 8x8 64      
// 16x8 128


wire caretH = fontSize ? textY30 == 4'b1111 : textY30[2:0] == 3'b111;
wire caretV = textX20 == 3'b000;

wire caretGen = (caretH & caretMode[0]) | (caretV & caretMode[1]) | (caretMode == 2'b11);
//wire caretGen = cursorVertical ? (textX20 == 3'b000) : (fontSize ? textY30 == 4'b1111 : textY30[2:0] == 3'b111);
wire caretBit = ((caretVisible & !caretBlink) | (caretVisible & caretBlink & blinkCount[23])) & (textOutAddress == textCursor) & caretGen;
reg  caretBit2, caretBit3, caretBit4;

wire [12:0] textRAMaddressYselector = fontSize ? (textY[8:4] * fixedTextWidth)    : (textY[8:3] * fixedTextWidth);     // X/8 max 80, Y/8:16 max 60:30, address max 4800:2400  13bits
wire [15:0] fontAddress = fontSize ? {1'b0, textDataOut, textY30, textX20 } : { 2'b10, textDataOut, textY30[2:0], textX20 };
//                                 bank    char(256)  bm Y(16) bm X(8)       bank+pad   char(256)     bm Y(8)    bm X(8)

//wire [15:0] fontAddressMinus1 = fontAddress - 16'd1;

always @(posedge videoClock) begin    
    // step 1, textRAM address from screen X/Y position
    textOutAddress <= textX[9:3] + textRAMaddressYselector; // X/8 max 80, Y/8:16 max 60:30, address max 4800:2400  13bits
    textX20 <= textX[2:0];
    textY30 <= textY[3:0];

//textDataOut <= textX[3] ? 8'h41 : 8'h42;
    caretBit2 <= caretBit; // step 2 because it uses textOutAddress
    caretBit3 <= caretBit2; 
    caretBit4 <= caretBit3; 
    // step 2, fontROM address from textRAM char index output
    fontBitAddress <= ~fontAddress[ 2: 0]; 
    fontRAMaddress =   fontAddress[15: 3]; 

    fontDataOut2 <= fontDataOut;
    fontBitAddress2 <= fontBitAddress;

    fontBitAddress3 <= fontBitAddress2;

    fontBitAddress4 <= fontBitAddress3;

    // step 3, fontBit from fontROM font data output

    // step 4 is output composer
    fontBit <= fontDataOut2[videoMode ? fontBitAddress4 : fontBitAddress4] ^ (videoMode ? caretBit4 : caretBit4);
end


Gowin_SDPB_4800_8 textRAM(
    .dout(textDataOut), //output [7:0] dout textDataOut
    .clka(XTAL_IN), //input clka
    .cea(textClearing | textRAMwrite | textScrolling), //input cea
    .reseta(1'b0), //input reseta
    .clkb(textScrolling ? ~XTAL_IN : textRAMClock), //input clkb
    .ceb(1'b1), //input ceb
    .resetb(1'b0), //input resetb
    .oce(1'd1), //input oce
    .ada((textClearing | textScrolling) ? textCounter : textCursorLast), //input [12:0] ada
    .din(textScrolling ? textDataOut : textDataIn), //input [7:0] din
    .adb(textScrolling ? textCursorLast : textOutAddress) //input [12:0] adb
);

//    0 - 2047  8x8 CGA Font
// 2048 - 6143 8x16 VGA Font 0000100000000000

//2047 = 0x07FF = b'0000 0111 1111 1111'
//2048 = 0x0800 = b'0000 1000 0000 0000'
//6144 = 0x1800 = b'0001 1000 0000 0000'
//6143 = 0x17FF = b'0001 0111 1111 1111 bbbb b'
//2047 = 0x07FF = b'0000 0111 1111 1111'

Gowin_SDPB_6k_8 fontRAM(
    .dout(fontDataOut), //output [7:0] dout
    .clka(~XTAL_IN), //input clka
    .cea(fontRAMwrite), //input cea
    .reseta(1'b0), //input reseta
    .clkb(textRAMClock), //input clkb
    .ceb(1'b1), //input ceb
    .resetb(1'b0), //input resetb
    .oce(1'b1), //input oce
    .ada(fontAddressIn), //input [12:0] ada
    .din(fontDataIn), //input [7:0] din
    .adb(fontRAMaddress) //input [12:0] adb
);



// Bitmap generator


reg [15:0] palette[15:0];
// 8 step greyscale and 8 colors RGB palette 
initial begin
    palette[ 0] = 16'h0000;
    palette[ 1] = 16'h2124;
    palette[ 2] = 16'h4A49;
    palette[ 3] = 16'h6B6D;
    palette[ 4] = 16'h9492;
    palette[ 5] = 16'hB5B6;
    palette[ 6] = 16'hDEDB;
    palette[ 7] = 16'hFFFF;
    palette[ 8] = 16'h0000;
    palette[ 9] = 16'h001F;
    palette[10] = 16'h07E0;
    palette[11] = 16'h07FF;
    palette[12] = 16'hF800;
    palette[13] = 16'hF81F;
    palette[14] = 16'hFFE0;
    palette[15] = 16'hFFFF;
end

// amber palette
/*
    palette[ 0] = 16'h0000
    palette[ 1] = 16'h2000
    palette[ 2] = 16'h4080
    palette[ 3] = 16'h6080
    palette[ 4] = 16'h8900
    palette[ 5] = 16'hA900
    palette[ 6] = 16'hC980
    palette[ 7] = 16'hE980
    palette[ 8] = 16'hFA20
    palette[ 9] = 16'hFAA0
    palette[10] = 16'hFB20
    palette[11] = 16'hFBA0
    palette[12] = 16'hFC40
    palette[13] = 16'hFCC0
    palette[14] = 16'hFD40
    palette[15] = 16'hFDC0
*/

reg  [15:0] bitmapColor = 0;
wire [ 3:0] bitmapDataOut;
reg  [16:0] bitmapReadAddress;
reg  [ 3:0] bitmapColorIndex = 0;
reg  [15:0] bitmapCounter = 36864;
reg  [ 3:0] bitmapDataIn;
wire [ 3:0] bitmapDataReadBack;
reg  [15:0] bitmapCursor = 0;
reg  [15:0] bitmapCursorLast = 0;
wire [ 7:0] bitmapCursorX = bitmapCursor[ 7:0];
wire [ 7:0] bitmapCursorY = bitmapCursor[15:8];
reg         bitmapRAMwrite = 0;
reg         bitmapSwapNext = 0;
// with 2 frame buffers 73728 or 17 bits 
// offset is 144x256 ( Y 0-143 first buffer, Y 144-287 second buffer)

wire bitmapDoubleBuffered = (bitmapBufferMode != 2'b00);
reg  bitmapBufferSelector = 0;
reg  bitmapClearSelector = 0;// 0 is read/display buffer, 1 is write buffer

// single buffered  d=0
// s  RB WB CdB CdB0 CwB1
// 0  0  0  0   0    0  
// 1  0  0  0   0    0  

// double buffered  d=1
// s  RB WB CdB0 CwB1
// 0  0  1  0   1
// 1  1  0  1   0

wire bitmapReadBuffer  = bitmapDoubleBuffered & ( bitmapBufferSelector);
wire bitmapWriteBuffer = bitmapDoubleBuffered & (~bitmapBufferSelector);
wire bitmapClearBuffer = bitmapDoubleBuffered & (bitmapClearSelector ? bitmapWriteBuffer : bitmapReadBuffer);

wire [8:0] bitmapReadAddressY = bitmapReadBuffer ? ({1'b0, bitmapY[7:0]} + 9'd144) : {1'b0, bitmapY[7:0]};
//bitmapReadAddress is sync with videoClock

wire [ 8:0] bitmapWriteAddressY = bitmapWriteBuffer ? ({1'b0, bitmapCursorLast[15:8]} + 9'd144) : {1'b0, bitmapCursorLast[15:8]};
wire [16:0] bitmapWriteAddress = { bitmapWriteAddressY, bitmapCursorLast[7:0] };

wire [ 8:0] bitmapClearAddressY = bitmapClearBuffer ? ({1'b0, bitmapCounter[15:8]} + 9'd144) : {1'b0, bitmapCounter[15:8]};
wire [16:0] bitmapClearAddress = { bitmapClearAddressY, bitmapCounter[7:0] };

always @(posedge videoClock) begin    
    // step 1
    bitmapReadAddress <= { bitmapReadAddressY, bitmapX[7:0] };
    // step 2
    bitmapColorIndex <= bitmapDataOut;
    // step 3
    bitmapColor <= videoMode ? palette[bitmapColorIndex] : palette[bitmapDataOut];
    // step 4 is output composer
end


Gowin_DPB_73728_4 bitmapRAM(
    .cea(1'b1), //input cea
    .reseta(1'b0), //input reseta
    .wrea(bitmapClearing | bitmapRAMwrite), //input wrea
    .clka(~XTAL_IN), //input clka
    .ocea(1'b1), //input ocea
    .ada(bitmapClearing ? bitmapClearAddress : bitmapWriteAddress), //input [16:0] ada
    .dina(bitmapDataIn), //input [3:0] dina
    .douta(bitmapDataReadBack), //output [3:0] douta

    .ceb(1'b1), //input ceb
    .resetb(1'b0), //input resetb
    .wreb(1'b0), //input wreb
    .clkb(videoClock), //input clkb
    .oceb(1'b1), //input oceb
    .adb(bitmapReadAddress), //input [16:0] adb
    .dinb(4'd0), //input [3:0] dinb
    .doutb(bitmapDataOut) //output [3:0] doutb
);

endmodule


// with (textY[8:3] * fixedTextWidth); 
// 373(297 LUT, 76 ALU, 0 ROM16)

// with LUT
// 401(333 LUT, 68 ALU, 0 ROM16)
/*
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
*/