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
