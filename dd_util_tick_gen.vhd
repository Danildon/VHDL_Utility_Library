--==============================================================================
-- Module Name : dd_util_tick_gen
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
--------------------------------------------------------------------------------
-- Description: pulse generator, generate an output pulse for one clock cycle 
--              every g_clock_div clock pulses.
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;

-- Pulse generator, generate a pulse of one clock cycle every 
-- g_clock_div clock cycles
entity dd_util_tick_gen is
  generic(
    -- input clock frequency divider
    g_clock_div : integer
  );
  port(
    clk_i   : in  std_logic; -- input clock
    rst_n_i : in  std_logic; -- input reset, synchronous active low
    pulse_o : out std_logic  -- output pulse
  );
end dd_util_tick_gen;

architecture a_rtl of dd_util_tick_gen is
  signal s_count : unsigned(f_ceil_log2(g_clock_div) - 1 downto 0);
begin

  proc_m_counter : process(clk_i)
  begin
    if (clk_i'event and clk_i = '1') then
      if (rst_n_i = '0') then
        s_count <= (others => '0');
        pulse_o <= '0';
      else
        if (s_count < g_clock_div - 1) then
          pulse_o <= '0';
          s_count <= s_count + 1;
        else
          pulse_o <= '1';
          s_count <= (others => '0');
        end if;
      end if;
    end if;
  end process proc_m_counter;

end a_rtl;
