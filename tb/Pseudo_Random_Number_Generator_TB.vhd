--=============================================================================
-- Testbench name: Pseudo_Random_Number_Generator_TB
-- Description:
-- This testbench verifies the functionality of the
-- Pseudo_Random_Number_Generator top-level module.
--
-- The design supports two operating modes:
--
--  1. Dice Mode
--     - Simulates rolling two dice.
--     - The count runs while the push button is held.
--     - The displayed value is frozen when the button is pressed again.
--
--  2. Counter Mode
--     - Simulates a two-digit counter (00–99).
--     - The count runs while the push button is held.
--     - The displayed value is frozen when the button is pressed again.
--
-- The testbench exercises both modes by:
--   - Applying reset and enabling the design
--   - Simulating debounced push-button presses/releases
--   - Switching between Dice Mode and Counter Mode
--   - Reading and freezing displayed values
--   - Observing counter wrap-around behaviour
--
-- The outputs include:
--   - Seven-segment display control signals
--   - Digit enable signals
--   - Mode indication LEDs
--
--=============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity Pseudo_Random_Number_Generator_TB is
end entity Pseudo_Random_Number_Generator_TB;

architecture stimulus of Pseudo_Random_Number_Generator_TB is

    constant c_bin_val                 : integer := 4;
    constant c_max_dice_val            : integer := 6;
    constant c_max_num_val             : integer := 9;
    constant c_max_dice_count_period_1 : integer := 3e3;
    constant c_max_dice_count_period_2 : integer := (c_max_dice_count_period_1/6);
    constant c_period_count            : integer := 5e3;
    constant c_max_debounce_count      : integer := 5e3;

    constant c_active   : std_logic := '1';
    constant c_inactive : std_logic := '0';

    signal clk          : std_logic := '0';
    signal async_rst    : std_logic := '1';
    signal switch       : std_logic := '0';
    signal enable       : std_logic := '0';
    signal push_button  : std_logic := '0';

    -- Seven-segment outputs
    signal ca : std_logic;
    signal cb : std_logic;
    signal cc : std_logic;
    signal cd : std_logic;
    signal ce : std_logic;
    signal cf : std_logic;
    signal cg : std_logic;

    -- Digit select outputs
    signal dice_1 : std_logic;
    signal dice_2 : std_logic;
    signal unit   : std_logic;
    signal tens   : std_logic;

    -- Mode indication LEDs
    signal led_dice_mode    : std_logic;
    signal led_counter_mode : std_logic;

    --=========================================================================
    -- Procedure: p_button_press_and_release
    --
    -- Simulates a debounced push-button press.
    -- The button remains active long enough to satisfy the debounce logic,
    -- then remains released for a configurable delay period.
    --=========================================================================
    procedure p_button_press_and_release (
        constant p_active         : in  std_logic;
        constant p_inactive       : in  std_logic;
        signal   p_clk            : in  std_logic;
        signal   p_push_button    : out std_logic;
        constant p_max_hold_count : in  integer;
        constant p_max_wait_count : in  integer
    ) is
    begin
        -- Hold button active
        p_push_button <= p_active;

        for i in 1 to p_max_hold_count loop
            wait until rising_edge(p_clk);
        end loop;

        -- Release button
        p_push_button <= p_inactive;

        -- Wait before next operation
        for i in 1 to p_max_wait_count loop
            wait until rising_edge(p_clk);
        end loop;
    end procedure;

    --=========================================================================
    -- Procedure: p_read_val_button
    --
    -- Generates a short button pulse used to freeze/read the current value.
    --=========================================================================
    procedure p_read_val_button (
        constant p_active         : in  std_logic;
        constant p_inactive       : in  std_logic;
        signal   p_clk            : in  std_logic;
        signal   p_push_button    : out std_logic;
        constant p_max_hold_count : in  integer;
        constant p_max_read_count : in  integer
    ) is
    begin
        -- Hold button active
        p_push_button <= p_active;

        for i in 1 to p_max_hold_count loop
            wait until rising_edge(p_clk);
        end loop;

        -- Release button
        p_push_button <= p_inactive;

        -- Wait before next operation
        for i in 1 to p_max_read_count loop
            wait until rising_edge(p_clk);
        end loop;
    end procedure;

