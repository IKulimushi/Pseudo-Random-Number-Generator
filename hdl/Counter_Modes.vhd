--================================================================================
-- Module Name : Counter_Modes
--
-- Description :
-- This module implements two operating modes using high-speed counters and
-- finite state_counter_modes machines. The design utilises continuously running counters
-- whose values are captured upon a user push-button event, providing a
-- pseudo-random result based on the unpredictable timing of human interaction.
--
-- Mode 1 (Dice Mode):
-- Two independent dice generators are implemented. Each dice value cycles
-- repeatedly between 1 and G_MAX_DICE_VAL at different counting rates. When the
-- push button is pressed, the current counter values are latched and displayed
-- as Dice 1 and Dice 2 results. The differing count periods help reduce
-- correlation between both dice values.
--
-- Mode 2 (Number Mode):
-- A two-digit decimal counter continuously increments from 00 to 99. When the
-- push button is pressed, the current count value is captured and displayed.
-- Due to the high counting speed relative to human reaction time, the captured
-- value appears random to the user.
--
-- Features :
--   - Asynchronous reset.
--   - enable control input.
--   - User selectable operating mode.
--   - Independent state_counter_modes machines for each counting function.
--   - Reusable procedures for dice state_counter_modes machine operations.
--   - Binary outputs suitable for seven-segment display decoding.
--
-- state_counter_modes Machine Operation :
--   s_idle     : Waits for user interaction and initializes counters.
--   s_counting : Continuously increments counters.
--   s_read_val : Latches and displays the captured counter value.
--
-- Pseudo-Random Principle :
-- The design does not use an LFSR or true random source. Instead, randomness
-- is derived from capturing the value of a rapidly changing counter at an
-- effectively unpredictable moment determined by the user's button press.
--
--================================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity Counter_Modes is
    generic (
        G_BIN_VAL                 : integer; -- Number of bits used to represent the counter values (e.g., 4 bits for 0-15).
        G_MAX_DICE_VAL            : integer; -- Maximum value for the dice counters (e.g., 6 for a standard die).
        G_MAX_NUM_VAL             : integer; -- Maximum value for the two-digit counter (e.g., 9 for a single digit).
        G_MAX_DICE_COUNT_PERIOD_1 : integer; -- Number of clock cycles for the first dice counter's counting period.
        G_MAX_DICE_COUNT_PERIOD_2 : integer; -- 1/6th of G_MAX_DICE_COUNT_PERIOD_1 so if dice_1 = n, dice_2 = any value between 1-6
        G_PERIOD_COUNT            : integer -- Number of clock cycles for the two-digit counter's counting period.
    );
    port (
        I_CLK           : in  std_logic;
        I_ASYNC_RST     : in  std_logic;
        I_SWITCH        : in  std_logic;
        I_ENABLE        : in  std_logic;
        I_PUSH_BUTTON   : in  std_logic;

        O_COUNT_UNITS   : out std_logic_vector(G_BIN_VAL-1 downto 0); -- Binary output for the units digit of the two-digit counter.
        O_COUNT_TENS    : out std_logic_vector(G_BIN_VAL-1 downto 0); -- Binary output for the tens digit of the two-digit counter.

        O_COUNT_DICE_1  : out std_logic_vector(G_BIN_VAL-1 downto 0); -- Binary output for the first dice counter.
        O_COUNT_DICE_2  : out std_logic_vector(G_BIN_VAL-1 downto 0)  -- Binary output for the second dice counter.
    );
end entity Counter_Modes;

