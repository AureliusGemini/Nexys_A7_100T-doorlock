library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pmod_kypd_scanner is
    Port (
        clk         : in  STD_LOGIC;                    -- 100 MHz system clock
        col_pins    : out STD_LOGIC_VECTOR(4 downto 1); -- JA[4:1] (active-low column drive)
        row_pins    : in  STD_LOGIC_VECTOR(4 downto 1); -- JA[10:7] (active-low row sense)
        key_value   : out STD_LOGIC_VECTOR(3 downto 0); -- Decoded key (0x0..0xF)
        key_pressed : out STD_LOGIC;                    -- '1' while a debounced key is held
        key_pulse   : out STD_LOGIC                     -- 1-clock-cycle pulse on new keypress
    );
end pmod_kypd_scanner;

architecture Behavioral of pmod_kypd_scanner is
    -- Scan each column for 1 ms (100,000 ticks @ 100 MHz -> full 4-col sweep = 4 ms)
    constant SCAN_TICKS     : integer := 100_000;
    -- Require 5 full sweeps (20 ms) of identical state to eliminate mechanical bounce
    constant DEBOUNCE_LIMIT : integer := 5;

    signal scan_cnt         : integer range 0 to SCAN_TICKS - 1 := 0;
    signal col_idx          : integer range 0 to 3 := 0;
    signal col_drive        : STD_LOGIC_VECTOR(4 downto 1) := "1110";
    signal row_sync_0       : STD_LOGIC_VECTOR(4 downto 1) := "1111";
    signal row_sync_1       : STD_LOGIC_VECTOR(4 downto 1) := "1111";

    -- Latches detected key across the 4-column sweep
    signal sweep_found      : STD_LOGIC := '0';
    signal sweep_code       : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');

    -- Debounce & edge detection registers
    signal stable_cnt       : integer range 0 to DEBOUNCE_LIMIT := 0;
    signal debounced_valid  : STD_LOGIC := '0';
    signal debounced_code   : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal prev_valid       : STD_LOGIC := '0';
begin
    col_pins <= col_drive;

    -- 2-FF synchronizer for asynchronous mechanical row inputs
    process(clk)
    begin
        if rising_edge(clk) then
            row_sync_0 <= row_pins;
            row_sync_1 <= row_sync_0;
        end if;
    end process;

    -- Select active-low column
    with col_idx select col_drive <=
        "1110" when 0, -- COL1 (JA[4]): 1, 4, 7, 0
        "1101" when 1, -- COL2 (JA[3]): 2, 5, 8, F
        "1011" when 2, -- COL3 (JA[2]): 3, 6, 9, E
        "0111" when others; -- COL4 (JA[1]): A, B, C, D

    -- Column sweep + debounce FSM
    process(clk)
    begin
        if rising_edge(clk) then
            prev_valid <= debounced_valid;

            if scan_cnt < SCAN_TICKS - 1 then
                scan_cnt <= scan_cnt + 1;
            else
                scan_cnt <= 0;

                -- Sample rows right before advancing to next column (signals have settled for 1 ms)
                case col_idx is
                    when 0 => -- COL1: 1, 4, 7, 0
                        if    row_sync_1(1) = '0' then sweep_found <= '1'; sweep_code <= x"1";
                        elsif row_sync_1(2) = '0' then sweep_found <= '1'; sweep_code <= x"4";
                        elsif row_sync_1(3) = '0' then sweep_found <= '1'; sweep_code <= x"7";
                        elsif row_sync_1(4) = '0' then sweep_found <= '1'; sweep_code <= x"0";
                        end if;

                    when 1 => -- COL2: 2, 5, 8, F
                        if    row_sync_1(1) = '0' then sweep_found <= '1'; sweep_code <= x"2";
                        elsif row_sync_1(2) = '0' then sweep_found <= '1'; sweep_code <= x"5";
                        elsif row_sync_1(3) = '0' then sweep_found <= '1'; sweep_code <= x"8";
                        elsif row_sync_1(4) = '0' then sweep_found <= '1'; sweep_code <= x"F";
                        end if;

                    when 2 => -- COL3: 3, 6, 9, E
                        if    row_sync_1(1) = '0' then sweep_found <= '1'; sweep_code <= x"3";
                        elsif row_sync_1(2) = '0' then sweep_found <= '1'; sweep_code <= x"6";
                        elsif row_sync_1(3) = '0' then sweep_found <= '1'; sweep_code <= x"9";
                        elsif row_sync_1(4) = '0' then sweep_found <= '1'; sweep_code <= x"E";
                        end if;

                    when 3 => -- COL4: A, B, C, D (End of 4-column sweep)
                        if    row_sync_1(1) = '0' then
                            debounced_valid <= '1';
                            debounced_code  <= x"A";
                        elsif row_sync_1(2) = '0' then
                            debounced_valid <= '1';
                            debounced_code  <= x"B";
                        elsif row_sync_1(3) = '0' then
                            debounced_valid <= '1';
                            debounced_code  <= x"C";
                        elsif row_sync_1(4) = '0' then
                            debounced_valid <= '1';
                            debounced_code  <= x"D";
                        elsif sweep_found = '1' then
                            -- Key was found in COL1..COL3 during this sweep
                            if stable_cnt < DEBOUNCE_LIMIT then
                                stable_cnt <= stable_cnt + 1;
                            else
                                debounced_valid <= '1';
                                debounced_code  <= sweep_code;
                            end if;
                        else
                            -- No key pressed across all 4 columns
                            stable_cnt      <= 0;
                            debounced_valid <= '0';
                        end if;

                        -- Reset sweep tracker for next pass
                        sweep_found <= '0';
                end case;

                -- Advance column index 0 -> 1 -> 2 -> 3 -> 0
                if col_idx = 3 then
                    col_idx <= 0;
                else
                    col_idx <= col_idx + 1;
                end if;
            end if;
        end if;
    end process;

    key_value   <= debounced_code;
    key_pressed <= debounced_valid;
    key_pulse   <= debounced_valid and (not prev_valid);
end Behavioral;