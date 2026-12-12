library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity door_lock_controller is
    Generic (
        CLK_FREQ_HZ  : integer := 100_000_000;
        UNLOCK_SEC   : integer := 5;
        SAVED_SEC    : integer := 2;
        DEFAULT_PASS : STD_LOGIC_VECTOR(15 downto 0) := x"2580"
    );
    Port (
        clk          : in  STD_LOGIC;
        reset        : in  STD_LOGIC;
        key_value    : in  STD_LOGIC_VECTOR(3 downto 0);
        key_pulse    : in  STD_LOGIC;
        entered_bcd  : out STD_LOGIC_VECTOR(15 downto 0);
        digit_valid  : out STD_LOGIC_VECTOR(3 downto 0);
        cursor_pos   : out integer range 0 to 4;
        led_ok       : out STD_LOGIC;
        led_nok      : out STD_LOGIC;
        led_open     : out STD_LOGIC;
        led_chg_mode : out STD_LOGIC;
        status_state : out STD_LOGIC_VECTOR(2 downto 0); -- "000"=Entry, "001"=bEnAr, "010"=SALAH, "011"=OVErridE, "100"=SAVEd
        tone_trigger : out STD_LOGIC;
        tone_is_good : out STD_LOGIC
    );
end door_lock_controller;

architecture Behavioral of door_lock_controller is
    constant MAX_UNLOCK_TICKS : integer := (CLK_FREQ_HZ * UNLOCK_SEC) - 1;
    constant MAX_SAVED_TICKS  : integer := (CLK_FREQ_HZ * SAVED_SEC) - 1;

    signal pin_reg     : STD_LOGIC_VECTOR(15 downto 0) := x"0000";
    signal valid_mask  : STD_LOGIC_VECTOR(3 downto 0)  := "0000";
    signal digit_cnt   : integer range 0 to 4 := 0;
    signal stored_pass : STD_LOGIC_VECTOR(15 downto 0) := DEFAULT_PASS;
    signal chg_mode    : STD_LOGIC := '0';
    signal ok_reg      : STD_LOGIC := '0';
    signal nok_reg     : STD_LOGIC := '0';
    signal open_reg    : STD_LOGIC := '0';
    signal saved_msg   : STD_LOGIC := '0';
    signal stat_reg    : STD_LOGIC_VECTOR(2 downto 0) := "000";
    signal timer_cnt   : integer range 0 to MAX_UNLOCK_TICKS := 0;
    signal saved_cnt   : integer range 0 to MAX_SAVED_TICKS  := 0;
