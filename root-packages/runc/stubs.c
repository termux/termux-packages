#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/system_properties.h>

int __android_log_vprint(int prio, const char* tag, const char* fmt, va_list ap) {
    char buf[1024];
    vsnprintf(buf, sizeof(buf), fmt, ap);
    fprintf(stdout, "%s: %s\n", tag, buf);
    return 0;
}

extern int __real_madvise(void* addr, size_t len, int advice);

int __wrap_madvise(void* addr, size_t len, int advice) {
    int ret = __real_madvise(addr, len, advice);
    if (ret == -1 && errno == EINVAL && advice == 18) {
        return 0;
    }
    return ret;
}

void* dlopen(const char* filename, int flag) {
    return (void*)1;
}

void* dlsym(void* handle, const char* symbol) {
	// https://github.com/golang/go/issues/59942
	if (strcmp(symbol, "android_get_device_api_level") != 0) {
		fprintf(stderr, "Error: Unexpected symbol requested: %s\n", symbol);
		exit(1);
	}
	return (void*)1;
}

int dlclose(void* handle) {
    return 0;
}