-------------------------------------------------------------------------------
-- Module Name : dd_util_ahb_lite_regs_bank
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
use dd_util_lib.dd_util_ahb_lite_pkg.all;

entity dd_util_ahb_lite_regs_bank is
  generic (
    -- number of input registers
    g_nof_in_regs  : natural := 32;
    -- input registers data width
    g_data_in_w    : natural := 32;
    -- number of output registers
    g_nof_out_regs : natural := 32;
    -- output registers data width
    g_data_out_w   : natural := 32
    );
  port (
    -- Global input clock
    clk_ahb_i       : in  std_logic;
    -- Global Reset Signal. This Signal is Active LOW
    rst_ahb_i       : in  std_logic;
    -- enable register bank
    ena_i           : in  std_logic;
    -- input regs
    in_regs_i       : in  std_logic_vector(g_nof_in_regs*g_data_in_w-1 downto 0);
    --output regs
    out_regs_o      : out std_logic_vector(g_nof_out_regs*g_data_out_w-1 downto 0);
    -- axi4 lite master in slave out interface
    ahb_lite_miso_o : out t_ahb_lite_miso;
    -- axi4 lite master out slave in interface
    ahb_lite_mosi_i : in  t_ahb_lite_mosi
    );
end dd_util_ahb_lite_regs_bank;

architecture a_rtl of dd_util_ahb_lite_regs_bank is

  -- Example-specific design signals
  -- local parameter for addressing 32 bit / 64 bit C_AXI4LITE_DATA_W
  -- C_ADDR_LSB is used for addressing 32/64 bit registers/memories
  -- C_ADDR_LSB = 2 for 32 bits (n downto 2)
  -- C_ADDR_LSB = 3 for 64 bits (n downto 3)
  constant C_ADDR_LSB             : integer := (C_AHB_DATA_WIDTH/32)+ 1;
  constant C_MEM_ADDR_BITS_OUT    : integer := f_ceil_log2(g_nof_out_regs);
  constant C_MEM_ADDR_BITS_IN     : integer := f_ceil_log2(g_nof_in_regs);
  constant C_WRITE_REGS_BASE_ADDR : integer := g_nof_in_regs*(C_AHB_DATA_WIDTH/32);

  type t_dma_state is (idle, start_read, read_data);
  signal s_ahb_fsm_current_state : t_dma_state;

  --------------------------------------------------
  ---- Signals for user logic output register space
  --------------------------------------------------
  type t_out_array is array (0 to g_nof_out_regs-1) of std_logic_vector(g_data_out_w-1 downto 0);
  signal s_out_regs : t_out_array;

  --------------------------------------------------
  ---- Signals for user logic input register space
  --------------------------------------------------
  type t_in_array is array (0 to g_nof_in_regs-1) of std_logic_vector(g_data_in_w-1 downto 0);
  signal s_in_regs : t_in_array;


  signal s_loc_addr_w : std_logic_vector(C_MEM_ADDR_BITS_OUT-1 downto 0);
  signal s_loc_addr_r : std_logic_vector(C_MEM_ADDR_BITS_IN-1 downto 0);

  signal s_ahb_haddr     : std_logic_vector(c_ahb_addr_width-1 downto 0);
  signal s_ahb_hburst    : std_logic_vector(c_ahb_hburst_width-1 downto 0);
  signal s_ahb_hmastlock : std_logic;
  signal s_ahb_hprot     : std_logic_vector(c_ahb_hprot_width-1 downto 0);
  signal s_ahb_hsize     : std_logic_vector(c_ahb_hsize_width-1 downto 0);
  signal s_ahb_htrans    : std_logic_vector(c_ahb_htrans_width-1 downto 0);
  signal s_ahb_hwdata    : std_logic_vector(c_ahb_data_width-1 downto 0);
  signal s_ahb_hwrite    : std_logic;
  signal s_ahb_hready    : std_logic;
  signal s_ahb_hrdata    : std_logic_vector(c_ahb_data_width-1 downto 0);
  signal s_ahb_hreadyout : std_logic;
  signal s_ahb_hresp     : std_logic_vector(1 downto 0);
  signal s_ahb_hsel      : std_logic;

  signal s_hwrite : std_logic;

  signal s_ahb_addr : std_logic_vector(c_ahb_addr_width-1 downto 0);

  signal s_ren_ahb : std_logic_vector(3 downto 0);
  signal s_wen_ahb : std_logic_vector(3 downto 0);