begin

    --=========================================================================
    -- 100 MHz system clock generation
    --=========================================================================
    clk <= not clk after 5 ns;

    stimulus_proc : process is
    begin
        push_button <= '0';
        enable      <= '0';
        switch      <= '0';

        for i in 1 to 5 loop
            wait until rising_edge(clk);
        end loop;

        -- Release reset
        async_rst <= '0';
        wait until rising_edge(clk);

        -- enable design
        enable <= '1';

        --=====================================================================
        -- DICE MODE TEST
        -- switch = '0'
        --=====================================================================

        -- Select Dice Mode
        switch <= '0';
        wait until rising_edge(clk);

        -- Start rolling dice
        p_button_press_and_release(c_active, c_inactive, clk, push_button, c_max_debounce_count, 54e3);

        -- Freeze/read displayed value
        p_read_val_button(c_active, c_inactive, clk, push_button, c_max_debounce_count, 10e3);

        -- Continue rolling
        p_button_press_and_release(c_active, c_inactive, clk, push_button, c_max_debounce_count, 23e3);

        -- Freeze/read displayed value
        p_read_val_button(c_active, c_inactive, clk, push_button, c_max_debounce_count, 10e3);

        --=====================================================================
        -- COUNTER MODE TEST
        -- switch = '1'
        --=====================================================================

        -- Select Counter Mode
        switch <= '1';
        wait until rising_edge(clk);

        -- Start counting
        p_button_press_and_release(c_active, c_inactive, clk, push_button, c_max_debounce_count, 31e3);

        -- Freeze/read count
        p_read_val_button(c_active, c_inactive, clk, push_button, c_max_debounce_count, 10e3);

        -- Continue counting
        p_button_press_and_release(c_active, c_inactive, clk, push_button, c_max_debounce_count, 86e3);

        -- Freeze/read count
        p_read_val_button(c_active, c_inactive, clk, push_button, c_max_debounce_count, 10e3);

        -- Continue counting
        p_button_press_and_release(c_active, c_inactive, clk, push_button, c_max_debounce_count, 24e3);

        -- Freeze/read count
        p_read_val_button(c_active, c_inactive, clk, push_button, c_max_debounce_count, 10e3);

        -- Continue counting
        p_button_press_and_release(c_active, c_inactive, clk, push_button, c_max_debounce_count, 127e3);

        -- Freeze/read count
        p_read_val_button(c_active, c_inactive, clk, push_button, c_max_debounce_count, 10e3);

        -- Continue counting long enough to observe wrap-around behaviour
        p_button_press_and_release(c_active, c_inactive, clk, push_button, c_max_debounce_count, 300e3);

        stop;
    end process;

    UUT : entity work.Pseudo_Random_Number_Generator
     generic map(
        G_BIN_VAL                 => c_bin_val,
        G_MAX_DICE_VAL            => c_max_dice_val,
        G_MAX_NUM_VAL             => c_max_num_val,
        G_MAX_DEBOUNCE_COUNT      => c_max_debounce_count,
        G_MAX_DICE_COUNT_PERIOD_1 => c_max_dice_count_period_1,
        G_MAX_DICE_COUNT_PERIOD_2 => c_max_dice_count_period_2,
        G_PERIOD_COUNT            => c_period_count
    )
     port map(
        I_CLK              => clk,
        I_ASYNC_RST        => async_rst,
        I_ENABLE           => enable,
        I_SWITCH           => switch,
        I_PUSH_BUTTON      => push_button,

        O_CA               => ca,
        O_CB               => cb,
        O_CC               => cc,
        O_CD               => cd,
        O_CE               => ce,
        O_CF               => cf,
        O_CG               => cg,

        O_DICE1            => dice_1,
        O_DICE2            => dice_2,
        O_UNITS            => unit,
        O_TENS             => tens,

        O_LED_DICE_MODE    => led_dice_mode,
        O_LED_COUNTER_MODE => led_counter_mode
    );

end architecture;