begin
    process(clk)
    begin
        if rising_edge(clk) then
            tone_trigger <= '0';

            if reset = '1' then
                pin_reg     <= x"0000";
                valid_mask  <= "0000";
                digit_cnt   <= 0;
                stored_pass <= DEFAULT_PASS;
                chg_mode    <= '0';
                ok_reg      <= '0';
                nok_reg     <= '0';
                open_reg    <= '0';
                saved_msg   <= '0';
                stat_reg    <= "000";
                timer_cnt   <= 0;
                saved_cnt   <= 0;
            else
                -- 5-second auto-lock timer (clears "__bEnAr_" or "OVErridE" on relock)
                if open_reg = '1' then
                    if timer_cnt = MAX_UNLOCK_TICKS then
                        open_reg  <= '0';
                        ok_reg    <= '0';
                        timer_cnt <= 0;
                        if stat_reg = "001" or stat_reg = "011" then
                            stat_reg <= "000";
                        end if;
                    else
                        timer_cnt <= timer_cnt + 1;
                    end if;
                end if;

                -- 2-second confirmation timer for "__SAVEd_" after changing password
                if saved_msg = '1' then
                    if saved_cnt = MAX_SAVED_TICKS then
                        saved_msg <= '0';
                        ok_reg    <= '0';
                        saved_cnt <= 0;
                        if stat_reg = "100" then
                            stat_reg <= "000";
                        end if;
                    else
                        saved_cnt <= saved_cnt + 1;
                    end if;
                end if;

                if key_pulse = '1' then
                    if unsigned(key_value) <= 9 then
                        ok_reg    <= '0';
                        nok_reg   <= '0';
                        saved_msg <= '0';
                        stat_reg  <= "000";

                        case digit_cnt is
                            when 0 =>
                                pin_reg(15 downto 12) <= key_value;
                                valid_mask            <= "1000";
                                digit_cnt             <= 1;
                            when 1 =>
                                pin_reg(11 downto 8)  <= key_value;
                                valid_mask            <= "1100";
                                digit_cnt             <= 2;
                            when 2 =>
                                pin_reg(7 downto 4)   <= key_value;
                                valid_mask            <= "1110";
                                digit_cnt             <= 3;
                            when 3 =>
                                pin_reg(3 downto 0)   <= key_value;
                                valid_mask            <= "1111";
                                digit_cnt             <= 4;
                            when others =>
                                null;
                        end case;

                    elsif key_value = x"A" then -- ENTER / CONFIRM
                        if chg_mode = '1' then
                            if digit_cnt = 4 then
                                stored_pass  <= pin_reg;
                                chg_mode     <= '0';
                                pin_reg      <= x"0000";
                                valid_mask   <= "0000";
                                digit_cnt    <= 0;
                                ok_reg       <= '1';
                                nok_reg      <= '0';
                                saved_msg    <= '1'; -- Show "__SAVEd_" for 2s (door stays locked)
                                saved_cnt    <= 0;
                                stat_reg     <= "100";
                                tone_trigger <= '1';
                                tone_is_good <= '1';
                            end if;
                        else
                            saved_msg <= '0';
                            if digit_cnt = 4 and pin_reg = stored_pass then
                                ok_reg       <= '1';
                                nok_reg      <= '0';
                                open_reg     <= '1';
                                timer_cnt    <= 0;
                                stat_reg     <= "001"; -- "__bEnAr_" (clears after 5s)
                                tone_trigger <= '1';
                                tone_is_good <= '1';
                            else
                                ok_reg       <= '0';
                                nok_reg      <= '1';
                                stat_reg     <= "010"; -- "__SALAH_" (stays until 'B' or new key)
                                tone_trigger <= '1';
                                tone_is_good <= '0';
                            end if;
                            valid_mask <= "0000";
                            digit_cnt  <= 0;
                        end if;

                    elsif key_value = x"B" then -- CLEAR ENTRY / DISMISS SALAH
                        pin_reg    <= x"0000";
                        valid_mask <= "0000";
                        digit_cnt  <= 0;
                        ok_reg     <= '0';
                        nok_reg    <= '0';
                        saved_msg  <= '0';
                        stat_reg   <= "000";

                    elsif key_value = x"C" then -- TOGGLE CHANGE PASSWORD MODE ("nEUU")
                        chg_mode   <= not chg_mode;
                        pin_reg    <= x"0000";
                        valid_mask <= "0000";
                        digit_cnt  <= 0;
                        ok_reg     <= '0';
                        nok_reg    <= '0';
                        saved_msg  <= '0';
                        stat_reg   <= "000";

                    elsif key_value = x"D" then -- INSIDE MANUAL OVERRIDE ("OVErridE" for 5s)
                        open_reg     <= '1';
                        timer_cnt    <= 0;
                        ok_reg       <= '1';
                        nok_reg      <= '0';
                        chg_mode     <= '0';
                        saved_msg    <= '0';
                        valid_mask   <= "0000";
                        digit_cnt    <= 0;
                        stat_reg     <= "011";
                        tone_trigger <= '1';
                        tone_is_good <= '1';

                    elsif key_value = x"E" then -- MANUAL RELOCK / CANCEL
                        open_reg   <= '0';
                        timer_cnt  <= 0;
                        chg_mode   <= '0';
                        ok_reg     <= '0';
                        nok_reg    <= '0';
                        saved_msg  <= '0';
                        valid_mask <= "0000";
                        digit_cnt  <= 0;
                        stat_reg   <= "000";
                    end if;
                end if;
            end if;
        end if;
    end process;

    entered_bcd  <= pin_reg;
    digit_valid  <= valid_mask;
    cursor_pos   <= digit_cnt;
    led_ok       <= ok_reg;
    led_nok      <= nok_reg;
    led_open     <= open_reg;
    led_chg_mode <= chg_mode;
    status_state <= stat_reg;
end Behavioral;