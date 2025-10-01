-------------------------------------------------------------------------------
-- Module Name : dd_util_ccd_resync_xil
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: Implements a re-synchronizer circuit for transferring
--              std_logic signals across clock domains. Synchronization is
--              achieved with g_meta_levels registers (typically 2) in the
--              destination clock domain.
--              Note: Some synthesis tools may infer SRLs instead of
--              discrete registers, which would break proper clock domain
--              crossing. To avoid this, special attributes must be applied.
--              These attributes can be specified either through HDL
--              attribute keywords or via dedicated constraint files,
--              depending on the synthesis tool and vendor.
--              This implementation relies on Xilinx-specific attributes
--              and should only be used in Xilinx designs.
--              A false path can also be defined in the XDC file, for example:
--              set_false_path -to [get_pins -hierarchical {gen_dd_ccd_resync[1].s_resync_reg_reg[1]/D}]
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;

-- This module implements a re-synchronizer circuit, used in cross 
-- clock domain for std_logic signals. The circuit is done with
-- g_meta_levels (usually 2) registers in the destination clock domain 
entity dd_util_ccd_resync_xil is
  generic(
    -- default nof flipflops (ff) in meta stability recovery delay line
    g_meta_levels : integer
  );
  port(
    -- input clock
    clk_i : in std_logic;
    -- input signal on the source clock domain
    ccd_din_i : in std_logic;
    -- output signal on the destination clock domain
    ccd_din_o : out std_logic
  );
end dd_util_ccd_resync_xil;

architecture a_rtl of dd_util_ccd_resync_xil is

  type t_meta_regs is array (g_meta_levels downto 0) of std_logic;
  signal s_resync_reg                 : t_meta_regs := (others => '0');
  attribute async_reg                 : string;
  attribute shreg_extract             : string;
  attribute async_reg of s_resync_reg : signal is "true";

  -- Prevent XST from translating two FFs into SRL plus FF
  attribute shreg_extract of s_resync_reg : signal is "no";

begin
  -- Safety check on input generic
  assert g_meta_levels >= 2
    report "dd_util_ccd_resync: g_meta_levels must be at least 2 to combat metastability"
    severity error;

  s_resync_reg(0) <= ccd_din_i;

  gen_dd_ccd_resync : for k in 1 to g_meta_levels generate
    proc_resync : process(clk_i)
    begin
      if rising_edge(clk_i) then
        s_resync_reg(k) <= s_resync_reg(k - 1);
      end if;
    end process proc_resync;
  end generate gen_dd_ccd_resync;

  ccd_din_o <= s_resync_reg(g_meta_levels);

end a_rtl;
