-------------------------------------------------------------------------------
-- Module Name : dd_util_ccd_sync_bus
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: cross clock domain re-synchronizer circuit
--              the secondary clock domain raises the request signal. this is 
--              resynced in the primary clock domain, used to sample the data in
--              and to raise the rdy. when the secondary latches the rdy it
--              deasserts the request
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
library dd_util_lib;
use dd_util_lib.dd_util_pkg.all;
use dd_util_lib.dd_target_pkg.all;

-- cross clock domain re-synchronizer circuit

entity dd_util_ccd_sync_bus is
  generic(
    -- bus width
    g_bus_width : natural;
    -- number of resync stage to reduce metastability in internal signals
    g_meta_levels : natural
  );
  port(
    -- input clock
    in_clk_i : in std_logic;
    -- input reset
    in_rst_n_i : in std_logic;
    -- input data
    in_data_i : in std_logic_vector(g_bus_width-1 downto 0); 
    -- data ready
    out_rdy_o  : out std_logic;
    -- output clock
    out_clk_i : in std_logic;
    -- data request: from the secondary clock domain
    out_req_i : in std_logic;
    -- outpu pulse
    out_data_o : out std_logic_vector(g_bus_width-1 downto 0)
  );
end dd_util_ccd_sync_bus;

architecture a_rtl of dd_util_ccd_sync_bus is
  
  -- request resynced in the primary clock domain
  signal s_req_prim       : std_logic;
  signal s_req_prim_d1    : std_logic;
  -- latched input data bus in primary clock domain, to ease the contraint declaration
  signal s_dd_ccd_bus_data_prim_xil  : std_logic_vector(g_bus_width-1 downto 0);
  -- latched input data bus in secondary clock domain
  signal s_dd_ccd_bus_data_secn_xil  : std_logic_vector(g_bus_width-1 downto 0);
  -- internal data valid, used to mark the valid data latched on the rising of the request
  signal s_in_data_dv     : std_logic;
  -- internal data valid, resynced on secondary clock domain
  signal s_in_data_dv_secn    : std_logic;
  signal s_in_data_dv_secn_d1 : std_logic;
  --
  signal s_out_rdy        : std_logic;
  
begin
  

  gen_ccd_bus_xil: if C_VENDOR = C_XILINX generate
    inst_ccd_bus_xil:entity dd_util_lib.dd_util_ccd_sync_bus_xil
    generic map(
      -- bus width
      g_bus_width => g_bus_width,
      -- number of resync stage to reduce metastability in internal signals
      g_meta_levels => g_meta_levels
    ) 
    port map(
      -- input clock
      in_clk_i => in_clk_i,
      -- input reset
      in_rst_n_i => in_rst_n_i,
      -- input data
      in_data_i => in_data_i,
      -- data ready
      out_rdy_o  => out_rdy_o,
      -- output clock
      out_clk_i => out_clk_i,
      -- data request: from the secondary clock domain
      out_req_i => out_req_i,
      -- outpu pulse
      out_data_o => out_data_o
    );
  end generate gen_ccd_bus_xil;
  
  gen_ccd_bus_indip: if C_VENDOR /= C_XILINX generate
    -- sample the request in the primary clock domain
    inst_resync_req : entity dd_util_lib.dd_util_ccd_resync
    generic map(
      g_meta_levels => g_meta_levels
    )
    port map(
      clk_i => in_clk_i,
      ccd_din_i => out_req_i,
      ccd_din_o => s_req_prim
    );
    
    -- here we latch the input data bus, on the rising of the resynced request
    -- we also toggle a signal for sampling in the secondary clock domain
    proc_latch: process(in_clk_i)
    begin
      if rising_edge(in_clk_i) then
        if in_rst_n_i = '0' then
          s_in_data_dv    <= '0';
        else
          s_req_prim_d1 <= s_req_prim;
          if s_req_prim = '1' and s_req_prim_d1 = '0' then
            s_dd_ccd_bus_data_prim_xil <= in_data_i;
            s_in_data_dv    <= not s_in_data_dv;
          end if;
        end if;
      end if;
    end process proc_latch;
    
    -- the data valid is resynced in the secondary domain
    inst_resync_dv : entity dd_util_lib.dd_util_ccd_resync
    generic map(
      g_meta_levels => g_meta_levels
    )
    port map(
      clk_i => out_clk_i,
      ccd_din_i => s_in_data_dv,
      ccd_din_o => s_in_data_dv_secn
    );
    
    -- the data is sampled on the secondary domain
    proc_ccd_bus: process(out_clk_i)
    begin
      if rising_edge(out_clk_i) then
        s_in_data_dv_secn_d1 <= s_in_data_dv_secn;
        if s_in_data_dv_secn /= s_in_data_dv_secn_d1 then
          s_dd_ccd_bus_data_secn_xil <= s_dd_ccd_bus_data_prim_xil;
          s_out_rdy  <= '1';
        else
          s_out_rdy  <= '0';
        end if;
      end if;
    end process proc_ccd_bus;    
    
    out_rdy_o     <= s_out_rdy;
    out_data_o    <= s_dd_ccd_bus_data_secn_xil;  
  
  end generate gen_ccd_bus_indip;

end a_rtl;
