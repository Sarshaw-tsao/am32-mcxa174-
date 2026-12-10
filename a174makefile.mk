# AM32 bootloader — MCXA174 target (APBNH6).
# Ported from a153makefile.mk (upstream d6c3b43f). See README.md for the
# MCXA174 vs MCXA153 differences and the open questions.
# Intended destination: Sarshaw-tsao/am32-mcxa174-
MCU := A174
PART := MCXA174

MCU_LC := $(call lc,$(MCU))

HAL_FOLDER_$(MCU) := $(HAL_FOLDER)/$(MCU_LC)

# MCXA174 has DSP + single-precision FPU, so plain cortex-m33 (no +nodsp).
# No -mfloat-abi flag is set: the bootloader stays soft-float and the FPU
# is left unused, exactly like the a153 build.
MCU_$(MCU) := -mcpu=cortex-m33 -mthumb
$(MCU)_LDSCRIPT := Mcu/a174/MCXA_FLASH.ld
$(MCU)_LDSCRIPT_BLU := Mcu/a174/MCXA_FLASH_blu.ld

SRC_BASE_DIR_$(MCU) := \
	$(HAL_FOLDER_$(MCU))/Startup \
	$(HAL_FOLDER_$(MCU))/Drivers/src

CFLAGS_$(MCU) := \
	-I$(HAL_FOLDER_$(MCU))/Inc \
	-I$(HAL_FOLDER_$(MCU))/Drivers/inc \
	-I$(HAL_FOLDER_$(MCU))/Drivers/inc/MCXA/periph3 \
	-I$(HAL_FOLDER_$(MCU))/CMSIS

CFLAGS_$(MCU) += \
	 -D$(PART) \
	 -DCPU_MCXA174VLH \
	 -DMCU_FLASH_START=0x0 \
	 -DEEPROM_MAX_SIZE=0x180 \
	 -DFLASH_SECTOR_SIZE=0x2000 \
	 -Wno-nonnull

SRC_$(MCU)_BL := $(foreach dir,$(SRC_BASE_DIR_$(MCU)),$(wildcard $(dir)/*.[cs])) \
	$(wildcard $(HAL_FOLDER_$(MCU))/Src/*.c)

# Bootloader comms pins, same as MCXA153: bit-banged 19200 baud serial on
# one GPIO. PB2 = NXP P1_2, PC6 = NXP P2_6.
# WARNING: PC6 (P2_6) does NOT exist on the 32-pin VFM package. If the
# hardware is VFM, only the PB2 build is valid; the VLH package (assumed
# here, matching the a153 port) has both pins. See README.md.
BOOTLOADER_PINS_$(MCU) = PB2 PC6
