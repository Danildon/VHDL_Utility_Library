-------------------------------------------------------------------------------
-- Module Name : dd_util_ram_crw_cw
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: Dual port memory with 2 clock domains. port A is R/W capable, 
-- port B is only W capable
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;

-- Dualport memory with 2 clock domains. port A is R/W capable, 
-- port B is only W capable 
entity dd_util_ram_crw_cw is
  generic(
    -- latency 1: LOW performance, 2: HIGH PERFORMANCE
    g_ram_latency : integer;
    -- data width
    g_ram_data_w : integer;
    -- depth
    g_ram_depth : integer;
    -- initialization file
    g_init_file : string := "";
    -- simulation: 1 enabled, 0 disabled (certain models are synthesizable but 
    -- do not work in simulation, e.g. VIVADO with different aspect ratio
    g_simulation : integer := 0
  );
  port(
    -- input clock on read/write port
    clk_a_i : in std_logic;
    -- input reset on read port
    clk_b_i : in std_logic;
    -- enable, port A
    ena_i : in std_logic := '1';
    -- enable, port B
    enb_i : in std_logic := '1';
    -- write enable on port A
    wen_a_i : in std_logic;
    -- write enable on port B
    wen_b_i : in std_logic;
    -- write data on read/write port
    data_wr_a_i : in std_logic_vector(g_ram_data_w - 1 downto 0);
    -- write data on write port
    data_wr_b_i : in std_logic_vector(g_ram_data_w - 1 downto 0);
    -- address on read/write port
    addr_a_i : in std_logic_vector(f_ceil_log2(g_ram_depth) - 1 downto 0);
    -- address on read port
    addr_b_i : in std_logic_vector(f_ceil_log2(g_ram_depth) - 1 downto 0);
    -- read data on read/write port
    data_rd_a_o : out std_logic_vector(g_ram_data_w - 1 downto 0)
  );
end dd_util_ram_crw_cw;

architecture a_str of dd_util_ram_crw_cw is

begin

  -- Dual clock domain

  inst_mem : entity dd_util_lib.dd_util_ram_crw_crw
    generic map(
      g_ram_a_latency => g_ram_latency,
      g_ram_a_data_w  => g_ram_data_w,
      g_ram_a_depth   => g_ram_depth,
      g_ram_b_latency => g_ram_latency,
      g_ram_b_data_w  => g_ram_data_w,
      g_init_file     => g_init_file,
      g_simulation    => g_simulation
    )
    port map(
      clk_a_i     => clk_a_i,
      clk_b_i     => clk_b_i,
      wen_a_i     => wen_a_i,
      wen_b_i     => wen_b_i,
      data_wr_a_i => data_wr_a_i,
      data_wr_b_i => data_wr_b_i,
      addr_a_i    => addr_a_i,
      addr_b_i    => addr_b_i,
      ena_i       => ena_i,
      enb_i       => enb_i,
      data_rd_a_o => data_rd_a_o,
      data_rd_b_o => open
    );
	
end a_str;