architecture rtl of Counter_Modes is

    -- Dice 1
    signal dice_1_count       : integer; -- Active counting value for Dice 1
    signal dice_count_delay_1 : integer; -- Timing divider controlling count rate

    -- Dice 2
    signal dice_2_count       : integer; -- Active counting value for Dice 2
    signal dice_count_delay_2 : integer; -- Timing divider controlling count rate

    -- Units digit
    signal units_count        : integer; -- Active units digit counter
    signal units_count_delay  : integer; -- Timing divider controlling count speed

    -- tens digit
    signal tens_count         : integer; -- Active tens digit counter

    type state_counter_modes is (s_idle, s_counting, s_read_val);
    signal s_state_units, s_state_tens, s_state_dice_1, s_state_dice_2 : state_counter_modes;

    --=============================================================================
    -- Procedure Name : p_case_idle
    --
    -- Description :
    -- Initialises dice counter values and waits for a push button event.
    --
    -- Transition :
    --      Button = '0' -> Remain in s_idle
    --      Button = '1' -> Move to s_counting
    --=============================================================================
    procedure p_case_idle 
        (
            signal p_count       : out integer;
            signal p_count_delay : out integer;
            signal p_push_button : in  std_logic;
            signal p_state       : out state_counter_modes
        ) is
    begin
        p_count       <= 0;
        p_count_delay <= 0;
        if (p_push_button = '1') then
            p_state <= s_counting;
        else
            p_state <= s_idle;
        end if;
    end procedure;

    --=============================================================================
    -- Procedure Name : p_case_counting
    --
    -- Description :
    -- Continuously increments the dice value using a programmable timing
    -- divider. When the maximum dice value is reached, counting wraps back
    -- to 1 and continues cycling. Preserve the current counter value so counting 
    -- resumes from the previously captured position.
    --
    -- Transition :
    --      Button = '0' -> Continue counting
    --      Button = '1' -> Capture current value and move to s_read_val
    --=============================================================================
    procedure p_case_counting 
        (
            signal   p_count            : out integer;
            signal   p_count_delay      : out integer;
            signal   p_push_button      : in  std_logic;
            signal   p_state            : out state_counter_modes;
            constant p_max_val          : in  integer;
            constant p_max_count_period : in  integer
        ) is
    begin
        if (p_push_button = '1') then
            p_state <= s_read_val;
            p_count <= p_count;
        else
            if (p_count = p_max_val) and (p_count_delay = p_max_count_period) then
                p_count_delay <= 0;
                if (I_SWITCH = '0') then
                    p_count <= 1;
                else
                    p_count <= 0;
                end if;
            else
                if (p_count_delay = p_max_count_period) then
                    p_count_delay <= 0;
                    p_count       <= p_count + 1;
                else
                    p_count_delay <= p_count_delay + 1;
                end if;
            end if;
        end if;
    end procedure ;

    --=============================================================================
    -- Procedure Name : p_case_read_val
    --
    -- Description :
    -- Latches the current dice count into the display register and holds
    -- the value until another button press occurs.
    --
    -- Transition :
    --      Button = '0' -> Hold displayed value
    --      Button = '1' -> Resume counting
    --=============================================================================
    procedure p_case_read_val 
        (
            signal  p_count       : out integer;
            signal  p_push_button : in  std_logic;
            signal  p_state       : out state_counter_modes
        ) is
    begin
        if (p_push_button = '1') then
            p_state <= s_counting;
            p_count <= p_count;
        else
            p_state <= s_read_val;
        end if;
    end procedure;

    --=============================================================================
    -- Procedure Name : p_case_others
    --
    -- Description :
    -- Recovery/default state_counter_modes handler.
    -- Returns the dice state_counter_modes machine and associated counters to a known
    -- reset condition.
    --=============================================================================
    procedure p_case_others 
        (
            signal p_count       : out integer;
            signal p_count_delay : out integer;
            signal p_state       : out state_counter_modes
        ) is
    begin
        p_state       <= s_idle;
        p_count       <= 0;
        p_count_delay <= 0;
    end procedure;

