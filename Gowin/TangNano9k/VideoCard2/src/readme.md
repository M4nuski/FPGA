## Retro 8 bit VideoCard v2

- 8 bit CPU interface
- VGA / HDMI output
- 640x480 / 1280x720

# Features

# RGB565 interface to VGA
// 330 ohm 3.3V to 0.7 VGA

// 330
// 330 = 660
// 1000 = 1330/1320
// 2200+100 = 2630/2640
// 4700+220 = 5250/5280
// 10000+220 = 10550/10560

// MSB
// 220      220
// 470      220 220   /440
// 1000     680 220 900   470 470   940   /880
// 2200     1000 680  1680/1760
// 4700     3300 220  3520/3520
// 10000    4700 2200 6900/7040

# VGA display mode resolutions
- 00 640x480 4:3  div 1 80x60 / 80x30  - 4800 chars
- 01 320x240 4:3  div 2 40x30 / 40x15  - 76800 pixels/frame
- 10 160x120 4:3  div 4 20x15 / 20x7.5 - 19200 pixels/frame x3 buffers = 57600 bytes (28800 in 4 bpp)
- 11 128x96  4:3  div 5 16x12 / 16x6   - 12288 pixels/frame x3 buffers = 36864 bytes (18432 in 4 bpp)

# HD display mode resolutions 
- 00 640x360 16:9 div 2 80x45 / 80x22.5
- 01 320x180 16:9 div 4 40x22.5 / 40x11.25  - 57600 pixels/frame
- 10 256x144 16:9 div 5 32x18 / 32x9        - 36864 pixels/frame x3 buffers = 110592 bytes (55296 in 4bpp)
- 11 160x90  16:9 div 8 20x11.25 / 20x5.625 - 14400 pixels/frame x3 buffers =  43200 bytes (21600 in 4bpp)

# Registers
00 DisplayControl and Status (R/W)
	b0 Aspect Ratio 4:3* (640x480) / 16:9 (1280x720)
	b1
	b2 
	b3 
	b4 HSync
	b5 VSync
	b6 
	b7 Busy
01
02 TextControl (R/W)
	b0 Font Type: 8x8* / 16x8
	b1 Caret Auto Increment: Off / On*
    b2 Caret Blink Off* / On
    b3 Caret Mode bit0
    b4 Caret Mode bit1
        00 Caret Off*
        01 Caret Horizontal
        10 Caret Vertical
        11 Caret Block
	b6 Text Resolution bit0
	b7 Text Resolution bit1
        00* 4:3 div 1, 16:9 div 2  
        01  4:3 div 2, 16:9 div 4
        10  4:3 div 4, 16:9 div 5
        00  4:3 div 5, 16:9 div 8
03 TextCommand
	00 Clear Screen and Home Caret
	01 Home Caret
	02 Scroll Screen 1 line
04 TextData
05 TextData (duplicated to allow 6301 Double Accumulator Store)
06 TextCaretX (R/W)
07 TextCaretY (R/W)
08 TextFontColorHigh (RGB565) (R/W)
09 TextFontColorLow  (RGB565) (R/W)
0A
0B
0C FontAddressHigh
0D FontAddressLow
0E FontData 
0F FontData (duplicated to allow 6301 Double Accumulator Store)

10 BitmapControl (R/W)
	b0 BufferMode bit0 
	b1 BufferMode bit1
        00 Single Buffered*
        01 Double Buffered - Keep on swap
        10 Double Buffered - Zero on swap  // TODO
        11 Double Buffered - Copy on swap  // TODO
	b2 Auto posX Off* / On
	b3 Auto posY Off* / On
	b4 Inc* /Dec posX
	b5 Inc* /Dec posY
	b6 Write if higher // TODO
	b7 Bitmap Resolution 
11 BitmapCommand
	00 Clear display buffer
	01 Clear write buffer
	02 Swap buffers immediate
	03 Swap buffers next VSync
12 BitmapData (duplicated to allow 6301 Double Accumulator Store)
13 BitmapData
14 //BitmapPositionX (high byte) (forward compatibility?)
15 BitmapPositionX (R/W)
16 //BitmapPositionY (high byte) (forward compatibility?)
17 BitmapPositionY (R/W)
18 BitmapPaletteHigh (RGB565)
19 BitmapPaletteLow  (RGB565)
1A BitmapPaletteIndex writes will set palette color at Index per High and Low values
1B
1C
1D
1E
1F