#ifndef TANUX_POWER_H
#define TANUX_POWER_H

#include "layout.h"

#include <stdint.h>

/*
 * Single kernel shutdown path for reboot, power-off, Ctrl+Alt+Del,
 * kernel-shell commands, and ABI v0 sys_reboot / sys_poweroff.
 * Persistence hooks run before reset or power-off; save.c registers the
 * floppy save here. See x86/docs/POWER.md.
 */

#define BOOT_POWER_MAGIC    0x31525750u /* 'PWR1' little-endian */
#define BOOT_POWER_FLAG_APM     0x00000001u
#define BOOT_POWER_FLAG_APM32   0x00000002u
#define BOOT_POWER_FLAG_NOPOWER 0x00000004u
#define BOOT_POWER_FLAG_QEMU    0x00000008u

#define POWER_HOOK_MAX 4u

/* 0, or a SYS_ error that stops the shutdown. The hook says why. */
typedef int (*power_hook_fn)(void);

void power_init(void);
void power_announce(void);
int power_hook_add(power_hook_fn fn);
/* Both return only when a hook failed, with a negative SYS_ error. */
int power_reboot(void);
int power_off(void);
void power_poll(void);
int power_gsh_allowed(void);
void power_set_gsh_pid(uint32_t pid);
void power_clear_gsh_pid(void);
int power_methods_disabled(void);
int power_qemu_methods(void);

#endif
