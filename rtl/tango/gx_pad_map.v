// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 the Tango authors
// gx_pad_map.v -- the two Tango pads to gx_top's pad inputs.
`default_nettype none
module gx_pad_map (
    input  wire        clk,
    input  wire [7:0]  mod,
    input  wire        stick8,
    input  wire [31:0] joystick_0,
    input  wire [31:0] joystick_1,
    output wire        p1_up,
    output wire        p1_down,
    output wire        p1_left,
    output wire        p1_right,
    output wire        p1_fire,
    output wire        p2_up,
    output wire        p2_down,
    output wire        p2_left,
    output wire        p2_right,
    output wire        p2_fire,
    output wire        start1,
    output wire        start2,
    output wire        coin,
    output wire        test
);
    // Pad input ORing - only bits 0..8 are relevant for the controller logic
    wire [8:0] j = joystick_0[8:0] | joystick_1[8:0];
    // Individual direction bits: [3]=U, [2]=D, [1]=L, [0]=R
    wire [3:0] cur = j[3:0];
    // Previous cleaned pad state (used by the 4-way restrictor state machine)
    reg [3:0] prev_r = 4'b0;
    // Current 4-way state
    reg [3:0] dir_r  = 4'b0;
    // Registers for intermediate combinational results
    reg [3:0] cur_clean;
    reg [3:0] new_dir;
    // Registered outputs - one clock behind the pads
    reg p1_up_r   = 1'b0;
    reg p1_down_r = 1'b0;
    reg p1_left_r = 1'b0;
    reg p1_right_r= 1'b0;
    reg p1_fire_r = 1'b0;
    reg p2_up_r   = 1'b0;
    reg p2_down_r = 1'b0;
    reg p2_left_r = 1'b0;
    reg p2_right_r= 1'b0;
    reg p2_fire_r = 1'b0;
    reg start1_r  = 1'b0;
    reg start2_r  = 1'b0;
    reg coin_r    = 1'b0;
    reg test_r    = 1'b0;
    // Wire assignments to module outputs
    assign p1_up   = p1_up_r;
    assign p1_down = p1_down_r;
    assign p1_left = p1_left_r;
    assign p1_right= p1_right_r;
    assign p1_fire = p1_fire_r;
    assign p2_up   = p2_up_r;
    assign p2_down = p2_down_r;
    assign p2_left = p2_left_r;
    assign p2_right= p2_right_r;
    assign p2_fire = p2_fire_r;
    assign start1  = start1_r;
    assign start2  = start2_r;
    assign coin    = coin_r;
    assign test    = test_r;

    /* verilator lint_off UNUSEDSIGNAL */
    wire unused_ok = &{1'b0, joystick_0[31:9], joystick_1[31:9]};
    /* verilator lint_on UNUSEDSIGNAL */

    /* verilator lint_off BLKSEQ */
    always @(posedge clk) begin
        // Clean the current pad state - remove opposing pairs
        cur_clean = cur;
        if (cur_clean[1] & cur_clean[0]) cur_clean = cur_clean & ~4'b0011; // remove L & R
        if (cur_clean[3] & cur_clean[2]) cur_clean = cur_clean & ~4'b1100; // remove U & D

        // Compute the next 4-way state (new_dir) combinationally
        if (cur_clean == prev_r) begin
            new_dir = dir_r; // keep previous state
        end else begin
            new_dir = cur_clean;
            // If both horizontal and vertical bits are present, resolve according to MAME logic
            if ((new_dir[1] | new_dir[0]) & (new_dir[3] | new_dir[2])) begin
                new_dir = new_dir ^ (new_dir & prev_r);
                if ((new_dir[1] | new_dir[0]) & (new_dir[3] | new_dir[2])) begin
                    new_dir = new_dir & 4'b0011; // keep only horizontal bits
                end
            end
        end

        // Direction outputs - use the restrictor state when 4-way game and 8-way option disabled
        if (mod == 8'd6 && stick8 == 1'b0) begin
            p1_up_r   <= new_dir[3];
            p1_down_r <= new_dir[2];
            p1_left_r <= new_dir[1];
            p1_right_r<= new_dir[0];
            p2_up_r   <= new_dir[3];
            p2_down_r <= new_dir[2];
            p2_left_r <= new_dir[1];
            p2_right_r<= new_dir[0];
        end else begin
            p1_up_r   <= cur[3];
            p1_down_r <= cur[2];
            p1_left_r <= cur[1];
            p1_right_r<= cur[0];
            p2_up_r   <= cur[3];
            p2_down_r <= cur[2];
            p2_left_r <= cur[1];
            p2_right_r<= cur[0];
        end

        // Other outputs derived directly from the raw pad bits
        p1_fire_r <= j[4];
        p2_fire_r <= j[4];
        start1_r  <= j[5];
        start2_r  <= j[6];
        coin_r    <= j[7];
        test_r    <= j[8];

        // Register updates for next cycle
        prev_r <= cur_clean;
        dir_r  <= new_dir;
    end
    /* verilator lint_on BLKSEQ */
endmodule
`default_nettype wire
