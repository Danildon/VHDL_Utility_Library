-------------------------------------------------------------------------------
-- Module Name : dd_util_pri_arbiter
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: This module implements a priority arbiter that grants access to 
-- one requestor at a time based on a fixed-priority scheme.
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dd_util_pri_arbiter is
	generic ( 
    g_units: integer := 7 -- number of units controlled by the arbiter
  );
	port (
		clk_i   : in    std_logic;
		rst_n_i : in    std_logic;

		req_i   : in    std_logic_vector(g_units-1 downto 0);
		ack_i   : in    std_logic;
		grant_o : out   std_logic_vector(g_units-1 downto 0)
	);
end;

architecture a_rtl of dd_util_pri_arbiter is
	signal s_grant_q  : std_logic_vector(g_units-1 downto 0);
	signal s_sel_gnt  : std_logic_vector(g_units-1 downto 0);
begin
	grant_o    <= s_grant_q;
	s_sel_gnt  <= req_i and      std_logic_vector(unsigned(not(req_i)) + 1);       -- Select new winner

	process (clk_i)
	begin
	  if rising_edge(clk_i) then
      if rst_n_i = '0' then
    		s_grant_q <= (others => '0');
    	else
    		if s_grant_q = (g_units-1 downto 0 => '0') or ack_i = '1' then
    			s_grant_q <= s_sel_gnt;
    		end if;
      end if;
	  end if;
	end process;

end a_rtl;