# MCXA174 ROM API 基址 0x03005FE0 — 查核筆記

查核時間：2026-12-11（台北），針對已推上 GitHub 的移植
Sarshaw-tsao/am32-mcxa174-（commit a6104189）。

## 結論

0x03005FE0 不是猜的：它是 NXP 自己的晶片特性標頭寫明的 A174 ROM API tree 位址。
README 第 141 行「最高風險、須以 RM 確認」的說法可以降級——基址本身有 NXP 來源；
真正還沒確認的只剩 flash driver vtable 的函式順序。

## 證據（都在本地移植檔案裡）

- `Mcu/a174/Drivers/inc/MCXA174_features.h:861-866`：
  - `#define FSL_FEATURE_SYSCON_ROMAPI (1)`
  - `#define FSL_FEATURE_ROMAPI_BASE (0x03005FE0U)`，註解原文：`/* @brief ROMAPI tree address */`
  - `#define FSL_FEATURE_ROMAPI_IFR (0)`
- 該標頭檔頭（第 1–21 行）：NXP SDK 檔案，rev. 1.1、2025-11-17、build b260926，
  Copyright 2016–2026 NXP，SPDX BSD-3-Clause。不是手寫的推測值。
- `Mcu/a174/Inc/mcxa174_rom_api.h:313-317`：`ROM_API_BASE` 直接取
  `FSL_FEATURE_ROMAPI_BASE`，只有在該 define 不存在時才 fallback 到 A153 的 0x03003FE0；
  在 A174 上 fallback 分支不會走到。

## 公開網頁查核（2026-12-11）

- NXP MCUXpresso 公開文件仍寫 `ROM_API_BASE (0x03003fe0u)`——那是 MCXA153 的值，
  不是 A174 的，不要因此把它「改回去」。
- 以 `"MCXA174_features.h" ROMAPI_BASE` 與 MCXA174 reference manual 為關鍵字搜尋，
  公開網頁上找不到第二個獨立來源寫出 0x03005FE0。也就是說：基址的唯一來源
  就是這份 NXP SDK 標頭本身，尚未有 RM 章節或第二份 SDK 來源交叉確認。

## 還沒確認、仍需上板前核對的事

1. `flash_driver_interface_t` 的函式順序：移植沿用 A153 的順序（init、erase_sector、
   program_phrase、program_page、verify…、read、version），A174 沒有 `fsl_romapi.h`
   可以對照，須以 MCXA174 RM（MCXAP100M180F41RM）ROM API 章節確認。
2. 不影響 flash 路徑的一點：`bootloader_tree_t` 在 A174 版多了第三個欄位 `jump`
  （`mcxa174_rom_api.h:310`），但 `run_bootloader` / `flash_driver` 仍是第 1、2 個欄位，
   且程式裡沒有任何地方用到 `->jump`，所以即使第三欄位有誤也不會影響 erase/program。
   `FSL_FEATURE_ROMAPI_IFR (0)` 已把三個 `ifr_*` 函式指標從 struct 排除，與標頭一致。

## 建議的下一步（不需改程式）

- 把 README 第 141 行的風險描述改為：基址已由 NXP `MCXA174_features.h` rev 1.1
  確認，剩餘風險收斂為 flash vtable 順序待 RM 確認。
- 上板驗證時先讀 `ROMAPI_GetVersion()` / `FLASH_GetProperty` 回來的值是否合理，
  再做第一次 erase——若 version 或 flash size 明顯不對，先停手。

## 附註：2026-12-11 vtable 對照與 IFR 欄位修正

- 最新 SDK（mcux-sdk main）`drivers/mcxa_romapi/fsl_romapi.h` v2.0.0 已有
  MCXA 通用 ROMAPI 支援，`romapi_flashiap` 範例支援板清單列出 FRDM-MCXA174；
  README 第 141 行原稱「SDK 中沒有 A174 的 `fsl_romapi.h`」已過時，該說法只對
  當時 vendored 的舊版 SDK v2.0（2024-10-29）成立。
- 對照發現移植的 `flash_driver_interface_t` 有一處錯誤：因
  `FSL_FEATURE_ROMAPI_IFR` 為 0，移植用 `#if` 排除了三個 `ifr_verify_erase_*`
  欄位；但 SDK 標頭裡這三欄無條件存在。移植版的 `flash_read` / `version`
  因此比 SDK 佈局提前 3 個 word（12 bytes），`eeprom.c` 的 `read_flash_bin()`
  會誤調到 `ifr_verify_erase_phrase` 的位置。
- 修正：`Mcu/a174/Inc/mcxa174_rom_api.h` 的 IFR 三欄改為無條件存在，三個
  `IFR_VerifyErase*` inline 外的 `#if` 一併拿掉，開頭註解改寫為已對照
  SDK v2.0.0 的狀態。`bootloader_tree_t`（run_bootloader、flash_driver、jump）
  與 SDK 一致，不需改。基址結論不變：SDK 標頭 `ROM_API_BASE` 寫死為
  A153 的 0x03003fe0，A174 仍須用 `FSL_FEATURE_ROMAPI_BASE`（0x03005FE0）。
- 限定：這是 SDK 標頭對照，不是上板實測；仍未編譯、未上板。

## 附註：2026-12-12 以 MCXA174 Reference Manual 交叉確認

來源：NXP《MCX A173 and MCX A174 Reference Manual》
（MCXAP100M180F41RM，Rev. 2，2025-12-09）§20.2.8 ROM API，頁 698–700。
https://www.nxp.com/docs/en/reference-manual/MCXAP100M180F41RM.pdf

- 基址：RM 明文「The ROM API table is located at address (0x03005fe0u)」，
  並定義 `BOOTLOADER_TREE_LOCATION (0x3005fe0u)`。基址不再只有 SDK 標頭
  一個來源，RM 與 `FSL_FEATURE_ROMAPI_BASE` 一致。
- `bootloader_tree_t`：RM 順序為 `runBootloader`、`flashDriver`、
  `jump(uint32_t imageBase)`，與移植的 run_bootloader / flash_driver / jump
  順序一致。移植把 jump 型別寫成 `void (*jump)(void *arg)`，與 RM 的
  `uint32_t imageBase` 不同；程式未使用 `->jump`，且兩者皆為 32-bit 傳參，
  不影響 flash 路徑。2026-12-13 已改齊型別為 `void (*jump)(uint32_t imageBase)`。
- Flash driver 函式順序：RM Table 101 依序為 Flash_init、Flash_erase_sector、
  Flash_program_phrase、Flash_program_page、Flash_verify_program、
  Flash_verify_erase_phrase/page/sector、Flash_get_property、
  ifr_verify_erase_phrase/page/sector、flash_read——與修正後的
  `flash_driver_interface_t` 完全一致，含三個 ifr_* 欄位在 flash_read 之前。
  先前「vtable 順序待 RM 確認」的剩餘風險就此收尾。
- 未確認：RM Table 101 只列函式，未提移植 struct 末尾的 `version` 欄位；
  該欄位來自 SDK 標頭，RM 未證實也未否定。仍未編譯、未上板；第一次
  erase 前先讀 `ROMAPI_GetVersion()` / `FLASH_GetProperty` 核對回值，
  建議不變。
