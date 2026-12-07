// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 the Tango authors
// galaxian_clocks.v -- the Galaxian core's one clock: clk_sys, exactly 24.576 MHz (18.432 MHz x 4 / 3, the board's
// 6.144 MHz pixel clock x 4) relative to the 50 MHz oscillator, from two cascaded PLLs:
//   PLL A: 50 / IDIV 1 = 50 MHz PFD, x MDIV 24 = VCO 1200 MHz, / ODIV0 25        = 48 MHz (integer dividers)
//   PLL B: 48 / IDIV 1 = 48 MHz PFD, x MDIV 24 = VCO 1152 MHz, / ODIV0 46 + 7/8  = 24.576 MHz
// 24.576 / 50 = 1536 / 3125 = 1536 / 5^5: one PLL cannot reach it (its IDIV x 8 x ODIV0 must carry 5^5, but PFD >= 19
// MHz allows IDIV <= 2 and ODIV0 <= 128); the cascade puts 5^2 in A's ODIV0 25 and 5^3 in B's 46.875 = 375 / 8.
// Exact, the core's frame (405504 clk_sys) is 16.5 ms, and the HDMI frame at TANGO_HDMI_PLL=75600 (27 x 56 / 20 MHz)
// with totals 1650 x 756 is 16.5 ms too: both from the same oscillator, so the native-rate output never drops or
// repeats a frame.  PLL_INIT as every Tango core's clocks: the 138K's PLL does not lock reliably without it; B's
// PLL_INIT is held in I_RST until A's PLL_INIT reports lock, then calibrates B on A's settled 48 MHz.  It is the framework's CLK_SYS.  The board's 12.288 / 6.144 / 3.072 / 1.536 MHz rates
// are clock enables made from it (rtl/gx/gx_ce.v); King and Balloon's 2.5 MHz speech CPU uses a fractional enable
// (rtl/gx/gx_ce_frac.v).
// TANGO_SIM: clk50 is clk_sys (a testbench drives it directly), with a short lock delay.
// Adapted from scramble-tango rtl/scramble_clocks.v (the same authors).
`default_nettype none
module galaxian_clocks (
    input  wire clk50,
    output wire clk_sys,
    output wire locked
);
`ifdef TANGO_SIM
    assign clk_sys = clk50;
    reg [3:0] lk = 4'd0;
    always @(posedge clk50) if (!lk[3]) lk <= lk + 4'd1;
    assign locked = lk[3];
`else
    wire clk_a48;                                       // PLL A's output, PLL B's reference only
    wire a_pll_lock, a_pll_rst, a_locked;
    wire [5:0] a_icpsel; wire [2:0] a_lpfres;
    pll_galaxian_MOD #(.FCLKIN("50"), .IDIV(1), .MDIV(24), .ODIV0(25), .ODIV0_FRAC(0)) u_pll_a (
        .clkout0(clk_a48), .lock(a_pll_lock), .clkin(clk50),
        .reset(a_pll_rst), .icpsel(a_icpsel), .lpfres(a_lpfres), .lpfcap(2'b00));
    PLL_INIT u_pll_init_a (.CLKIN(clk50), .I_RST(1'b0), .O_RST(a_pll_rst),
        .PLLLOCK(a_pll_lock), .O_LOCK(a_locked), .ICPSEL(a_icpsel), .LPFRES(a_lpfres));
    defparam u_pll_init_a.CLK_PERIOD = 20;   // 50 MHz init clock
    defparam u_pll_init_a.MULTI_FAC  = 24;   // = PLL A's MDIV; PLL_INIT's 17..34 table
    wire pll_lock, pll_rst;
    wire [5:0] icpsel; wire [2:0] lpfres;
    pll_galaxian_MOD #(.FCLKIN("48"), .IDIV(1), .MDIV(24), .ODIV0(46), .ODIV0_FRAC(7)) u_pll (
        .clkout0(clk_sys), .lock(pll_lock), .clkin(clk_a48),
        .reset(pll_rst), .icpsel(icpsel), .lpfres(lpfres), .lpfcap(2'b00));
    PLL_INIT u_pll_init (.CLKIN(clk50), .I_RST(~a_locked), .O_RST(pll_rst),
        .PLLLOCK(pll_lock), .O_LOCK(locked), .ICPSEL(icpsel), .LPFRES(lpfres));
    defparam u_pll_init.CLK_PERIOD = 20;     // 50 MHz init clock (the oscillator, not PLL B's reference)
    defparam u_pll_init.MULTI_FAC  = 24;     // = PLL B's MDIV; PLL_INIT's 17..34 table
`endif
endmodule
`default_nettype wire
