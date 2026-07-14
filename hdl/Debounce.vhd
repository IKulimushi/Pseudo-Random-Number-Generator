--=============================================================================
-- Module Name : Debounce
--
-- Description :
-- This module implements a push-button debounce circuit using a finite state_debounce
-- machine (FSM). Mechanical push buttons do not produce a clean transition
-- when pressed or released; instead, the contacts rapidly make and break
-- several times over a short period, producing multiple unwanted pulses
-- known as switch bounce.
--
-- The debounce module samples the push button input over a configurable
-- period defined by G_MAX_COUNT. If the button remains active for at least
-- half of the sampling period, a single clock-cycle output pulse is
-- generated. This ensures that only valid button presses are detected while
-- eliminating false triggering caused by contact bounce.
--
-- Features :
--   - Asynchronous reset.
--   - Configurable debounce period via G_MAX_COUNT.
--   - Two-state_debounce finite state_debounce machine.
--   - Single output pulse generated for each valid button press.
--   - Suitable for mechanical push buttons and switches.
--
-- state_debounce Machine Operation :
--   s_idle
--      Waits for an input button press.
--
--   s_waiting
--      Samples the input for the debounce period and validates the press.
--
--=============================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity Debounce is
    generic (
        G_MAX_COUNT : integer -- Number of clock cycles used as the debounce sampling period.
    );
    port (
        I_CLK         : in  std_logic; 
        I_ASYNC_RST   : in  std_logic; 
        I_PUSH_BUTTON : in  std_logic; -- Raw mechanical push button input.
        
        O_PULSE       : out std_logic  -- Debounced single-cycle output pulse.
    );
end entity Debounce;

architecture rtl of Debounce is

    signal pulse        : std_logic := '0'; -- Stores the debounced output pulse.
    signal count        : integer   := 0;   -- Counts clock cycles during the debounce interval.

    -- Counts the number of clock cycles that the push button remains in the active state_debounce during the debounce period.
    signal active_count : integer   := 0;
    
    type state_debounce is (s_idle, s_waiting);
    signal s_state_next : state_debounce; -- Current FSM state_debounce.

begin
    
    --========================================================================
    -- Drive the module output with the internally generated pulse.
    --========================================================================
    O_PULSE <= pulse;
    
    debounce_proc : process(I_ASYNC_RST, I_CLK)
    begin

        if (I_ASYNC_RST = '1') then
            s_state_next <= s_idle;
        elsif rising_edge(I_CLK) then
            case s_state_next is
                when s_idle =>
                    
                    pulse <= '0';
                    if (I_PUSH_BUTTON = '1') then
                        s_state_next <= s_waiting; -- Begin debounce timing.
                    else
                        -- Continue waiting for a valid press.
                        s_state_next <= s_idle;
                    end if;
                    
                when s_waiting =>

                    if (count = G_MAX_COUNT) then
                        count        <= 0;
                        active_count <= 0;
                        -- Validate the button press.
                        if (active_count >= (G_MAX_COUNT/2)) then
                            pulse        <= '1'; -- Generate a single debounced output pulse.
                            s_state_next <= s_idle;
                        else
                            pulse        <= '0'; -- Ignore invalid or noisy button activity.
                            s_state_next <= s_idle;
                        end if;
                    elsif (I_PUSH_BUTTON = '1') and (count < G_MAX_COUNT) then
                        count        <= count + 1;        -- Increment elapsed debounce time.
                        active_count <= active_count + 1; -- Record active button time.
                    else
                        -- Continue timing until the debounce period completes.
                        count <= count + 1;
                    end if;
                    
                when others =>

                    s_state_next <= s_idle;
                    
            end case;
        end if;
    end process;

end architecture;