// Included before every CloudSeedCore file, for what it expects from its build and from Microsoft's C library.
#pragma once
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#define BUFFER_SIZE 128  // the most samples one call processes (kMaxBlock in effect_stages.h)
#define MAX_STR_SIZE 32
inline void strcpy_s(char* target, size_t size, const char* text) { snprintf(target, size, "%s", text); }