begin

  -- INPUT ASSIGNMENTS

  s_ahb_haddr     <= ahb_lite_mosi_i.haddr;
  s_ahb_hburst    <= ahb_lite_mosi_i.hburst;
  s_ahb_hmastlock <= ahb_lite_mosi_i.hmastlock;
  s_ahb_hprot     <= ahb_lite_mosi_i.hprot;
  s_ahb_hsize     <= ahb_lite_mosi_i.hsize;
  s_ahb_htrans    <= ahb_lite_mosi_i.htrans;
  s_ahb_hwdata    <= ahb_lite_mosi_i.hwdata;
  s_ahb_hwrite    <= ahb_lite_mosi_i.hwrite;
  s_ahb_hready    <= ahb_lite_mosi_i.hready;
  s_ahb_hsel      <= ahb_lite_mosi_i.hsel;

  -- OUTPUTS ASSIGNMENTS

  ahb_lite_miso_o.hrdata    <= s_ahb_hrdata;
  ahb_lite_miso_o.hreadyout <= s_ahb_hreadyout;
  ahb_lite_miso_o.hresp     <= s_ahb_hresp;

  -- AHB DMA side to the Cortex processor

  proc_ahb_slave_ctrl : process(clk_ahb_i)
  begin
    if rising_edge(clk_ahb_i) then
      if rst_ahb_i = '0' then
        s_ahb_fsm_current_state <= idle;
        s_ahb_hreadyout         <= '1';
        s_hwrite                <= '0';
        s_wen_ahb               <= "0000";
        s_ren_ahb               <= "0000";
        s_ahb_addr              <= (others => '0');
      else
        case s_ahb_fsm_current_state is
          when idle =>
            if (ena_i = '1' and s_ahb_htrans(1) = '1' and s_ahb_hready = '1' and s_ahb_hsel = '1') then

              s_ahb_fsm_current_state <= start_read;   --move to next state
              s_ahb_addr              <= s_ahb_haddr;  --store the address value
              s_hwrite                <= s_ahb_hwrite;  --store write signal internally

              if (s_ahb_hwrite = '1') then
                case s_ahb_hsize is
                  when C_HSIZE_BYTE =>
                    if s_ahb_haddr(1 downto 0) = "00" then
                      s_wen_ahb <= "0001";
                    elsif s_ahb_haddr(1 downto 0) = "01" then
                      s_wen_ahb <= "0010";
                    elsif s_ahb_haddr(1 downto 0) = "10" then
                      s_wen_ahb <= "0100";
                    else
                      s_wen_ahb <= "1000";
                    end if;
                  when C_HSIZE_SHORT =>
                    if s_ahb_haddr(1 downto 0) = "00" then
                      s_wen_ahb <= "0011";
                    else
                      s_wen_ahb <= "1100";
                    end if;
                  when C_HSIZE_WORD =>
                    s_wen_ahb <= "1111";
                  when others =>
                    s_wen_ahb <= "0000";
                end case;
              else
                s_ahb_hreadyout <= '0';  -- insert wait-state
                case s_ahb_hsize is
                  when C_HSIZE_BYTE =>
                    if s_ahb_haddr(1 downto 0) = "00" then
                      s_ren_ahb <= "0001";
                    elsif s_ahb_haddr(1 downto 0) = "01" then
                      s_ren_ahb <= "0010";
                    elsif s_ahb_haddr(1 downto 0) = "10" then
                      s_ren_ahb <= "0100";
                    else
                      s_ren_ahb <= "1000";
                    end if;
                  when C_HSIZE_SHORT =>
                    if s_ahb_haddr(1 downto 0) = "00" then
                      s_ren_ahb <= "0011";
                    else
                      s_ren_ahb <= "1100";
                    end if;
                  when C_HSIZE_WORD =>
                    s_ren_ahb <= "1111";
                  when others =>
                    s_ren_ahb <= "0000";
                end case;
              end if;
            end if;
          when start_read =>
            if (s_hwrite = '1') then
              s_ahb_fsm_current_state <= idle;
              s_wen_ahb               <= "0000";
            else
              s_ahb_fsm_current_state <= read_data;
              s_ahb_hreadyout         <= '1';
              s_ren_ahb               <= "0000";
            end if;

          when read_data =>
            s_ahb_fsm_current_state <= idle;
        end case;
      end if;
    end if;
  end process proc_ahb_slave_ctrl;


  -- generate output registers bank
  gen_out_regs : for k in 0 to g_nof_out_regs-1 generate

    process (clk_ahb_i)
    --variable loc_addr :std_logic_vector(C_OPT_MEM_ADDR_BITS downto 0);
    begin
      if rising_edge(clk_ahb_i) then
        if rst_ahb_i = '0' then
          s_out_regs(k) <= x"00000000";
        else
          if (s_hwrite = '1') then
            if unsigned(s_ahb_addr(C_ADDR_LSB + C_MEM_ADDR_BITS_OUT downto C_ADDR_LSB)) =
              C_WRITE_REGS_BASE_ADDR + k then
              for byte_index in 0 to (C_AHB_DATA_WIDTH/8-1) loop
                if (s_wen_ahb(byte_index) = '1') then
                  -- Respective byte enables are asserted as per write strobes
                  -- slave registor 0
                  s_out_regs(k)(byte_index*8+7 downto byte_index*8) <= s_ahb_hwdata(byte_index*8+7 downto byte_index*8);
                end if;
              end loop;
            end if;
          end if;
        end if;
      end if;
    end process;

    out_regs_o((k+1)*g_data_out_w-1 downto k*g_data_out_w) <= s_out_regs(k);
  end generate gen_out_regs;


  gen_in_regs : for k in 0 to g_nof_in_regs-1 generate

    proc_sample_in_regs : process (clk_ahb_i)
    begin
      if rising_edge(clk_ahb_i) then
        if rst_ahb_i = '0' then
          s_in_regs(k) <= (others => '1');
        else
          s_in_regs(k) <= in_regs_i((k+1)*g_data_in_w-1 downto k*g_data_in_w);
        end if;
      end if;
    end process proc_sample_in_regs;

  end generate gen_in_regs;

  -- Output register or memory read data
  proc_ahb_lite_read : process(clk_ahb_i) is
  begin
    if (rising_edge (clk_ahb_i)) then
      if (rst_ahb_i = '0') then
        s_ahb_hrdata <= (others => '0');
      else
        -- Read address mux
        -- Address decoding for reading registers
        for k in 0 to g_nof_in_regs-1 loop
          if unsigned(s_ahb_addr(C_ADDR_LSB + C_MEM_ADDR_BITS_IN - 1 downto C_ADDR_LSB)) = k then
            s_ahb_hrdata <= s_in_regs(k);  -- register read data
          end if;
        end loop;
      end if;
    end if;
  end process proc_ahb_lite_read;



end a_rtl;
