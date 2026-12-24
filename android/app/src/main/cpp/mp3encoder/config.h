// Build settings of LAME for this app, in place of the config.h that LAME's own `configure` writes.
// The same for Android (arm64, x86_64) and macOS: only what LAME's encoder files really ask for.
#ifndef LAME_CONFIG_H
#define LAME_CONFIG_H

#define STDC_HEADERS 1
#define HAVE_ERRNO_H 1
#define HAVE_FCNTL_H 1
#define HAVE_INTTYPES_H 1
#define HAVE_STDINT_H 1

typedef float ieee754_float32_t;

// Off, as configure sets it: a trick for processors that turn floats into integers slowly.
#define TAKEHIRO_IEEE754_HACK 0

// LAME's one ARM vector routine (counts Huffman bits). Every 64-bit ARM processor has NEON.
#if defined(__aarch64__)
#define HAVE_NEON_INTRINSICS 1
#endif

#endif
