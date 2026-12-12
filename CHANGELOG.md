
# Changelog

All notable changes to the **ASIC Digital Door Lock (`CPEN6265010`)** for the Digilent Nexys-A7-100T (`xc7a100tcsg324-1`) are documented in this file.

The format follows [Semantic Versioning](https://semver.org/):

- `v0.1.0` – `v0.3.0`: Historical hardware-verified milestones prior to GitHub initialization.
- `v0.4.0`: Baseline hardware-verified GitHub pre-release.
- `v0.5.0`: Untested UI/control polish update (pending lab synthesis & hardware check).
- `v1.0.0` *(Upcoming)*: Final hardware-verified build + simulation testbench (`tb_digital_door_lock.vhd`).

---

## [v0.5.0] - 2026-12-10 *(Pre-Release — Untested on Hardware)*

### Changed

- **Control & Keymap Rebrand:**
  - `A` (**ACK**): Submit 4-digit PIN or confirm saving a new PIN.
  - `B` (**Blank**): Delete/clear current PIN entry (`0000`) and dismiss `__SALAH_`.
  - `C` (**Change**): Toggle Change-Password mode.
  - `BTND` (**Default**): Master hardware reset restoring default PIN `2580` and relocking the door (with 2-FF synchronizer).
  - `BTNR` (**Override**): Dedicated physical pushbutton for Inside Manual Override (`OVErridE` for 5 seconds, with 2-FF rising-edge detector).
- **7-Segment Change-Mode Label:** Replaced `"nEUU"` with `"CHNG"` on `AN3..AN0` when Change-Password mode is active.
- **RGB Pin Assignment (`door_lock.xdc`):** Updated `LD16` Red (`N15`) and Green (`M16`) package pins.

### Status

- **Untested:** Code generated at the end of the Dec 10 lab session; not yet synthesized, flashed, or verified on the Nexys-A7 board.

---

## [v0.4.0] - 2026-12-10 *(Hardware Verified)*

### Added

- **Dual Audio Feedback (`audio_feedback.vhd`):** Simultaneous 1200 Hz chime / 300 Hz error buzz output on `Pmod JC[1]` (`K1`) passive buzzer and onboard `AUD_PWM`/`AUD_SD`.
- **Tri-Color RGB LED (`LD16`):** Red = `SALAH`, Green = `BENAR` / `SAVEd`, Blue = `OVERRIDE`.
- **Password Save Confirmation:** Expanded `status_state` to 3 bits (`"100"`) to display `"__SAVEd_"` for 2 seconds with Green RGB and chime without unlocking the door.
- **Change-Mode Indicator:** Displayed `"nEUU"` on `AN3..AN0` while `chg_mode = '1'`.

---

## [v0.3.0] - 2026-12-10 *(Hardware Verified)*

### Added

- **Full Keypad Door Lock Integration:** Connected `pmod_kypd_scanner` to `door_lock_controller`, `seven_seg_display`, and `audio_feedback`.
- **Left-to-Right Entry & Cursor:** Added `digit_valid` mask and `cursor_pos` pointer on `AN7..AN4` with decimal-point (`DP`) cursor on active empty slots (eliminating leading `0000`).
- **Status Display & Auto-Lock:** Added `"__bEnAr_"` / `"__SALAH_"` messages and 5-second auto-lock countdown (`LED[2]`).
- **Anode Pinout Fix (`door_lock.xdc`):** Corrected `comA[7:0]` mapping (`U13` = `AN7` far left down to `J17` = `AN0` far right) to match the Nexys-A7 schematic.

---

## [v0.2.0] - 2026-12-03 *(Hardware Verified)*

### Added

- **Standalone Keypad Driver (`pmod_kypd_scanner.vhd`):** 4-column active-low scanner (`1 ms` per column, `20 ms` debounce, 2-FF row synchronizers, 1-clock `key_pulse`).
- **Hardware Test Wrapper (`kypd_test_top.vhd` & `kypd_test.xdc`):** Verified 1:1 pin mapping on `Pmod JA` (`JA[4:1]` columns, `JA[10:7]` rows).

---

## [v0.1.0] - 2026-11-26 *(Superseded Prototype)*

### Added

- Initial structural door lock prototype using onboard slide switches (`SW[15:0]`) and pushbuttons (`BTNC`/`BTNU`/`BTNL`/`BTNR`/`BTND`)[cite: 5, 6].
