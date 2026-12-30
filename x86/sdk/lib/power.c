#include "gbunix.h"
#include "tanux_power.h"
#include "tanux_sys.h"

int tanux_reboot(void)
{
    int rc = tanux_syscall3(TANUX_SYS_REBOOT, 0, 0, 0);

    /* C-004b: collapse kernel errno to the public C result. */
    return rc < 0 ? -1 : 0;
}

int tanux_poweroff(void)
{
    int rc = tanux_syscall3(TANUX_SYS_POWEROFF, 0, 0, 0);

    return rc < 0 ? -1 : 0;
}

int gb_power(unsigned int what)
{
    if (what == GB_POWER_REBOOT)
        return tanux_reboot();
    if (what == GB_POWER_OFF)
        return tanux_poweroff();
    return -1;
}
