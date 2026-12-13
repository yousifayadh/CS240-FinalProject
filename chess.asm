# MARS Bitmap Display settings (Default memory configuration)
# Display width and height: 512 x 512
# Unit width and height:     4 x 4
# Base address:              0x10010000 (static data)
# Connect Bitmap Display and Keyboard and Display MMIO Simulator before running.
# Type a lowercase move such as e2e4 in the MMIO keyboard text area.

.data 0x10010000
framebuffer: .space 65536

# a8 is index 0, h1 is index 63. Positive is White, negative is Black.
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

# Sprites are 10 x 12. Space is transparent, . is outline, # is fill.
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
white_in_check: .asciiz "Check on White's king.\n"
black_in_check: .asciiz "Check on Black's king.\n"
legal_replies:  .asciiz "Legal replies:"
still_in_check: .asciiz "Illegal move: your king would still be in check.\n"
into_check:     .asciiz "Illegal move: this would put your king in check.\n"
white_wins:     .asciiz "Checkmate. White wins.\n"
black_wins:     .asciiz "Checkmate. Black wins.\n"
stalemate:      .asciiz "Stalemate. Draw.\n"

.text
.globl main

main:
    li    $s2, 1               # Side to move: 1 for White, -1 for Black
    jal   render_position
    nop

analyze_turn:
    move  $a3, $s2
    jal   is_in_check
    nop
    move  $s3, $v0            # Whether this turn began in check
    beq   $s3, $zero, scan_turn
    nop

    la    $a0, white_in_check
    bgtz  $s2, print_check
    nop
    la    $a0, black_in_check

print_check:
    li    $v0, 4
    syscall

scan_turn:
    move  $a3, $s2
    move  $a2, $s3            # List all replies when in check
    jal   scan_legal_replies
    nop
    beq   $v0, $zero, game_over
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
    move  $s0, $v0            # Source index

    jal   read_square
    nop
    move  $s1, $v0            # Destination index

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
    move  $a3, $s2
    jal   is_legal_move
    nop
    beq   $v0, $zero, print_illegal_move
    nop
    bltz  $v0, print_unsafe_move
    nop

    jal   apply_move
    nop
    subu  $s2, $zero, $s2
    jal   render_position
    nop
    j     analyze_turn
    nop

print_unsafe_move:
    la    $a0, into_check
    beq   $s3, $zero, print_move_error
    nop
    la    $a0, still_in_check
    j     print_move_error
    nop

print_illegal_move:
    la    $a0, illegal_move

print_move_error:
    li    $v0, 4
    syscall
    j     read_move
    nop

print_invalid_square:
    li    $v0, 4
    la    $a0, invalid_square
    syscall
    j     read_move
    nop

game_over:
    la    $a0, stalemate
    beq   $s3, $zero, print_result
    nop
    la    $a0, black_wins
    bgtz  $s2, print_result
    nop
    la    $a0, white_wins

print_result:
    li    $v0, 4
    syscall
    li    $v0, 10
    syscall

# Return one MMIO keyboard character in $v0. Skip whitespace.
read_key:
    lui   $t0, 0xFFFF

wait_for_key:
    lw    $t1, 0($t0)          # Receiver control at 0xFFFF0000
    andi  $t1, $t1, 1
    beq   $t1, $zero, wait_for_key
    nop

    lw    $v0, 4($t0)          # Receiver data at 0xFFFF0004
    andi  $v0, $v0, 255
    sltiu $t1, $v0, 33
    bne   $t1, $zero, wait_for_key
    nop

    jr    $ra
    nop

# Read a lowercase square such as e2. Return its index or -1.
read_square:
    addiu $sp, $sp, -8
    sw    $ra, 4($sp)

    jal   read_key
    nop
    sw    $v0, 0($sp)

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
    sll   $t1, $t1, 3
    addu  $v0, $t1, $t0

square_done:
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8
    jr    $ra
    nop

# $a0 = source index, $a1 = destination index, $a3 = side (1 or -1).
# Test piece geometry, occupancy, and path. Preserve the board.
is_move_valid:
    move  $t9, $zero          # Normal moves cannot target the enemy king
    j     validate_geometry
    nop

