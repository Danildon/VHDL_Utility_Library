-------------------------------------------------------------------------------
-- Module Name : dd_util_ahb_lite_regs_bank
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: Configurable elastic buffer for clock-domain crossing and data 
-- flow control. Supports dual-clock or single-clock operation, 
-- first-word fall-through, programmable depth and widths, and 
-- almost-full/empty signaling. Suitable for buffering bursty traffic 
-- such as Ethernet frames while ensuring reliable throughput.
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
 
-- this module implements a Elastic BUffer. 
-- Depth and data width are configurable via generic parameters

entity dd_util_elastic_buffer is
  generic(
    -- asynchronous fifo
    g_dual_clock         : boolean   := true;
    -- First Word Fall Through              
    g_fwft               : boolean   := false;
    -- fifo depth
    g_wr_depth           : natural   := 4096;
    -- write data width
    g_wr_data_w          : natural   := 16;
    -- read data width
    g_rd_data_w          : natural   := 16;
    -- read latency: 1 or 2 clock cycles
    g_rd_latency         : natural   := 2;
    -- read enable internal control
    g_ren_ctrl           : boolean   := true;
    -- write enable internal control
    g_wen_ctrl           : boolean   := true;
    -- number of resync stages
    g_nof_sync_stage     : natural   := C_META_DELAY_LEN;
    -- almost empty limit
    g_almost_empty_limit : integer   := 1;
    -- almost full_limit
    g_almost_full_limit  : integer   := 4050;
    -- enable assertions for sanity checks
    g_sanity_check       : boolean   := true;
    -- (vendor, family, synthesis tool)
    g_target             : t_target  := (C_XILINX, C_KINTEX7, C_PRECISION);
    -- default reset level
    g_rst_lvl            : std_logic := '1'
    );
  port(
    -- write input clock
    wr_clk_i : in std_logic;
    -- read input clock
    rd_clk_i : in std_logic;
    -- write side input reset
    wr_rst_n_i : in std_logic;
    -- read side input reset
    rd_rst_n_i : in std_logic;

    -- input fifo data
    din_i         : in  std_logic_vector(g_wr_data_w - 1 downto 0);
    -- fifo write enable
    dv_i         : in  std_logic;
    -- end of frame
    eof_i       : in std_logic;
    -- fifo full signal
    full_o        : out std_logic;
    -- fifo almost full signal
    almost_full_o : out std_logic;

    -- output fifo data
    dout_o         : out std_logic_vector(g_rd_data_w - 1 downto 0);
    -- fifo read enable
    ren_i          : in  std_logic;
    -- fifo empty signal
    empty_o        : out std_logic;
    -- fifo almost empty signal
    almost_empty_o : out std_logic;
    -- fifo output data vaid signal
    valid_o        : out std_logic
    );
end dd_util_elastic_buffer;

