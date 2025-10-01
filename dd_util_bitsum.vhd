-------------------------------------------------------------------------------
-- Module Name : dd_util_bitsum
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description: Module for counting the number of '1's in the input samples using an adder tree.
-- The first stage processes input in chunks of width g_nof_first_stage_chunk,
-- and subsequent stages sum the results through a pipelined two-input adder tree.
-- Latency depends on the configuration.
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

-- Module for counting the number of '1's in the input samples using an adder tree.
-- The first stage processes input in chunks of width g_nof_first_stage_chunk,
-- producing partial sums. Subsequent stages sum two outputs from the previous stage
-- using a pipelined adder tree.
-- Latency depends on the configuration.
entity dd_util_bitsum is
  generic(
    -- Width of the input data
    g_din_w   : integer;
    -- Width of chunks for the first stage summation
    g_nof_first_stage_chunk : integer
    );
  port(
    -- Input clock
    clk_i    : in  std_logic;
    -- Input data valid
    dv_i     : in  std_logic;
    -- Input data vector
    din_i    : in  std_logic_vector(g_din_w-1 downto 0);
    -- Output data valid
    dv_o     : out std_logic;
    -- Output bit sum
    bitsum_o : out std_logic_vector(f_ceil_log2(g_din_w)-1 downto 0)
    );
end dd_util_bitsum;

architecture a_rtl of dd_util_bitsum is
  constant C_NOF_FIRST_STAGE_ADDERS : integer := f_max(2, f_div_ceil_2pwr(g_din_w, g_nof_first_stage_chunk));
  constant C_NOF_STAGES  : integer := f_get_bitsum_stages(g_din_w, g_nof_first_stage_chunk);
  
  -- Array for first stage and subsequent adder stages
  type t_array_1stage is array (C_NOF_FIRST_STAGE_ADDERS-1 downto 0) of std_logic_vector(f_ceil_log2(g_din_w)-1 downto 0);
  type t_array_cnt_stages is array (C_NOF_STAGES-1 downto 0) of t_array_1stage;
  signal s_one_cnt : t_array_cnt_stages;
  
  -- Data valid shift register
  signal s_dv      : std_logic_vector(0 to 1);
  
begin

  s_dv(0) <= dv_i;
  
  proc_dv : process(clk_i)
  begin
    if rising_edge(clk_i) then
      s_dv(1) <= s_dv(0);
      -- dv_o may appear 1 cycle earlier than the actual output
      dv_o <= s_dv(1);
    end if;
  end process proc_dv;

  -- Adder tree for counting '1's in g_din_w wide input
  -- First stage sums g_nof_first_stage_chunk-wide chunks
  -- Subsequent stages sum pairs of outputs from previous stage
  gen_1cnt_l0 : for k in 0 to C_NOF_STAGES-1 generate
    
    gen_1cnt_0 : if (k = 0) generate
      proc_count : process(clk_i)
        variable v_cntr_regs : t_array_1stage;
      begin
        if rising_edge(clk_i) then
          for IR in 0 to C_NOF_FIRST_STAGE_ADDERS-1 loop
            v_cntr_regs(IR) := (f_ceil_log2(g_din_w)-1 downto 0 => '0');
          end loop;
          for IB in 0 to g_din_w-1 loop
            v_cntr_regs(IB/g_nof_first_stage_chunk) := std_logic_vector(unsigned(v_cntr_regs(IB/g_nof_first_stage_chunk)) + f_sl2int(din_i(IB)));
          end loop;
          for IR in 0 to C_NOF_FIRST_STAGE_ADDERS-1 loop
            s_one_cnt(0)(IR) <= v_cntr_regs(IR);
          end loop;
        end if;
      end process proc_count;
    end generate gen_1cnt_0;
    
    gen_1cnt_last : if ((k = (C_NOF_STAGES-1)) and (k /= 0)) generate
      proc_last_sum : process(clk_i)
      begin
        if rising_edge(clk_i) then
          s_one_cnt(k)(0) <= std_logic_vector(unsigned(s_one_cnt(k-1)(0)) + unsigned(s_one_cnt(k-1)(1)));
        end if;
      end process proc_last_sum;
    end generate gen_1cnt_last;
    
    gen_1cnt_others : if ((k /= 0) and (k /= (C_NOF_STAGES-1))) generate
      proc_sum : process(clk_i)
      begin
        if rising_edge(clk_i) then
          for IR in 0 to f_div_ceil(C_NOF_FIRST_STAGE_ADDERS, (2**k))-1 loop
            s_one_cnt(k)(IR) <= std_logic_vector(unsigned(s_one_cnt(k-1)(2*IR)) + unsigned(s_one_cnt(k-1)(2*IR+1)));
          end loop;
        end if;
      end process proc_sum;
    end generate gen_1cnt_others;
    
  end generate;
  
  bitsum_o <= s_one_cnt(C_NOF_STAGES-1)(0);
end a_rtl;