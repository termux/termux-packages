/* Virtual pthread keys: bionic allows only 128, Rust std's non-native
 * thread_local! spends one per static. Linked with -Wl,--wrap on the four
 * pthread_key/specific calls, so only the executable's own calls come here.
 * Each thread holds a single real key whose value is its virtual-key table. */
#include <errno.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>

#define SHIM_MAX_KEYS 8192
#define SHIM_DTOR_ITERATIONS 4

extern int __real_pthread_key_create(pthread_key_t *, void (*)(void *));
extern void *__real_pthread_getspecific(pthread_key_t);
extern int __real_pthread_setspecific(pthread_key_t, const void *);

struct key_info {
	void (*dtor)(void *);
	uint32_t gen;
};

struct slot {
	uint32_t gen;
	void *val;
};

struct thread_tab {
	size_t n;
	struct slot *slots;
};

static struct key_info keys[SHIM_MAX_KEYS];
static pthread_mutex_t keys_lock = PTHREAD_MUTEX_INITIALIZER;
static uint32_t next_hint = 1;

static pthread_once_t real_once = PTHREAD_ONCE_INIT;
static pthread_key_t real_key;
static int real_rc;

static void thread_exit_dtor(void *p);

static void real_init(void)
{
	real_rc = __real_pthread_key_create(&real_key, thread_exit_dtor);
}

static struct thread_tab *tab_get(int create)
{
	struct thread_tab *t;

	pthread_once(&real_once, real_init);
	if (real_rc != 0)
		return NULL;
	t = __real_pthread_getspecific(real_key);
	if (t != NULL || !create)
		return t;
	t = calloc(1, sizeof(*t));
	if (t == NULL)
		return NULL;
	if (__real_pthread_setspecific(real_key, t) != 0) {
		free(t);
		return NULL;
	}
	return t;
}

static void thread_exit_dtor(void *p)
{
	struct thread_tab *t = p;
	int iter;
	size_t i;

	/* The libc cleared our real slot before calling us; restore it so dtors can still use us. */
	__real_pthread_setspecific(real_key, t);
	for (iter = 0; iter < SHIM_DTOR_ITERATIONS; iter++) {
		int called = 0;

		for (i = 1; i < t->n; i++) {
			void *v = t->slots[i].val;
			uint32_t gen = __atomic_load_n(&keys[i].gen, __ATOMIC_ACQUIRE);
			void (*dtor)(void *) = keys[i].dtor;

			if (v == NULL || t->slots[i].gen != gen || dtor == NULL)
				continue;
			t->slots[i].val = NULL;
			dtor(v);
			called = 1;
		}
		if (!called)
			break;
	}
	__real_pthread_setspecific(real_key, NULL);
	free(t->slots);
	free(t);
}

int __wrap_pthread_key_create(pthread_key_t *out, void (*dtor)(void *))
{
	uint32_t i, found = 0;

	pthread_once(&real_once, real_init);
	if (real_rc != 0)
		return real_rc;
	pthread_mutex_lock(&keys_lock);
	for (i = 0; i < SHIM_MAX_KEYS - 1 && !found; i++) {
		uint32_t k = 1 + (next_hint - 1 + i) % (SHIM_MAX_KEYS - 1);

		if (keys[k].gen % 2 == 0) {
			keys[k].dtor = dtor;
			__atomic_store_n(&keys[k].gen, keys[k].gen + 1, __ATOMIC_RELEASE);
			next_hint = k + 1;
			found = k;
		}
	}
	pthread_mutex_unlock(&keys_lock);
	if (!found)
		return EAGAIN;
	*out = (pthread_key_t)found;
	return 0;
}

int __wrap_pthread_key_delete(pthread_key_t key)
{
	int rc = EINVAL;

	if ((uint32_t)key == 0 || (uint32_t)key >= SHIM_MAX_KEYS)
		return EINVAL;
	pthread_mutex_lock(&keys_lock);
	if (keys[key].gen % 2 == 1) {
		keys[key].dtor = NULL;
		__atomic_store_n(&keys[key].gen, keys[key].gen + 1, __ATOMIC_RELEASE);
		rc = 0;
	}
	pthread_mutex_unlock(&keys_lock);
	return rc;
}

void *__wrap_pthread_getspecific(pthread_key_t key)
{
	struct thread_tab *t;
	uint32_t gen;

	if ((uint32_t)key == 0 || (uint32_t)key >= SHIM_MAX_KEYS)
		return NULL;
	t = tab_get(0);
	if (t == NULL || (size_t)key >= t->n)
		return NULL;
	gen = __atomic_load_n(&keys[key].gen, __ATOMIC_ACQUIRE);
	if (gen % 2 == 0 || t->slots[key].gen != gen)
		return NULL;
	return t->slots[key].val;
}

int __wrap_pthread_setspecific(pthread_key_t key, const void *val)
{
	struct thread_tab *t;
	uint32_t gen;

	if ((uint32_t)key == 0 || (uint32_t)key >= SHIM_MAX_KEYS)
		return EINVAL;
	gen = __atomic_load_n(&keys[key].gen, __ATOMIC_ACQUIRE);
	if (gen % 2 == 0)
		return EINVAL;
	t = tab_get(1);
	if (t == NULL)
		return ENOMEM;
	if ((size_t)key >= t->n) {
		size_t n = t->n ? t->n : 64;
		struct slot *s;

		while (n <= (size_t)key)
			n *= 2;
		s = realloc(t->slots, n * sizeof(*s));
		if (s == NULL)
			return ENOMEM;
		for (size_t i = t->n; i < n; i++) {
			s[i].gen = 0;
			s[i].val = NULL;
		}
		t->slots = s;
		t->n = n;
	}
	t->slots[key].gen = gen;
	t->slots[key].val = (void *)val;
	return 0;
}
