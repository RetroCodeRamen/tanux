/* PC-only scheduler probe. Not a Game Boy catalog name. */
#include "process.h"
#include "stdio.h"
#include "unistd.h"

#define SPIN_STEPS 12
#define SPIN_WORK  800000u
#define SLEEP_TICKS 20

static void say(const char *s, unsigned n)
{
    if (s && n)
        (void)write(1, s, n);
}

static unsigned put_uint(char *dst, unsigned v)
{
    char tmp[10];
    unsigned n = 0;
    unsigned i;

    if (v == 0) {
        dst[0] = '0';
        return 1;
    }
    while (v != 0 && n < sizeof tmp) {
        tmp[n++] = (char)('0' + (v % 10u));
        v /= 10u;
    }
    for (i = 0; i < n; i++)
        dst[i] = tmp[n - 1u - i];
    return n;
}

static void say_step(const char *tag, unsigned step)
{
    char line[16];
    unsigned n = 0;

    line[n++] = 's';
    line[n++] = 'c';
    line[n++] = 'h';
    line[n++] = 'e';
    line[n++] = 'd';
    line[n++] = ':';
    line[n++] = ' ';
    line[n++] = tag[0];
    line[n++] = ' ';
    n += put_uint(line + n, step);
    line[n++] = '\n';
    say(line, n);
}

static void spin(const char *tag)
{
    unsigned step;
    volatile unsigned n;

    for (step = 1; step <= SPIN_STEPS; step++) {
        for (n = 0; n < SPIN_WORK; n++)
            ;
        say_step(tag, step);
    }
}

static int elapsed_ticks(int start, int now)
{
    int delta = now - start;

    if (delta < 0)
        delta += 32768;
    return delta;
}

static void say_started(int a, int b, int s)
{
    char line[40];
    unsigned n = 0;
    const char *p = "sched: started ";

    while (*p)
        line[n++] = *p++;
    n += put_uint(line + n, (unsigned)a);
    line[n++] = ' ';
    n += put_uint(line + n, (unsigned)b);
    line[n++] = ' ';
    n += put_uint(line + n, (unsigned)s);
    line[n++] = '\n';
    say(line, n);
}

static void say_woke(int waited)
{
    char line[28];
    unsigned n = 0;
    const char *p = "sched: sleep woke ";

    while (*p)
        line[n++] = *p++;
    n += put_uint(line + n, (unsigned)waited);
    line[n++] = '\n';
    say(line, n);
}

