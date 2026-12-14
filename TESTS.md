# Code Tests
  
Test #) Scenario / Input | Expected Result | Actual Result | Status 
1) Press run with the bitmap display and keyboard simulator turned on | Game turns on, all 32 pieces along with the board show up | Correctly rendered with white having the first move | PASS
2) Pawn movement | Pawn correctly moves either 1 space or 2 squares forward | Correctly functions | PASS
3) Alternating turns | White moves, then black moves, then white moves, etc. | (e2e4 e7e5 b1c3) correctly alternated turns| PASS
4) Knight L Shape movement | Knight moves either 2 spaces vertically and one horizontally or 1 vertically and 2 horizontally | Knight correctly moves | PASS
5) Captures | Capturing with a pawn only happens if the piece is one space diagonal forward to it. | (e2e4 d7d5 e4d5) correctly allowed the pawn to capture a piece | PASS
6) (EDGE CASE) Moving out of order | Trying to move white pieces or black pieces consecutively is rejected | (e2e4 d2d4) correctly prints "Illegal Move" | PASS
7) (EDGE CASE) Path blocked | Trying to move a rook from h1 to h3 as the first move is illegal because the pawn is in the way | (h1h3) correctly prints "Illegal Move" | PASS
8) (EDGE CASE) Capturing own pieces | Moving a bishop from f1 to e2 wouldn't work because that's capturing one's own piece | Correctly printed "Illegal Move" | PASS
9) (EDGE CASE) Making a move that keeps the king in check | Bishop on b5 while king on the e8 square, then moving to d7 fails | (e2e4 d7d5 f1b5 e8d7) e8d7 correctly doesn't work and prints "Illegal move: your king would still be in check." | PASS
10) (EDGE CASE) Stalemate | Stalemates are correctly announced and the game ends | e2e3  a7a5 d1h5 a8a6 h5a5 h7h5 a5c7 a6h6 h2h4 f7f6 c7d7 e8f7 d7b7 d8d3 b7b8 d3h7 b8c8 f7g6 c8e6 correctly prints "Stalemate. Draw." and ends the game. | PASS
