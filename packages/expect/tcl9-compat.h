#ifndef TERMUX_TCL9_COMPAT_H
#define TERMUX_TCL9_COMPAT_H

#include <stdarg.h>

#ifndef CONST
#define CONST const
#endif
#ifndef CONST84
#define CONST84 const
#endif
#ifndef _ANSI_ARGS_
#define _ANSI_ARGS_(x) x
#endif
#ifndef TCL_VARARGS
#define TCL_VARARGS(type, name) (type name, ...)
#define TCL_VARARGS_DEF(type, name) (type name, ...)
#define TCL_VARARGS_START(type, name, list) (va_start(list, name), name)
#endif

#endif
