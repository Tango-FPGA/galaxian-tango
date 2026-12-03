// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 the Tango authors
// gx_pad_map.v -- the two Tango pads to gx_top's pad inputs.
// Both pads are ORed and drive player 1 and player 2 alike.  For the one 4-way game (game byte 06, Devil Fish:
// MAME devilfshg's ports are pacmanbl's JOYSTICK_*  PORT_4WAY) the four directions pass a 4-way restrictor model:
// MAME's digital_joystick::frame_update (src/emu/ioport.cpp), evaluated at every clk edge instead of once a frame.
`default_nettype none
module gx_pad_map (
    input  wire        clk,
    input  wire [7:0]  mod,
    input  wire [31:0] joystick_0,
    input  wire [31:0] joystick_1,
    output reg         p1_up,
    output reg         p1_down,
    output reg         p1_left,
    output reg         p1_right,
    output reg         p1_fire,
    output reg         p2_up,
    output reg         p2_down,
    output reg         p2_left,
    output reg         p2_right,
    output reg         p2_fire,
    output reg         start1,
    output reg         start2,
    output reg         coin,
    output reg         test
);
    /* verilator lint_off UNUSEDSIGNAL */
    wire [31:0] j = joystick_0 | joystick_1;   // bits 9-31 unused; 10/11 are the firmware's menu chord
    /* verilator lint_on UNUSEDSIGNAL */

    wire four_way = (mod == 8'h06);

    // Directions as {up, down, left, right}.  Opposing directions (only possible with two pads) are dropped, as
    // MAME does before its 4-way rule.
    wire [1:0] vert = (j[3] & j[2]) ? 2'b00 : {j[3], j[2]};
    wire [1:0] horz = (j[1] & j[0]) ? 2'b00 : {j[1], j[0]};
    wire [3:0] cur  = {vert, horz};

    reg  [3:0] prev = 4'd0;     // cur at the previous edge (MAME m_previous)
    reg  [3:0] dir4 = 4'd0;     // the restricted direction (MAME m_current4way)

    // MAME's rule, on a change only: from a diagonal keep the switches that changed (the newly pressed direction
    // wins); a diagonal still left (reached from centre, or diagonal to diagonal) keeps the horizontal axis.
    reg  [3:0] t, nxt4;
    always @* begin
        t = cur;
        if (|t[3:2] && |t[1:0]) t = t ^ (t & prev);
        if (|t[3:2] && |t[1:0]) t = t & 4'b0011;
        nxt4 = (cur != prev) ? t : dir4;
    end

    wire [3:0] d = four_way ? nxt4 : j[3:0];

    always @ (posedge clk) begin
        prev     <= cur;
        dir4     <= nxt4;
        p1_up    <= d[3];
        p2_up    <= d[3];
        p1_down  <= d[2];
        p2_down  <= d[2];
        p1_left  <= d[1];
        p2_left  <= d[1];
        p1_right <= d[0];
        p2_right <= d[0];
        p1_fire  <= j[4];
        p2_fire  <= j[4];
        start1   <= j[5];
        start2   <= j[6];
        coin     <= j[7];
        test     <= j[8];
    end
endmodule
`default_nettype wire
