library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity audio_feedback is
    Generic (
        CLK_FREQ_HZ : integer := 100_000_000
    );
    Port (
        clk        : in  STD_LOGIC;
        trigger    : in  STD_LOGIC;
        is_good    : in  STD_LOGIC; -- '1' = 1200 Hz chime, '0' = 300 Hz error buzz
        buzzer_out : out STD_LOGIC; -- Pmod JC[1] passive buzzer
        aud_pwm    : out STD_LOGIC; -- On-board Mono Audio Out
        aud_sd     : out STD_LOGIC
    );
end audio_feedback;

architecture Behavioral of audio_feedback is
    constant GOOD_HALF : integer := (CLK_FREQ_HZ / (2 * 1200)) - 1;
    constant BAD_HALF  : integer := (CLK_FREQ_HZ / (2 * 300)) - 1;
    constant BEEP_LEN  : integer := (CLK_FREQ_HZ / 2) - 1; -- 0.5 seconds

    signal tone_cnt    : integer range 0 to BAD_HALF := 0;
    signal dur_cnt     : integer range 0 to BEEP_LEN := 0;
    signal half_target : integer range 0 to BAD_HALF := GOOD_HALF;
    signal active      : STD_LOGIC := '0';
    signal sq_wave     : STD_LOGIC := '0';
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if trigger = '1' then
                active   <= '1';
                dur_cnt  <= 0;
                tone_cnt <= 0;
                if is_good = '1' then
                    half_target <= GOOD_HALF;
                else
                    half_target <= BAD_HALF;
                end if;
            elsif active = '1' then
                if dur_cnt = BEEP_LEN then
                    active  <= '0';
                    sq_wave <= '0';
                else
                    dur_cnt <= dur_cnt + 1;
                    if tone_cnt = half_target then
                        tone_cnt <= 0;
                        sq_wave  <= not sq_wave;
                    else
                        tone_cnt <= tone_cnt + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    buzzer_out <= sq_wave;
    aud_pwm    <= sq_wave;
    aud_sd     <= active;
end Behavioral;