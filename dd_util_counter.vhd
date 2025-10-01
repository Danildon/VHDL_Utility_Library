-------------------------------------------------------------------------------
-- Module Name : dd_util_counter
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: general purpose counter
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

-- general purpose counter
entity dd_util_counter is
  generic(
    -- counter data width
    g_data_w   : integer;
    -- watchdog timer value:
    g_wd_timer : integer;
    -- counter direction, 1: up, 0 : down
    g_dir      : integer
    );
  port(
    -- input clock
    clk_i      : in  std_logic;
    -- input reset
    rst_n_i    : in  std_logic;
    -- clock enable
    ce_i       : in  std_logic;
    -- active high strobe for counter loading
    load_i     : in  std_logic;
    -- data to be loaded
    load_dat_i : in  std_logic_vector(g_data_w - 1 downto 0);
    -- output counter
    cnt_o      : out std_logic_vector(g_data_w - 1 downto 0);
    -- timer output
    timer_o    : out std_logic
    );
end entity dd_util_counter;

architecture a_rtl of dd_util_counter is
  signal s_cnt   : unsigned(g_data_w - 1 downto 0);
  signal s_timer : std_logic;
begin

  -- check direction
  assert g_dir = 1 or g_dir = 0 report "direction should be an integer 1: up, 0:down" severity error;

  proc_count : process(clk_i)
  begin
    if rising_edge(clk_i) then
      if (rst_n_i = '0') then
        s_cnt <= (others => '0');
      elsif (ce_i = '1') then
        if load_i = '1' then
          s_cnt <= unsigned(load_dat_i);
        elsif (s_cnt = to_unsigned(g_wd_timer-1, s_cnt'length)) then
          s_cnt <= (others => '0');
        elsif g_dir = 1 then
          s_cnt <= s_cnt + 1;
        else
          s_cnt <= s_cnt - 1;
        end if;
      end if;
    end if;
  end process proc_count;

  -- watchdog control process
  proc_timer : process(clk_i)
  begin
    if rising_edge(clk_i) then
      if (rst_n_i = '0') then
        s_timer <= '0';
      elsif (ce_i = '1') then
        -- check the watchdog
        if s_cnt = to_unsigned(g_wd_timer-1, s_cnt'length) then
          s_timer <= '1';
        else
          s_timer <= '0';
        end if;
      end if;
    end if;
  end process proc_timer;

  -- output assignments
  cnt_o   <= std_logic_vector(s_cnt);
  timer_o <= s_timer;
  
end architecture a_rtl;
