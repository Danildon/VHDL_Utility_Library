-------------------------------------------------------------------------------
-- Module Name : dd_util_ahb_lite_pkg
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description  : It provides constants, data types, and helper procedures to 
-- simplify using the AHB-Lite protocol in VHDL testbenches or models.
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package dd_util_ahb_lite_pkg is

  constant C_HTRANS_IDLE   : std_logic_vector(1 downto 0) := "00";
  constant C_HTRANS_BUSY   : std_logic_vector(1 downto 0) := "01";
  constant C_HTRANS_NONSEQ : std_logic_vector(1 downto 0) := "10";
  constant C_HTRANS_SEQ    : std_logic_vector(1 downto 0) := "11";

  constant C_HSIZE_BYTE  : std_logic_vector(2 downto 0) := "000";
  constant C_HSIZE_SHORT : std_logic_vector(2 downto 0) := "001";
  constant C_HSIZE_WORD  : std_logic_vector(2 downto 0) := "010";

  constant C_HBURST_SINGLE  : std_logic_vector(2 downto 0) := "000";
  constant C_HBURST_INCR    : std_logic_vector(2 downto 0) := "001";
  constant C_HBURST_WRAP4   : std_logic_vector(2 downto 0) := "010";
  constant C_HBURST_INCR4   : std_logic_vector(2 downto 0) := "011";
  constant C_HBURST_WRAP8   : std_logic_vector(2 downto 0) := "100";
  constant C_HBURST_INCR8   : std_logic_vector(2 downto 0) := "101";
  constant C_HBURST_WRAP16  : std_logic_vector(2 downto 0) := "110";
  constant C_HBURST_SINCR16 : std_logic_vector(2 downto 0) := "111";

  constant C_AHB_ADDR_WIDTH   : integer := 32;
  constant C_AHB_DATA_WIDTH   : integer := 32;
  constant C_AHB_HBURST_WIDTH : integer := 3;
  constant C_AHB_HPROT_WIDTH  : integer := 4;
  constant C_AHB_HSIZE_WIDTH  : integer := 3;
  constant C_AHB_HTRANS_WIDTH : integer := 2;
  constant C_AHB_HRESP_WIDTH  : integer := 2;


  type t_ahb_lite_mosi is
  record
    haddr     : std_logic_vector(C_AHB_ADDR_WIDTH-1 downto 0);
    hburst    : std_logic_vector(C_AHB_HBURST_WIDTH-1 downto 0);
    hmastlock : std_logic;
    hbusreq   : std_logic;
    hgrant    : std_logic;
    hprot     : std_logic_vector(C_AHB_HPROT_WIDTH-1 downto 0);
    hsize     : std_logic_vector(C_AHB_HSIZE_WIDTH-1 downto 0);
    htrans    : std_logic_vector(C_AHB_HTRANS_WIDTH-1 downto 0);
    hwdata    : std_logic_vector(C_AHB_DATA_WIDTH-1 downto 0);
    hwrite    : std_logic;
    hready    : std_logic;
    hsel      : std_logic;
  end record;


  type t_ahb_lite_miso is
  record
    hrdata    : std_logic_vector(C_AHB_DATA_WIDTH-1 downto 0);
    hreadyout : std_logic;
    hresp     : std_logic_vector(C_AHB_HRESP_WIDTH-1 downto 0);

  end record;

  procedure p_write_ahb_lite(
    address         : in  std_logic_vector(C_AHB_ADDR_WIDTH-1 downto 0);
    data            : in  std_logic_vector(C_AHB_DATA_WIDTH-1 downto 0);
    clk_period      : in  time;
    signal ahb_mosi : out t_ahb_lite_mosi
    );

  procedure p_read_ahb_lite(
    address         : in  std_logic_vector(C_AHB_ADDR_WIDTH-1 downto 0);
    signal data     : out std_logic_vector(C_AHB_DATA_WIDTH-1 downto 0);
    clk_period      : in  time;
    signal ahb_mosi : out t_ahb_lite_mosi;
    signal ahb_miso : in  t_ahb_lite_miso
    );

end package dd_util_ahb_lite_pkg;

package body dd_util_ahb_lite_pkg is

  procedure p_write_ahb_lite(
    address         : in  std_logic_vector(C_AHB_ADDR_WIDTH-1 downto 0);
    data            : in  std_logic_vector(C_AHB_DATA_WIDTH-1 downto 0);
    clk_period      : in  time;
    signal ahb_mosi : out t_ahb_lite_mosi
    ) is
  begin
    -- start of write
    ahb_mosi.hready <= '1';
    ahb_mosi.hsel   <= '1';  --(wrtsb)         The Master assert valid (data is valid)  (2)
    ahb_mosi.haddr  <= address;
    ahb_mosi.hwrite <= '1';
    ahb_mosi.htrans <= C_HTRANS_NONSEQ;
    ahb_mosi.hsize  <= C_HSIZE_WORD;
    wait for clk_period;
    ahb_mosi.hsel   <= '0';
    ahb_mosi.hwrite <= '0';
    ahb_mosi.hwdata <= data;
  end p_write_ahb_lite;

  procedure p_read_ahb_lite(
    address         : in  std_logic_vector(C_AHB_ADDR_WIDTH-1 downto 0);
    signal data     : out std_logic_vector(C_AHB_DATA_WIDTH-1 downto 0);
    clk_period      : in  time;
    signal ahb_mosi : out t_ahb_lite_mosi;
    signal ahb_miso : in  t_ahb_lite_miso
    ) is
  begin
    -- start of write
    ahb_mosi.hready <= '1';
    ahb_mosi.hsel   <= '1';  --(wrtsb)         The Master assert valid (data is valid)  (2)
    ahb_mosi.haddr  <= address;
    ahb_mosi.hwrite <= '0';
    ahb_mosi.htrans <= C_HTRANS_NONSEQ;
    ahb_mosi.hsize  <= C_HSIZE_WORD;
    wait for clk_period;
    ahb_mosi.hsel   <= '0';
    wait for clk_period;
    data            <= ahb_miso.hrdata;
  end p_read_ahb_lite;

end package body;


