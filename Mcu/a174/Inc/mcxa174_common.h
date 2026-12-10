/*
 * AM32 bootloader — MCXA174 port.
 * Ported from Mcu/a153/Inc/mcxa153_common.h (upstream d6c3b43f).
 * Only the file/guard names were renamed; modifyReg32/16/8 are generic.
 * UNVERIFIED: not compiled, not run on hardware.
 */
/*
 * mcxa174_common.h
 *
 *  Created on: 13 Nov 2024
 *      Author: nxg09992
 */

#ifndef MCU_A174_INC_MCXA174_COMMON_H_
#define MCU_A174_INC_MCXA174_COMMON_H_

#include "main.h"

static inline void modifyReg32(volatile uint32_t *regAddr, uint32_t clearbits, uint32_t setbits)
{
	uint32_t reg = *regAddr;
	reg &= ~clearbits;
	reg |= setbits;
	*regAddr = reg;
}

static inline void modifyReg16(volatile uint16_t *regAddr, uint16_t clearbits, uint16_t setbits)
{
	uint16_t reg = *regAddr;
	reg &= ~clearbits;
	reg |= setbits;
	*regAddr = reg;
}

static inline void modifyReg8(volatile uint8_t *regAddr, uint8_t clearbits, uint8_t setbits)
{
	uint8_t reg = *regAddr;
	reg &= ~clearbits;
	reg |= setbits;
	*regAddr = reg;
}

#endif /* MCU_A174_INC_MCXA174_COMMON_H_ */
