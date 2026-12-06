// SPDX-License-Identifier: BSD-2-Clause
//
// Minimal SkLogVAList implementation for the vcpkg-built libskia on
// Android: the arm64-linux-dynamic skia port leaves SkLogVAList
// undefined (its per-platform port sources are not compiled in), so
// provide it here, mirroring Skia's stdio port (log to stderr, which
// is also where Ladybird's own debug output goes on Linux). It is
// linked into the executables at configure time (see build.sh).
#include <cstdarg>
#include <cstdio>

enum SkLogPriority {
    kDebug_SkLogPriority = 0,
    kInfo_SkLogPriority = 1,
    kWarn_SkLogPriority = 2,
    kError_SkLogPriority = 3,
    kFatal_SkLogPriority = 4,
    kAlways_SkLogPriority = 5,
};

void SkLogVAList(SkLogPriority priority, const char format[], va_list args)
{
    (void)priority;
    std::vfprintf(stderr, format, args);
    std::fputc('\n', stderr);
}