# Called only with an occupied enemy king square as the destination.
attacks_king:
    li    $t9, 1

validate_geometry:
    move  $v0, $zero
    la    $t0, board_state
    addu  $t1, $t0, $a0
    lb    $t2, 0($t1)
    beq   $t2, $zero, move_invalid
    nop

    xor   $t4, $t2, $a3
    bltz  $t4, move_invalid   # Source must belong to the moving side
    nop

    addu  $t1, $t0, $a1
    lb    $t3, 0($t1)
    beq   $t3, $zero, identify_piece
    nop

    xor   $t4, $t3, $a3
    bgez  $t4, move_invalid   # Destination contains a friendly piece
    nop
    bne   $t9, $zero, identify_piece
    nop

    li    $t4, 6
    beq   $t3, $t4, move_invalid
    nop
    li    $t4, -6
    beq   $t3, $t4, move_invalid
    nop

identify_piece:
    sra   $t4, $t2, 31
    xor   $t2, $t2, $t4
    subu  $t2, $t2, $t4        # Absolute value is the piece type

    srl   $t4, $a1, 3
    srl   $t8, $a0, 3
    subu  $t4, $t4, $t8        # Signed row difference
    andi  $t5, $a1, 7
    andi  $t8, $a0, 7
    subu  $t5, $t5, $t8        # Signed column difference

    sra   $t8, $t4, 31
    xor   $t6, $t4, $t8
    subu  $t6, $t6, $t8        # Absolute row difference
    sra   $t8, $t5, 31
    xor   $t7, $t5, $t8
    subu  $t7, $t7, $t8        # Absolute column difference

    li    $t8, 1
    beq   $t2, $t8, check_pawn_move
    nop
    li    $t8, 2
    beq   $t2, $t8, check_rook_move
    nop
    li    $t8, 3
    beq   $t2, $t8, check_knight_move
    nop
    li    $t8, 4
    beq   $t2, $t8, check_bishop_move
    nop
    li    $t8, 5
    beq   $t2, $t8, check_queen_move
    nop
    li    $t8, 6
    bne   $t2, $t8, move_invalid
    nop

    # King: at most one square along each axis.
    sltiu $t8, $t6, 2
    sltiu $t9, $t7, 2
    and   $v0, $t8, $t9
    jr    $ra
    nop

check_rook_move:
    beq   $t4, $zero, check_sliding_path
    nop
    beq   $t5, $zero, check_sliding_path
    nop
    j     move_invalid
    nop

check_knight_move:
    beq   $t6, $zero, move_invalid
    nop
    beq   $t7, $zero, move_invalid
    nop
    addu  $t8, $t6, $t7
    li    $t9, 3
    bne   $t8, $t9, move_invalid
    nop
    li    $v0, 1
    jr    $ra
    nop

check_queen_move:
    beq   $t4, $zero, check_sliding_path
    nop
    beq   $t5, $zero, check_sliding_path
    nop

check_bishop_move:
    bne   $t6, $t7, move_invalid
    nop

check_sliding_path:
    # Index step = 8 * row direction + column direction.
    move  $a2, $zero
    sra   $t8, $t4, 31
    ori   $t8, $t8, 1
    sll   $t8, $t8, 3
    movn  $a2, $t8, $t4

    sra   $t8, $t5, 31
    ori   $t8, $t8, 1
    move  $t9, $zero
    movn  $t9, $t8, $t5
    addu  $a2, $a2, $t9
    j     is_path_clear
    nop

# $t3 = target piece, $t4 = row difference, $t7 = absolute column difference.
check_pawn_move:
    subu  $t8, $zero, $a3     # Forward row: -1 for White, +1 for Black
    beq   $t3, $zero, check_pawn_advance
    nop

    bne   $t4, $t8, move_invalid
    nop
    li    $t9, 1
    bne   $t7, $t9, move_invalid
    nop
    li    $v0, 1
    jr    $ra
    nop

