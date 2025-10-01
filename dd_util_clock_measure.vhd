-------------------------------------------------------------------------------
-- Module Name : dd_util_clock_measure
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: clock measurement module, count the number of transition of an 
--              input clock in 1 sec with a reference clock, known frequency.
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

-------------------------------------------------------------------------------
-- ENTITY
-------------------------------------------------------------------------------
-- Count the number of transition of an 
-- input clock in 1 sec with a reference clock, known frequency.
entity dd_util_clock_measure is
  generic(
    -- reference clock frequency Herts
    g_ref_clock_freq      : integer;
    -- clock count width, number of bits of the clock cycles counter  
    g_clock_width    : integer
    );
  port(                                   
    -- reference input knows clock
    ref_clk_i   : in  std_logic;            
    -- input reset, active low, synchronous with ref_clk_i
    rst_n_i : in  std_logic;            
    -- input, clock to be measured
    clock_to_measure_i : in std_logic;                                                 
    -- output pulse
    output_frequency_hz_o : out std_logic_vector(g_clock_width-1 downto 0)             
    );
end dd_util_clock_measure;

architecture a_rtl of dd_util_clock_measure is
  signal s_counter : unsigned(g_clock_width - 1 downto 0) := (others => '0');
  -- internal 1 second tick, generated with reference clock
  signal s_1s_tick     : std_logic; 
  -- toggling signal in reference clock domain
  signal s_1s_tick_tgl : std_logic := '0';  
  -- measured clock domain
  signal s_1s_tick_tgl_d  : std_logic;
  signal s_1s_tick_tgl_d2 : std_logic;
  signal s_1s_tick_tgl_d3 : std_logic;
  signal s_1s_tick_ccd    : std_logic;
  
  signal s_output_frequency_hz : std_logic_vector(g_clock_width-1 downto 0);
begin  
  
  inst_1s_tick : entity dd_util_lib.dd_util_tick_gen
  generic map(
    g_clock_div => g_ref_clock_freq
  )
  port map(
    clk_i => ref_clk_i,
    rst_n_i => rst_n_i,
    pulse_o => s_1s_tick
  ); 
  
  -- pass the 1 sec tick to the measured clock domain: toggling
  proc_ccd_toggle: process(ref_clk_i)
  begin
    if rising_edge(ref_clk_i) then
      if s_1s_tick = '1' then
        s_1s_tick_tgl <= not s_1s_tick_tgl;
      end if;
    end if;
  end process proc_ccd_toggle;  
  
  --###########################################################################
  -- measured clock domain
  
  proc_tgl_resample: process(clock_to_measure_i)
  begin
    if rising_edge(clock_to_measure_i) then
      s_1s_tick_tgl_d  <= s_1s_tick_tgl;
      s_1s_tick_tgl_d2  <= s_1s_tick_tgl_d;
      s_1s_tick_tgl_d3  <= s_1s_tick_tgl_d;
      s_1s_tick_ccd     <= s_1s_tick_tgl_d3 xor s_1s_tick_tgl_d;
    end if;
  end process proc_tgl_resample; 
  
  
  
  -----------------------------------------------------------------------------
  -- this process count with the measured clock and is reset every second
  -----------------------------------------------------------------------------
  proc_1s_counter : process(clock_to_measure_i)
  begin
    if (clock_to_measure_i'event and clock_to_measure_i = '1') then
      if (s_1s_tick_ccd = '1') then
        s_counter               <= (others => '0');
        s_output_frequency_hz   <= std_logic_vector(s_counter);
      else
        s_counter <= s_counter + 1;
      end if;
    end if;
  end process proc_1s_counter;
  
  -----------------------------------------------------------------------------
  -- this process samples the output frequency in the reference clock domain
  -----------------------------------------------------------------------------
  proc_out_freq : process(ref_clk_i)
  begin
    if (ref_clk_i'event and ref_clk_i = '1') then
        output_frequency_hz_o   <= s_output_frequency_hz;
    end if;
  end process proc_out_freq;
  
end a_rtl;