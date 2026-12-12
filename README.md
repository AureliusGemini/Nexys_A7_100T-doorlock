# ASIC Digital Door Lock (`CPEN6265010`) — Digilent Nexys-A7-100T

Modular VHDL implementation of a keypad-controlled **ASIC Digital Door Lock** targeting the **Digilent Nexys-A7-100T** (`xc7a100tcsg324-1`) in Vivado 2025.2.

> **Branch & Release Status:**
> - **`dev` (Current / `v0.5.0`):** Latest UI & control rebrand (`ACK`/`Blank`/`CHNG`, `BTND` reset, `BTNR` manual override) — *pending final lab verification*.
> - **`main` (`v0.4.0`):** Hardware-verified baseline with pre-compiled `.bit` bitstream available under [Releases](../../releases).
> - Full version history is tracked in [`CHANGELOG.md`](./CHANGELOG.md).

---

## Hardware Controls & I/O Mapping

| Control / Peripheral | Nexys-A7 Pin / Resource | Function |
| :--- | :--- | :--- |
| **`0` – `9` (PmodKYPD)** | `JA[4:1]` (Cols), `JA[10:7]` (Rows) | Enter 4-digit BCD PIN left-to-right on `AN7..AN4` with decimal-point (`DP`) cursor |
| **`A` (ACK)** | PmodKYPD Row 1, Col 4 | Submit 4-digit PIN (or save new PIN when `CHNG` mode is active) |
| **`B` (Blank)** | PmodKYPD Row 2, Col 4 | Clear current PIN entry (`0000`) and dismiss `__SALAH_` |
| **`C` (Change)** | PmodKYPD Row 3, Col 4 | Toggle Change-Password mode (`CHNG` displayed on `AN3..AN0`, `LD3` ON) |
| **`E` (Relock / Cancel)** | PmodKYPD Row 4, Col 3 | Immediately relock the door or cancel Change-Password mode |
| **`BTND` (Default)** | Pushbutton `P18` | Master reset: restores default PIN **`2580`** and relocks the door |
| **`BTNR` (Override)** | Pushbutton `M17` | Inside manual override: unlocks door for 5 s (`OVErridE` + Blue RGB) |
| **`LD0` – `LD3`** | `H17`, `K15`, `J13`, `N14` | `LD0` = OK (`bEnAr`/`SAVEd`), `LD1` = NOK (`SALAH`), `LD2` = OPEN (5 s auto-lock), `LD3` = `CHNG` |
| **`LD16` (RGB LED)** | `N15` (R), `M16` (G), `R12` (B) | Red = `SALAH`, Green = `BENAR` / `SAVEd`, Blue = `OVERRIDE` |
| **Audio Output** | `JC[1]` (`K1`) & `AUD_PWM`/`AUD_SD` (`A11`/`D12`) | `1200 Hz` confirmation chime (`0.5 s`) / `300 Hz` error buzz (`0.5 s`) |

---

## Repository & Module Structure

```text
doorlock.srcs/
├── constrs_1/new/
│   └── door_lock.xdc               # Active Nexys-A7-100T pin & clock constraints
└── sources_1/new/
    ├── digital_door_lock_top.vhd   # Top-level structural entity (set as Top in Vivado)
    ├── pmod_kypd_scanner.vhd       # 4x4 active-low keypad scanner (1 ms/col, 20 ms debounce)
    ├── door_lock_controller.vhd    # Main FSM, password register (2580), 5s auto-lock & 2s SAVEd timers
    ├── seven_seg_display.vhd       # 8-digit multiplexed 7-segment driver & status text renderer
    └── audio_feedback.vhd          # Dual PWM chime/buzz generator (Pmod JC[1] + onboard audio)
