#!/usr/bin/env python3
"""Regenerate forwarders.c from opencl-headers (cl.h, cl_gl.h, cl_egl.h).

Run from the package directory:
    python3 gen-forwarders.py $PREFIX/include/CL forwarders.c
"""
import re
import sys


def split_top(args):
    depth = 0
    cur = ""
    out = []
    for ch in args:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        if ch == "," and depth == 0:
            out.append(cur)
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur)
    return out


def parse_params(args):
    out = []
    for p in split_top(args):
        p = " ".join(p.split())
        if not p:
            continue
        m = re.search(r"\(\s*CL_CALLBACK\s*\*\s*(\w+)\s*\)\s*(\(.*\))\s*$", p)
        if m:
            sig = m.group(2)
            out.append((f"void (CL_CALLBACK *){sig}", f"void (CL_CALLBACK *{m.group(1)}){sig}", m.group(1)))
            continue
        m = re.match(r"^(.*?)\s*\[\s*\]\s*$", p)
        if m:
            tp = " ".join(m.group(1).split())
            nm = tp.split()[-1]
            base = tp[: -len(nm)].strip()
            out.append((base + " *", base + f" *{nm}", nm))
            continue
        m = re.match(r"^(.*?)(\w+)$", p)
        out.append((m.group(1).strip(), p, m.group(2)))
    return out


def main():
    incdir, outpath = sys.argv[1], sys.argv[2]
    funcs = {}
    for h in ("cl.h", "cl_gl.h", "cl_egl.h"):
        src = open(f"{incdir}/{h}").read()
        for full, name, params in re.findall(
            r"(CL_API_ENTRY[^;]*?\b(cl\w+)\s*\((.*?)\)\s*CL_API_SUFFIX[\w_]*\s*;)", src, re.S
        ):
            if name in funcs:
                continue
            head = re.sub(r"CL_API_PREFIX__VERSION_\d_\d_DEPRECATED", "", full[: full.index(name)])
            ret = " ".join(head.replace("CL_API_ENTRY", "").replace("CL_API_CALL", "").split())
            funcs[name] = (ret, params)
    # Defined by hand in sphal_icd.c
    funcs.pop("clGetExtensionFunctionAddress", None)

    lines = [
        "/* Auto-generated typed forwarders for the OpenCL API (cl.h, cl_gl.h, cl_egl.h).",
        " * Each entry resolves lazily from the vendor handle obtained from",
        " * opencl_sphal_handle(), which loads the vendor ICD into the sphal namespace.",
        " * Regenerate with gen-forwarders.py when opencl-headers changes. */",
        "#define _GNU_SOURCE",
        "#include <CL/cl.h>",
        "#include <CL/cl_gl.h>",
        "#include <CL/cl_egl.h>",
        "#include <dlfcn.h>",
        "",
        "extern void *opencl_sphal_handle(void);",
        "",
    ]
    for name, (ret, params) in sorted(funcs.items()):
        ps = parse_params(params)
        if params.strip() == "void":
            ps = []
        proto_params = ", ".join(decl for _, decl, _ in ps)
        call_args = ", ".join(nm for _, _, nm in ps)
        typedef_params = ", ".join(t for t, _, _ in ps)
        lines.append(
            f'''__attribute__((visibility("default"))) {ret} {name}({proto_params}) {{
    typedef {ret} (*fn_t)({typedef_params});
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "{name}");
    return f({call_args});
}}'''
        )
    with open(outpath, "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"generated {len(funcs)} forwarders -> {outpath}")


if __name__ == "__main__":
    main()
