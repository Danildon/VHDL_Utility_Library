-------------------------------------------------------------------------------
-- Module Name : dd_util_registers_axi4lite_wrapper
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: this module implements a barrier of input registers with width
--              and number that can be set via generics, as well as output regs.
--              both the read and the write operations are controlled via AXI4
--              LITE transactions.
--              The input registers'addresses are placed at the beginning
--              whereas the output registers are placed right after input regs.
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
use dd_util_lib.dd_util_axi_pkg.all;

entity dd_util_registers_axi4lite_wrapper is
  generic (
    -- number of input registers
    g_nof_in_regs  : natural;
    -- input registers data width
    g_data_in_w    : natural;
    -- number of output registers
    g_nof_out_regs : natural;
    -- output registers data width
    g_data_out_w   : natural
    );
  port (
    -- Global input clock
    axi_clk_i   : in  std_logic;
    -- Global Reset Signal. This Signal is Active LOW
    axi_rst_n_i : in  std_logic;
    -- input regs
    in_regs_i   : in  std_logic_vector(g_nof_in_regs*g_data_in_w-1 downto 0);
    --output regs
    out_regs_o  : out std_logic_vector(g_nof_out_regs*g_data_out_w-1 downto 0);
    -- axi4 lite master in slave out interface
    -- write address stream
    awready     : out std_logic;
    -- write stream
    wready      : out std_logic;
    -- write response
    bresp       : out std_logic_vector(C_AXI4LITE_RESP_W-1 downto 0);
    bvalid      : out std_logic;
    -- read address stream
    arready     : out std_logic;
    -- read response
    rresp       : out std_logic_vector(C_AXI4LITE_RESP_W-1 downto 0);
    rdata       : out std_logic_vector(C_AXI4LITE_DATA_W-1 downto 0);
    rvalid      : out std_logic;
    -- axi4 lite master out slave in interface
    -- write address stream
    awaddr      : in  std_logic_vector(C_AXI4LITE_ADDR_W-1 downto 0);
    awvalid     : in  std_logic;
    -- write stream
    wdata       : in  std_logic_vector(C_AXI4LITE_DATA_W-1 downto 0);
    wvalid      : in  std_logic;
    wstrb       : in  std_logic_vector(C_AXI4LITE_DATA_W/8-1 downto 0);
    -- read address stream
    araddr      : in  std_logic_vector(C_AXI4LITE_ADDR_W-1 downto 0);
    arvalid     : in  std_logic;
    -- read response
    rready      : in  std_logic;
    bready      : in  std_logic
    );
end dd_util_registers_axi4lite_wrapper;

architecture a_str of dd_util_registers_axi4lite_wrapper is

  signal s_axi4_miso_o : t_axi4lite_miso;
  signal s_axi4_mosi_i : t_axi4lite_mosi;

begin

  awready <= s_axi4_miso_o.awready;
  wready  <= s_axi4_miso_o.wready;
  bresp   <= s_axi4_miso_o.bresp;
  bvalid  <= s_axi4_miso_o.bvalid;
  arready <= s_axi4_miso_o.arready;
  rresp   <= s_axi4_miso_o.rresp;
  rdata   <= s_axi4_miso_o.rdata;
  rvalid  <= s_axi4_miso_o.rvalid;

  s_axi4_mosi_i.awaddr  <= awaddr;
  s_axi4_mosi_i.awvalid <= awvalid;
  s_axi4_mosi_i.wdata   <= wdata;
  s_axi4_mosi_i.wvalid  <= wvalid;
  s_axi4_mosi_i.araddr  <= araddr;
  s_axi4_mosi_i.arvalid <= arvalid;
  s_axi4_mosi_i.rready  <= rready;
  s_axi4_mosi_i.bready  <= bready;
  s_axi4_mosi_i.wstrb   <= wstrb;


  inst_util_registers_axi4lite : entity dd_util_lib.dd_util_registers_axi4lite
    generic map(
      g_nof_in_regs  => g_nof_in_regs,  --: natural := 32;
      g_data_in_w    => g_data_in_w,    --: natural := 32;
      g_nof_out_regs => g_nof_out_regs,  --: natural := 32;
      g_data_out_w   => g_data_out_w   --: natural := 32;
      )
    port map(
      axi_clk_i   => axi_clk_i,         --: in std_logic;
      axi_rst_n_i => axi_rst_n_i,       --: in std_logic;
      in_regs_i   => in_regs_i,  --: in std_logic_vector(g_nof_in_regs*g_data_in_w-1 downto 0);
      out_regs_o  => out_regs_o,  --: out std_logic_vector(g_nof_out_regs*g_data_out_w-1 downto 0);
      axi4_miso_o => s_axi4_miso_o,     --: out t_axi4lite_miso;
      axi4_mosi_i => s_axi4_mosi_i      --: in t_axi4lite_mosi
      );

end architecture a_str;  -- arch
