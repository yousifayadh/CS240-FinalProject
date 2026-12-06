# MARS Bitmap Display settings (Default memory configuration)
# Display width and height: 512 x 512
# Unit width and height:    4 x 4
# Base address:             0x10010000 (static data)
# Click Connect to MIPS before running.

.data 0x10010000
framebuffer: .space 65536       # 128 x 128 bitmap units, 4 bytes each

# 10 x 12 pawn sprite. Space is transparent, . is outline, # is fill.
pawn_sprite:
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

    li    $a0, 9228            # a7 sprite offset: (1 * 16 + 2) * 512 + 3 * 4
    li    $a1, 0x00433A33      # Black fill
    li    $a2, 0x001A1512      # Black outline
    jal   draw_pawn_rank
    nop

    li    $a0, 50188           # a2 sprite offset: (6 * 16 + 2) * 512 + 3 * 4
    li    $a1, 0x00FFFDF4      # White fill
    li    $a2, 0x003C3028      # White outline
    jal   draw_pawn_rank
    nop

    li    $v0, 10
    syscall

# Draw the 8 x 8 board. Each square is 16 x 16 bitmap units.
draw_board:
    la    $t0, framebuffer
    li    $t1, 0               # y coordinate
    li    $t2, 128             # Bitmap units per row and column
    li    $t3, 0x00F0D9B5      # Light square
    li    $t4, 0x00B58863      # Dark square

draw_row:
    li    $t5, 0               # x coordinate

draw_unit:
    xor   $t6, $t5, $t1
    andi  $t6, $t6, 16         # Bit 4 changes every 16 units
    move  $t7, $t3
    movn  $t7, $t4, $t6        # Use dark when square row and column parities differ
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

# Draw eight pawns using the sprite offset and colors from the caller.
draw_pawn_rank:
    la    $t0, framebuffer
    addu  $t0, $t0, $a0        # Top-left of the first sprite
    li    $t1, 8               # Pawns remaining
    li    $t8, 32              # ASCII space
    li    $t9, 35              # ASCII #

draw_next_pawn:
    move  $t2, $t0            # Start of the current framebuffer row
    la    $t3, pawn_sprite
    li    $t4, 12              # Sprite rows remaining

draw_pawn_row:
    move  $t5, $t2            # Address of the current bitmap unit
    li    $t6, 10              # Sprite columns remaining

draw_pawn_unit:
    lbu   $t7, 0($t3)
    beq   $t7, $t8, next_pawn_unit
    nop

    xor   $t7, $t7, $t9        # Zero when the sprite character is #
    move  $v1, $a1
    movn  $v1, $a2, $t7
    sw    $v1, 0($t5)

next_pawn_unit:
    addiu $t3, $t3, 1
    addiu $t5, $t5, 4
    addiu $t6, $t6, -1
    bne   $t6, $zero, draw_pawn_unit
    nop

    addiu $t2, $t2, 512        # Move down one bitmap row
    addiu $t4, $t4, -1
    bne   $t4, $zero, draw_pawn_row
    nop

    addiu $t0, $t0, 64         # Move one chess square to the right
    addiu $t1, $t1, -1
    bne   $t1, $zero, draw_next_pawn
    nop

    jr    $ra
    nop