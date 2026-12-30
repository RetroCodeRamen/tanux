#ifndef TANUX_TERM_H
#define TANUX_TERM_H

#include "display.h"

#include <stdint.h>

/*
 * Two terminal grids on the 80x25 VGA text console (C-101).
 * A process that has not called gb_console_size keeps the Game Boy
 * canvas-mode 20x18 map: cell (row, col) occupies VGA row `row` and
 * columns `col*2` and `col*2+1`. After that process calls
 * gb_console_size, gb_cell uses the live 80x25 console, one cell per
 * VGA cell, including GB_REVERSE. See x86/docs/SDK-X86.md.
 */

#define TERM_GB_ROWS DISP_CANVAS_ROWS
#define TERM_GB_COLS DISP_CANVAS_COLS
#define TERM_NATIVE_ROWS DISP_NATIVE_ROWS
#define TERM_NATIVE_COLS DISP_NATIVE_COLS

int term_clear(void);
int term_cell(uint32_t row, uint32_t col, uint32_t tile);
int term_refresh(void);
int term_rowcolor(uint32_t row, uint32_t palette);
int term_key(void);
int term_poll(void);
int term_getchar(uint32_t block);
void term_leave(void);
int term_active(void);
/* Full-screen key rules while the graphics canvas shows. */
void term_canvas_keys(int on);
/* Buttons pressed since the last sample, and those held now. A tap that
 * already ended counts as held once. */
void term_sample(int *held, int *pressed);

#endif
