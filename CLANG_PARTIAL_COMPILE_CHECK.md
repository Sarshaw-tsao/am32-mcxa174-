# AM32 MCXA174 — clang 部分編譯檢查（2026-12-13）

結論：用本機既有 clang（未安裝任何工具）對 a174 移植原始檔做 ARM 交叉編譯，
flash 路徑核心檔通過；完整建置仍未驗證（缺上游 bootloader/main.c 與 arm-none-eabi-gcc）。

## 環境與指令要點
- clang 23.1.8（Ubuntu），`--target=arm-none-eabi -mcpu=cortex-m33 -mthumb -ffreestanding -nostdlib`
- `-Wall -Wextra -Wno-nonnull`，include 路徑與 defines 依 a174makefile.mk
  （-DMCXA174 -DCPU_MCXA174VLH -DMCU_FLASH_START=0x0 -DEEPROM_MAX_SIZE=0x180 -DFLASH_SECTOR_SIZE=0x2000）
- eeprom.c 需要 <string.h>，本機無 ARM libc，改用僅含 memcpy/memset/memmove/memcmp/strlen
  宣告的 stub header（/tmp/a174check/stub/string.h）——只驗證語法/型別，不驗證 libc 實作。

## 結果
| 檔案 | 結果 |
|---|---|
| Mcu/a174/Src/eeprom.c（含新 jump 型別的 mcxa174_rom_api.h） | ✅ 編譯通過，-Wall -Wextra 無警告，產出 ARM object（1668 bytes） |
| Mcu/a174/Drivers/src/system_MCXA174.c | ✅ 編譯通過，產出 ARM object（1272 bytes） |
| Mcu/a174/Startup/startup_mcxa174.c | ❌ clang 拒絕：ResetISR 為 naked 函式內含 C 陳述句（line 575） |
| Mcu/a174/Drivers/src/semihost_hardfault.c | ❌ clang 不支援 `.syntax divided`（line 94，GCC 組語語法） |

## 延伸檢查（2026-12-13 09:14 Asia/Taipei，同環境）
對兩個 clang 拒絕的檔案做「僅複本」調整後重編（原始檔未動）：
- startup 複本僅移除 ResetISR 的 `naked` 屬性（保留 section 屬性）→ 編譯通過，
  -Wall -Wextra 無警告，ARM object 19016 bytes；`g_pfnVectors` 大小 0x228 = 552 bytes
  = 138 entries，與移植宣稱一致。未定義符號僅 `main` 與 linker script 符號
  （`__data_section_table`、`__data_section_table_end`、`__bss_section_table_end`、
  `_vStackBase`、`_vStackTop`），屬預期。
- semihost_hardfault 複本僅移除 `.syntax divided` → 編譯通過，無警告，object 1020 bytes，
  無未定義符號。
- eeprom.o 未定義符號僅 `s_flashDriver`（定義在 blutil.h，由上游 main.c include，
  見 upstream patch 說明），屬預期。
- ResetISR 的 BSS 表走法假設 data 表與 bss 表在 linker script 中連續：
  MCXA_FLASH.ld 與 MCXA_FLASH_blu.ld 兩份都在 `__data_section_table_end` 後
  緊接 `__bss_section_table`（第 67–68 行），假設成立。

結論更新：a174 本地四個 C 原始檔在 clang 下全數通過語法/型別檢查
（其中兩個需複本調整 GCC 專屬寫法）；剩餘未驗證收斂為上游 main.c 套 patch 的
完整編譯、arm-gcc 連結與上板。

## 判讀（未確認事項明載）
- 兩個失敗都是 clang 與 GCC 的相容性差異，不是已證實的移植 bug：
  ResetISR 的 naked+C 寫法原樣承襲 a153 startup（README 明載），GCC 文件說
  naked 內只有 basic asm 才保證安全、混 C「可能看似能動但不保證可靠」——
  上游 a153 以 arm-gcc 建置行之有年，但此寫法在 GCC 下屬未保證行為，
  完整建置時應留意最佳化等級下的產出。來源：
  https://www.typeerror.org/docs/gcc~9/arm-function-attributes
- 仍未驗證：上游 main.c 套 patch 後的完整編譯、連結（linker script）、上板。
  第一次 erase 前讀 ROMAPI_GetVersion()/FLASH_GetProperty 的建議不變。
