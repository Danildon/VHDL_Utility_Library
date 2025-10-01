-------------------------------------------------------------------------------
-- Module Name : dd_util_registers_axi4lite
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

entity dd_util_registers_axi4lite is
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
    axi4_miso_o : out t_axi4lite_miso;
    -- axi4 lite master out slave in interface
    axi4_mosi_i : in  t_axi4lite_mosi
    );
end dd_util_registers_axi4lite;

architecture a_rtl of dd_util_registers_axi4lite is

  -- AXI4LITE signals
  -- Write address (issued by master, acceped by Slave)
  signal s_axi_awaddr  : std_logic_vector(C_AXI4LITE_ADDR_W-1 downto 0);
  -- Write channel Protection type. This signal indicates the
  -- privilege and security level of the transaction, and whether
  -- the transaction is a data access or an instruction access.
  signal s_axi_awprot  : std_logic_vector(C_AXI4LITE_PROT_W-1 downto 0);
  -- Write address valid. This signal indicates that the master signaling
  -- valid write address and control information.
  signal s_axi_awvalid : std_logic;
  -- Write address ready. This signal indicates that the slave is ready
  -- to accept an address and associated control signals.
  signal s_axi_awready : std_logic;
  -- Write data (issued by master, acceped by Slave)
  signal s_axi_wdata   : std_logic_vector(C_AXI4LITE_DATA_W-1 downto 0);
  -- Write strobes. This signal indicates which byte lanes hold
  -- valid data. There is one write strobe bit for each eight
  -- bits of the write data bus.
  signal s_axi_wstrb   : std_logic_vector(C_AXI4LITE_STB_W-1 downto 0);
  -- Write valid. This signal indicates that valid write
  -- data and strobes are available.
  signal s_axi_wvalid  : std_logic;
  -- Write ready. This signal indicates that the slave
  -- can accept the write data.
  signal s_axi_wready  : std_logic;
  -- Write response. This signal indicates the status
  -- of the write transaction.
  signal s_axi_bresp   : std_logic_vector(C_AXI4LITE_RESP_W-1 downto 0);
  -- Write response valid. This signal indicates that the channel
  -- is signaling a valid write response.
  signal s_axi_bvalid  : std_logic;
  -- Response ready. This signal indicates that the master
  -- can accept a write response.
  -- signal s_axi_bready  : std_logic;
  -- Read address (issued by master, acceped by Slave)
  signal s_axi_araddr  : std_logic_vector(C_AXI4LITE_ADDR_W-1 downto 0);
  -- Protection type. This signal indicates the privilege
  -- and security level of the transaction, and whether the
  -- transaction is a data access or an instruction access.
  signal s_axi_arprot  : std_logic_vector(2 downto 0);
  -- Read address valid. This signal indicates that the channel
  -- is signaling valid read address and control information.
  signal s_axi_arvalid : std_logic;
  -- Read address ready. This signal indicates that the slave is
  -- ready to accept an address and associated control signals.
  signal s_axi_arready : std_logic;
  -- Read data (issued by slave)
  signal s_axi_rdata   : std_logic_vector(C_AXI4LITE_DATA_W-1 downto 0);
  -- Read response. This signal indicates the status of the
  -- read transfer.
  signal s_axi_rresp   : std_logic_vector(1 downto 0);
  -- Read valid. This signal indicates that the channel is
  -- signaling the required read data.
  signal s_axi_rvalid  : std_logic;
  -- Read ready. This signal indicates that the master can
  -- accept the read data and response information.
  signal s_axi_rready  : std_logic;

  -- Example-specific design signals
  -- local parameter for addressing 32 bit / 64 bit C_AXI4LITE_DATA_W
  -- C_ADDR_LSB is used for addressing 32/64 bit registers/memories
  -- C_ADDR_LSB = 2 for 32 bits (n downto 2)
  -- C_ADDR_LSB = 3 for 64 bits (n downto 3)
  constant C_ADDR_LSB             : integer := (C_AXI4LITE_DATA_W/32)+ 1;
  constant C_MEM_ADDR_BITS_OUT    : integer := f_ceil_log2(g_nof_out_regs);
  constant C_MEM_ADDR_BITS_IN     : integer := f_ceil_log2(g_nof_in_regs);
  constant C_WRITE_REGS_BASE_ADDR : integer := g_nof_in_regs*(C_AXI4LITE_DATA_W/32);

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


