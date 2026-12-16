# AM32 Bootloader — NXP MCXA174 移植（APBNH6）

AM32 bootloader 移植到 NXP MCXA174，目標板 APBNH6，接腳沿用 MCXA153 版本。

**預定上傳目標：[Sarshaw-tsao/am32-mcxa174-](https://github.com/Sarshaw-tsao/am32-mcxa174-)**
（本移植僅在本地完成，尚未推送；上傳由上層處理。）

> ⚠️ **尚未編譯、尚未上硬體驗證。** 本機沒有 `arm-none-eabi-gcc`（依任務要求不安裝），
> 因此沒有執行任何編譯；以下所有內容皆為靜態對照與檢查結果，不是實測結論。

## 上游基礎

| 來源 | 版本 |
|---|---|
| 上游 bootloader | `am32-firmware/AM32-bootloader`，master，commit `d6c3b43f`（2026-12-07，"version 20"，`BOOTLOADER_VERSION 20`） |
| MCXA174 標頭（SDK） | `nxp-mcuxpresso/mcux-devices-mcx` @ `82f9b7f`（SDK v2.0，2024-10-29） |
| 參考 | NXP-Robotics fork `robotics-am32-bootloader` @ `0a10228b`（僅有 a153，無 a174） |

上游與 NXP-Robotics fork 皆**無任何 MCXA174 支援**（`MCXA174` / `A174` 搜尋 0 筆）；本移植是新增的目標。

## 目錄結構

```
Mcu/a174/                          ← 新目標樹（對應上游 Mcu/a153/）
  CMSIS/                           core_cm33.h, cmsis_compiler.h, cmsis_gcc.h,
                                   cmsis_version.h, mpu_armv8.h, tz_context.h
  Drivers/inc/MCXA174.h            SDK v2.0 拆分式標頭入口（僅 92 行）
  Drivers/inc/MCXA174_COMMON.h     IRQ 編號、暫存器基址（138 向量）
  Drivers/inc/MCXA174_features.h   FSL_FEATURE_*（ROM API 基址、IFR=0）
  Drivers/inc/fsl_device_registers.h
  Drivers/inc/system_MCXA174.h     SDK SystemInit 宣告
  Drivers/inc/MCXA/periph3/        39 個 PERI_*.h（GPIO/PORT/MRCC/SCG/…）
  Drivers/src/system_MCXA174.c     SDK SystemInit（FPU 開啟、ECC 初始化）
  Drivers/src/semihost_hardfault.c
  Inc/main.h  Inc/mcxa174_common.h  Inc/mcxa174_rom_api.h  Inc/eeprom.h
  Inc/blutil.h                     時脈 / GPIO / timer / MBC 初始化
  Src/eeprom.c
  Startup/startup_mcxa174.c        138 向量啟動檔
  MCXA_FLASH.ld  MCXA_FLASH_blu.ld  openocd.cfg（未驗證，見下）
a174makefile.mk                    目標 makefile（-mcpu=cortex-m33）
upstream-main-c-and-makefile.patch 需對上游共用檔案打的 patch（Makefile + bootloader/main.c）
```

共 64 個檔案，約 2.1 MB。

## 從 a153 複製 vs 為 A174 修改

| 檔案 | 處理 | 說明 |
|---|---|---|
| `CMSIS/*.h`（6 個） | 原樣複製 | 通用 CMSIS，與 MCU 無關 |
| `Inc/eeprom.h`、`Src/eeprom.c` | 原樣複製 | EEPROM 模擬邏輯不依賴 MCU 型號 |
| `Drivers/src/semihost_hardfault.c` | 原樣複製 | 通用 |
| `Inc/main.h` | 僅改名 | `MCXA153` → `MCXA174`、include 改名 |
| `Inc/mcxa174_common.h` | 僅改名 | guard 與 include 改名 |
| `Inc/mcxa174_rom_api.h` | 改名＋註解 | guard 改名；fallback ROM API 基址註解改為 0x03005FE0；其餘程式碼不動——它本來就用 `FSL_FEATURE_ROMAPI_BASE`（A174 已定義）與 `ROMAPI_IFR==0` 條件編譯自動適應 |
| `Drivers/inc/MCXA153.h`（1.48 MB 單檔） | **整組替換** | A174 沒有單檔標頭，改用 SDK v2.0 拆分式：`MCXA174.h` + `MCXA174_COMMON.h` + `MCXA174_features.h` + 39 個 `MCXA/periph3/PERI_*.h`；makefile 需加 `-I…/Drivers/inc/MCXA/periph3` |
| `Drivers/inc/src/system_MCXA153.*` | **替換** | 改用 A174 版 `system_MCXA174.h/.c`（FPU 開啟、ECC 初始化） |
| `Inc/blutil.h` | **實質修改** | 見下 |
| `Startup/startup_mcxa153.c` | **重新產生** | 向量表 91 → 138 項（16 core + 122 device）；ResetISR、data/bss 初始化原樣保留 |
| `MCXA_FLASH.ld` / `MCXA_FLASH_blu.ld` | 修改 | SRAM 0x6000→0xC000、SRAMX1 0x1000→0x2000；其餘不動 |
| `a153makefile.mk` → `a174makefile.mk` | **重寫** | `-mcpu=cortex-m33`（去掉 `+nodsp`，A174 有 DSP/FPU）；`-DCPU_MCXA174VLH`；periph3 include 路徑；`BOOTLOADER_PINS_A174 = PB2 PC6` |
| `openocd.cfg` | 改寫（未驗證） | a153 的設定檔本身就是錯的（引用 `target/at32f421xx.cfg`）；A174 版改用 CMSIS-DAP + `target/mcx_a174.cfg` 作為起點，**尚未確認該 target 檔存在** |
| 上游 `Makefile`、`bootloader/main.c` | patch（2 行） | 見 `upstream-main-c-and-makefile.patch`：`MCU_BUILDS` 加入 `A174`；`FIRMWARE_RELATIVE_START` 條件加入 `defined(MCXA174)` |

### `blutil.h` 的實質修改

- **時脈**：FIRC 192 MHz → **180 MHz**（A174 的 `FREQ_SEL(7)` = 180 MHz，選項只有 45/60/90/180）；AHB ÷2 → CPU **90 MHz**，FMU `RWSC(2)` 在 90 MHz 仍正確（升到 180 MHz 需 `RWSC(4)`）。
- **Timer**：`bl_timer_init` 原用不存在於 A174 的 `SYSTICK_CLKDIV` 巨集，改用 `MRCC_CTIMER2_CLKDIV_*`，並明確設定 `SYSCON.FROLFDIV` ÷1（A174 的 CTIMER2 時脈來源是 `FRO_LF_DIV` = FRO12M/(FROLFDIV+1)，而非 A153 的 `FRO_12M`）。
- **GPIO 時脈／重置**：MRCC 位元搬家——A153 的 PORT0/1/2 在 CC0/RST0 bits 29–31、PORT3 在 CC1/RST1 bit 0、GPIO0–3 在 CC1/RST1 bits 5–8；A174 改為 PORT0–4 全在 **CC1/RST1 bits 12–16**、GPIO0–4 在新增的 **CC2/RST2 bits 4–8**。`bl_gpio_init` 已按新位置重寫，並加入 `GPIOE = PORT4`。
- **MBC**：`MBC0` 在 A174 是 `TRDC_Type`，但 `MBC_INDEX[0].MBC_MEMN_GLBAC[0]` 與 `MBC_DOM0_MEM0_BLK_CFG_W[4]` 欄位名稱與 a153 用法相同，程式碼不動；迴圈上限改為完整 MEM0 陣列長度 4（覆蓋 256 KB flash）。

## 接腳對照（假設與 a153 相同）

未提供 APBNH6 原理圖，因此接腳**假設與 a153 版完全相同**，僅經封裝存在性核對：

| a153（AM32 命名） | NXP 命名 | MCXA174 | 說明 |
|---|---|---|---|
| PB2 | P1_2（PORT1 pin 2） | ✅ 所有四種封裝皆有 | bootloader 通訊（bit-banged 19200 baud 單線序列） |
| PC6 | P2_6（PORT2 pin 6） | ✅ VLL / VLH / VLF；❌ **VFM（32-pin）無此腳** | 同上 |

- 假設封裝為 **VLH（64-pin）**，與 a153 版相同；若實為 VFM，只有 PB2 建置有效。
- 通訊**不是 LPUART**，是 bootloader 單線 bit-banged 序列（19200 baud），接在 input pin 上。

## Flash / EEPROM / App 起始位址

| 項目 | 值 | 來源／備註 |
|---|---|---|
| Bootloader flash | 0x0000，長度 0x4000 − 32（16 KB − 32 B） | 與 a153 相同；devinfo 在 0x3FE0（32 B） |
| Application 起始 | **0x4000** | `FIRMWARE_RELATIVE_START = 0x4000`（`main.c` 條件加入 `MCXA174`） |
| EEPROM 模擬區 | 起始 **0xE000**，大小 **0x180（384 B）**，sector 8 KB | `BOARD_FLASH_SIZE = 64`、`FLASH_SIZE_CODE 0x15`、`EEPROM_MAX_SIZE = 0x180` 在 A174 仍成立 |
| Flash 總量 | 標稱 256 KB，可用 253,952 B（0x3E000） | A153 為 128 KB；sector 8 KB / page 128 B / phrase 16 B 相同 |
| SRAM | **48 KB**（0x20000000，長度 0xC000）＋ SRAMX0 8 KB ＋ SRAMX1 8 KB | A153 為 24 KB + 8 KB + 4 KB；`_estack = 0x20001000` 原樣保留（僅 linker script 用，C 程式未用；實際 stack 由 `.stack` 區段決定） |
| Bootloader（BLU 版） | flash 0x4000，長度 0x8000 − 32；EEPROM 0x20000 − 0x2000 | `MCXA_FLASH_blu.ld`，與 a153 的 blu 版差異僅此 2 行 |
| ROM API 基址 | **0x03005FE0**（`FSL_FEATURE_ROMAPI_BASE` 已定義） | A153 為 0x03003FE0（無此 define，走 fallback）；A174 的 `FSL_FEATURE_ROMAPI_IFR` 為 0，IFR 函式指標已條件編譯排除 |

## MCXA174 vs MCXA153 主要差異（已核對來源）

- 核心皆 Cortex-M33；A174 另有單精度 FPU、DSP、MPU。
- 最高時脈 96 MHz → **180 MHz**；FIRC 192 MHz → **180 MHz**。
- Flash 128 KB → **256 KB**；SRAM 32 KB → **64 KB**；BootROM 16 KB → 24 KB。
- 中斷向量 96 → **138**；新增 GPIO4/PORT4、LPUART3、ADC1、LPI2C1、CAN0、SmartDMA、eDMA 8ch（原 4ch）、EQDC×2；**移除 USB0、I3C0**。
- MRCC 時脈／重置位元搬家（見 `blutil.h` 一節）；**A174 無 MRCC SYSTICK divider**（offset 0x14C 是 FLEXCAN0_CLKDIV）。
- SCG：`SCS=3`（FIRC）編碼相同；`FREQ_SEL(7)` 在 A174 代表 180 MHz。
- SPC 電壓：A153 為 1.1 V normal / 1.15 V OD；A174 的 `0b11` = 1.2 V OD，`0b10` 經 RM Rev.2（§25.7.11）確認為 Reserved（1.1 V 的 `0b10` 只在 HP_CFG）。2026-12-16 已改 `VDD_LVL(3)`＝1.2 V OD、SRAM `VSM(3)`＝1.2 V，對齊 NXP FRDM-MCXA174 SDK `clock_config.c`（12/45/60/90/180 MHz 全設定皆 1.2 V OD）；1.0 V 在 90 MHz 是否足夠未證明。未編譯、未上板。
- 封裝：A153 有 VLH 64LQFP（52 GPIO）/ VFT / VFM / VLF；A174 有 VLL 100LQFP（86 GPIO，新增）/ VLH 64LQFP（55）/ VLF 48LQFP（41）/ VFM 32HPQFN（29），**無 VFT**；CPU define 為 `CPU_MCXA174VFM/VLF/VLH/VLL`。
- SDK `SystemInit` 另有 FPU 開啟與 ECC 初始化，但省略 MBC/GLIKEY flash-RWX workaround 與 VTOR 設定——AM32 自己的 startup + `blutil.h` 會設 VTOR，MBC 部分仍待 RM 確認。
- **注意**：NXP SDK 的 `startup_MCXA174.c` 向量表本身只有 **137 項**（缺最後一項 `Reserved137`，向量 137），與 `NUMBER_OF_INT_VECTORS`（138）不符；本移植的 `startup_mcxa174.c` 已補上 `Reserved137_IRQHandler`，使表格完整（138 項）。這是刻意偏離 SDK 的修正。

## 建置步驟（尚未執行）

```sh
# 1. 取上游乾淨複本（master @ d6c3b43f）
git clone https://github.com/am32-firmware/AM32-bootloader.git
cd AM32-bootloader

# 2. 放入本移植的檔案
cp -r <本目錄>/Mcu/a174 Mcu/
cp <本目錄>/a174makefile.mk .
git apply <本目錄>/upstream-main-c-and-makefile.patch

# 3. 建置（需要 arm-none-eabi-gcc；本機沒有，未執行）
make A174_PB2     # PB2 通訊版本
make A174_PC6     # PC6 通訊版本（僅 VLH/VLF/VLL 封裝）
```

產物為 `Mcu/a174` 目標的 bootloader `.hex`（與 a153 建置流程相同）。

## 靜態驗證結果（已執行，非編譯）

全部 29 項檢查通過（腳本 `/tmp/verify_port.py`）：

- startup 向量表 138 項；forward 宣告、DriverIRQHandler alias、weak 定義各 122 個；無 I3C0/USB0 殘留；A174 專屬 IRQ（GPIO4、CAN0、SmartDMA、LPUART3、DMA_CH7）齊全。
- 改寫檔案無殘留 `MCXA153`/`A153` 功能性引用。
- `upstream-main-c-and-makefile.patch` 對乾淨上游 `git apply --check` 通過且實際套用成功；套用後 Makefile 含 `A174`、main.c 含 `MCXA174` 條件。
- `blutil.h` 用到的 141 個識別字全部可在 vendored 標頭中找到（無缺失巨集）。
- linker script 位址：bootloader 0x4000−32、EEPROM 0xE000、SRAM 0xC000、SRAMX1 0x2000、blu 版 app 0x4000。
- `arm-none-eabi-gcc` **不存在**（`which` 回傳 1）——**未執行編譯**。

## 尚未驗證／開放問題（需使用者、datasheet/RM 或原理圖確認）

1. **A174 ROM API tree 佈局＋0x03005FE0 基址**——基址已由 NXP `MCXA174_features.h` rev 1.1（`FSL_FEATURE_ROMAPI_BASE`，註解「ROMAPI tree address」）確認，詳見 `ROMAPI_BASE_CHECK.md`；`flash_driver_interface_t` 順序已對照最新 SDK（mcux-sdk main）`drivers/mcxa_romapi/fsl_romapi.h` v2.0.0，包括無條件存在的三個 `ifr_verify_erase_*` 欄位（2026-12-11，詳見 `ROMAPI_BASE_CHECK.md` 附註）。但該標頭 `ROM_API_BASE` 寫死為 A153 的 0x03003fe0，A174 仍須以 `FSL_FEATURE_ROMAPI_BASE`（0x03005FE0）覆蓋。2026-12-12 再以 MCXA174 Reference Manual（MCXAP100M180F41RM Rev.2 §20.2.8）交叉確認：基址 0x03005fe0 與 flash driver 函式順序（含三個 `ifr_*` 在 `flash_read` 之前）都與移植一致，文件層級風險收尾；`jump` 型別已改齊 RM 的 `uint32_t imageBase`。RM 未提 struct 末尾 `version` 欄位（來自 SDK 標頭，未證實也未否定）。仍未編譯、未上板；上板前先讀 `ROMAPI_GetVersion()` / `FLASH_GetProperty`，回值合理再做第一次 erase。
2. **封裝**：假設 VLH（決定 `CPU_MCXA174VLH` 與 PC6 建置是否有效；VFM 無 PC6）。
3. MBC/GLIKEY flash-RWX workaround 在 A174 是否需要；MEM0 block 迴圈是否覆蓋 256 KB flash。
4. `SYSCON.FROLFDIV` reset 值（假設 ÷1 → CTIMER2 來源 12 MHz）。
5. ~~SPC `VDD_LVL` 0b10 在 A174 的意義~~——已解決（2026-12-16）：RM Rev.2 明寫 Reserved，已改 0b11＝1.2 V OD（SRAM VSM 同步改 0b11），對齊 FRDM-MCXA174 SDK 範例；1.0 V 在 90 MHz 是否足夠未證明，功耗略高。未編譯、未上板。
6. 升頻時的 flash wait state：90 MHz 用 `RWSC(2)` 正確；180 MHz 需 `RWSC(4)`。
7. `_estack = 0x20001000` 的原意；256 KB 零件用 `FLASH_SIZE_CODE 0x15` 是否正確；ECC 初始化範圍（8 KB）對 48 KB SRAM 是否足夠。
8. `MCXA174.svd` 未找到（repo 搜尋無）；`openocd.cfg` 的 `target/mcx_a174.cfg` 未確認存在。
9. 板上 PB2 / PC6 實際走線（未提供 APBNH6 原理圖）。
10. **未編譯、未上電**：需在有 ARM toolchain 的機器上 `make A174_PB2` / `make A174_PC6` 並上板驗證。
