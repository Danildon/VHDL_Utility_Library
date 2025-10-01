-------------------------------------------------------------------------------
-- Module Name : dd_util_ram_r_w_ratio
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: this module implements a dual port ram, with common clock, one
-- read port and one write port. Different port aspect ratio are supported
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;

-- This module implements a dual port ram, with common clock, one
-- read port and one write port. Different port aspect ratio are supported

entity dd_util_ram_r_w_ratio is
  generic(
    -- PORT A latency 1: LOW performance, 2: HIGH PERFORMANCE
    g_ram_a_latency : integer;
    -- PORT A: data width
    g_ram_a_data_w : integer;
    -- PORT A: depth
    g_ram_a_depth : integer;
    -- PORT B latency 1: LOW performance, 2: HIGH PERFORMANCE
    g_ram_b_latency : integer;
    -- PORT B: data width
    g_ram_b_data_w : integer;
    -- initialization file
    g_init_file : string := "";
    -- simulation: 1 enabled, 0 disabled (certain models are synthesizable but 
    --  do not work in simulation, e.g. VIVADO with different aspect ratio
    g_simulation : integer := 0
  );
  port(
    -- PORT A input clock
    clk_i : in std_logic;
    -- PORT A enable
    ena_i : in std_logic := '1';
    -- PORT A write enable
    wen_i : in std_logic;
    -- PORT A write address
    wr_addr_i : in std_logic_vector(f_ceil_log2(g_ram_a_depth) - 1 downto 0) ;
    -- PORT A write data
    wr_dat_i : in std_logic_vector(g_ram_a_data_w - 1 downto 0);
    -- PORT B enable
    enb_i : in std_logic := '1';
    -- PORT B read address
    rd_addr_i : in std_logic_vector(f_ceil_log2(g_ram_a_depth*g_ram_a_data_w/g_ram_b_data_w) - 1 downto 0);
    -- PORT B read data
    rd_dat_o : out std_logic_vector(g_ram_b_data_w - 1 downto 0)
  );
end dd_util_ram_r_w_ratio;

architecture a_str of dd_util_ram_r_w_ratio is

begin

  -- Use port a only for write
  -- Use port b only for read
  inst_mem : entity dd_util_lib.dd_util_ram_crw_crw
    generic map(
      g_ram_a_latency => g_ram_a_latency,
      g_ram_a_data_w  => g_ram_a_data_w,
      g_ram_a_depth   => g_ram_a_depth,
      g_ram_b_latency => g_ram_b_latency,
      g_ram_b_data_w  => g_ram_b_data_w,
      g_init_file     => g_init_file,
      g_simulation    => g_simulation
    )
    port map(
      clk_a_i     => clk_i,
      clk_b_i     => clk_i,
      ena_i       => ena_i,
      enb_i       => enb_i,
      wen_a_i     => wen_i,
      wen_b_i     => '0',
      data_wr_a_i => wr_dat_i,
      data_wr_b_i => (others => '0'),
      addr_a_i    => wr_addr_i,
      addr_b_i    => rd_addr_i,
      data_rd_a_o => open,
      data_rd_b_o => rd_dat_o
    );

end a_str;