begin

  -- Implement s_axi_awready generation
  -- s_axi_awready is asserted for one axi_clk_i clock cycle when both
  -- axi4_mosi_i.awvalid and axi4_mosi_i.wvalid are asserted. s_axi_awready is
  -- de-asserted when reset is low.

  proc_awready : process (axi_clk_i)
  begin
    if rising_edge(axi_clk_i) then
      if (axi_rst_n_i = '0') then
        s_axi_awready <= '0';
      else
        if (s_axi_awready = '0' and axi4_mosi_i.awvalid = '1' and axi4_mosi_i.wvalid = '1') then
          -- slave is ready to accept write address when
          -- there is a valid write address and write data
          -- on the write address and data bus. This design
          -- expects no outstanding transactions.
          s_axi_awready <= '1';
        else
          s_axi_awready <= '0';
        end if;
      end if;
    end if;
  end process proc_awready;

  -- Implement axi_mosi_o.axi_awaddr latching
  -- This process is used to latch the address when both
  -- axi4_mosi_i.awvalid and axi4_mosi_i.wvalid are valid.

  proc_awaddr : process (axi_clk_i)
  begin
    if rising_edge(axi_clk_i) then
      if (axi_rst_n_i = '0') then
        s_axi_awaddr <= (others => '0');
      else
        if (s_axi_awready = '0' and axi4_mosi_i.awvalid = '1' and axi4_mosi_i.wvalid = '1') then
          -- Write Address latching
          s_axi_awaddr <= axi4_mosi_i.awaddr;
        end if;
      end if;
    end if;
  end process proc_awaddr;

  -- Implement s_axi_wready generation
  -- s_axi_wready is asserted for one axi_clk_i clock cycle when both
  -- axi4_mosi_i.awvalid and axi4_mosi_i.wvalid are asserted. s_axi_wready is
  -- de-asserted when reset is low.

  proc_wready : process (axi_clk_i)
  begin
    if rising_edge(axi_clk_i) then
      if (axi_rst_n_i = '0') then
        s_axi_wready <= '0';
      else
        if (s_axi_wready = '0' and axi4_mosi_i.wvalid = '1' and axi4_mosi_i.awvalid = '1') then
          -- slave is ready to accept write data when
          -- there is a valid write address and write data
          -- on the write address and data bus. This design
          -- expects no outstanding transactions.
          s_axi_wready <= '1';
        else
          s_axi_wready <= '0';
        end if;
      end if;
    end if;
  end process proc_wready;

  -- Implement memory mapped register select and write logic generation
  -- The write data is accepted and written to memory mapped registers when
  -- s_axi_awready, axi4_mosi_i.wvalid, s_axi_wready and axi4_mosi_i.wvalid are asserted. Write strobes are used to
  -- select byte enables of slave registers while writing.
  -- These registers are cleared when reset (active low) is applied.
  -- Slave register write enable is asserted when valid address and data are available
  -- and the slave is ready to accept the write address and write data.

  -- s_loc_addr_w <= axi4_mosi_i.awaddr(C_ADDR_LSB + C_MEM_ADDR_BITS_OUT downto C_ADDR_LSB);

  gen_out_regs : for k in 0 to g_nof_out_regs-1 generate

    proc_out_regs : process (axi_clk_i)
    --variable loc_addr :std_logic_vector(C_OPT_MEM_ADDR_BITS downto 0);
    begin
      if rising_edge(axi_clk_i) then
        if (axi_rst_n_i = '0') then
          s_out_regs(k) <= (others => '0');
        else
          -- slv_reg_wren <= axi4_mosi_i.wvalid and axi4_mosi_i.awvalid ;
          -- loc_addr := axi_mosi_o.axi_awaddr(C_ADDR_LSB + C_OPT_MEM_ADDR_BITS downto C_ADDR_LSB);
          if (axi4_mosi_i.wvalid = '1' and axi4_mosi_i.awvalid = '1') then
            if unsigned(axi4_mosi_i.awaddr(C_ADDR_LSB + C_MEM_ADDR_BITS_OUT downto C_ADDR_LSB)) = C_WRITE_REGS_BASE_ADDR + k then
              for byte_index in 0 to (C_AXI4LITE_DATA_W/8-1) loop
                if (axi4_mosi_i.wstrb(byte_index) = '1') then
                  -- Respective byte enables are asserted as per write strobes
                  -- slave register 0
                  s_out_regs(k)(byte_index*8+7 downto byte_index*8) <= axi4_mosi_i.wdata(byte_index*8+7 downto byte_index*8);
                end if;
              end loop;
            end if;
          end if;
        end if;
      end if;
    end process proc_out_regs;

    out_regs_o((k+1)*g_data_out_w-1 downto k*g_data_out_w) <= s_out_regs(k);

  end generate gen_out_regs;

  -- Implement write response logic generation
  -- The write response and response valid signals are asserted by the slave
  -- when s_axi_wready, axi4_mosi_i.wvalid, s_axi_wready and axi4_mosi_i.wvalid are asserted.
  -- This marks the acceptance of address and indicates the status of
  -- write transaction.

  proc_bvalid_bresp : process (axi_clk_i)
  begin
    if rising_edge(axi_clk_i) then
      if (axi_rst_n_i = '0') then
        s_axi_bvalid      <= '0';
        axi4_miso_o.bresp <= (others => '0');  --need to work more on the responses
      else
        if (s_axi_awready = '1' and axi4_mosi_i.awvalid = '1' and s_axi_wready = '1' and axi4_mosi_i.wvalid = '1' and s_axi_bvalid = '0') then
          s_axi_bvalid      <= '1';
          axi4_miso_o.bresp <= (others => '0');
        elsif (axi4_mosi_i.bready = '1' and s_axi_bvalid = '1') then  --check if bready is asserted while bvalid is high)
          s_axi_bvalid <= '0';  -- (there is a possibility that bready is always asserted high)
        end if;
      end if;
    end if;
  end process proc_bvalid_bresp;

  -- Implement s_axi_arready generation
  -- s_axi_arready is asserted for one axi_clk_i clock cycle when
  -- axi4_mosi_i.arvalid is asserted. s_axi_awready is
  -- de-asserted when reset (active low) is asserted.
  -- The read address is also latched when axi4_mosi_i.arvalid is
  -- asserted. axi_araddr is reset to zero on reset assertion.

  proc_arready_araddr : process (axi_clk_i)
  begin
    if rising_edge(axi_clk_i) then
      if (axi_rst_n_i = '0') then
        s_axi_arready <= '0';
        s_axi_araddr  <= (others => '1');
      else
        if (s_axi_arready = '0' and axi4_mosi_i.arvalid = '1') then
          -- indicates that the slave has acceped the valid read address
          s_axi_arready <= '1';
          -- Read Address latching
          s_axi_araddr  <= axi4_mosi_i.araddr;
        else
          s_axi_arready <= '0';
        end if;
      end if;
    end if;
  end process proc_arready_araddr;

  -- Implement axi_rvalid generation
  -- s_axi_rvalid is asserted for one axi_clk_i clock cycle when both
  -- axi4_mosi_i.arvalid and s_axi_arready are asserted. The slave registers
  -- data are available on the axi4_miso_o.rdata bus at this instance. The
  -- assertion of s_axi_rvalid marks the validity of read data on the
  -- bus and axi4_miso_o.rresp indicates the status of read transaction.s_axi_rvalid
  -- is deasserted on reset (active low). axi4_miso_o.rresp and axi4_miso_o.rdata are
  -- cleared to zero on reset (active low).
  proc_rvalid_rresp : process (axi_clk_i)
  begin
    if rising_edge(axi_clk_i) then
      if (axi_rst_n_i = '0') then
        s_axi_rvalid      <= '0';
        axi4_miso_o.rresp <= (others => '0');
      else
        if (s_axi_arready = '1' and axi4_mosi_i.arvalid = '1' and s_axi_rvalid = '0') then  --axi4_mosi_i.arvalid = '1' and s_axi_rvalid = '0') then
          -- Valid read data is available at the read data bus
          s_axi_rvalid      <= '1';
          axi4_miso_o.rresp <= (others => '0');  -- 'OKAY' response
        elsif (s_axi_rvalid = '1' and axi4_mosi_i.rready = '1') then
          -- Read data is accepted by the master
          s_axi_rvalid <= '0';
        end if;
      end if;
    end if;
  end process proc_rvalid_rresp;

  -- Implement memory mapped register select and read logic generation
  -- Slave register read enable is asserted when valid address is available
  -- and the slave is ready to accept the read address.
  -- slv_reg_rden <= s_axi_arready and axi4_mosi_i.arvalid and (not s_axi_rvalid) ;

  -- s_loc_addr_r <= axi4_mosi_i.araddr(C_ADDR_LSB + C_MEM_ADDR_BITS_IN - 1 downto C_ADDR_LSB);

  gen_in_regs : for k in 0 to g_nof_in_regs-1 generate

    proc_sample_in_regs : process (axi_clk_i)
    begin
      if rising_edge(axi_clk_i) then
        if (axi_rst_n_i = '0') then
          s_in_regs(k) <= (others => '1');
        else
          s_in_regs(k) <= in_regs_i((k+1)*g_data_in_w-1 downto k*g_data_in_w);
        end if;
      end if;
    end process proc_sample_in_regs;

  end generate gen_in_regs;

  -- Output register or memory read data
  proc_axi_read : process(axi_clk_i) is
  begin
    if (rising_edge (axi_clk_i)) then
      if (axi_rst_n_i = '0') then
        axi4_miso_o.rdata <= (others => '0');
      else
        if (axi4_mosi_i.arvalid = '1') then
          -- When there is a valid read address (axi4_mosi_i.arvalid) with
          -- acceptance of read address by the slave (s_axi_arready),
          -- output the read dada
          -- Read address mux
          -- Address decoding for reading registers
          for k in 0 to g_nof_in_regs-1 loop
            if unsigned(axi4_mosi_i.araddr(C_ADDR_LSB + C_MEM_ADDR_BITS_IN + C_MEM_ADDR_BITS_OUT - 1 downto C_ADDR_LSB)) = k then
              axi4_miso_o.rdata <= s_in_regs(k);   -- register read data
            elsif unsigned(axi4_mosi_i.araddr(C_ADDR_LSB + C_MEM_ADDR_BITS_IN + C_MEM_ADDR_BITS_OUT - 1 downto C_ADDR_LSB)) = g_nof_in_regs + k then
              axi4_miso_o.rdata <= s_out_regs(k);  -- read output register
            end if;
          end loop;
        end if;
      end if;
    end if;
  end process proc_axi_read;


  --output local assignments
  axi4_miso_o.awready <= s_axi_awready;
  axi4_miso_o.wready  <= s_axi_wready;
  axi4_miso_o.bvalid  <= s_axi_bvalid;
  axi4_miso_o.arready <= s_axi_arready;
  axi4_miso_o.rvalid  <= s_axi_rvalid;


end a_rtl;
