-------------------------------------------------------------------------------
-- Module Name : dd_util_edge_detector
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description  : This module detects signal edges based on the generic
--                g_level_edge. When g_level_edge = C_CES_RISING, it
--                detects rising edges; when g_level_edge = C_CES_FALLING,
--                it detects falling edges.
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;

-- The module detect the edge of a signal based on the generic
-- g_level_edge. If g_level_edge = C_CES_RISING the module detect the rising
-- edge of the signal. If g_level_edge = C_CES_FALLING the module detect the
-- falling edge of the signal.
-- @version 1.0.0
entity dd_util_edge_detector is
  generic(
    -- Rising or falling edge event to be detected
    -- g_event_edge can be C_RISING_EDGE or C_FALLING_EDGE
    g_event_edge : integer
    );
  port(
    -- input clcok
    clk_i   : in  std_logic;
    -- signal which edge has to be detected
    din_i   : in  std_logic;
    -- detected edge
    dout_o  : out std_logic
    );
end dd_util_edge_detector;

architecture a_rtl of dd_util_edge_detector is
  signal s_din_d  : std_logic;
  signal s_strobe : std_logic := '0';

begin

  -- process to register input signal. xor operation detect both rising and
  -- falling edge. the internal condition (din_i = g_event_edge) allows to select
  -- the desired edge event
  proc_reg : process(clk_i)
  begin
    if rising_edge(clk_i) then
      s_din_d <= din_i;
      --
      if din_i = f_int2sl(g_event_edge) then
        s_strobe <= din_i xor s_din_d;
      else
        s_strobe <= '0';
      end if;
    --
    end if;
  end process proc_reg;

  dout_o <= s_strobe;

end a_rtl;
