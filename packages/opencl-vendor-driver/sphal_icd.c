// sphal_icd.c — load the on-device vendor OpenCL ICD through the "sphal"
// linker namespace so that Termux processes can reach /vendor/lib64 without
// copying libraries or patching ELF files.
//
// Exposed to ocl-icd as a vendor ICD: the OpenCL entry points live in
// forwarders.c (generated from opencl-headers) and resolve through
// opencl_sphal_handle().
//
// Env overrides:
//   OPENCL_SPHAL_ICD=/vendor/lib64/libPVROCL.so   force a specific ICD file
//   OPENCL_SPHAL_DEBUG=1                          print probe diagnostics to stderr

#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <android/dlext.h>

struct android_namespace_t;
typedef struct android_namespace_t *(*get_ns_fn)(const char *);
typedef void *(*dlopen_ext_fn)(const char *, int, const void *);

static void *real_handle;
static int init_done;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;

static int debug_enabled(void) {
	static int v = -1;
	if (v < 0) {
		const char *e = getenv("OPENCL_SPHAL_DEBUG");
		v = (e && *e && strcmp(e, "0") != 0);
	}
	return v;
}

static void dbg(const char *fmt, ...) {
	if (!debug_enabled()) return;
	va_list ap;
	va_start(ap, fmt);
	fputs("opencl-sphal: ", stderr);
	vfprintf(stderr, fmt, ap);
	fputc('\n', stderr);
	va_end(ap);
}

static void *load_ns(dlopen_ext_fn dlext, struct android_namespace_t *ns, const char *path) {
	android_dlextinfo info;
	memset(&info, 0, sizeof info);
	info.flags = ANDROID_DLEXT_USE_NAMESPACE;
	info.library_namespace = ns;
	return dlext(path, RTLD_NOW | RTLD_GLOBAL, &info);
}

// Extract the library name from a linker error such as
//   cannot find "libbinder_ndk.so" from verneed[0] in DT_NEEDED list for "..."
static int missing_dep(const char *err, char *out, size_t outsz) {
	const char *p = strstr(err, "cannot find \"");
	if (!p) return 0;
	p += strlen("cannot find \"");
	const char *e = strchr(p, '"');
	if (!e || e == p || (size_t)(e - p) >= outsz) return 0;
	memcpy(out, p, (size_t)(e - p));
	out[e - p] = 0;
	return 1;
}

// Load `path` into `ns`; when the linker reports a missing dependency, load
// that dependency into the same namespace first and retry. Dependencies are
// looked up in /system/lib64 and /vendor/lib64, the two locations that hold
// every library shipped on a vendor partition.
static void *load_with_deps(dlopen_ext_fn dlext, struct android_namespace_t *ns, const char *path) {
	for (int attempt = 0; attempt < 32; attempt++) {
		void *h = load_ns(dlext, ns, path);
		if (h) return h;
		const char *err = dlerror();
		if (!err) return NULL;
		char dep[256];
		if (!missing_dep(err, dep, sizeof dep)) {
			dbg("load %s failed: %s", path, err);
			return NULL;
		}
		char full[512];
		snprintf(full, sizeof full, "/system/lib64/%s", dep);
		void *d = load_ns(dlext, ns, full);
		if (!d) {
			snprintf(full, sizeof full, "/vendor/lib64/%s", dep);
			d = load_ns(dlext, ns, full);
		}
		if (!d) {
			dbg("cannot satisfy %s needed by %s", dep, path);
			return NULL;
		}
		dbg("preloaded %s into sphal for %s", full, path);
	}
	return NULL;
}

// Candidate vendor ICDs, most specific first. A device exposes either the
// ARM ICD loader (which itself dlopens libGLES_mali.so), the Imagination
// ICD, or a direct vendor ICD under libOpenCL.so.
static const char *const candidates[] = {
	"/vendor/lib64/libOpenCL.so",
	"/system/vendor/lib64/libOpenCL.so",
	"/vendor/lib64/libPVROCL.so",
	"/system/vendor/lib64/libPVROCL.so",
	"/vendor/lib64/egl/libGLES_mali.so",
	"/system/vendor/lib64/egl/libGLES_mali.so",
	NULL
};

static int icd_has_platforms(void *h);

