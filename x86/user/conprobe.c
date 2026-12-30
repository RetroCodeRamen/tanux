/* PC-only console probe. Packed as /usr/bin/conprobe.
 * Prints the shared gb_console_size values (C-041), one fixed
 * gbui_text_type run (C-022d), then echoes the codes that shared
 * gb_key_char returns (C-042) until Enter.
 * Exit 0 after Enter, 2 if no key arrives in time.
 * "conprobe grid" checks both gb_cell grids (C-101) in two children,
 * 80x25 first, then 20x18 in the same process slot. Each waits for
 * Enter twice. Exit 0, or 1 after a wrong result. */

#include "gbui.h"
#include "gbunix.h"
#include "process.h"
#include "string.h"
#include "tanux_display.h"
#include "tanux_sys.h"

/* Same keys and 4-byte area as the Game Boy tests/test_key_char.py:
 * '.' for a change, 'r' for a refused key, then the text with LF as '|'. */
static void put_text_type(void)
{
    static const int seq[] = {
        'h', 'i', GB_KEY_BACKSPACE, GB_KEY_ENTER, 9, 127, 31, 'x', 'y', 'z'
    };
    static char buf[8];
    unsigned i;

    gbui_text_area.buf = buf;
    gbui_text_area.max = 4;
    gb_puts("text ");
    for (i = 0; i < sizeof seq / sizeof seq[0]; i++)
        gb_putc(gbui_text_type(seq[i]) ? 'r' : '.');
    gbui_text_area.pos = 0;
    gb_putc(gbui_text_type(GB_KEY_BACKSPACE) ? 'r' : '.');
    gb_putc(' ');
    for (i = 0; i < gbui_text_area.len; i++)
        gb_putc(buf[i] == '\n' ? '|' : (unsigned char)buf[i]);
    gb_putc('\n');
}

static void put_line(const char *label, unsigned int value)
{
    char buf[12];
    unsigned n = sizeof buf;

    buf[--n] = 0;
    do {
        buf[--n] = (char)('0' + value % 10u);
        value /= 10u;
    } while (value && n > 0);
    gb_puts(label);
    gb_puts(buf + n);
    gb_putc('\n');
}

/* 1 when every call outside the grid is refused. */
static int refused(unsigned rows, unsigned cols)
{
    return gb_cell(rows, 0, 'x') == -1 && gb_cell(0, cols, 'x') == -1 &&
           gb_cell(~0u, ~0u, 'x') == -1 && gb_rowcolor(rows, 1) == -1 &&
           gb_rowcolor(~0u, 1) == -1;
}

/* Waits for Enter and leaves its byte queued. */
static int enter_queued(void)
{
    unsigned waits;

    for (waits = 0; waits < 3000u; waits++) {
        if (poll_key() & GB_A)
            return 1;
        (void)sleep_ticks(2);
    }
    return 0;
}

static int grid(int wide)
{
    unsigned rows = (unsigned)tanux_display_info(TANUX_DISP_CELL_ROWS);
    unsigned cols = (unsigned)tanux_display_info(TANUX_DISP_CELL_COLS);
    int ok;
    int ch;

    /* A refused size query keeps the 20x18 grid. */
    ok = tanux_syscall3(TANUX_SYS_CONSOLE_SIZE, 99, 0, 0) < 0 &&
         refused(rows, cols);
    if (wide) {
        cols = gb_console_size(GB_CONSOLE_COLS);
        rows = gb_console_size(GB_CONSOLE_ROWS);
    }
    while (gb_getchar_nb() >= 0)
        ;
    (void)poll_key();
    gb_puts(wide ? "grid wide\n" : "grid small\n");
    if (!enter_queued())
        return 2;
    /* Refused calls must keep the screen and the queued key. */
    ok &= refused(rows, cols);
    ch = gb_getchar_nb();
    ok &= ch == '\n';
    gb_puts(ok ? "kept\n" : "lost\n");
    if (!enter_queued())
        return 2;
    (void)gb_getchar_nb();

    ok &= gb_cell(0, 0, 'A') == 0 && gb_cell(0, 1, 'B' | GB_REVERSE) == 0 &&
          gb_cell(rows - 1u, cols - 1u, 'Z') == 0 &&
          gb_rowcolor(rows - 1u, 1) == 0;
    ok &= refused(rows, cols);
    gb_refresh();
    if (gb_key() < 0)
        return 2;
    return ok ? 0 : 1;
}

static int grids(void)
{
    static const char *const order[] = { "wide", "small" };
    unsigned i;
    int pid;

    for (i = 0; i < 2u; i++) {
        pid = spawn_fg("/usr/bin/conprobe", order[i]);
        if (pid < 0 || waitpid(pid) != 0) {
            gb_puts("grid failed\n");
            return 1;
        }
        /* The child's choice stays with the child. */
        if (!refused((unsigned)tanux_display_info(TANUX_DISP_CELL_ROWS),
                     (unsigned)tanux_display_info(TANUX_DISP_CELL_COLS))) {
            gb_puts("grid failed\n");
            return 1;
        }
    }
    gb_puts("grid ok\n");
    return 0;
}

int main(int argc, char **argv)
{
    unsigned waits = 0;
    int ch;

    if (argc > 1 && strcmp(argv[1], "grid") == 0)
        return grids();
    if (argc > 1 && strcmp(argv[1], "wide") == 0)
        return grid(1);
    if (argc > 1 && strcmp(argv[1], "small") == 0)
        return grid(0);
    put_line("cols ", gb_console_size(GB_CONSOLE_COLS));
    put_line("rows ", gb_console_size(GB_CONSOLE_ROWS));
    put_line("kept ", gb_console_size(GB_CONSOLE_KEPT));
    put_line("bad ", gb_console_size(99));
    put_text_type();
    gb_puts("keys\n");
    for (;;) {
        ch = gb_key_char();
        if (ch == GB_KEY_NONE) {
            if (++waits > 3000u) {
                gb_puts("no key\n");
                return 2;
            }
            (void)sleep_ticks(2);
            continue;
        }
        waits = 0;
        put_line("key ", (unsigned int)ch);
        if (ch == GB_KEY_ENTER)
            return 0;
    }
}