check_pawn_advance:
    bne   $t7, $zero, move_invalid
    nop
    beq   $t4, $t8, pawn_single_step
    nop

    sll   $t9, $t8, 1
    bne   $t4, $t9, move_invalid
    nop

    srl   $t2, $a0, 3
    li    $t9, 6              # White starts on rank 2
    bgtz  $a3, check_pawn_start_rank
    nop
    li    $t9, 1              # Black starts on rank 7

check_pawn_start_rank:
    bne   $t2, $t9, move_invalid
    nop
    sll   $a2, $t8, 3
    j     is_path_clear
    nop

pawn_single_step:
    li    $v0, 1
    jr    $ra
    nop

move_invalid:
    jr    $ra
    nop

# Copy the source piece to the destination and clear the source.
apply_move:
    la    $t0, board_state
    addu  $t1, $t0, $a0
    addu  $t0, $t0, $a1
    lb    $t2, 0($t1)
    sb    $zero, 0($t1)
    sb    $t2, 0($t0)
    jr    $ra
    nop

# $a0 = source, $a1 = destination, $a2 = signed step.
# Return 1 if all intermediate squares are empty.
is_path_clear:
    move  $v0, $zero
    beq   $a2, $zero, path_done
    nop

    la    $t0, board_state
    addu  $t1, $a0, $a2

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

# Return 1 for a legal move, 0 for invalid geometry, or -1 for self-check.
# Restore both board bytes after trying the move.
is_legal_move:
    addiu $sp, $sp, -24
    sw    $ra, 20($sp)
    sw    $a0, 16($sp)
    sw    $a1, 12($sp)
    sw    $a3, 8($sp)

    jal   is_move_valid
    nop
    beq   $v0, $zero, legal_move_return
    nop

    la    $t0, board_state
    addu  $t1, $t0, $a0
    addu  $t2, $t0, $a1
    lb    $t3, 0($t1)
    lb    $t4, 0($t2)
    sw    $t3, 4($sp)
    sw    $t4, 0($sp)

    jal   apply_move
    nop
    lw    $a3, 8($sp)
    jal   is_in_check
    nop

    la    $t0, board_state
    lw    $a0, 16($sp)
    lw    $a1, 12($sp)
    addu  $t1, $t0, $a0
    addu  $t2, $t0, $a1
    lw    $t3, 4($sp)
    lw    $t4, 0($sp)
    sb    $t3, 0($t1)
    sb    $t4, 0($t2)

    sll   $v0, $v0, 1
    li    $t0, 1
    subu  $v0, $t0, $v0       # Convert 0/1 into +1/-1

legal_move_return:
    lw    $a0, 16($sp)
    lw    $a1, 12($sp)
    lw    $a3, 8($sp)
    lw    $ra, 20($sp)
    addiu $sp, $sp, 24
    jr    $ra
    nop

# $a3 = defending side. Return 1 if its king is attacked.
# Pinned enemy pieces still attack squares, so use their geometry directly.
is_in_check:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    sw    $s1, 4($sp)
    sw    $s2, 0($sp)

    subu  $s2, $zero, $a3     # Attacking side
    sll   $t0, $a3, 2
    sll   $t1, $a3, 1
    addu  $t0, $t0, $t1      # Signed king code (+6 or -6)
    la    $t1, board_state
    move  $s1, $zero

find_checked_king:
    addu  $t2, $t1, $s1
    lb    $t3, 0($t2)
    beq   $t3, $t0, scan_attacks
    nop
    addiu $s1, $s1, 1
    sltiu $t2, $s1, 64
    bne   $t2, $zero, find_checked_king
    nop

    li    $v0, 1             # A missing king is an invalid position
    j     check_return
    nop

scan_attacks:
    move  $s0, $zero

next_attacker:
    move  $a0, $s0
    move  $a1, $s1
    move  $a3, $s2
    jal   attacks_king
    nop
    bne   $v0, $zero, check_return
    nop
    addiu $s0, $s0, 1
    sltiu $t0, $s0, 64
    bne   $t0, $zero, next_attacker
    nop