architecture a_rtl of dd_util_elastic_buffer is

    --  TX ELASTIC BUFFER ----------------------------------------------------------

  signal s_mac_tx_dipa             : std_logic_vector(0 downto 0)  := (others => '0');
  signal s_mac_tx_wptr             : std_logic_vector(11 downto 0) := (others => '0');
  signal s_mac_tx_wptr_d           : std_logic_vector(11 downto 0) := (others => '0');
  signal s_mac_tx_wptr_d2          : std_logic_vector(11 downto 0) := (others => '0');
  signal s_mac_tx_wptr_d3          : std_logic_vector(11 downto 0) := (others => '0');
  signal s_mac_tx_wptr_d4          : std_logic_vector(11 downto 0) := (others => '0');
  signal s_mac_tx_wptr_stable      : std_logic                     := '0';
  signal s_mac_tx_wptr_stable_d    : std_logic                     := '0';
  signal s_mac_tx_wptr_stable_d2   : std_logic                     := '0';
  signal s_mac_tx_wptr_stable_d3   : std_logic                     := '0';
  signal s_tx_counter8             : unsigned(2 downto 0)          := (others => '0');
  signal s_mac_tx_wea              : std_logic_vector(1 downto 0)  := (others => '0');
  signal s_mac_tx_buf_size         : std_logic_vector(11 downto 0) := (others => '0');
  signal s_mac_tx_rptr             : std_logic_vector(11 downto 0) := (others => '1');
  signal s_mac_tx_rptr_d           : std_logic_vector(11 downto 0) := (others => '1');
  signal s_mac_tx_rptr_confirmed   : std_logic_vector(11 downto 0) := (others => '1');
  signal s_mac_tx_rptr_confirmed_d : std_logic_vector(11 downto 0) := (others => '1');
  type t_dobtype is array(integer range 0 to 1) of std_logic_vector(7 downto 0);
  signal s_mac_tx_dob : t_dobtype;
  type t_dopbtype is array(integer range 0 to 1) of std_logic_vector(0 downto 0);
  signal s_mac_tx_dopb                      : t_dopbtype;
  signal s_mac_tx_data2                     : std_logic_vector(7 downto 0) := (others => '0');
  signal s_mac_tx_eof2                      : std_logic                    := '0';
  signal s_mac_tx_eof2_d                    : std_logic                    := '0';
  signal s_complete_tx_frames_inbuf         : unsigned(7 downto 0)         := x"00"; -- can't have more than 147 frames in a 16k buffer
  signal s_atleast1_complete_tx_frame_inbuf : std_logic                    := '0';
  signal s_mac_tx_eof_toggle                : std_logic                    := '0';
  signal s_mac_tx_eof_toggle_d              : std_logic                    := '0';
  signal s_mac_tx_eof_toggle_d2             : std_logic                    := '0';
  signal s_mac_tx_eof_toggle_d3             : std_logic                    := '0';
  signal s_mac_tx_cts_local                 : std_logic                    := '0';

