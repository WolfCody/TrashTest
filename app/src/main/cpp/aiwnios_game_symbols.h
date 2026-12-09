#pragma once

#include <stdint.h>

typedef void (*AiwniosRegisterSymbolFn)(
    char *name, void *function, int64_t arity, int64_t returns_void);

/* Called by the embedded Aiwnios runtime before it executes a game boot file. */
void AiwniosRegisterGameSymbols(AiwniosRegisterSymbolFn register_symbol);
