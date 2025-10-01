-------------------------------------------------------------------------------
-- Module Name : dd_target_pkg
-- Library     : dd_util_lib
-- Project     : VHDL Utility Library
-- Author      : D.D.
-------------------------------------------------------------------------------
-- Description:    target package with the definition of the target. it is used 
--                 to instantiate target-specific modules, like memories.
--                 the target package shall be defined for each project and used
--                 when RAM and FIFO are instantiated, at least to define vendor
--                 family and synthesizer
-------------------------------------------------------------------------------
-- THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT ANY WARRANTY, EXPRESS OR IMPLIED
-- THE AUTHORS ARE NOT LIABLE FOR ANY CLAIM, DAMAGE, OR LIABILITY ARISING FROM
-- THE USE OF THIS SOFTWARE IN ANY WAY.
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

-- Target with the definition of the target. it is used 
-- to instantiate target-specific modules, like memories.
-- the target package shall be defined for each project and used
-- when RAM and FIFO are instantiated, at least to define vendor
-- family and synthesizer
package dd_target_pkg is

  -- TYPE DECLARATIONS --------------------------------------------------------
  type t_target is record
    vendor     : integer;
    family     : integer;
    synth_tool : integer;
  end record;

  -- END OF TYPE DECLARATIONS -------------------------------------------------

  -- CONSTANT DECLARATIONS ----------------------------------------------------

  -- integer mnemonic constants for vendor selection
  constant C_VENDOR_INDEPENDENT : integer := 0;
  constant C_XILINX             : integer := 1;
  constant C_ALTERA             : integer := 2;
  constant C_ACHRONIX           : integer := 3;
  constant C_LATTICE            : integer := 4;
  constant C_MICROSEMI          : integer := 5;

  -- integer mnemonic constants for target family definition
  -- Xilinx devices
  constant C_KINTEX7      : integer := 0;
  constant C_SPARTAN6     : integer := 1;
  constant C_ARTIX7       : integer := 2;
  -- Altera devices
  constant C_MAXV         : integer := 0;
  constant C_MAX10        : integer := 1;
  constant C_CYCLONEV     : integer := 2;
  constant C_CYCLONE10    : integer := 3;
  -- Microsemi devices
  constant C_PROASIC3     : integer := 0;
  constant C_SMARTFUSION2 : integer := 1;

  -- integer mnemonic constants for synthesis tool definition
  constant C_PRECISION : integer := 0;
  constant C_ISE       : integer := 1;
  constant C_VIVADO    : integer := 2;
  constant C_QUARTUS   : integer := 3;

  -- integer mnemonic constants for default vendor
  constant C_VENDOR : integer := C_XILINX;
  -- integer mnemonic constants for default vendor
  constant C_FAMILY : integer := C_ARTIX7;
  -- integer mnemonic constants for default vendor
  constant C_SYNTH_TOOL : integer := C_VIVADO;

  -- define global target for the design
  constant C_TARGET : t_target := (
    C_XILINX,
    C_KINTEX7,
    C_VIVADO
    );

  -- dsp                                  
  -- width of the embedded multipliers, technology dependent
  constant C_DSP_MULT_W : natural := 18;

  -- CONSTANT DECLARATIONS ----------------------------------------------------
  
  ------------------------------------------------------------------------------
  -- component specific functions
  ------------------------------------------------------------------------------ 
  function f_get_srl_depth(g_vendor     : integer; g_family : integer) return natural;

end dd_target_pkg;

package body dd_target_pkg is

  function f_get_srl_depth(g_vendor : integer; g_family : integer) return natural is
    variable v_ret : natural;
  begin
    if g_vendor = C_XILINX then
      v_ret := 32;
    else
      v_ret := 16;
    end if;
    return v_ret;
  end function f_get_srl_depth;

end dd_target_pkg;
