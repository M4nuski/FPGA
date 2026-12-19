# Retro 8 bit VideoCard v2
FPGA verilog code to use a SiPeed TangNano 9K as a retro computer video card
- 8 bit CPU interface
- Dual VGA + HDMI output
- Classic and modern display modes: 4:3 @ 640x480 and 16:9 @ 1280x720
- Simultaneous text and bitmap layer
- 4bpp bitmaps: 16 x RGB565 color palette
- RGB565 font color

## Key features
- Resets to a known, usable state
- Contains default 8x8 CGA and 8x16 VGA fonts, no wasted ROM space and data transfer to initialize
- Fonts can be modified by CPU
- Text and bitmap addressing are by single byte X-Y registers, no need to calculate effictive addresses by CPU
- Single byte instructions to clear the text and bitmap buffers, scroll the text buffer etc
- Double buffer support automatic buffer data zeroing on swap, or copy, or keep both as is
- Write mode that update only if new value is higher, allowing basic z-buffer or UI stencils
- Debug inputs to generate test patterns

## VGA 4:3 display mode resolutions
| TextMode | 8x8 chars | 8x16 chars | Divider | Resolution | BitmapMode |
|:--------:|:---------:|:----------:|:-------:|:----------:|:----------:|
|00        |80x60      |80x30       |1        |640x480     | N/A        |
|01        |40x30      |40x15       |2        |320x240     | N/A        |
|10        |20x15      |20x7.5      |4        |160x120     | 0          |
|11        |16x12      |16x6        |5        |128x96      | 1          |

## HD 16:9 display mode resolutions 
| TextMode | 8x8 chars | 8x16 chars | Divider | Resolution | BitmapMode |
|:--------:|:---------:|:----------:|:-------:|:----------:|:----------:|
|00        |80x45      |80x22.5     |2        |640x360     | N/A        |
|01        |40x22.5    |40x11.25    |4        |320x180     | N/A        |
|10        |32x18      |32x9        |5        |256x144     | 0          |
|11        |20x11.25   |20x5.625    |8        |160x90      | 1          |

## Registers
(* marks default value on reset)
| Address | Name | Description | Access |
|:-------:|-----:|:------------|:------:|
|0x00| DisplayControl | Main display control and status | R/W |
| | bit 0 | 0* : VGA 640x480, 1 : HD 1280x720 | R/W |
| | bit 1 |
| | bit 2 |
| | bit 3 |
| | bit 4 | Horizontal Sync | R |
| | bit 5 | Vertical Sync | R |
| | bit 6 |
| | bit 7 | Busy (ie clearing/copying buffers etc) | R |
|0x01|
|0x02| TextControl | Text layer control and status | R/W 
| | bit 0 | 0* : 8x8 Font, 1 : 8x16 Font   R/W |
| |	bit 1 | Caret Auto Increment: Off / On*  | R/W |
| | bit 2 | Caret Blink Off* / On  | R/W |
| | bit 3 | CaretMode bit0  | R/W |
| | bit 4 | CaretMode bit1  | R/W |
| | CaretMode 0 | Caret Off*   | |
| | CaretMode 1 | Horizontal Caret | |
| | CaretMode 2 | Vertical Caret | |
| | CaretMode 3 | Block Caret | |
| | bit 6 | Text Resolution bit0  | R/W |
| | bit 7 | Text Resolution bit1  | R/W |
|0x03| TextCommand | Text layer commands | R/W |
| | CMD 0x00 | Clear Screen and Home Caret  | W |
| | CMD 0x01 | Home Caret  | W | 
| | CMD 0x02 | Scroll Screen 1 line  | W |
| 0x04 | TextData | Text layer data | W | 
| 0x05 | TextData | (duplicated to allow 6301 Double Accumulator Store) | W |
| 0x06 | TextCaretX | Text caret X position | R/W | 
| 0x07 | TextCaretY | Text caret Y position | R/W | 
| 0x08 | TextFontColorHigh | High byte of Font RGB565 color | R/W |
| 0x09 | TextFontColorLow | Low byte of Font RGB565 color | R/W |
| 0x0A |||
| 0x0B |||
| 0x0C | FontAddressHigh | High byte of font memory address to write | R/W |
| 0x0D | FontAddressLow | High byte of font memory address to write | R/W |
| 0x0E | FontData | 8 bit bitmap data for font to write at FontAddress | W |
| 0x0F | FontData | (duplicated to allow 6301 Double Accumulator Store) | W |
| 0x10 | BitmapControl | Bitmap layer control and status | R/W |
| | bit 0 | BufferMode bit0 | R/W | 
| | bit 1 | BufferMode bit1 | R/W |
| | BufferMode 0 | Single Buffered* | |
| | BufferMode 1 | Double Buffered - Keep on swap | |
| | BufferMode 2 | Double Buffered - Zero on swap | TODO |
| | BufferMode 3 | Double Buffered - Copy on swap | TODO |
| | bit 2 | Automatic inc/dec of position X on writes, 0: Off*, 1: On | R/W |
| | bit 3 | Automatic inc/dec of position Y on writes, 0: Off*, 1: On | R/W |
| | bit 4 | 0: Increment*, 1: Decrement position X | R/W |
| | bit 5 | 0: Increment*, 1: Decrement position Y | R/W |
| | bit 6 | Write only if higher | TODO |
| | bit 7 | Bitmap Resolution | R/W | 
| 0x11 | BitmapCommand | Bitmap layer commands | W |
| | CMD 0x00 | Clear display buffer | W |
| | CMD 0x01 | Clear write buffer | W |
| | CMD 0x02 | Swap buffers immediate | W |
| | CMD 0x03 | Swap buffers next VSync | W |
| 0x12 | BitmapData | Bitmap layer data | W | 
| 0x13 | BitmapData | (duplicated to allow 6301 Double Accumulator Store) | W | 
| 0x14 | BitmapPositionXh | (high byte for forward compatibility) |  | 
| 0x15 | BitmapPositionX | Bitmap position X | R/W |
| 0x16 | BitmapPositionYh |(high byte for forward compatibility) |  | 
| 0x17 | BitmapPositionY | Bitmap position Y | R/W |
| 0x18 | BitmapPaletteHigh | High byte of palette RGB565 color | R/W |
| 0x19 | BitmapPaletteLow | Low byte of palette RGB565 color | R/W |
| 0x1A | BitmapPaletteIndex | Writes will set palette color at this Index per High and Low values | W |
| 0x1B |
| 0x1C |
| 0x1D |
| 0x1E |
| 0x1F |

## CPU interface
- Data [7:0] 3-state 8 bit data bus
- Address [4:0] Address input
- RDn Read strobe
- WRn Write strobe
- Possibly LE vs BE register switch ?

## Debug interface 
- Test [1:0] Input
  - 0: No test pattern
  - 1: Outline / center
  - 2: Outline and checkered pattern
  - 3: Outline and grid 
- Busy output status
- LED output blinking with clock and caret

### RGB565 passive interface to VGA

VGA connector having a 330 ohm 


Values to match bit weights 
- MSB-- 220
- MSB-1 220 + 220
- MSB-2 680 + 220 
- MSB-3 1000 + 680 
- MSB-4 3300 + 220 
- MSB-5 4700 + 2200