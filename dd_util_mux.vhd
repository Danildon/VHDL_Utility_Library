-------------------------------------------------------------------------------
-- Module Name : dd_util_mux
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description : general purpose multiplexer
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;

-- General purpose multiplexer
entity dd_util_mux is
  generic(
    -- input data width
    g_data_w     : integer;
    -- implementation type, C_CES_COMB: combinatorial mux, C_CES_SYNC: synchronuous mux
    g_arch_type  : integer;
    -- number of inputs
    g_nof_inputs : integer
    );
  port(
    -- input clock
    clk_i  : in  std_logic;
    -- mux select control input
    sel_i  : in  std_logic_vector(f_ceil_log2(g_nof_inputs) - 1 downto 0);
    -- mux input data as concatenation of g_nof_inputs inputs of data width g_data_w
    din_i  : in  std_logic_vector(g_nof_inputs * g_data_w - 1 downto 0);
    -- output selected data
    dout_o : out std_logic_vector(g_data_w - 1 downto 0)
    );
end entity dd_util_mux;

architecture a_rtl of dd_util_mux is
  type t_mux_array is array (natural range 0 to g_nof_inputs - 1) of std_logic_vector(g_data_w - 1 downto 0);
  signal s_array_val : t_mux_array;

begin
  assert g_arch_type = C_CES_COMB or g_arch_type = C_CES_SYNC
    report "dd_util_mux: architecture could only be 0:comb or 1: sync"
    severity failure;

  gen_comb : if g_arch_type = C_CES_COMB generate
    gen_mux : for i in s_array_val'range generate
      s_array_val(i) <= din_i(dout_o'left + (i * g_data_w) downto i * g_data_w);
    end generate;

    dout_o <= s_array_val(f_slv2nat(sel_i));
  end generate gen_comb;

  gen_sync : if g_arch_type = C_CES_SYNC generate
    gen_mux : for i in s_array_val'range generate
      proc_mux : process(clk_i)
      begin
        if rising_edge(clk_i) then
          s_array_val(i) <= din_i(dout_o'left + (i * g_data_w) downto i * g_data_w);
        end if;
      end process proc_mux;
    end generate;

    dout_o <= s_array_val(f_slv2nat(sel_i));
  end generate gen_sync;
end architecture a_rtl;