static void init_locked(void) {
	void *dl = dlopen("libdl_android.so", RTLD_NOW);
	if (!dl) {
		dbg("libdl_android.so: %s", dlerror());
		return;
	}
	get_ns_fn getns = (get_ns_fn)dlsym(dl, "android_get_exported_namespace");
	dlopen_ext_fn dlext = (dlopen_ext_fn)dlsym(RTLD_DEFAULT, "android_dlopen_ext");
	if (!getns || !dlext) {
		dbg("android_dlopen_ext / android_get_exported_namespace unavailable");
		return;
	}
	struct android_namespace_t *sphal = getns("sphal");
	if (!sphal) {
		dbg("sphal namespace not exported to this process");
		return;
	}

	const char *forced = getenv("OPENCL_SPHAL_ICD");
	if (forced && *forced) {
		real_handle = load_with_deps(dlext, sphal, forced);
		dbg("forced ICD %s -> %p", forced, real_handle);
		return;
	}
	// Some vendor ICD loaders dlopen their driver on the first
	// clGetPlatformIDs call, so a missing dependency cannot be caught from
	// dlopen's own error string. Preload the common ones into sphal first.
	// On Mali the driver needs libbinder_ndk.so, which lives in /system/lib64
	// and is not in sphal's default search path.
	static const char *const preload[] = {
		"/system/lib64/libbinder_ndk.so",
		NULL
	};
	for (int i = 0; preload[i]; i++) {
		void *p = load_ns(dlext, sphal, preload[i]);
		dbg("preload %s -> %p", preload[i], p);
	}
	for (int i = 0; candidates[i]; i++) {
		void *h = load_with_deps(dlext, sphal, candidates[i]);
		if (h && icd_has_platforms(h)) {
			real_handle = h;
			dbg("using %s", candidates[i]);
			return;
		}
	}
	dbg("no vendor OpenCL ICD could be loaded");
}

// Check that a candidate handle really yields platforms; a vendor ICD loader
// may load fine but fail internally on its first enumeration.
static int icd_has_platforms(void *h) {
	unsigned n = 0;
	int (*gp)(unsigned, void *, unsigned *) =
		(int (*)(unsigned, void *, unsigned *))dlsym(h, "clGetPlatformIDs");
	if (!gp)
		gp = (int (*)(unsigned, void *, unsigned *))dlsym(h, "clIcdGetPlatformIDsKHR");
	if (!gp) return 0;
	int r = gp(0, NULL, &n);
	return r == 0 && n > 0;
}

void *opencl_sphal_handle(void) {
	pthread_mutex_lock(&lock);
	if (!init_done) {
		init_locked();
		init_done = 1;
	}
	pthread_mutex_unlock(&lock);
	return real_handle;
}

// ICD contract entry points. ocl-icd requires both of these in a vendor ICD
// (it skips the ICD otherwise) and uses them to enumerate platforms and to
// look up extension functions. They cannot be generated from cl.h because
// they live in cl_ext.h, so they are written out here.
int clIcdGetPlatformIDsKHR(unsigned num_entries, void *platforms, unsigned *num_platforms) {
	void *h = opencl_sphal_handle();
	if (!h) return -1001; // CL_PLATFORM_NOT_FOUND_KHR
	static int (*real)(unsigned, void *, unsigned *);
	if (!real) real = (int (*)(unsigned, void *, unsigned *))dlsym(h, "clGetPlatformIDs");
	return real ? real(num_entries, platforms, num_platforms) : -1001;
}

void *clIcdGetFunctionAddressForPlatformKHR(void *platform, const char *func_name) {
	void *h = opencl_sphal_handle();
	if (!h) return NULL;
	static void *(*real)(void *, const char *);
	if (!real) real = (void *(*)(void *, const char *))dlsym(h, "clGetExtensionFunctionAddressForPlatform");
	return real ? real(platform, func_name) : NULL;
}

// ocl-icd probes an ICD for clGetExtensionFunctionAddress before accepting it.
// The core API is covered by forwarders.c; this is the one entry point that
// must exist even when the vendor does not export it under that name.
void *clGetExtensionFunctionAddress(const char *func_name) {
	void *h = opencl_sphal_handle();
	if (!h) return NULL;
	void *(*real)(const char *) = (void *(*)(const char *))dlsym(h, "clGetExtensionFunctionAddress");
	return real ? real(func_name) : NULL;
}
