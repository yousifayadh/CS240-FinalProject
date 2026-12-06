# MARS Bitmap Display settings (Default memory configuration)
# Display width and height: 512 x 512
# Unit width and height:    4 x 4
# Base address:             0x10010000 (static data)
# Click Connect to MIPS before running.

.data 0x10010000
framebuffer: .space 65536       # 128 x 128 bitmap units, 4 bytes each

# a8 is index 0, h1 is index 63. Positive is white, negative is black.
# 0 = empty, 1 = pawn, 2 = rook, 3 = knight, 4 = bishop, 5 = queen, 6 = king.
board_state:
    .byte -2, -3, -4, -5, -6, -4, -3, -2
    .byte -1, -1, -1, -1, -1, -1, -1, -1
    .byte  0,  0,  0,  0,  0,  0,  0,  0
    .byte  0,  0,  0,  0,  0,  0,  0,  0
    .byte  0,  0,  0,  0,  0,  0,  0,  0
    .byte  0,  0,  0,  0,  0,  0,  0,  0
    .byte  1,  1,  1,  1,  1,  1,  1,  1
    .byte  2,  3,  4,  5,  6,  4,  3,  2

.align 2
sprite_table:
    .word 0, pawn_sprite, rook_sprite, knight_sprite
    .word bishop_sprite, queen_sprite, king_sprite

# Each sprite is 10 x 12. Space is transparent, . is outline, # is fill.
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

rook_sprite:
    .ascii " .  ..  . "
    .ascii ".##.##.##."
    .ascii ".########."
    .ascii " .######. "
    .ascii "  .####.  "
    .ascii "  .####.  "
    .ascii "  .####.  "
    .ascii "  .####.  "
    .ascii " .######. "
    .ascii " .######. "
    .ascii ".########."
    .ascii ".........."

knight_sprite:
    .ascii "     .    "
    .ascii "    .#.   "
    .ascii "   .###.  "
    .ascii "  .#.###. "
    .ascii " .#######."
    .ascii ".####.###."
    .ascii " .... .##."
    .ascii "     .###."
    .ascii "   ..###. "
    .ascii "  .#####. "
    .ascii ".########."
    .ascii ".........."

bishop_sprite:
    .ascii "    ..    "
    .ascii "   .##.   "
    .ascii "  .##.#.  "
    .ascii "  .#.##.  "
    .ascii "  ..###.  "
    .ascii "   .##.   "
    .ascii "  ......  "
    .ascii "   .##.   "
    .ascii "   .##.   "
    .ascii "  .####.  "
    .ascii ".########."
    .ascii ".........."

queen_sprite:
    .ascii " .  ..  . "
    .ascii ".#. .# .#."
    .ascii ".##.##.##."
    .ascii " .######. "
    .ascii " ..####.. "
    .ascii "  .####.  "
    .ascii "  ......  "
    .ascii "   .##.   "
    .ascii "  .####.  "
    .ascii " .######. "
    .ascii ".########."
    .ascii ".........."

king_sprite:
    .ascii "    ..    "
    .ascii "   .##.   "
    .ascii "  .####.  "
    .ascii "   .##.   "
    .ascii "  ..##..  "
    .ascii " .######. "
    .ascii " .######. "
    .ascii "  .####.  "
    .ascii "   .##.   "
    .ascii "  .####.  "
    .ascii ".########."
    .ascii ".........."

.text
.globl main

main:
    jal   draw_board
    nop

    li    $s0, 0               # Square index
    la    $s1, board_state

draw_position:
    addu  $t0, $s1, $s0
    lb    $t1, 0($t0)
    beq   $t1, $zero, next_square
    nop

    li    $a2, 0x00FFFDF4      # White fill
    li    $a3, 0x003C3028      # White outline
    bgtz  $t1, find_sprite
    nop

    subu  $t1, $zero, $t1      # Convert a black piece to its positive type
    li    $a2, 0x00433A33      # Black fill
    li    $a3, 0x001A1512      # Black outline

find_sprite:
    sll   $t1, $t1, 2
    la    $t0, sprite_table
    addu  $t0, $t0, $t1
    lw    $a0, 0($t0)

    # One chess square right is 64 bytes. One square down is 8192 bytes.
    srl   $t2, $s0, 3          # Square row = index / 8
    andi  $t3, $s0, 7          # Square column = index % 8
    sll   $t2, $t2, 13
    sll   $t3, $t3, 6
    addu  $t2, $t2, $t3
    addiu $t2, $t2, 1036       # Center sprite: 2 bitmap rows down, 3 units right
    la    $a1, framebuffer
    addu  $a1, $a1, $t2
    jal   draw_sprite
    nop

next_square:
    addiu $s0, $s0, 1
    slti  $t0, $s0, 64
    bne   $t0, $zero, draw_position
    nop

    li    $v0, 10
    syscall

# Draw the checkerboard. Each chess square is 16 x 16 bitmap units.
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

# $a0 = sprite address, $a1 = framebuffer address, $a2 = fill, $a3 = outline.
draw_sprite:
    li    $t0, 12              # Sprite rows remaining
    li    $t4, 32              # ASCII space
    li    $t5, 35              # ASCII #

sprite_row:
    move  $t1, $a1
    li    $t2, 10              # Sprite columns remaining

sprite_unit:
    lbu   $t3, 0($a0)
    beq   $t3, $t4, next_sprite_unit
    nop

    xor   $t3, $t3, $t5        # Zero for fill
    move  $t6, $a2
    movn  $t6, $a3, $t3
    sw    $t6, 0($t1)

next_sprite_unit:
    addiu $a0, $a0, 1
    addiu $t1, $t1, 4
    addiu $t2, $t2, -1
    bne   $t2, $zero, sprite_unit
    nop

    addiu $a1, $a1, 512        # Move down one bitmap row
    addiu $t0, $t0, -1
    bne   $t0, $zero, sprite_row
    nop

    jr    $ra
    nop