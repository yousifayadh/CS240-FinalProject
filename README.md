# MIPS Chess Project

This is a Chess game made in MIPS meant to run on the MARS simulator.

## Running the game 
To run the game, open both the "Bitmap Display" and the "Keyboard and Display MMIO Simulator" in the MARS Simulator.
The settings for the Bitmap Display should be "Unit Width in Pixels" at 4, "Unit Height in Pixels" at 4, "Display Width in Pixels" at 512, and "Display Height in Pixels" at 512. You might need to resize the bitmap display window as a result. 
The "Base Address for Display" should be 0x10010000 (static data).
Then, connect both the "Bitmap Display" and the "Keyboard and Display MMIO Simulator" using the "Connect to MIPS" button on each window.