begin

    O_COUNT_DICE_1 <= std_logic_vector(to_unsigned(dice_1_count, O_COUNT_DICE_1'length));
    O_COUNT_DICE_2 <= std_logic_vector(to_unsigned(dice_2_count, O_COUNT_DICE_2'length));

    O_COUNT_UNITS <= std_logic_vector(to_unsigned(units_count, O_COUNT_UNITS'length));
    O_COUNT_TENS  <= std_logic_vector(to_unsigned(tens_count, O_COUNT_TENS'length));

    dice1_proc : process(I_ASYNC_RST, I_CLK)
    begin
        if (I_ASYNC_RST = '1') then
            p_case_others (dice_1_count,dice_count_delay_1,s_state_dice_1);
        elsif rising_edge(I_CLK) then
            if (I_ENABLE = '1') then
                if (I_SWITCH = '0') then
                    case s_state_dice_1 is
                        when s_idle =>

                            p_case_idle (dice_1_count, dice_count_delay_1, I_PUSH_BUTTON, s_state_dice_1);

                        when s_counting =>

                            p_case_counting (dice_1_count, dice_count_delay_1, I_PUSH_BUTTON, s_state_dice_1, G_MAX_DICE_VAL, (G_MAX_DICE_COUNT_PERIOD_1-1));

                        when s_read_val =>
                            
                            p_case_read_val (dice_1_count, I_PUSH_BUTTON, s_state_dice_1);

                        when others =>

                            p_case_others (dice_1_count,dice_count_delay_1,s_state_dice_1);

                    end case;
                else
                    -- Counter Mode selected.
                    p_case_others (dice_1_count, dice_count_delay_1, s_state_dice_1);
                end if;
            end if;
        end if;
    end process;

    dice2_proc : process(I_ASYNC_RST, I_CLK)
    begin
        if (I_ASYNC_RST = '1') then
            p_case_others (dice_2_count,dice_count_delay_2,s_state_dice_2);
        elsif rising_edge(I_CLK) then
            if (I_ENABLE = '1') then
                if (I_SWITCH = '0') then
                    case s_state_dice_2 is
                        when s_idle =>

                            p_case_idle (dice_2_count, dice_count_delay_2, I_PUSH_BUTTON, s_state_dice_2);

                        when s_counting =>

                            p_case_counting (dice_2_count, dice_count_delay_2, I_PUSH_BUTTON, s_state_dice_2, G_MAX_DICE_VAL, (G_MAX_DICE_COUNT_PERIOD_2-1));

                        when s_read_val =>
                            
                            p_case_read_val (dice_2_count, I_PUSH_BUTTON, s_state_dice_2);

                        when others =>

                            p_case_others (dice_2_count,dice_count_delay_2,s_state_dice_2);

                    end case;
                else
                    -- Counter Mode selected.
                    p_case_others (dice_2_count, dice_count_delay_2, s_state_dice_2);
                end if;
            end if;
        end if;
    end process;

    units_proc : process(I_ASYNC_RST, I_CLK)
    begin
        if (I_ASYNC_RST = '1') then
            p_case_others (units_count, units_count_delay, s_state_units);
        elsif rising_edge(I_CLK) then
            if (I_ENABLE = '1') then
                if (I_SWITCH = '1') then
                    case s_state_units is
                        when s_idle =>
                            
                            p_case_idle (units_count, units_count_delay, I_PUSH_BUTTON, s_state_units);
                            
                        when s_counting =>
                            
                            p_case_counting (units_count, units_count_delay, I_PUSH_BUTTON, s_state_units, G_MAX_NUM_VAL, (G_PERIOD_COUNT-1));
                            
                        when s_read_val =>
                            
                            p_case_read_val (units_count, I_PUSH_BUTTON, s_state_units);

                        when others =>
                            
                            p_case_others (units_count, units_count_delay, s_state_units);

                    end case;
                else
                    p_case_others (units_count, units_count_delay, s_state_units);
                end if;
            end if;
        end if;
    end process;

    tens_proc : process(I_ASYNC_RST, I_CLK)
    begin
        
        if (I_ASYNC_RST = '1') then
            s_state_tens <= s_idle;
            tens_count   <= 0;
        elsif rising_edge(I_CLK) then
            if (I_ENABLE = '1') then
                if (I_SWITCH = '1') then
                    case s_state_tens is
                        when s_idle =>

                            tens_count <= 0;
                            if (I_PUSH_BUTTON = '1') then
                                s_state_tens <= s_counting;
                            else
                                s_state_tens <= s_idle;
                            end if;
                            
                        when s_counting =>

                            if (I_PUSH_BUTTON = '1') then
                                s_state_tens <= s_read_val;
                                tens_count   <= tens_count; -- Preserve the current counter value so counting resumes from the previously captured position.
                            else
                                s_state_tens <= s_counting;
                                -- Detect completion of the full two-digit counting sequence (e.g. 99 -> 00).
                                if (tens_count = G_MAX_NUM_VAL) and (units_count = G_MAX_NUM_VAL) and (units_count_delay = (G_PERIOD_COUNT-1)) then
                                    tens_count   <= 0;
                                -- Detect rollover of the units digit.
                                elsif (units_count = G_MAX_NUM_VAL) and (units_count_delay = (G_PERIOD_COUNT-1)) then
                                    tens_count   <= tens_count + 1;
                                end if;
                            end if;
                            
                        when s_read_val =>
                            
                            if (I_PUSH_BUTTON = '1') then
                                s_state_tens <= s_counting;
                                tens_count   <= tens_count; -- Preserve the current counter value so counting resumes from the previously captured position.
                            else
                                s_state_tens <= s_read_val;
                            end if;
                            
                        when others =>

                            s_state_tens <= s_idle;
                            tens_count   <= 0;

                    end case;
                else
                    -- Dice Mode selected.
                    s_state_tens <= s_idle;
                    tens_count   <= 0;
                end if;
            end if;
        end if;
    end process;

end architecture;