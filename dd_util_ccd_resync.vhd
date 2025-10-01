-------------------------------------------------------------------------------
-- Module Name : dd_util_ccd_resync
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: Re-synchronizer for crossing std_logic signals between clock domains.
-- Uses g_meta_levels registers to reduce metastability. Vendor-specific attributes
-- or constraints may be needed to ensure proper register inference.
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;
use dd_util_lib.dd_target_pkg.all;

-- Cross-clock domain re-synchronizer for std_logic signals.
-- Uses g_meta_levels registers (typically 2) in the destination clock domain
-- to reduce metastability.
-- @version 1.0.0
entity dd_util_ccd_resync is
  generic(
    -- Number of flip-flops in the metastability recovery chain
    g_meta_levels : integer
    );
  port(
    -- Input clock in the destination domain
    clk_i     : in  std_logic;
    -- Input signal from the source clock domain
    ccd_din_i : in  std_logic;
    -- Output signal synchronized to the destination clock domain
    ccd_din_o : out std_logic
    );
end dd_util_ccd_resync;

architecture a_rtl of dd_util_ccd_resync is

begin

  -- Check that g_meta_levels is sufficient for metastability mitigation
  assert g_meta_levels >= 2
    report "dd_util_ccd_resync: g_meta_levels must be at least 2 to combat metastability"
    severity error;

  -- Implementation for Xilinx Vivado
  gen_dd_resync_xil: if C_SYNTH_TOOL = C_VIVADO generate
    inst_resync: entity dd_util_lib.dd_util_ccd_resync_xil
      generic map(
        g_meta_levels => g_meta_levels
      )
      port map(
        clk_i     => clk_i,
        ccd_din_i => ccd_din_i,
        ccd_din_o => ccd_din_o
      );
  end generate gen_dd_resync_xil;

  -- Generic implementation for non-Vivado tools
  gen_dd_resync_indep: if C_SYNTH_TOOL /= C_VIVADO generate
    signal s_din_meta : std_logic_vector(g_meta_levels-1 downto 0);
  begin
    proc_resync : process (clk_i)
    begin
      if rising_edge(clk_i) then
        s_din_meta <= s_din_meta(s_din_meta'left-1 downto 0) & ccd_din_i;
      end if;
    end process proc_resync;

    ccd_din_o <= s_din_meta(g_meta_levels-1);
  end generate gen_dd_resync_indep;

end a_rtl;

