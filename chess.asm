#Prototype v1
# MARS Bitmap Display settings (Default memory configuration)
# Display width and height: 512 x 512
# Unit width and height:    4 x 4
# Base address:             0x10010000 (static data)
# Connect Bitmap Display and Keyboard and Display MMIO Simulator before running.

.data 0x10010000
framebuffer: .space 65536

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

move_arrow:     .asciiz " -> "
invalid_square: .asciiz "Invalid square\n"
illegal_move:   .asciiz "Illegal move\n"

.text
.globl main

main:
    jal   render_position
    nop

# Read two squares, print their indices, and try the move.
read_move:
    jal   read_square
    nop
    move  $s0, $v0             # Source index

    jal   read_square
    nop
    move  $s1, $v0             # Destination index

    bltz  $s0, print_invalid_square
    nop
    bltz  $s1, print_invalid_square
    nop

    li    $v0, 1
    move  $a0, $s0
    syscall

    li    $v0, 4
    la    $a0, move_arrow
    syscall

    li    $v0, 1
    move  $a0, $s1
    syscall

    li    $v0, 11
    li    $a0, 10
    syscall

    move  $a0, $s0
    move  $a1, $s1
    jal   try_white_pawn
    nop
    beq   $v0, $zero, print_illegal_move
    nop

    jal   render_position
    nop
    j     read_move
    nop

print_illegal_move:
    li    $v0, 4
    la    $a0, illegal_move
    syscall
    j     read_move
    nop

print_invalid_square:
    li    $v0, 4
    la    $a0, invalid_square
    syscall
    j     read_move
    nop

# Return one MMIO keyboard character in $v0. Skip spaces and control characters.
read_key:
    lui   $t0, 0xFFFF

wait_for_key:
    lw    $t1, 0($t0)          # Receiver control at 0xFFFF0000
    andi  $t1, $t1, 1          # Ready bit
    beq   $t1, $zero, wait_for_key
    nop

    lw    $v0, 4($t0)          # Receiver data at 0xFFFF0004
    andi  $v0, $v0, 255
    sltiu $t1, $v0, 33
    bne   $t1, $zero, wait_for_key
    nop

    jr    $ra
    nop

# Read a square like e2. Return its index in $v0, or -1 if invalid.
read_square:
    addiu $sp, $sp, -8
    sw    $ra, 4($sp)

    jal   read_key
    nop
    sw    $v0, 0($sp)          # Save the file character

    jal   read_key
    nop
    lw    $t0, 0($sp)
    addiu $t0, $t0, -97        # a..h becomes 0..7
    addiu $t1, $v0, -49        # 1..8 becomes 0..7
    li    $v0, -1

    sltiu $t2, $t0, 8
    beq   $t2, $zero, square_done
    nop
    sltiu $t2, $t1, 8
    beq   $t2, $zero, square_done
    nop

    li    $t2, 7
    subu  $t1, $t2, $t1       # Rank 8 is row 0
    sll   $t1, $t1, 3         # Multiply row by 8
    addu  $v0, $t1, $t0       # Add the file

square_done:
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8
    jr    $ra
    nop

# $a0 = source index, $a1 = destination index.
# Return 1 and update the board on success. Return 0 on rejection.
try_white_pawn:
    addiu $sp, $sp, -8
    sw    $ra, 4($sp)
    move  $v0, $zero

    la    $t0, board_state
    addu  $t1, $t0, $a0
    lb    $t2, 0($t1)
    li    $t3, 1
    bne   $t2, $t3, pawn_done  # Source must contain a white pawn
    nop

    addu  $t1, $t0, $a1
    lb    $t2, 0($t1)
    bne   $t2, $zero, pawn_done  # Destination must be empty
    nop

    subu  $t2, $a1, $a0       # Destination minus source
    li    $a2, -8             # One row forward for white
    beq   $t2, $a2, check_pawn_path
    nop

    li    $t3, -16            # Two rows forward
    bne   $t2, $t3, pawn_done
    nop
    srl   $t2, $a0, 3         # Source row
    li    $t3, 6              # Rank 2 is row 6
    bne   $t2, $t3, pawn_done
    nop

check_pawn_path:
    jal   is_path_clear
    nop
    beq   $v0, $zero, pawn_done
    nop

    la    $t0, board_state
    addu  $t1, $t0, $a0
    sb    $zero, 0($t1)       # Empty the source
    addu  $t1, $t0, $a1
    li    $t2, 1
    sb    $t2, 0($t1)         # Put the pawn on the destination

pawn_done:
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8
    jr    $ra
    nop

# $a0 = source, $a1 = destination, $a2 = signed step.
# Call after validating the direction. Returns 1 if the path is clear.
is_path_clear:
    move  $v0, $zero
    beq   $a2, $zero, path_done
    nop

    la    $t0, board_state
    addu  $t1, $a0, $a2       # Start one step past the source

check_path_square:
    beq   $t1, $a1, path_clear  # Stop before checking the destination
    nop
    sltiu $t2, $t1, 64
    beq   $t2, $zero, path_done
    nop

    addu  $t2, $t0, $t1
    lb    $t2, 0($t2)
    bne   $t2, $zero, path_done
    nop

    addu  $t1, $t1, $a2
    j     check_path_square
    nop

path_clear:
    li    $v0, 1

path_done:
    jr    $ra
    nop

# Draw the checkerboard, then draw every occupied square in board_state.
render_position:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    sw    $s1, 4($sp)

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

    subu  $t1, $zero, $t1      # Convert black piece to its positive type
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
    addiu $t2, $t2, 1036       # Center the sprite in its square
    la    $a1, framebuffer
    addu  $a1, $a1, $t2
    jal   draw_sprite
    nop

next_square:
    addiu $s0, $s0, 1
    slti  $t0, $s0, 64
    bne   $t0, $zero, draw_position
    nop

    lw    $s1, 4($sp)
    lw    $s0, 8($sp)
    lw    $ra, 12($sp)
    addiu $sp, $sp, 16
    jr    $ra
    nop

# Draw the checkerboard. Each square is 16 x 16 bitmap units.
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
    movn  $t7, $t4, $t6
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

    xor   $t3, $t3, $t5
    move  $t6, $a2
    movn  $t6, $a3, $t3
    sw    $t6, 0($t1)

next_sprite_unit:
    addiu $a0, $a0, 1
    addiu $t1, $t1, 4
    addiu $t2, $t2, -1
    bne   $t2, $zero, sprite_unit
    nop

    addiu $a1, $a1, 512
    addiu $t0, $t0, -1
    bne   $t0, $zero, sprite_row
    nop

    jr    $ra
    nop