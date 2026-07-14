--=============================================================================
-- Testbench name: Counter_Modes_TB
-- Description:
-- This testbench verifies the functionality of the Counter_Modes module.
--
-- The module supports two operating modes:
--   1. Dice Mode
--      - Simulates two rolling dice values
--      - Push-button captures the current dice values
--
--   2. Counter Mode
--      - Simulates a two-digit counter (00–99)
--      - Push-button captures the current count value
--
-- The testbench applies reset, enables operation, and exercises both
-- operating modes by simulating user button presses and mode selection.
--
--=============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity Counter_Modes_TB is
end entity Counter_Modes_TB;

architecture stimulus of Counter_Modes_TB is

    constant c_bin_val                 : integer := 4;
    constant c_max_dice_val            : integer := 6;
    constant c_max_num_val             : integer := 9;
    constant c_max_dice_count_period_1 : integer := 3e3;
    constant c_max_dice_count_period_2 : integer := (c_max_dice_count_period_1/6);
    constant c_period_count            : integer := 1e3;

    -- Logic level definitions
    constant c_active   : std_logic := '1';
    constant c_inactive : std_logic := '0';

    signal clk         : std_logic := '0';
    signal async_rst   : std_logic := '1';
    signal switch      : std_logic := '0';
    signal enable      : std_logic := '0';
    signal push_button : std_logic := '0';

    -- Counter mode outputs
    signal count_units : std_logic_vector(c_bin_val - 1 downto 0);
    signal count_tens  : std_logic_vector(c_bin_val - 1 downto 0);

    -- Dice mode outputs
    signal count_dice_1 : std_logic_vector(c_bin_val - 1 downto 0);
    signal count_dice_2 : std_logic_vector(c_bin_val - 1 downto 0);

    --=========================================================================
    -- Simulates a push-button press followed by a release.
    --
    -- After releasing the button, the procedure waits for a specified
    -- number of clock cycles to allow the module to continue counting.
    --=========================================================================
    procedure p_button_press_and_release (
        constant p_active      : in  std_logic;
        constant p_inactive    : in  std_logic;
        signal   p_clk         : in  std_logic;
        signal   p_push_button : out std_logic;
        constant p_max_count   : integer
    ) is
    begin
        p_push_button <= p_active;
        wait until rising_edge(p_clk);
        p_push_button <= p_inactive;

        for i in 1 to p_max_count loop
            wait until rising_edge(p_clk);
        end loop;
    end procedure;

    --=========================================================================
    -- Simulates a short button press used to capture/read the current value.
    --
    -- After releasing the button, the procedure waits for a specified
    -- number of clock cycles to allow the module to display the value.
    --=========================================================================
    procedure p_read_val_button (
        constant p_active      : in  std_logic;
        constant p_inactive    : in  std_logic;
        signal   p_clk         : in  std_logic;
        signal   p_push_button : out std_logic
    ) is
    begin
        p_push_button <= p_active;
        wait until rising_edge(p_clk);
        p_push_button <= p_inactive;

        -- read captured value
        for i in 1 to 10e3 loop
            wait until rising_edge(p_clk);
        end loop;
    end procedure;

begin

    --=========================================================================
    -- Clock Generation
    -- Generates a 100 MHz clock (10 ns period)
    --=========================================================================
    clk <= not clk after 5 ns;

    stimulus_proc : process is
    begin
        push_button <= '0';
        enable      <= '0';
        switch      <= '0';

        -- Hold reset active
        for i in 1 to 5 loop
            wait until rising_edge(clk);
        end loop;

        async_rst <= '0';
        wait until rising_edge(clk);

        -- enable module operation
        enable <= '1';

        --=====================================================================
        -- DICE MODE TEST
        --
        -- switch = '0' selects dice mode.
        -- Simulate rolling dice, capturing values, and resuming operation.
        --=====================================================================

        switch <= '0';
        wait until rising_edge(clk);

        -- Begin rolling dice
        p_button_press_and_release(c_active,c_inactive,clk,push_button,50e3);

        -- Capture current dice values
        p_read_val_button(c_active,c_inactive,clk,push_button);

        -- Resume rolling from captured value
        p_button_press_and_release(c_active,c_inactive,clk,push_button,50e3);

        -- Capture new dice values
        p_read_val_button(c_active,c_inactive,clk,push_button);

        --=====================================================================
        -- COUNTER MODE TEST
        --
        -- switch = '1' selects counter mode.
        -- Verify counting, value capture and counter rollover operation.
        --=====================================================================

        switch <= '1';
        for i in 1 to 10e3 loop
            wait until rising_edge(clk);
        end loop;

        -- Allow counter to increment
        p_button_press_and_release(c_active,c_inactive,clk,push_button,10e3);

        -- Capture counter value
        p_read_val_button(c_active,c_inactive,clk,push_button);

        -- Continue counting
        p_button_press_and_release(c_active,c_inactive,clk,push_button,5e3);

        -- Capture updated count
        p_read_val_button(c_active,c_inactive,clk,push_button);

        -- Continue counting
        p_button_press_and_release(c_active,c_inactive,clk,push_button,42e3);

        -- Capture count value
        p_read_val_button(c_active,c_inactive,clk,push_button);

        -- Continue counting
        p_button_press_and_release(c_active,c_inactive,clk,push_button,33e3);

        -- Capture updated count
        p_read_val_button(c_active,c_inactive,clk,push_button);

        -- Continue counting long enough to observe counter rollover
        p_button_press_and_release(c_active,c_inactive,clk,push_button,27e3);

        stop;
    end process;

    UUT : entity work.Counter_Modes
     generic map(
        G_BIN_VAL                 => c_bin_val,
        G_MAX_DICE_VAL            => c_max_dice_val,
        G_MAX_NUM_VAL             => c_max_num_val,
        G_MAX_DICE_COUNT_PERIOD_1 => c_max_dice_count_period_1,
        G_MAX_DICE_COUNT_PERIOD_2 => c_max_dice_count_period_2,
        G_PERIOD_COUNT            => c_period_count
    )
     port map(
        I_CLK          => clk,
        I_ASYNC_RST    => async_rst,
        I_SWITCH       => switch,
        I_ENABLE       => enable,
        I_PUSH_BUTTON  => push_button,

        O_COUNT_UNITS  => count_units,
        O_COUNT_TENS   => count_tens,
        O_COUNT_DICE_1 => count_dice_1,
        O_COUNT_DICE_2 => count_dice_2
    );

end architecture;