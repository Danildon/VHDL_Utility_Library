-------------------------------------------------------------------------------
-- Module Name : dd_util_async_reset
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: Apply reset immediately and release it synchronously on the rising edge of clk_i.
-- Synchronous resets are recommended, especially for large blocks like DSPs and block RAMs,
-- which support only synchronous resets by design. Using synchronous resets enables proper
-- inference of DSPs and block RAMs; asynchronous resets may force these structures into
-- fabric logic, potentially degrading performance. DSP pipeline registers and block RAM
-- output registers support only synchronous resets. Output registers also reduce clock-to-out (Tco).
-- As a general rule, use synchronous resets within the FPGA—they are automatically timed and
-- do not require special constraints. 
-- The input asynchronous reset is active on g_rst_lvl; the output reset is active low.
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;

-- Asynchronously assert reset and release it synchronously over g_delay_len cycles.
entity dd_util_async_reset is
  generic(
    -- Edge selection for synchronous release: 1 = rising, 0 = falling
    g_rising_edge : integer;
    -- Number of resynchronization stages to reduce metastability
    g_delay_len   : integer := 2;
    -- Asynchronous reset active level
    g_rst_lvl     : std_logic := '1'
  );
  port(
    -- Asynchronous input reset, active at g_rst_lvl
    arst_i  : in  std_logic;
    -- Clock input
    clk_i   : in  std_logic;
    -- Synchronously resynchronized output reset, active low
    rst_n_o : out std_logic
  );
end dd_util_async_reset;

architecture a_rtl of dd_util_async_reset is
  -- Active-low output reset
  constant C_OUT_RESET_LEVEL : std_logic := '0';

  -- Shift register array with g_delay_len stages
  type t_meta_regs is array (natural range <>) of std_logic;
  signal s_resync_reg : t_meta_regs(0 to g_delay_len-1) := (others => '0');

begin

  -- Asynchronous assert, synchronous release of reset
  proc_resync : process(clk_i, arst_i)
  begin
    if arst_i = g_rst_lvl then
      -- Asynchronous assertion
      s_resync_reg <= (others => C_OUT_RESET_LEVEL);
    else
      if rising_edge(clk_i) then
        -- Shift through the resynchronization stages
        s_resync_reg(0) <= not C_OUT_RESET_LEVEL;
        for i in 1 to g_delay_len-1 loop
          s_resync_reg(i) <= s_resync_reg(i-1);
        end loop;
      end if;
    end if;
  end process proc_resync;

  -- Output the final stage
  rst_n_o <= s_resync_reg(g_delay_len-1);

end a_rtl;

