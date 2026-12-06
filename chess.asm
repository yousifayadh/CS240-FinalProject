# MARS Bitmap Display
# Display width and height: 512 x 512
# Unit width and height:    4 x 4
# Base address:             0x10010000 (static data)

.data 0x10010000
framebuffer: .space 65536      # 128 x 128 bitmap units, 4 bytes per unit

.text
.globl main

main:
    jal   draw_board
    nop

    li    $v0, 10
    syscall

draw_board:
    la    $t0, framebuffer
    li    $t1, 0              # y coordinate
    li    $t2, 128            # Bitmap units per row and column
    li    $t3, 0x00F0D9B5     # Light square
    li    $t4, 0x00B58863     # Dark square

draw_row:
    li    $t5, 0              # x coordinate

draw_unit:
    # Bit 4 changes every 16 units, the width of one chess square.
    xor   $t6, $t5, $t1
    andi  $t6, $t6, 16
    move  $t7, $t3
    movn  $t7, $t4, $t6       # Use dark when the square parities differ
    sw    $t7, 0($t0)

    addiu $t0, $t0, 4
    addiu $t5, $t5, 1
    bne   $t5, $t2, draw_unit
    nop

    addiu $t1, $t1, 1
    bne   $t1, $t2, draw_row
    nop

    jr    $ra
    nop