check_return:
    lw    $s2, 0($sp)
    lw    $s1, 4($sp)
    lw    $s0, 8($sp)
    lw    $ra, 12($sp)
    addiu $sp, $sp, 16
    jr    $ra
    nop

# $a3 = side to move, $a2 = 1 to print all replies or 0 to stop at the first.
# Return 1 if at least one legal reply exists.
scan_legal_replies:
    addiu $sp, $sp, -24
    sw    $ra, 20($sp)
    sw    $s0, 16($sp)
    sw    $s1, 12($sp)
    sw    $s2, 8($sp)
    sw    $s3, 4($sp)
    sw    $s4, 0($sp)

    move  $s0, $zero         # Source index
    move  $s2, $a3           # Side to move
    move  $s3, $a2           # Whether to print replies
    move  $s4, $zero         # Whether a reply was found

reply_source:
    la    $t0, board_state
    addu  $t0, $t0, $s0
    lb    $t1, 0($t0)
    beq   $t1, $zero, next_reply_source
    nop
    xor   $t1, $t1, $s2
    bltz  $t1, next_reply_source
    nop
    move  $s1, $zero         # Destination index

reply_destination:
    move  $a0, $s0
    move  $a1, $s1
    move  $a3, $s2
    jal   is_legal_move
    nop
    blez  $v0, next_reply_destination
    nop
    beq   $s3, $zero, found_reply
    nop

    bne   $s4, $zero, print_reply
    nop
    li    $v0, 4
    la    $a0, legal_replies
    syscall
    li    $s4, 1

print_reply:
    li    $v0, 11
    li    $a0, 32
    syscall
    move  $a0, $s0
    jal   print_square
    nop
    move  $a0, $s1
    jal   print_square
    nop

next_reply_destination:
    addiu $s1, $s1, 1
    sltiu $t0, $s1, 64
    bne   $t0, $zero, reply_destination
    nop

next_reply_source:
    addiu $s0, $s0, 1
    sltiu $t0, $s0, 64
    bne   $t0, $zero, reply_source
    nop
    beq   $s4, $zero, reply_return
    nop
    li    $v0, 11
    li    $a0, 10
    syscall

found_reply:
    li    $s4, 1

reply_return:
    move  $v0, $s4
    lw    $s4, 0($sp)
    lw    $s3, 4($sp)
    lw    $s2, 8($sp)
    lw    $s1, 12($sp)
    lw    $s0, 16($sp)
    lw    $ra, 20($sp)
    addiu $sp, $sp, 24
    jr    $ra
    nop

# Print the square index in $a0 as two characters, such as e2.
print_square:
    srl   $t0, $a0, 3
    andi  $a0, $a0, 7
    addiu $a0, $a0, 97
    li    $v0, 11
    syscall
    li    $a0, 56
    subu  $a0, $a0, $t0
    syscall
    jr    $ra
    nop

# Draw the checkerboard, then draw every occupied entry in board_state.
render_position:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    sw    $s1, 4($sp)

    jal   draw_board
    nop

    li    $s0, 0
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

    subu  $t1, $zero, $t1
    li    $a2, 0x00433A33      # Black fill
    li    $a3, 0x001A1512      # Black outline

find_sprite:
    sll   $t1, $t1, 2
    la    $t0, sprite_table
    addu  $t0, $t0, $t1
    lw    $a0, 0($t0)

    # One square right is 64 bytes. One square down is 8192 bytes.
    srl   $t2, $s0, 3
    andi  $t3, $s0, 7
    sll   $t2, $t2, 13
    sll   $t3, $t3, 6
    addu  $t2, $t2, $t3
    addiu $t2, $t2, 1036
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

# Each chess square is 16 x 16 bitmap units.
draw_board:
    la    $t0, framebuffer
    li    $t1, 0
    li    $t2, 128
    li    $t3, 0x00F0D9B5
    li    $t4, 0x00B58863

draw_row:
    li    $t5, 0

draw_unit:
    xor   $t6, $t5, $t1
    andi  $t6, $t6, 16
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
    li    $t0, 12
    li    $t4, 32
    li    $t5, 35

sprite_row:
    move  $t1, $a1
    li    $t2, 10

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