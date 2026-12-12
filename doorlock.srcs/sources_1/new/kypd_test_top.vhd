library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity kypd_test_top is
    Port (
        Clk  : in  STD_LOGIC;                    -- E3 (100 MHz)
        Rst  : in  STD_LOGIC;                    -- BTND (P18)
        JA   : inout STD_LOGIC_VECTOR(10 downto 1); -- Pmod JA header
        LED  : out STD_LOGIC_VECTOR(4 downto 0); -- LED[3:0]=key binary, LED[4]=pressed
        Seg  : out STD_LOGIC_VECTOR(7 downto 0); -- 7-segment cathodes (DP & CG..CA)
        comA : out STD_LOGIC_VECTOR(7 downto 0)  -- 7-segment anodes
    );
end kypd_test_top;

architecture Behavioral of kypd_test_top is
    signal kypd_val     : STD_LOGIC_VECTOR(3 downto 0);
    signal kypd_pressed : STD_LOGIC;
    signal kypd_pulse   : STD_LOGIC;

    -- Shift register holding the last 4 pressed keys
    signal shift_digits : STD_LOGIC_VECTOR(15 downto 0) := x"0000";

    -- 7-segment multiplexing signals
    signal refresh_cnt  : unsigned(18 downto 0) := (others => '0');
    signal digit_sel    : STD_LOGIC_VECTOR(1 downto 0);
    signal current_hex  : STD_LOGIC_VECTOR(3 downto 0);
begin
    -- Instantiate PmodKYPD Scanner on JA[4:1] (cols) and JA[10:7] (rows)
    u_kypd : entity work.pmod_kypd_scanner
        port map (
            clk         => Clk,
            col_pins    => JA(4 downto 1),
            row_pins    => JA(10 downto 7),
            key_value   => kypd_val,
            key_pressed => kypd_pressed,
            key_pulse   => kypd_pulse
        );

    -- Shift each pressed key into the 4-digit display register
    process(Clk)
    begin
        if rising_edge(Clk) then
            if Rst = '1' then
                shift_digits <= x"0000";
            elsif kypd_pulse = '1' then
                shift_digits <= shift_digits(11 downto 0) & kypd_val;
            end if;
        end if;
    end process;

    -- Diagnostic LEDs
    LED(3 downto 0) <= kypd_val;
    LED(4)          <= kypd_pressed;

    -- 7-Segment Multiplexing across rightmost 4 digits comA[3:0]
    process(Clk)
    begin
        if rising_edge(Clk) then
            refresh_cnt <= refresh_cnt + 1;
        end if;
    end process;

    digit_sel <= std_logic_vector(refresh_cnt(18 downto 17));

    process(digit_sel, shift_digits)
    begin
        comA <= "11111111"; -- All 8 digits OFF by default (active-low)
        case digit_sel is
            when "00" => current_hex <= shift_digits(3 downto 0);   comA(0) <= '0';
            when "01" => current_hex <= shift_digits(7 downto 4);   comA(1) <= '0';
            when "10" => current_hex <= shift_digits(11 downto 8);  comA(2) <= '0';
            when others => current_hex <= shift_digits(15 downto 12); comA(3) <= '0';
        end case;
    end process;

    -- Hex-to-7-Segment Decoder (Matches your Lab Chapter 8/9 active-low Seg[7:0])
    process(current_hex)
    begin
        case current_hex is
            when x"0" => Seg <= "11000000"; -- 0
            when x"1" => Seg <= "11111001"; -- 1
            when x"2" => Seg <= "10100100"; -- 2
            when x"3" => Seg <= "10110000"; -- 3
            when x"4" => Seg <= "10011001"; -- 4
            when x"5" => Seg <= "10010010"; -- 5
            when x"6" => Seg <= "10000010"; -- 6
            when x"7" => Seg <= "11111000"; -- 7
            when x"8" => Seg <= "10000000"; -- 8
            when x"9" => Seg <= "10010000"; -- 9
            when x"A" => Seg <= "10001000"; -- A
            when x"B" => Seg <= "10000011"; -- b
            when x"C" => Seg <= "11000110"; -- C
            when x"D" => Seg <= "10100001"; -- d
            when x"E" => Seg <= "10000110"; -- E
            when others => Seg <= "10001110"; -- F
        end case;
    end process;
end Behavioral;