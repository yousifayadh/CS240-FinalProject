# MARS Bitmap Display settings (use the Default memory configuration):
#   Display width and height: 512 x 512 pixels
#   Unit width and height:    4 x 4 pixels
#   Base address:             0x10010000 (static data)
# Connect Bitmap Display and Keyboard and Display MMIO Simulator before running.
# Type a lowercase move such as e2e4 in the MMIO keyboard text area.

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

move_arrow:     .asciiz " -> "
invalid_square: .asciiz "Invalid square\n"
illegal_move:   .asciiz "Illegal move\n"
white_to_move:  .asciiz "White to move\n"
black_to_move:  .asciiz "Black to move\n"

.text
.globl main

main:
    li    $s2, 1               # Side to move: 1 for White, -1 for Black
    jal   render_position
    nop

read_move:
    la    $a0, white_to_move
    bgtz  $s2, show_turn
    nop
    la    $a0, black_to_move

show_turn:
    li    $v0, 4
    syscall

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

    li    $v0, 1               # Print source index
    move  $a0, $s0
    syscall

    li    $v0, 4               # Print " -> "
    la    $a0, move_arrow
    syscall

    li    $v0, 1               # Print destination index
    move  $a0, $s1
    syscall

    li    $v0, 11              # Print a newline
    li    $a0, 10
    syscall

    move  $a0, $s0
    move  $a1, $s1
    move  $a3, $s2             # Expected pawn code and side to move
    jal   try_pawn_advance
    nop
    beq   $v0, $zero, print_illegal_move
    nop

    subu  $s2, $zero, $s2      # Switch sides after a successful move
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

# Wait for a keyboard character. Ignore spaces and control characters.
# Returns one character in $v0.
read_key:
    lui   $t0, 0xFFFF

wait_for_key:
    lw    $t1, 0($t0)         # Receiver control at 0xFFFF0000
    andi  $t1, $t1, 1         # Ready bit
    beq   $t1, $zero, wait_for_key
    nop

    lw    $v0, 4($t0)         # Receiver data at 0xFFFF0004
    andi  $v0, $v0, 255
    sltiu $t1, $v0, 33
    bne   $t1, $zero, wait_for_key
    nop

    jr    $ra
    nop

# Read a lowercase coordinate such as e2. Return index 0..63 or -1.
read_square:
    addiu $sp, $sp, -8
    sw    $ra, 4($sp)

    jal   read_key
    nop
    sw    $v0, 0($sp)         # Keep the file character across the next call

    jal   read_key
    nop
    lw    $t0, 0($sp)
    addiu $t0, $t0, -97       # a..h becomes 0..7
    addiu $t1, $v0, -49       # 1..8 becomes 0..7
    li    $v0, -1

    sltiu $t2, $t0, 8
    beq   $t2, $zero, square_done
    nop
    sltiu $t2, $t1, 8
    beq   $t2, $zero, square_done
    nop

    li    $t2, 7
    subu  $t1, $t2, $t1       # Rank 8 is row 0
    sll   $t1, $t1, 3         # Multiply the row by 8
    addu  $v0, $t1, $t0       # Add the file

square_done:
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8
    jr    $ra
    nop

# $a0 = source index, $a1 = destination index, $a3 = side (1 or -1).
# Move the current side's pawn forward. Return 1 on success, 0 on rejection.
try_pawn_advance:
    addiu $sp, $sp, -8
    sw    $ra, 4($sp)
    move  $v0, $zero

    la    $t0, board_state
    addu  $t1, $t0, $a0
    lb    $t2, 0($t1)
    bne   $t2, $a3, pawn_done  # Source must hold the current side's pawn
    nop

    addu  $t1, $t0, $a1
    lb    $t2, 0($t1)
    bne   $t2, $zero, pawn_done
    nop

    subu  $t2, $a1, $a0       # Destination minus source
    sll   $a2, $a3, 3         # Side times 8
    subu  $a2, $zero, $a2     # Forward step: -8 for White, +8 for Black
    beq   $t2, $a2, check_pawn_path
    nop

    sll   $t3, $a2, 1         # Double the forward step
    bne   $t2, $t3, pawn_done
    nop

    srl   $t2, $a0, 3         # Source row
    li    $t3, 6              # White starts on row 6 (rank 2)
    bgtz  $a3, check_pawn_start
    nop
    li    $t3, 1              # Black starts on row 1 (rank 7)

check_pawn_start:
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
    sb    $a3, 0($t1)         # Write the pawn code for the current side

pawn_done:
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8
    jr    $ra
    nop

# $a0 = start, $a1 = destination, $a2 = signed step.
# Call after validating the move's direction. Preserves $a0 through $a3.
# Returns 1 if the intermediate squares are empty, otherwise 0.
is_path_clear:
    move  $v0, $zero
    beq   $a2, $zero, path_done
    nop

    la    $t0, board_state
    addu  $t1, $a0, $a2       # Begin one step past the source

check_path_square:
    beq   $t1, $a1, path_clear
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

# Redraw the squares, then draw every occupied entry in board_state.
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

    subu  $t1, $zero, $t1      # Convert a black piece to its positive type
    li    $a2, 0x00433A33      # Black fill
    li    $a3, 0x001A1512      # Black outline

find_sprite:
    sll   $t1, $t1, 2
    la    $t0, sprite_table
    addu  $t0, $t0, $t1
    lw    $a0, 0($t0)

    # One square right is 64 bytes. One square down is 8192 bytes.
    srl   $t2, $s0, 3          # Square row = index / 8
    andi  $t3, $s0, 7          # Square column = index % 8
    sll   $t2, $t2, 13
    sll   $t3, $t3, 6
    addu  $t2, $t2, $t3
    addiu $t2, $t2, 1036       # Center sprite: 2 rows down and 3 units right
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

# Draw an 8 x 8 checkerboard with a light square at the top left (a8).
# Each chess square spans 16 x 16 bitmap units, or 64 x 64 pixels.
draw_board:
    la    $t0, framebuffer    # Address of the next bitmap unit
    li    $t1, 0              # y coordinate in bitmap units
    li    $t2, 128            # Bitmap units per row and column
    li    $t3, 0x00F0D9B5     # Light square color
    li    $t4, 0x00B58863     # Dark square color

draw_row:
    li    $t5, 0              # x coordinate in bitmap units

draw_unit:
    xor   $t6, $t5, $t1
    andi  $t6, $t6, 16        # Bit 4 changes every 16 units on each axis
    move  $t7, $t3
    movn  $t7, $t4, $t6       # Use dark when square row and column differ in parity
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