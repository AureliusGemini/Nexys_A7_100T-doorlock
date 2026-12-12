library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity digital_door_lock_top is
    Port (
        Clk       : in  STD_LOGIC;
        BTND      : in  STD_LOGIC; -- Default reset (restores 2580 & locks door)
        BTNR      : in  STD_LOGIC; -- Inside manual override
        JA        : inout STD_LOGIC_VECTOR(10 downto 1);
        JC_BUZZER : out STD_LOGIC;
        LED       : out STD_LOGIC_VECTOR(3 downto 0);
        RGB_R     : out STD_LOGIC;
        RGB_G     : out STD_LOGIC;
        RGB_B     : out STD_LOGIC;
        Seg       : out STD_LOGIC_VECTOR(7 downto 0);
        comA      : out STD_LOGIC_VECTOR(7 downto 0);
        AUD_PWM   : out STD_LOGIC;
        AUD_SD    : out STD_LOGIC
    );
end digital_door_lock_top;

architecture Structural of digital_door_lock_top is
    signal key_val      : STD_LOGIC_VECTOR(3 downto 0);
    signal key_pressed  : STD_LOGIC;
    signal key_pulse    : STD_LOGIC;
    signal entered_bcd  : STD_LOGIC_VECTOR(15 downto 0);
    signal digit_valid  : STD_LOGIC_VECTOR(3 downto 0);
    signal cursor_pos   : integer range 0 to 4;
    signal chg_mode_sig : STD_LOGIC;
    signal status_state : STD_LOGIC_VECTOR(2 downto 0);
    signal tone_trig    : STD_LOGIC;
    signal tone_good    : STD_LOGIC;
begin
    LED(3) <= chg_mode_sig;

    -- Tri-Color RGB Status Mapping (LD16)
    RGB_G <= '1' when (status_state = "001" or status_state = "100") else '0'; -- Green = BENAR / SAVEd
    RGB_R <= '1' when status_state = "010" else '0';                           -- Red   = SALAH
    RGB_B <= '1' when status_state = "011" else '0';                           -- Blue  = OVERRIDE

    u_kypd : entity work.pmod_kypd_scanner
        port map (
            clk         => Clk,
            col_pins    => JA(4 downto 1),
            row_pins    => JA(10 downto 7),
            key_value   => key_val,
            key_pressed => key_pressed,
            key_pulse   => key_pulse
        );

    u_ctrl : entity work.door_lock_controller
        port map (
            clk           => Clk,
            reset_default => BTND,
            override_btn  => BTNR,
            key_value     => key_val,
            key_pulse     => key_pulse,
            entered_bcd   => entered_bcd,
            digit_valid   => digit_valid,
            cursor_pos    => cursor_pos,
            led_ok        => LED(0),
            led_nok       => LED(1),
            led_open      => LED(2),
            led_chg_mode  => chg_mode_sig,
            status_state  => status_state,
            tone_trigger  => tone_trig,
            tone_is_good  => tone_good
        );

    u_disp : entity work.seven_seg_display
        port map (
            clk          => Clk,
            bcd_digits   => entered_bcd,
            digit_valid  => digit_valid,
            cursor_pos   => cursor_pos,
            chg_mode     => chg_mode_sig,
            status_state => status_state,
            comA         => comA,
            Seg          => Seg
        );

    u_audio : entity work.audio_feedback
        port map (
            clk        => Clk,
            trigger    => tone_trig,
            is_good    => tone_good,
            buzzer_out => JC_BUZZER,
            aud_pwm    => AUD_PWM,
            aud_sd     => AUD_SD
        );
end Structural;