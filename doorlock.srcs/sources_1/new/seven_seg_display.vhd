library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity seven_seg_display is
    Port (
        clk          : in  STD_LOGIC;
        bcd_digits   : in  STD_LOGIC_VECTOR(15 downto 0);
        digit_valid  : in  STD_LOGIC_VECTOR(3 downto 0); -- Bit 3=AN7 (far left) .. Bit 0=AN4
        cursor_pos   : in  integer range 0 to 4;         -- 0=AN7, 1=AN6, 2=AN5, 3=AN4, 4=done
        chg_mode     : in  STD_LOGIC;                    -- '0'=Right 4 blank, '1'=Right 4 shows "CHNG"
        status_state : in  STD_LOGIC_VECTOR(2 downto 0); -- "000"=Entry, "001"=bEnAr, "010"=SALAH, "011"=OVErridE, "100"=SAVEd
        comA         : out STD_LOGIC_VECTOR(7 downto 0);
        Seg          : out STD_LOGIC_VECTOR(7 downto 0)
    );
end seven_seg_display;

architecture Behavioral of seven_seg_display is
    signal refresh_cnt : unsigned(19 downto 0) := (others => '0');
    signal anode_idx   : integer range 0 to 7;
begin
    process(clk)
    begin
        if rising_edge(clk) then
            refresh_cnt <= refresh_cnt + 1;
        end if;
    end process;

    anode_idx <= to_integer(refresh_cnt(19 downto 17));

    process(anode_idx, bcd_digits, digit_valid, cursor_pos, chg_mode, status_state)
        variable nibble     : STD_LOGIC_VECTOR(3 downto 0);
        variable is_entered : STD_LOGIC;
        variable is_pointer : BOOLEAN;
    begin
        comA <= "11111111";
        Seg  <= "11111111"; -- All segments & DP OFF (active-low)

        if status_state = "001" then
            -- "__bEnAr_" left-to-right from AN7 (far left) down to AN0 (far right)
            case anode_idx is
                when 7 => comA(7) <= '0'; Seg <= "11111111"; -- _
                when 6 => comA(6) <= '0'; Seg <= "11111111"; -- _
                when 5 => comA(5) <= '0'; Seg <= "10000011"; -- b
                when 4 => comA(4) <= '0'; Seg <= "10000110"; -- E
                when 3 => comA(3) <= '0'; Seg <= "10101011"; -- n
                when 2 => comA(2) <= '0'; Seg <= "10001000"; -- A
                when 1 => comA(1) <= '0'; Seg <= "10101111"; -- r
                when others => comA(0) <= '0'; Seg <= "11111111"; -- _
            end case;

        elsif status_state = "010" then
            -- "__SALAH_" left-to-right from AN7 (far left) down to AN0 (far right)
            case anode_idx is
                when 7 => comA(7) <= '0'; Seg <= "11111111"; -- _
                when 6 => comA(6) <= '0'; Seg <= "11111111"; -- _
                when 5 => comA(5) <= '0'; Seg <= "10010010"; -- S
                when 4 => comA(4) <= '0'; Seg <= "10001000"; -- A
                when 3 => comA(3) <= '0'; Seg <= "11000111"; -- L
                when 2 => comA(2) <= '0'; Seg <= "10001000"; -- A
                when 1 => comA(1) <= '0'; Seg <= "10001001"; -- H
                when others => comA(0) <= '0'; Seg <= "11111111"; -- _
            end case;

        elsif status_state = "011" then
            -- "OVErridE" across all 8 digits (AN7 down to AN0) during 5s override
            case anode_idx is
                when 7 => comA(7) <= '0'; Seg <= "11000000"; -- O
                when 6 => comA(6) <= '0'; Seg <= "11000001"; -- V
                when 5 => comA(5) <= '0'; Seg <= "10000110"; -- E
                when 4 => comA(4) <= '0'; Seg <= "10101111"; -- r
                when 3 => comA(3) <= '0'; Seg <= "10101111"; -- r
                when 2 => comA(2) <= '0'; Seg <= "11111011"; -- i
                when 1 => comA(1) <= '0'; Seg <= "10100001"; -- d
                when others => comA(0) <= '0'; Seg <= "10000110"; -- E
            end case;

        elsif status_state = "100" then
            -- "__SAVEd_" left-to-right across AN7..AN0 (2s confirmation after password change)
            case anode_idx is
                when 7 => comA(7) <= '0'; Seg <= "11111111"; -- _
                when 6 => comA(6) <= '0'; Seg <= "11111111"; -- _
                when 5 => comA(5) <= '0'; Seg <= "10010010"; -- S
                when 4 => comA(4) <= '0'; Seg <= "10001000"; -- A
                when 3 => comA(3) <= '0'; Seg <= "11000001"; -- V
                when 2 => comA(2) <= '0'; Seg <= "10000110"; -- E
                when 1 => comA(1) <= '0'; Seg <= "10100001"; -- d
                when others => comA(0) <= '0'; Seg <= "11111111"; -- _
            end case;

        else
            -- PIN Entry Mode:
            -- Left 4 digits (AN7..AN4): Entered PIN + DP dot pointer
            -- Right 4 digits (AN3..AN0): Blank normally; shows "CHNG" only when chg_mode = '1'
            if anode_idx >= 4 then
                comA(anode_idx) <= '0';

                case anode_idx is
                    when 7 =>
                        nibble     := bcd_digits(15 downto 12);
                        is_entered := digit_valid(3);
                        is_pointer := (cursor_pos = 0);
                    when 6 =>
                        nibble     := bcd_digits(11 downto 8);
                        is_entered := digit_valid(2);
                        is_pointer := (cursor_pos = 1);
                    when 5 =>
                        nibble     := bcd_digits(7 downto 4);
                        is_entered := digit_valid(1);
                        is_pointer := (cursor_pos = 2);
                    when others => -- anode_idx = 4
                        nibble     := bcd_digits(3 downto 0);
                        is_entered := digit_valid(0);
                        is_pointer := (cursor_pos = 3);
                end case;

                if is_entered = '1' then
                    case nibble is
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
                        when others => Seg <= "11111111";
                    end case;
                elsif is_pointer then
                    Seg <= "01111111"; -- DP pointer ON
                else
                    Seg <= "11111111"; -- Blank
                end if;
            elsif chg_mode = '1' then
                -- Right 4 digits (AN3..AN0): Show "CHNG" while Change-Password Mode is active
                case anode_idx is
                    when 3 => comA(3) <= '0'; Seg <= "11000110"; -- C
                    when 2 => comA(2) <= '0'; Seg <= "10001001"; -- H
                    when 1 => comA(1) <= '0'; Seg <= "10101011"; -- n
                    when others => comA(0) <= '0'; Seg <= "10010000"; -- G
                end case;
            end if;
        end if;
    end process;
end Behavioral;