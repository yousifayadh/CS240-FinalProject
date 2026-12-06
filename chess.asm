# MARS Bitmap Display settings (Default memory configuration)
#   Display width and height: 512 x 512 pixels
#   Unit width and height:    4 x 4 pixels
#   Base address:             0x10010000 (static data)
# Click Connect to MIPS before running.

.data 0x10010000
framebuffer: .space 65536      # 128 x 128 bitmap units, 4 bytes each

# 10 x 12 pawn sprite. Space is transparent, . is outline, # is fill.
white_pawn_sprite:
    .ascii "   ....   "
    .ascii "  .####.  "
    .ascii "  .####.  "
    .ascii "   .##.   "
    .ascii "   .##.   "
    .ascii "   .##.   "
    .ascii "  .####.  "
    .ascii "  .####.  "
    .ascii " .######. "
    .ascii " .######. "
    .ascii ".########."
    .ascii ".........."

.text
.globl main

main:
    jal   draw_board
    nop

    jal   draw_white_pawns
    nop

    li    $v0, 10
    syscall

# Draw the 8 x 8 board. Each square is 16 x 16 bitmap units.
draw_board:
    la    $t0, framebuffer
    li    $t1, 0              # y coordinate
    li    $t2, 128            # Bitmap units per row and column
    li    $t3, 0x00F0D9B5     # Light square
    li    $t4, 0x00B58863     # Dark square

draw_row:
    li    $t5, 0              # x coordinate

draw_unit:
    xor   $t6, $t5, $t1
    andi  $t6, $t6, 16        # Bit 4 changes every 16 units
    move  $t7, $t3
    movn  $t7, $t4, $t6       # Use dark when row and column parities differ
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

# Draw one white pawn on each square from a2 through h2.
draw_white_pawns:
    la    $t0, framebuffer
    li    $t1, 50188          # (6 * 16 + 2) * 512 + 3 * 4
    addu  $t0, $t0, $t1       # Top-left of the sprite on a2
    li    $t1, 8              # Pawns remaining
    li    $t8, 0x00FFFDF4     # White fill
    li    $t9, 0x003C3028     # Dark outline
    li    $a0, 32             # ASCII space
    li    $a1, 35             # ASCII #

draw_next_pawn:
    move  $t2, $t0            # Address of the first unit in the sprite row
    la    $t3, white_pawn_sprite
    li    $t4, 12             # Sprite rows remaining

draw_pawn_row:
    move  $t5, $t2
    li    $t6, 10             # Sprite columns remaining

draw_pawn_unit:
    lbu   $t7, 0($t3)
    beq   $t7, $a0, next_pawn_unit
    nop

    xor   $t7, $t7, $a1       # Zero for fill, nonzero for outline
    move  $v1, $t8
    movn  $v1, $t9, $t7
    sw    $v1, 0($t5)

next_pawn_unit:
    addiu $t3, $t3, 1
    addiu $t5, $t5, 4
    addiu $t6, $t6, -1
    bne   $t6, $zero, draw_pawn_unit
    nop

    addiu $t2, $t2, 512       # Move down one bitmap row
    addiu $t4, $t4, -1
    bne   $t4, $zero, draw_pawn_row
    nop

    addiu $t0, $t0, 64        # Move one chess square to the right
    addiu $t1, $t1, -1
    bne   $t1, $zero, draw_next_pawn
    nop

    jr    $ra
    nop