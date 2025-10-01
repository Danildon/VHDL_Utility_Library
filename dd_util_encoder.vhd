-------------------------------------------------------------------------------
-- Module Name : dd_util_encoder
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: Clocked priority encoder module that outputs the binary index of 
--				the highest asserted bit in din_i, along with a valid flag.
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

--* General purpose encoder
--* @version 1.0.0
entity dd_util_encoder is
  generic(
    --* input data width
    g_data_w : integer
    );
  port(
    --* input clock
    clk_i   : in  std_logic;
    --* input data valid
    dv_i    : in  std_logic;
    --* input data
    din_i   : in  std_logic_vector(g_data_w - 1 downto 0);
    --* output data valid
    dv_o    : out std_logic;
    --* output encoded data
    dout_o  : out std_logic_vector(f_ceil_log2(g_data_w) - 1 downto 0)
    );
end entity dd_util_encoder;

architecture a_rtl of dd_util_encoder is
--`protect begin
begin
  proc_enc : process(clk_i)
  begin
    if rising_edge(clk_i) then
      dv_o <= dv_i;
      if dv_i = '1' then
        for k in 0 to g_data_w - 1 loop
          if din_i(k) = '1' then
            dout_o <= std_logic_vector(to_unsigned(k, f_ceil_log2(g_data_w)));
          end if;
        end loop;
      end if;
    end if;
  end process proc_enc;
--`protect end
end a_rtl;

