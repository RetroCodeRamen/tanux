/* PC-only looping job and SIGKILL helper. Names stay off the GBC catalog.
 * No arguments: spin until killed. PID: SIGKILL that job.
 * tree: keep the terminal and wait for a spinning child.
 * G-Shell `kill PID` is the shared force-stop. The one-argument form
 * still takes the last process slot in the jobs test. */
#include "process.h"
#include "stdio.h"
#include "string.h"

static int parse_pid(const char *s)
{
    int v = 0;

    if (s == 0 || *s == 0)
        return -1;
    while (*s) {
        if (*s < '0' || *s > '9' || v > 3276)
            return -1;
        v = (v << 3) + (v << 1) + (*s++ - '0');
    }
    return v;
}

int main(int argc, char **argv)
{
    int pid;
    int gen;
    volatile unsigned n;

    if (argc >= 2 && argv[1]) {
        if (strcmp(argv[1], "tree") == 0) {
            /* Ordinary spawn keeps us as owner, unlike spawn_fg. */
            pid = spawn("/usr/bin/jobloop");
            if (pid < 2 || send(pid, 1) != 0)
                return 1;
            (void)waitpid(pid);
            puts("jobloop: unexpected return");
            return 1;
        }
        if (argc == 4 && strcmp(argv[1], "probe") == 0) {
            /* The test starts from a fresh boot, so PIDs fit one byte. */
            int sibling = parse_pid(argv[2]);
            pid = parse_pid(argv[3]);
            return sibling < 2 || pid < 2 || pid > 255 || send(sibling, pid) != 0;
        }
        pid = parse_pid(argv[1]);
        if (pid < 2) {
            puts("jobloop: bad pid");
            return 1;
        }
        gen = proc_info(pid, PROC_GENERATION);
        /* Unavailable is -1. A 32-bit stamp may be negative after 2^31. */
        if (gen == -1) {
            puts("jobloop: no such job");
            return 1;
        }
        if (proc_signal(pid, gen, SIGKILL) != 0) {
            puts("jobloop: kill failed");
            return 1;
        }
        puts("jobloop: killed");
        return 0;
    }

    puts("jobloop: live");
    n = 0;
    for (;;) {
        volatile unsigned spin;

        for (spin = 0; spin < 200000u; spin++)
            ;
        yield();
        pid = recv();
        if (pid >= 2 && proc_info(pid, PROC_CAN_KILL) == 0) {
            gen = proc_info(pid, PROC_GENERATION);
            if (proc_signal(pid, gen, SIGKILL) == SIG_DENIED)
                puts("jobloop: denied");
        }
        if (pid == 1) {
            int parent = proc_info(getpid(), PROC_PARENT);

            /* ABI state 5 means waitpid. No syscalls after the marker:
             * only a user-mode timer tick can deliver the interrupt. */
            while (proc_info(parent, PROC_STATE) != 5)
                yield();
            puts("jobloop: child spinning");
            for (;;)
                ;
        }
        n++;
        if ((n % 20u) == 0)
            puts("jobloop: tick");
    }
}