int main(int argc, char **argv)
{
    int pid_a;
    int pid_b;
    int pid_s;
    int pid_f;
    int rc;
    int t0;
    int t1;
    int waited;
    int held0;
    int held;
    int tries;

    if (argc >= 2 && argv[1] && argv[1][0] == 'A' && argv[1][1] == 0) {
        spin("A");
        return 0;
    }
    if (argc >= 2 && argv[1] && argv[1][0] == 'B' && argv[1][1] == 0) {
        spin("B");
        return 0;
    }
    if (argc >= 2 && argv[1] && argv[1][0] == 'S' && argv[1][1] == 0) {
        t0 = proc_info(0, 5);
        if (sleep_ticks(SLEEP_TICKS) != 0) {
            puts("sched: sleep failed");
            return 1;
        }
        t1 = proc_info(0, 5);
        waited = elapsed_ticks(t0, t1);
        say_woke(waited);
        if (waited < SLEEP_TICKS || waited > SLEEP_TICKS + 40)
            return 1;
        return 0;
    }
    if (argc >= 2 && argv[1] && argv[1][0] == 'I' && argv[1][1] == 0) {
        volatile unsigned n;

        puts("sched: I live");
        for (;;) {
            for (n = 0; n < SPIN_WORK; n++)
                ;
        }
    }
    if (argc >= 2 && argv[1] && argv[1][0] == 'F' && argv[1][1] == 0) {
        volatile int *p = (volatile int *)0;
        int pid_i;

        pid_i = spawn_fg("sched", "I");
        if (pid_i < 0) {
            puts("sched: F spawn failed");
            return 1;
        }
        puts("sched: F started");
        if (sleep_ticks(8) != 0) {
            puts("sched: F sleep failed");
            return 1;
        }
        return *p;
    }

    if (argc >= 2 && argv[1] && argv[1][0] == 'M' && argv[1][1] == 0) {
        int parent = proc_info(getpid(), PROC_PARENT);
        if (peer_status() != -1 || sleep_ticks(SLEEP_TICKS) != 0)
            return 1;
        if (recv() != 255 || recv() != -1)
            return 2;
        if (send(parent, 0) != 0 || recv_wait() != 42)
            return 3;
        if (send(parent, 43) != 0)
            return 4;
        return 7;
    }
    if (argc >= 2 && argv[1] && argv[1][0] == 'D' && argv[1][1] == 0)
        return recv_wait() == -1 ? 0 : 1;

    held0 = proc_info(0, PROC_SYS_LIVE);
    if (held0 < 1) {
        puts("sched: held failed");
        return 1;
    }

    pid_a = spawn_fg("sched", "A");
    pid_b = spawn_fg("sched", "B");
    pid_s = spawn_fg("sched", "S");
    if (pid_a < 0 || pid_b < 0 || pid_s < 0) {
        puts("sched: spawn failed");
        return 1;
    }
    say_started(pid_a, pid_b, pid_s);

    rc = waitpid(pid_a);
    if (rc != 0) {
        puts("sched: A wait failed");
        return 1;
    }
    rc = waitpid(pid_b);
    if (rc != 0) {
        puts("sched: B wait failed");
        return 1;
    }
    rc = waitpid(pid_s);
    if (rc != 0) {
        puts("sched: S wait failed");
        return 1;
    }

    /* Parent waits while the only child sleeps: G-Shell /gbtop shape. */
    pid_s = spawn_fg("sched", "S");
    if (pid_s < 0) {
        puts("sched: spawn failed");
        return 1;
    }
    rc = waitpid(pid_s);
    if (rc != 0) {
        puts("sched: S wait failed");
        return 1;
    }
    puts("sched: waited");

    /* Faulting non-root parent must cancel its live child without wait. */
    pid_f = spawn_fg("sched", "F");
    if (pid_f < 0) {
        puts("sched: spawn failed");
        return 1;
    }
    for (tries = 0; tries < 80; tries++) {
        if (proc_info(pid_f, PROC_STATE) == 0)
            break;
        if (sleep_ticks(1) != 0) {
            puts("sched: F poll failed");
            return 1;
        }
    }
    if (proc_info(pid_f, PROC_STATE) != 0) {
        puts("sched: F still live");
        return 1;
    }
    held = proc_info(0, PROC_SYS_LIVE);
    if (held != held0 + 1) {
        puts("sched: orphan slot leaked");
        return 1;
    }
    puts("sched: fault child reaped");
    rc = waitpid(pid_f);
    if (rc != 255) {
        puts("sched: F wait failed");
        return 1;
    }
    held = proc_info(0, PROC_SYS_LIVE);
    if (held != held0) {
        puts("sched: slots failed");
        return 1;
    }
    /* A sleeping child cannot consume the first send before the full
     * check. It then blocks on a second receive and must wake on send. */
    pid_s = spawn_fg("sched", "M");
    if (pid_s < 0 || recv() != -1 || send(getpid(), 1) != -1 ||
        send(1, 1) != -1 || send(pid_s + 65536, 1) != -1 ||
        send(pid_s, 256) != -1 || send(pid_s, -1) != -1 ||
        send(pid_s, 255) != 0 || proc_info(pid_s, PROC_MAIL) != 1 ||
        send(pid_s, 1) != -1 || recv_wait() != 0)
        return 1;
    for (tries = 0; tries < 80; tries++) {
        if (proc_info(pid_s, PROC_STATE) == 4)
            break;
        if (sleep_ticks(1) != 0)
            return 1;
    }
    if (tries == 80 || proc_info(pid_s, PROC_MAIL) != 0 ||
        send(pid_s, 42) != 0 || recv_wait() != 43)
        return 1;
    for (tries = 0; tries < 80; tries++) {
        if (proc_info(pid_s, PROC_STATE) == 0)
            break;
        if (sleep_ticks(1) != 0)
            return 1;
    }
    /* PROC_EXIT inspects the held child. Legacy peer_status() is the
     * GBC root/PID-2 convention: 7 only when this probe is a session
     * root (parent PID 1). Nested under G-Shell it reports the live
     * user root and must return -1. */
    if (tries == 80 || proc_info(pid_s, PROC_EXIT) != 7)
        return 1;
    if (proc_info(getpid(), PROC_PARENT) == 1) {
        if (peer_status() != 7)
            return 1;
    } else if (peer_status() != -1)
        return 1;
    if (send(pid_s, 1) != -1 || proc_info(pid_s, PROC_MAIL) != 0 ||
        waitpid(pid_s) != 7 || send(pid_s, 1) != -1 ||
        proc_info(pid_s, PROC_MAIL) != -1 ||
        proc_info(0, PROC_SYS_LIVE) != held0)
        return 1;
    puts("sched: mailbox ok");
    pid_s = spawn_fg("sched", "D");
    if (pid_s < 0 || waitpid(pid_s) != 0)
        return 1;
    puts("sched: mailbox deadlock fallback ok");
    /* Both packed legacy fixtures require a fixed PID that a dynamically
     * spawned child cannot possess on the PC. Do not fake the identities. */
    pid_s = spawn_fg("proc_root", "");
    if (pid_s <= 2 || waitpid(pid_s) != 1)
        return 1;
    pid_s = spawn_fg("proc_peer", "");
    if (pid_s <= 2 || waitpid(pid_s) != 1 ||
        proc_info(0, PROC_SYS_LIVE) != held0)
        return 1;
    puts("sched: legacy PID mismatch confirmed");
    puts("sched: slots ok");
    puts("sched: ok");
    return 0;
}