begin
  

  -- --  TX ELASTIC BUFFER ----------------------------------------------------------
  -- The purpose of the elastic buffer is two-fold:
  -- (a) a transition between the CLK-synchronous user side, and the TX_CLKG synchronous PHY side
  -- (b) storage for Ethernet transmit frames, to absorb traffic peaks, minimize the number of 
  -- UDP packets lost at high throughput.
  -- The tx elastic buffer is 16Kbits, large enough for TWO complete maximum size 
  -- (14addr+1500data+4FCS = 1518B) frames.

  -- write pointer management
  proc_mac_tx_wptr : process(wr_clk_i)
  begin
    if rising_edge(wr_clk_i) then
      if(user_rst_n_i = g_rst_lvl) then
        s_tx_counter8        <= (others => '0');
        s_mac_tx_wptr        <= (others => '0');
        s_mac_tx_wptr_stable <= '0';
      else
        s_tx_counter8 <= s_tx_counter8+ 1;

        if(dv_i = '1') then
          s_mac_tx_wptr <= std_logic_vector(unsigned(s_mac_tx_wptr) + 1);
        end if;

        -- update WPTR_D once every 8 clocks.
        if(s_tx_counter8 = 7) then
          s_mac_tx_wptr_d <= s_mac_tx_wptr;
        end if;

        -- allow WPTR reclocking with another clock, as long as it is away from the transition area
        --if(s_tx_counter8 < 6) then
        --  s_mac_tx_wptr_stable <= '1';
        --else
        --  s_mac_tx_wptr_stable <= '0';
        --end if;
        if(s_tx_counter8 = 7) then
          s_mac_tx_wptr_stable <= not s_mac_tx_wptr_stable;
        end if;
      end if;
    end if;
  end process proc_mac_tx_wptr;

  s_mac_tx_dipa(0) <= eof_i; -- indicates last byte in the tx packet

  -- select which RAMBlock to write to.
  s_mac_tx_wea(0) <= dv_i and (not s_mac_tx_wptr(11));
  s_mac_tx_wea(1) <= dv_i and s_mac_tx_wptr(11);

  --concatenate eof and data for elastic buffer
  s_tx_ram_din <= s_mac_tx_dipa(0 downto 0) & din_i;

  -- No need for initialization
  gen_inst_ram : for I in 0 to 1 generate
    inst_mem_tx : entity dd_util_lib.dd_util_ram_cr_cw
      generic map(
        g_ram       => C_TX_MEM,
        g_init_file => "",
        g_target    => g_target,
        g_rst_lvl   => g_rst_lvl
      )
      port map(
        wr_rst_n_i  => wr_rst_n_i,
        wr_clk_i  => wr_clk_i,
        dv_i     => s_mac_tx_wea(I),
        wr_addr_i => s_mac_tx_wptr(10 downto 0),
        wr_dat_i  => s_tx_ram_din,
        rd_rst_n_i  => rd_rst_n_i,
        rd_clk_i  => rd_clk_i,
        ren_i     => '1',
        rd_addr_i => s_mac_tx_rptr(10 downto 0),
        rd_dat_o  => s_tx_ram_dout(I),
        rd_val_o  => open
      );
    s_mac_tx_dob(I)              <= s_tx_ram_dout(I)(7 downto 0);
    s_mac_tx_dopb(I)(0 downto 0) <= f_sl2slv(s_tx_ram_dout(I)(8));
  end generate gen_inst_ram;

  s_mac_tx_data2 <= s_mac_tx_dob(f_sl2int(s_mac_tx_rptr_d(11)));
  s_mac_tx_eof2  <= s_mac_tx_dopb(f_sl2int(s_mac_tx_rptr_d(11)))(0);

  -- TX_CLKG zone. Reclock WPTR
  proc_mac_tx_wptr_resync : process(rd_clk_i)
  begin
    if rising_edge(rd_clk_i) then
      s_mac_tx_wptr_stable_d  <= s_mac_tx_wptr_stable;
      s_mac_tx_wptr_stable_d2 <= s_mac_tx_wptr_stable_d;
      s_mac_tx_wptr_stable_d3 <= s_mac_tx_wptr_stable_d2;
      --s_mac_tx_wptr_d2        <= s_mac_tx_wptr_d;
      --s_mac_tx_wptr_d3        <= s_mac_tx_wptr_d2;

      if(s_mac_tx_wptr_stable_d3 /= s_mac_tx_wptr_stable_d2) then
        -- WPTR is stable. OK to resample with the TX_CLKG clock.
        --s_mac_tx_wptr_d3 <= s_mac_tx_wptr_d2;
        s_mac_tx_wptr_d3 <= s_mac_tx_wptr_d;
      end if;
    end if;
  end process proc_mac_tx_wptr_resync;

  --MAC_TX_BUF_SIZE <= MAC_TX_WPTR_D3 + not(MAC_TX_RPTR);
  s_mac_tx_buf_size <= std_logic_vector(unsigned(s_mac_tx_wptr_d3) - unsigned(s_mac_tx_rptr));
  -- occupied tx buffer size for reading purposes (CLKG clock domain)(
  -- always lags, could be a bit more, never less.

  ---- TX FLOW CONTROL --------------------------------
  -- ask for more input data if there is room for at least 1K more input bytes
  -- Never write past the last confirmed read pointer location.

  -- read the last confirmed read pointer location and reclock in CLK domain when stable
  proc_mac_tx_cts : process(wr_clk_i)
  begin
    if rising_edge(wr_clk_i) then
      if(user_rst_n_i = g_rst_lvl) then
        s_tx_success_toggle_d     <= '0';
        s_tx_success_toggle_d2    <= '0';
        s_tx_success_toggle_d3    <= '0';
        s_mac_tx_rptr_confirmed_d <= (others => '1');
      else
        s_tx_success_toggle_d  <= s_tx_success_toggle;
        s_tx_success_toggle_d2 <= s_tx_success_toggle_d;
        s_tx_success_toggle_d3 <= s_tx_success_toggle_d2;

        --s_mac_tx_rptr_confirmed_dd <= s_mac_tx_rptr_confirmed;

        if(s_tx_success_toggle_d2 /= s_tx_success_toggle_d) then
          -- shortly after successful packet transmission. 
          s_mac_tx_rptr_confirmed_d <= s_mac_tx_rptr_confirmed;
        end if;
      end if;
    end if;
  end process proc_mac_tx_cts;

  -- Compute available room for more tx data
  proc_mac_tx_cts_available : process(wr_clk_i)
  begin
    if rising_edge(wr_clk_i) then
      if(user_rst_n_i = g_rst_lvl) then
        s_mac_tx_buf_free <= (others => '0');
      else
        --MAC_TX_BUF_FREE <= not (MAC_TX_WPTR_D2 + not MAC_TX_RPTR_CONFIRMED_D);
        s_mac_tx_buf_free <= not std_logic_vector(unsigned(s_mac_tx_wptr_d2) - unsigned(s_mac_tx_rptr_confirmed_d));
      end if;
    end if;
  end process proc_mac_tx_cts_available;

  -- Is there enough room for a complete max size frame?
  -- Don't cut it too close because user interface can flood the buffer very quickly (CLK @ 125 MHz clock)
  -- while we compute the buffer size with the possibly much slower RX_CLG (could be 2.5 MHz for 10Mbps).
  proc_mac_tx_cts_ctrl : process(wr_clk_i)
  begin
    if rising_edge(wr_clk_i) then
      if(user_rst_n_i = g_rst_lvl) then
        s_mac_tx_cts_local <= '0'; -- reset
      elsif(s_link_status_local = '0') then
        -- don't ask the stack for data if there is no link
        s_mac_tx_cts_local <= '0'; -- reset
      elsif(s_mac_tx_buf_free(11) = '0') then
        -- room for less than 2KB. Activate flow control
        s_mac_tx_cts_local <= '0';
      else
        s_mac_tx_cts_local <= '1';
      end if;
    end if;
  end process proc_mac_tx_cts_ctrl;
  mac_tx_cts_o <= s_mac_tx_cts_local;

  -- manage read pointer
  proc_mac_tx_rptr : process(rd_clk_i)
  begin
    if rising_edge(rd_clk_i) then
      if(s_sync_resettx = g_rst_lvl) then
        s_mac_tx_rptr   <= (others => '1');
        s_mac_tx_rptr_d <= (others => '1');
      else
        s_mac_tx_rptr_d <= s_mac_tx_rptr;

        if(s_sync_resetrx = g_rst_lvl) then
          s_mac_tx_rptr <= (others => '1');
        elsif(s_tx_state = 1) and (s_tx_byte_clk = '1') and (s_tx_byte_counter2(2 downto 0) <= 1) then
          -- read the first byte(s) in advance (need 2 RX_CLKG to get the data out)
          -- Note: we may temporarily read past the write pointer (by one location) 
          -- but will rewind immediately thereafter
          s_mac_tx_rptr <= std_logic_vector(unsigned(s_mac_tx_rptr) + 1);
        elsif(s_tx_state = 2) and (s_tx_event3 = '1') then
          -- we are done reading the packet. rewind the read pointer, as we went past the end of packet.
          s_mac_tx_rptr <= std_logic_vector(unsigned(s_mac_tx_rptr) - 1);
        elsif(s_tx_state = 2) and (s_tx_byte_clk = '1') then
          -- read the rest of the packet
          -- forward data from input elastic buffer to RGMII interface
          -- Note: we may temporarily read past the write pointer (by one location) 
          -- but will rewind immediately thereafter
          s_mac_tx_rptr <= std_logic_vector(unsigned(s_mac_tx_rptr) + 1);
        elsif(s_tx_state = 6) then
          -- collision detected. rewind read pointer to the start of frame.
          s_mac_tx_rptr <= s_mac_tx_rptr_confirmed;
        end if;
      end if;
    end if;
  end process proc_mac_tx_rptr;

  -- update confirmed read pointer after successful frame transmission
  proc_mac_tx_rptr_update : process(rd_clk_i)
  begin
    if rising_edge(rd_clk_i) then
      if(s_sync_resettx = g_rst_lvl) then
        s_mac_tx_rptr_confirmed <= (others => '1');
        s_tx_success_toggle     <= '0';
      elsif(s_tx_success = '1') then
        s_mac_tx_rptr_confirmed <= s_mac_tx_rptr;
        s_tx_success_toggle     <= not s_tx_success_toggle;
      end if;
    end if;
  end process proc_mac_tx_rptr_update;

  -- How many COMPLETE tx frames are available for transmission in the input elastic buffer?
  -- Transmission is triggered by the availability of a COMPLETE frame in the buffer (not just a few frame bytes)
  -- It is therefore important to keep track of the number of complete frames.
  -- At the elastic buffer input, a new complete frame is detected upon receiving the EOF pulse.
  proc_complete_tx_frames : process(wr_clk_i)
  begin
    if rising_edge(wr_clk_i) then
      if(user_rst_n_i = g_rst_lvl) then
        s_mac_tx_eof_toggle <= '0';
      elsif(dv_i = '1') and (eof_i = '1') then
        s_mac_tx_eof_toggle <= not s_mac_tx_eof_toggle; -- Need toggle signal to generate copy in RX_CLKG clock domain
      end if;
    end if;
  end process proc_complete_tx_frames;

  proc_complete_tx_frames_resync : process(rd_clk_i)
  begin
    if rising_edge(rd_clk_i) then
      if(s_sync_resettx = g_rst_lvl) then
        s_mac_tx_eof_toggle_d      <= '0';
        s_mac_tx_eof_toggle_d2     <= '0';
        s_complete_tx_frames_inbuf <= (others => '0');
      else
        s_mac_tx_eof_toggle_d  <= s_mac_tx_eof_toggle; -- reclock in TX_CLKG clock domain (to prevent glitches)
        s_mac_tx_eof_toggle_d2 <= s_mac_tx_eof_toggle_d;
        s_mac_tx_eof_toggle_d3 <= s_mac_tx_eof_toggle_d2;

        if(s_mac_tx_eof_toggle_d2 /= s_mac_tx_eof_toggle_d) and (s_tx_success = '0') then
          -- just added another complete frame into the tx buffer (while no successful transmission concurrently)
          s_complete_tx_frames_inbuf <= s_complete_tx_frames_inbuf+ 1;
        elsif(s_mac_tx_eof_toggle_d2 = s_mac_tx_eof_toggle_d) and (s_tx_success = '1')
          and (s_atleast1_complete_tx_frame_inbuf = '1') then
          -- a frame was successfully transmitted (and none was added at the very same instant)
          s_complete_tx_frames_inbuf <= s_complete_tx_frames_inbuf- 1;
        end if;
      end if;
    end if;
  end process proc_complete_tx_frames_resync;

  -- Flag to indicate at least one complete tx frame in buffer.
  s_atleast1_complete_tx_frame_inbuf <= '0' when (s_complete_tx_frames_inbuf = 0) else '1';

  proc_delay_eof2 : process(rd_clk_i)
  begin
    if rising_edge(rd_clk_i) then
      if(s_sync_resettx = g_rst_lvl) then
        s_mac_tx_eof2_d <= '0';
      elsif(s_tx_byte_clk = '1') then
        -- delay by one byte
        s_mac_tx_eof2_d <= s_mac_tx_eof2;
      end if;
    end if;
  end process proc_delay_eof2;

  end architecture a_rtl;