#include <algorithm>
#include <array>
#include <cassert>
#include <cctype>
#include <cerrno>
#include <cfenv>
#include <cfloat>
#include <chrono>
#include <cinttypes>
#include <climits>
#include <cmath>
#include <csetjmp>
#include <csignal>
#include <cstdarg>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <deque>
#include <exception>
#include <forward_list>
#include <fstream>
#include <functional>
#include <iomanip>
#include <ios>
#include <iosfwd>
#include <iostream>
#include <istream>
#include <iterator>
#include <limits>
#include <list>
#include <map>
#include <memory>
#include <new>
#include <numeric>
#include <ostream>
#include <queue>
#include <random>
#include <regex>
#include <set>
#include <sstream>
#include <stack>
#include <stdexcept>
#include <streambuf>
#include <string>
#include <system_error>
#include <thread>
#include <tuple>
#include <typeinfo>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <valarray>
#include <vector>

using namespace std;

// ============================================================
// 路径工具：刻意不用 std::filesystem
// Termux 的 clang++/libc++ 在部分 API level 上 <filesystem> 支持不完整，
// 换成 POSIX 实现，任何 Android NDK / Termux / 桌面编译器都能直接编。
// ============================================================
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>
#include <climits>

#ifndef PATH_MAX
#define PATH_MAX 4096
#endif

static bool path_exists(const string& p) {
    struct stat st;
    return !p.empty() && stat(p.c_str(), &st) == 0;
}
static bool path_is_file(const string& p) {
    struct stat st;
    return !p.empty() && stat(p.c_str(), &st) == 0 && S_ISREG(st.st_mode);
}
static bool path_is_dir(const string& p) {
    struct stat st;
    return !p.empty() && stat(p.c_str(), &st) == 0 && S_ISDIR(st.st_mode);
}
static long long path_size(const string& p) {
    struct stat st;
    if (!p.empty() && stat(p.c_str(), &st) == 0 && S_ISREG(st.st_mode)) return (long long)st.st_size;
    return -1;
}
static string path_abs(const string& p) {
    char buf[PATH_MAX];
    if (p.empty()) return p;
    if (realpath(p.c_str(), buf)) return string(buf);
    return p;
}
static string path_parent(const string& p) {
    size_t slash = p.find_last_of('/');
    if (slash == string::npos) return ".";
    if (slash == 0) return "/";
    return p.substr(0, slash);
}
// 递归建目录，等价于 mkdir -p
static bool path_make_dirs(const string& p) {
    if (p.empty() || path_is_dir(p)) return true;
    string parent = path_parent(p);
    if (parent != p && !parent.empty() && !path_is_dir(parent)) {
        if (!path_make_dirs(parent)) return false;
    }
    mkdir(p.c_str(), 0755);
    return path_is_dir(p);
}

#ifdef USE_BLAS
#include <cblas.h>
#endif

// ============================================================
// Threads
// ============================================================
static int g_threads = 0;

static int get_threads() {
    if (g_threads > 0) return g_threads;
    const char* env = getenv("ZINC_THREADS");
    int n = env ? atoi(env) : 0;
    if (n <= 0) n = (int)thread::hardware_concurrency();
    if (n <= 0) n = 1;
    g_threads = n;
    return g_threads;
}

static void set_threads(int n) {
    g_threads = max(1, n);
}

// 命令行参数，供脚本侧 os.args() 读取
static vector<string> g_argv;

template<class F>
static void parallel_for(int n, F fn, int min_chunk = 64) {
    int T = get_threads();
    if (T <= 1 || n < min_chunk) {
        fn(0, n);
        return;
    }

    int chunks = min(T, n);
    vector<thread> ts;
    ts.reserve(chunks - 1);

    int base = n / chunks;
    int rem = n % chunks;
    int start = 0;

    for (int i = 0; i < chunks; ++i) {
        int len = base + (i < rem ? 1 : 0);
        int end = start + len;
        if (i == chunks - 1) fn(start, end);
        else ts.emplace_back([&fn, start, end]() { fn(start, end); });
        start = end;
    }

    for (auto& t : ts) t.join();
}

// ============================================================
// Tensor + autograd
// ============================================================
struct Tensor;
using TP = shared_ptr<Tensor>;

struct Tensor {
    int r = 0, c = 0;
    vector<double> d;
    vector<double> g;
    vector<TP> in;
    function<void(const vector<double>&)> bw;
};

static mt19937 rng(42);

static TP mk(int r, int c) {
    auto t = make_shared<Tensor>();
    t->r = r;
    t->c = c;
    t->d.assign((size_t)r * c, 0.0);
    return t;
}

static TP leaf(int r, int c, const vector<double>& d) {
    auto t = mk(r, c);
    t->d = d;
    return t;
}

static TP scalar(double v) {
    return leaf(1, 1, {v});
}

static double sv(const TP& t) {
    if (!t || t->d.size() != 1) throw runtime_error("expected scalar");
    return t->d[0];
}

static double at(const TP& t, int i, int j) {
    if (t->r == 1 && t->c == 1) return t->d[0];
    if (t->r == 1) return t->d[j % t->c];
    if (t->c == 1) return t->d[i % t->r];
    return t->d[(size_t)i * t->c + j];
}

static void addg(const TP& t, const vector<double>& g) {
    if (t->g.size() != t->d.size()) t->g.assign(t->d.size(), 0.0);
    for (size_t i = 0; i < g.size(); ++i) t->g[i] += g[i];
}

static vector<double> redg(const vector<double>& g, int R, int C, int ir, int ic) {
    vector<double> o((size_t)ir * ic, 0.0);
    for (int i = 0; i < R; ++i) {
        for (int j = 0; j < C; ++j) {
            int ii = (ir == 1) ? 0 : i;
            int jj = (ic == 1) ? 0 : j;
            o[(size_t)ii * ic + jj] += g[(size_t)i * C + j];
        }
    }
    return o;
}

// op: 0 add, 1 sub, 2 mul, 3 div
static TP elem(const TP& a, const TP& b, int op) {
    int R = max(a->r, b->r), C = max(a->c, b->c);
    if (!(a->r == 1 || a->r == R) || !(b->r == 1 || b->r == R) ||
        !(a->c == 1 || a->c == C) || !(b->c == 1 || b->c == C)) {
        throw runtime_error("broadcast mismatch");
    }

    auto o = mk(R, C);
    o->in = {a, b};

    parallel_for(R, [&](int i0, int i1) {
        for (int i = i0; i < i1; ++i) {
            for (int j = 0; j < C; ++j) {
                double x = at(a, i, j), y = at(b, i, j);
                double v = 0;
                if (op == 0) v = x + y;
                else if (op == 1) v = x - y;
                else if (op == 2) v = x * y;
                else v = x / y;
                o->d[(size_t)i * C + j] = v;
            }
        }
    });

    o->bw = [a, b, op, R, C](const vector<double>& g) {
        if (op == 0) {
            addg(a, redg(g, R, C, a->r, a->c));
            addg(b, redg(g, R, C, b->r, b->c));
        } else if (op == 1) {
            addg(a, redg(g, R, C, a->r, a->c));
            auto gb = redg(g, R, C, b->r, b->c);
            for (double& v : gb) v = -v;
            addg(b, gb);
        } else if (op == 2) {
            vector<double> da((size_t)R * C), db((size_t)R * C);
            parallel_for(R, [&](int i0, int i1) {
                for (int i = i0; i < i1; ++i)
                    for (int j = 0; j < C; ++j) {
                        double gv = g[(size_t)i * C + j];
                        da[(size_t)i * C + j] = gv * at(b, i, j);
                        db[(size_t)i * C + j] = gv * at(a, i, j);
                    }
            });
            addg(a, redg(da, R, C, a->r, a->c));
            addg(b, redg(db, R, C, b->r, b->c));
        } else {
            vector<double> da((size_t)R * C), db((size_t)R * C);
            parallel_for(R, [&](int i0, int i1) {
                for (int i = i0; i < i1; ++i)
                    for (int j = 0; j < C; ++j) {
                        double gv = g[(size_t)i * C + j];
                        double x = at(a, i, j), y = at(b, i, j);
                        da[(size_t)i * C + j] = gv / y;
                        db[(size_t)i * C + j] = -gv * x / (y * y);
                    }
            });
            addg(a, redg(da, R, C, a->r, a->c));
            addg(b, redg(db, R, C, b->r, b->c));
        }
    };

    return o;
}

static TP matmul(const TP& a, const TP& b) {
    if (a->c != b->r) throw runtime_error("matmul shape mismatch");

    int M = a->r, K = a->c, N = b->c;
    auto o = mk(M, N);
    o->in = {a, b};

#ifdef USE_BLAS
    cblas_dgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans,
                M, N, K, 1.0, a->d.data(), K, b->d.data(), N, 0.0, o->d.data(), N);
#else
    parallel_for(M, [&](int i0, int i1) {
        for (int i = i0; i < i1; ++i)
            for (int j = 0; j < N; ++j) {
                double s = 0;
                for (int k = 0; k < K; ++k)
                    s += a->d[(size_t)i * K + k] * b->d[(size_t)k * N + j];
                o->d[(size_t)i * N + j] = s;
            }
    });
#endif

    o->bw = [a, b, M, K, N](const vector<double>& g) {
        vector<double> da((size_t)M * K, 0.0), db((size_t)K * N, 0.0);
#ifdef USE_BLAS
        cblas_dgemm(CblasRowMajor, CblasNoTrans, CblasTrans,
                    M, K, N, 1.0, g.data(), N, b->d.data(), N, 0.0, da.data(), K);
        cblas_dgemm(CblasRowMajor, CblasTrans, CblasNoTrans,
                    K, N, M, 1.0, a->d.data(), K, g.data(), N, 0.0, db.data(), N);
#else
        parallel_for(M, [&](int i0, int i1) {
            for (int i = i0; i < i1; ++i)
                for (int k = 0; k < K; ++k) {
                    double s = 0;
                    for (int j = 0; j < N; ++j)
                        s += g[(size_t)i * N + j] * b->d[(size_t)k * N + j];
                    da[(size_t)i * K + k] = s;
                }
        });
        parallel_for(K, [&](int k0, int k1) {
            for (int k = k0; k < k1; ++k)
                for (int j = 0; j < N; ++j) {
                    double s = 0;
                    for (int i = 0; i < M; ++i)
                        s += a->d[(size_t)i * K + k] * g[(size_t)i * N + j];
                    db[(size_t)k * N + j] = s;
                }
        });
#endif
        addg(a, da);
        addg(b, db);
    };

    return o;
}

static TP transpose(const TP& a) {
    auto o = mk(a->c, a->r);
    o->in = {a};
    for (int i = 0; i < a->r; ++i)
        for (int j = 0; j < a->c; ++j)
            o->d[(size_t)j * a->r + i] = a->d[(size_t)i * a->c + j];
    o->bw = [a](const vector<double>& g) {
        vector<double> da(a->d.size(), 0.0);
        for (int i = 0; i < a->r; ++i)
            for (int j = 0; j < a->c; ++j)
                da[(size_t)i * a->c + j] = g[(size_t)j * a->r + i];
        addg(a, da);
    };
    return o;
}

static TP reshape_t(const TP& x, int r, int c) {
    if ((size_t)r * c != x->d.size())
        throw runtime_error("reshape size mismatch");
    auto o = mk(r, c);
    o->d = x->d;
    o->in = {x};
    o->bw = [x](const vector<double>& g) { addg(x, g); };
    return o;
}

static TP slice_t(const TP& x, int r0, int r1, int c0, int c1) {
    if (r0 < 0) r0 = 0;
    if (c0 < 0) c0 = 0;
    if (r1 < 0) r1 = x->r;
    if (c1 < 0) c1 = x->c;
    if (r0 >= r1 || c0 >= c1 || r1 > x->r || c1 > x->c)
        throw runtime_error("slice range invalid");

    int R = r1 - r0, C = c1 - c0;
    auto o = mk(R, C);
    for (int i = 0; i < R; ++i)
        for (int j = 0; j < C; ++j)
            o->d[(size_t)i * C + j] = x->d[(size_t)(r0 + i) * x->c + (c0 + j)];

    o->in = {x};
    o->bw = [x, r0, c0, R, C](const vector<double>& g) {
        if (x->g.size() != x->d.size()) x->g.assign(x->d.size(), 0.0);
        for (int i = 0; i < R; ++i)
            for (int j = 0; j < C; ++j)
                x->g[(size_t)(r0 + i) * x->c + (c0 + j)] += g[(size_t)i * C + j];
    };
    return o;
}

static TP cat_t(const TP& a, const TP& b, int axis) {
    if (axis == 0) {
        if (a->c != b->c) throw runtime_error("cat axis=0 col mismatch");
        int R = a->r + b->r, C = a->c;
        auto o = mk(R, C);
        for (size_t i = 0; i < a->d.size(); ++i) o->d[i] = a->d[i];
        for (size_t i = 0; i < b->d.size(); ++i) o->d[a->d.size() + i] = b->d[i];

        o->in = {a, b};
        o->bw = [a, b](const vector<double>& g) {
            vector<double> ga(a->d.size()), gb(b->d.size());
            for (size_t i = 0; i < a->d.size(); ++i) ga[i] = g[i];
            for (size_t i = 0; i < b->d.size(); ++i) gb[i] = g[a->d.size() + i];
            addg(a, ga);
            addg(b, gb);
        };
        return o;
    }

    if (axis == 1) {
        if (a->r != b->r) throw runtime_error("cat axis=1 row mismatch");
        int R = a->r, C = a->c + b->c;
        auto o = mk(R, C);
        for (int i = 0; i < R; ++i) {
            for (int j = 0; j < a->c; ++j)
                o->d[(size_t)i * C + j] = a->d[(size_t)i * a->c + j];
            for (int j = 0; j < b->c; ++j)
                o->d[(size_t)i * C + a->c + j] = b->d[(size_t)i * b->c + j];
        }

        o->in = {a, b};
        o->bw = [a, b, R](const vector<double>& g) {
            int C = a->c + b->c;
            vector<double> ga(a->d.size()), gb(b->d.size());
            for (int i = 0; i < R; ++i) {
                for (int j = 0; j < a->c; ++j)
                    ga[(size_t)i * a->c + j] = g[(size_t)i * C + j];
                for (int j = 0; j < b->c; ++j)
                    gb[(size_t)i * b->c + j] = g[(size_t)i * C + a->c + j];
            }
            addg(a, ga);
            addg(b, gb);
        };
        return o;
    }

    throw runtime_error("cat axis invalid");
}

static TP relu(const TP& x) {
    auto o = mk(x->r, x->c);
    o->in = {x};
    parallel_for(x->r, [&](int i0, int i1) {
        for (int i = i0; i < i1; ++i)
            for (int j = 0; j < x->c; ++j) {
                size_t idx = (size_t)i * x->c + j;
                o->d[idx] = x->d[idx] > 0 ? x->d[idx] : 0.0;
            }
    });
    o->bw = [x](const vector<double>& g) {
        vector<double> dx(x->d.size(), 0.0);
        parallel_for(x->r, [&](int i0, int i1) {
            for (int i = i0; i < i1; ++i)
                for (int j = 0; j < x->c; ++j) {
                    size_t idx = (size_t)i * x->c + j;
                    dx[idx] = x->d[idx] > 0 ? g[idx] : 0.0;
                }
        });
        addg(x, dx);
    };
    return o;
}

static TP sigmoid(const TP& x) {
    auto o = mk(x->r, x->c);
    o->in = {x};
    parallel_for(x->r, [&](int i0, int i1) {
        for (int i = i0; i < i1; ++i)
            for (int j = 0; j < x->c; ++j) {
                size_t idx = (size_t)i * x->c + j;
                o->d[idx] = 1.0 / (1.0 + exp(-x->d[idx]));
            }
    });
    o->bw = [x, o](const vector<double>& g) {
        vector<double> dx(x->d.size(), 0.0);
        parallel_for(x->r, [&](int i0, int i1) {
            for (int i = i0; i < i1; ++i)
                for (int j = 0; j < x->c; ++j) {
                    size_t idx = (size_t)i * x->c + j;
                    double s = o->d[idx];
                    dx[idx] = g[idx] * s * (1.0 - s);
                }
        });
        addg(x, dx);
    };
    return o;
}

static TP tanh_act(const TP& x) {
    auto o = mk(x->r, x->c);
    o->in = {x};
    parallel_for(x->r, [&](int i0, int i1) {
        for (int i = i0; i < i1; ++i)
            for (int j = 0; j < x->c; ++j) {
                size_t idx = (size_t)i * x->c + j;
                o->d[idx] = tanh(x->d[idx]);
            }
    });
    o->bw = [x, o](const vector<double>& g) {
        vector<double> dx(x->d.size(), 0.0);
        parallel_for(x->r, [&](int i0, int i1) {
            for (int i = i0; i < i1; ++i)
                for (int j = 0; j < x->c; ++j) {
                    size_t idx = (size_t)i * x->c + j;
                    double t = o->d[idx];
                    dx[idx] = g[idx] * (1.0 - t * t);
                }
        });
        addg(x, dx);
    };
    return o;
}

static TP softmax_row(const TP& x) {
    auto o = mk(x->r, x->c);
    o->in = {x};
    parallel_for(x->r, [&](int i0, int i1) {
        for (int i = i0; i < i1; ++i) {
            double mx = -1e300;
            for (int j = 0; j < x->c; ++j)
                mx = max(mx, x->d[(size_t)i * x->c + j]);
            double sum = 0;
            for (int j = 0; j < x->c; ++j) {
                double e = exp(x->d[(size_t)i * x->c + j] - mx);
                o->d[(size_t)i * x->c + j] = e;
                sum += e;
            }
            for (int j = 0; j < x->c; ++j)
                o->d[(size_t)i * x->c + j] /= sum;
        }
    });
    o->bw = [x, o](const vector<double>& g) {
        vector<double> dx(x->d.size(), 0.0);
        parallel_for(x->r, [&](int i0, int i1) {
            for (int i = i0; i < i1; ++i) {
                double dot = 0;
                for (int j = 0; j < x->c; ++j)
                    dot += g[(size_t)i * x->c + j] * o->d[(size_t)i * x->c + j];
                for (int j = 0; j < x->c; ++j) {
                    double s = o->d[(size_t)i * x->c + j];
                    dx[(size_t)i * x->c + j] = s * (g[(size_t)i * x->c + j] - dot);
                }
            }
        });
        addg(x, dx);
    };
    return o;
}

static TP softmax_mask(const TP& x, const TP& mask) {
    if (x->r != mask->r || x->c != mask->c)
        throw runtime_error("softmax_mask shape mismatch");

    auto o = mk(x->r, x->c);
    o->in = {x};

    parallel_for(x->r, [&](int i0, int i1) {
        for (int i = i0; i < i1; ++i) {
            double mx = -1e300;
            for (int j = 0; j < x->c; ++j) {
                double v = mask->d[(size_t)i * x->c + j] > 0.5
                               ? x->d[(size_t)i * x->c + j]
                               : -1e300;
                mx = max(mx, v);
            }
            double sum = 0;
            for (int j = 0; j < x->c; ++j) {
                double v = mask->d[(size_t)i * x->c + j] > 0.5
                               ? x->d[(size_t)i * x->c + j]
                               : -1e300;
                double e = exp(v - mx);
                o->d[(size_t)i * x->c + j] = e;
                sum += e;
            }
            for (int j = 0; j < x->c; ++j)
                o->d[(size_t)i * x->c + j] /= sum;
        }
    });

    o->bw = [x, o, mask](const vector<double>& g) {
        vector<double> dx(x->d.size(), 0.0);
        parallel_for(x->r, [&](int i0, int i1) {
            for (int i = i0; i < i1; ++i) {
                double dot = 0;
                for (int j = 0; j < x->c; ++j)
                    dot += g[(size_t)i * x->c + j] * o->d[(size_t)i * x->c + j];
                for (int j = 0; j < x->c; ++j) {
                    double s = o->d[(size_t)i * x->c + j];
                    dx[(size_t)i * x->c + j] =
                        mask->d[(size_t)i * x->c + j] > 0.5
                            ? s * (g[(size_t)i * x->c + j] - dot)
                            : 0.0;
                }
            }
        });
        addg(x, dx);
    };

    return o;
}

static TP layernorm(const TP& x, const TP& gamma, const TP& beta, double eps) {
    int R = x->r, C = x->c;
    if ((int)gamma->d.size() != C || (int)beta->d.size() != C)
        throw runtime_error("layernorm shape mismatch");

    auto o = mk(R, C);
    o->in = {x, gamma, beta};

    vector<double> mean(R), invstd(R);
    for (int i = 0; i < R; ++i) {
        double m = 0;
        for (int j = 0; j < C; ++j) m += x->d[(size_t)i * C + j];
        m /= C;
        double v = 0;
        for (int j = 0; j < C; ++j) {
            double d = x->d[(size_t)i * C + j] - m;
            v += d * d;
        }
        v /= C;
        mean[i] = m;
        invstd[i] = 1.0 / sqrt(v + eps);
    }

    for (int i = 0; i < R; ++i)
        for (int j = 0; j < C; ++j) {
            double xn = (x->d[(size_t)i * C + j] - mean[i]) * invstd[i];
            o->d[(size_t)i * C + j] = xn * gamma->d[j] + beta->d[j];
        }

    o->bw = [x, gamma, beta, mean, invstd, R, C](const vector<double>& g) {
        vector<double> dx((size_t)R * C, 0.0);
        vector<double> dgamma(C, 0.0), dbeta(C, 0.0);

        for (int i = 0; i < R; ++i) {
            double sum_dxhat = 0, sum_dxhat_xhat = 0;
            for (int j = 0; j < C; ++j) {
                double xn = (x->d[(size_t)i * C + j] - mean[i]) * invstd[i];
                double dy = g[(size_t)i * C + j];
                double dxhat = dy * gamma->d[j];
                sum_dxhat += dxhat;
                sum_dxhat_xhat += dxhat * xn;
                dgamma[j] += dy * xn;
                dbeta[j] += dy;
            }
            for (int j = 0; j < C; ++j) {
                double xn = (x->d[(size_t)i * C + j] - mean[i]) * invstd[i];
                double dy = g[(size_t)i * C + j];
                double dxhat = dy * gamma->d[j];
                dx[(size_t)i * C + j] =
                    (dxhat - sum_dxhat / C - xn * sum_dxhat_xhat / C) * invstd[i];
            }
        }

        addg(x, dx);
        addg(gamma, dgamma);
        addg(beta, dbeta);
    };

    return o;
}

static TP embedding_t(const TP& table, const TP& idx) {
    int V = table->r, D = table->c;
    int T = (int)idx->d.size();
    auto o = mk(T, D);
    o->in = {table};

    for (int t = 0; t < T; ++t) {
        int id = (int)llround(idx->d[t]);
        if (id < 0 || id >= V) throw runtime_error("embedding index out of range");
        for (int j = 0; j < D; ++j)
            o->d[(size_t)t * D + j] = table->d[(size_t)id * D + j];
    }

    o->bw = [table, idx, T, D](const vector<double>& g) {
        vector<double> dt(table->d.size(), 0.0);
        for (int t = 0; t < T; ++t) {
            int id = (int)llround(idx->d[t]);
            for (int j = 0; j < D; ++j)
                dt[(size_t)id * D + j] += g[(size_t)t * D + j];
        }
        addg(table, dt);
    };

    return o;
}

static TP sum_t(const TP& x, int axis) {
    if (axis == -1) {
        auto o = mk(1, 1);
        double s = 0;
        for (double v : x->d) s += v;
        o->d[0] = s;
        o->in = {x};
        o->bw = [x](const vector<double>& g) {
            vector<double> dx(x->d.size(), g[0]);
            addg(x, dx);
        };
        return o;
    }

    if (axis == 0) {
        int C = x->c;
        auto o = mk(1, C);
        for (int i = 0; i < x->r; ++i)
            for (int j = 0; j < C; ++j)
                o->d[j] += x->d[(size_t)i * C + j];
        o->in = {x};
        o->bw = [x, C](const vector<double>& g) {
            vector<double> dx(x->d.size());
            for (int i = 0; i < x->r; ++i)
                for (int j = 0; j < C; ++j)
                    dx[(size_t)i * C + j] = g[j];
            addg(x, dx);
        };
        return o;
    }

    if (axis == 1) {
        int R = x->r, C = x->c;
        auto o = mk(R, 1);
        for (int i = 0; i < R; ++i) {
            double s = 0;
            for (int j = 0; j < C; ++j) s += x->d[(size_t)i * C + j];
            o->d[i] = s;
        }
        o->in = {x};
        o->bw = [x, C](const vector<double>& g) {
            vector<double> dx(x->d.size());
            for (int i = 0; i < x->r; ++i)
                for (int j = 0; j < C; ++j)
                    dx[(size_t)i * C + j] = g[i];
            addg(x, dx);
        };
        return o;
    }

    throw runtime_error("bad sum axis");
}

static TP mean_t(const TP& x, int axis) {
    double n;
    if (axis == -1) n = (double)x->d.size();
    else if (axis == 0) n = (double)x->r;
    else if (axis == 1) n = (double)x->c;
    else throw runtime_error("bad mean axis");

    auto o = sum_t(x, axis);
    auto inv = scalar(1.0 / n);
    return elem(o, inv, 2);
}

static TP argmax_t(const TP& x, int axis) {
    auto o = mk(axis == -1 ? 1 : x->r, axis == -1 ? 1 : 1);

    if (axis == -1) {
        int bi = 0;
        double bv = -1e300;
        for (int i = 0; i < (int)x->d.size(); ++i) {
            if (x->d[i] > bv) { bv = x->d[i]; bi = i; }
        }
        o->d[0] = (double)bi;
        return o;
    }

    if (axis == 1) {
        int R = x->r, C = x->c;
        auto r = mk(R, 1);
        for (int i = 0; i < R; ++i) {
            int bi = 0;
            double bv = -1e300;
            for (int j = 0; j < C; ++j)
                if (x->d[(size_t)i * C + j] > bv) {
                    bv = x->d[(size_t)i * C + j];
                    bi = j;
                }
            r->d[i] = (double)bi;
        }
        return r;
    }

    if (axis == 0) {
        int R = x->r, C = x->c;
        auto r = mk(1, C);
        for (int j = 0; j < C; ++j) {
            int bi = 0;
            double bv = -1e300;
            for (int i = 0; i < R; ++i)
                if (x->d[(size_t)i * C + j] > bv) {
                    bv = x->d[(size_t)i * C + j];
                    bi = i;
                }
            r->d[j] = (double)bi;
        }
        return r;
    }

    throw runtime_error("bad argmax axis");
}

static TP mse(const TP& p, const TP& t) {
    if (p->r != t->r || p->c != t->c) throw runtime_error("mse shape mismatch");
    auto o = mk(1, 1);
    o->in = {p, t};

    double n = (double)p->d.size();
    double s = 0;
    for (size_t i = 0; i < p->d.size(); ++i) {
        double d = p->d[i] - t->d[i];
        s += d * d;
    }
    o->d[0] = s / n;

    o->bw = [p, t, n](const vector<double>& g) {
        double dl = g[0];
        vector<double> dp(p->d.size()), dt(t->d.size());
        for (size_t i = 0; i < p->d.size(); ++i) {
            double d = p->d[i] - t->d[i];
            dp[i] = dl * 2.0 * d / n;
            dt[i] = -dl * 2.0 * d / n;
        }
        addg(p, dp);
        addg(t, dt);
    };

    return o;
}

static TP cross_entropy(const TP& logits, const TP& target) {
    if (logits->r != target->r || target->c != 1)
        throw runtime_error("cross_entropy expects logits [B,C] target [B,1]");

    int B = logits->r, C = logits->c;
    vector<int> tg(B);
    for (int i = 0; i < B; ++i) {
        int v = (int)llround(target->d[(size_t)i * target->c]);
        if (v < 0 || v >= C) throw runtime_error("target out of range");
        tg[i] = v;
    }

    auto o = mk(1, 1);
    o->in = {logits};

    vector<double> probs((size_t)B * C, 0.0);
    double loss = 0;

    for (int i = 0; i < B; ++i) {
        double mx = -1e300;
        for (int j = 0; j < C; ++j)
            mx = max(mx, logits->d[(size_t)i * C + j]);
        double sum = 0;
        for (int j = 0; j < C; ++j) {
            double e = exp(logits->d[(size_t)i * C + j] - mx);
            probs[(size_t)i * C + j] = e;
            sum += e;
        }
        for (int j = 0; j < C; ++j)
            probs[(size_t)i * C + j] /= sum;
        loss += -log(probs[(size_t)i * C + tg[i]] + 1e-12);
    }

    o->d[0] = loss / B;

    o->bw = [logits, probs, tg, B, C](const vector<double>& g) {
        double dl = g[0] / B;
        vector<double> dx(logits->d.size(), 0.0);
        for (int i = 0; i < B; ++i)
            for (int j = 0; j < C; ++j) {
                double p = probs[(size_t)i * C + j];
                double onehot = (j == tg[i]) ? 1.0 : 0.0;
                dx[(size_t)i * C + j] = dl * (p - onehot);
            }
        addg(logits, dx);
    };

    return o;
}

static void backward(TP loss) {
    vector<TP> topo;
    unordered_set<Tensor*> vis;

    function<void(TP)> dfs = [&](TP t) {
        if (!t || vis.count(t.get())) return;
        vis.insert(t.get());
        for (auto& in : t->in) dfs(in);
        topo.push_back(t);
    };

    dfs(loss);

    // 注意：这里不能把梯度清零，否则 --grad-accum 的多轮累加会被每次
    // backward 冲掉，只剩最后一个 micro-batch 的梯度。清零交给 zero_grad。
    for (auto& t : topo)
        if (t->g.size() != t->d.size()) t->g.assign(t->d.size(), 0.0);

    loss->g.assign(1, 0.0);
    loss->g[0] = 1.0;

    for (int i = (int)topo.size() - 1; i >= 0; --i)
        if (topo[i]->bw) topo[i]->bw(topo[i]->g);
}

static void zero_grad(TP t) {
    vector<TP> st{t};
    unordered_set<Tensor*> vis;

    while (!st.empty()) {
        auto x = st.back();
        st.pop_back();
        if (!x || vis.count(x.get())) continue;
        vis.insert(x.get());
        x->g.assign(x->d.size(), 0.0);
        for (auto& in : x->in) st.push_back(in);
    }
}

static void sgd_step(TP t, double lr) {
    if (t->g.size() != t->d.size()) return;
    for (size_t i = 0; i < t->d.size(); ++i)
        t->d[i] -= lr * t->g[i];
}

// ============================================================
// AdamW
// ============================================================
struct AdamState {
    vector<double> m, v;
    int t = 0;
};

static unordered_map<Tensor*, AdamState> g_adam;

static void adamw_step(const TP& t, double lr, double beta1, double beta2, double eps, double wd) {
    if (t->g.size() != t->d.size()) return;

    auto& st = g_adam[t.get()];
    if (st.m.size() != t->d.size()) {
        st.m.assign(t->d.size(), 0.0);
        st.v.assign(t->d.size(), 0.0);
        st.t = 0;
    }

    st.t += 1;
    double bc1 = 1.0 - pow(beta1, st.t);
    double bc2 = 1.0 - pow(beta2, st.t);

    for (size_t i = 0; i < t->d.size(); ++i) {
        double g = t->g[i];
        st.m[i] = beta1 * st.m[i] + (1.0 - beta1) * g;
        st.v[i] = beta2 * st.v[i] + (1.0 - beta2) * g * g;
        double mh = st.m[i] / bc1;
        double vh = st.v[i] / bc2;
        t->d[i] -= lr * (mh / (sqrt(vh) + eps) + wd * t->d[i]);
    }
}

static double grad_norm_sq(const TP& t) {
    double s = 0;
    for (double g : t->g) s += g * g;
    return s;
}

static void scale_grad(const TP& t, double s) {
    for (double& g : t->g) g *= s;
}

// ============================================================
// Lua-like value
// ============================================================
struct Value;
struct Table;
struct Closure;
struct Env;
using VP = shared_ptr<Value>;
using TabP = shared_ptr<Table>;
using EnvP = shared_ptr<Env>;

enum class VT { NIL, BOOL, NUM, STR, TAB, FUNC, TEN };

struct Value {
    VT t = VT::NIL;
    bool b = false;
    double n = 0;
    string s;
    TabP tab;
    shared_ptr<Closure> fn;
    TP ten;

    static VP nil() {
        return make_shared<Value>();
    }

    static VP boolean(bool b) {
        auto v = make_shared<Value>();
        v->t = VT::BOOL;
        v->b = b;
        return v;
    }

    static VP num(double n) {
        auto v = make_shared<Value>();
        v->t = VT::NUM;
        v->n = n;
        return v;
    }

    static VP str(const string& s) {
        auto v = make_shared<Value>();
        v->t = VT::STR;
        v->s = s;
        return v;
    }

    static VP table(TabP t) {
        auto v = make_shared<Value>();
        v->t = VT::TAB;
        v->tab = t;
        return v;
    }

    static VP func(shared_ptr<Closure> c) {
        auto v = make_shared<Value>();
        v->t = VT::FUNC;
        v->fn = c;
        return v;
    }

    static VP tensor(TP t) {
        auto v = make_shared<Value>();
        v->t = VT::TEN;
        v->ten = t;
        return v;
    }
};

struct Table {
    vector<VP> arr;
    unordered_map<string, VP> hash;
};

struct Closure {
    vector<string> params;
    shared_ptr<struct BlockStmt> body;
    EnvP env;
    function<VP(const vector<VP>&)> native;
    bool is_native = false;
};

struct Env : enable_shared_from_this<Env> {
    unordered_map<string, VP> vars;
    EnvP parent;

    VP get(const string& name) {
        auto it = vars.find(name);
        if (it != vars.end()) return it->second;
        if (parent) return parent->get(name);
        return Value::nil();
    }

    void define(const string& name, VP v) {
        vars[name] = std::move(v);
    }

    void assign(const string& name, VP v) {
        Env* e = this;
        while (e) {
            auto it = e->vars.find(name);
            if (it != e->vars.end()) {
                it->second = std::move(v);
                return;
            }
            e = e->parent.get();
        }
        vars[name] = std::move(v);
    }
};

// ============================================================
// Lexer
// ============================================================
enum class TK { NUM, STR, NAME, SYM, END };

struct Token {
    TK k = TK::END;
    string s;
    double n = 0;
    int line = 1;
};

static vector<Token> lex(const string& src) {
    vector<Token> out;
    size_t i = 0;
    int line = 1;

    auto is_id0 = [](char c) {
        return isalpha((unsigned char)c) || c == '_';
    };
    auto is_id = [](char c) {
        return isalnum((unsigned char)c) || c == '_';
    };

    while (i < src.size()) {
        char c = src[i];

        if (c == '\n') {
            ++line;
            ++i;
            continue;
        }

        if (isspace((unsigned char)c)) {
            ++i;
            continue;
        }

        if (c == '-' && i + 1 < src.size() && src[i + 1] == '-') {
            i += 2;
            if (i + 1 < src.size() && src[i] == '[' && src[i + 1] == '[') {
                i += 2;
                while (i + 1 < src.size() &&
                       !(src[i] == ']' && src[i + 1] == ']')) {
                    if (src[i] == '\n') ++line;
                    ++i;
                }
                if (i + 1 < src.size()) i += 2;
            } else {
                while (i < src.size() && src[i] != '\n') ++i;
            }
            continue;
        }

        if (isdigit((unsigned char)c) ||
            (c == '.' && i + 1 < src.size() &&
             isdigit((unsigned char)src[i + 1]))) {
            size_t j = i;
            bool has_dot = false;

            while (j < src.size()) {
                char ch = src[j];
                if (isdigit((unsigned char)ch)) {
                    ++j;
                } else if (ch == '.' && !has_dot) {
                    has_dot = true;
                    ++j;
                } else {
                    break;
                }
            }

            if (j < src.size() && (src[j] == 'e' || src[j] == 'E')) {
                size_t k = j + 1;
                if (k < src.size() && (src[k] == '+' || src[k] == '-')) ++k;
                if (k < src.size() && isdigit((unsigned char)src[k])) {
                    while (k < src.size() && isdigit((unsigned char)src[k])) ++k;
                    j = k;
                }
            }

            string t = src.substr(i, j - i);
            out.push_back({TK::NUM, t, stod(t), line});
            i = j;
            continue;
        }

        if (is_id0(c)) {
            size_t j = i;
            while (j < src.size() && is_id(src[j])) ++j;
            out.push_back({TK::NAME, src.substr(i, j - i), 0, line});
            i = j;
            continue;
        }

        if (c == '"' || c == '\'') {
            char q = c;
            ++i;
            string s;

            while (i < src.size() && src[i] != q) {
                if (src[i] == '\\' && i + 1 < src.size()) {
                    char e = src[++i];
                    if (e == 'n') s.push_back('\n');
                    else if (e == 't') s.push_back('\t');
                    else if (e == 'r') s.push_back('\r');
                    else s.push_back(e);
                    ++i;
                } else {
                    if (src[i] == '\n') ++line;
                    s.push_back(src[i++]);
                }
            }

            if (i >= src.size() || src[i] != q) {
                throw runtime_error("line " + to_string(line) +
                                    ": unterminated string");
            }

            ++i;
            out.push_back({TK::STR, s, 0, line});
            continue;
        }

        auto two = [&](const char* p) {
            if (src.compare(i, 2, p) == 0) {
                out.push_back({TK::SYM, p, 0, line});
                i += 2;
                return true;
            }
            return false;
        };

        if (two("==")) continue;
        if (two("~=")) continue;
        if (two("<=")) continue;
        if (two(">=")) continue;
        if (two("..")) continue;

        out.push_back({TK::SYM, string(1, c), 0, line});
        ++i;
    }

    out.push_back({TK::END, "", 0, line});
    return out;
}

// ============================================================
// AST
// ============================================================
struct Expr {
    virtual ~Expr() = default;
    int line = 0;
};

struct Stmt {
    virtual ~Stmt() = default;
    int line = 0;
};

using EP = shared_ptr<Expr>;
using SP = shared_ptr<Stmt>;

struct NilE : Expr {};

struct BoolE : Expr {
    bool v = false;
};

struct NumE : Expr {
    double v = 0;
};

struct StrE : Expr {
    string v;
};

struct VarE : Expr {
    string name;
};

struct TableE : Expr {
    vector<pair<EP, EP>> fields;
};

struct FuncE : Expr {
    vector<string> params;
    shared_ptr<struct BlockStmt> body;
};

struct UnE : Expr {
    string op;
    EP e;
};

struct BinE : Expr {
    string op;
    EP l, r;

    BinE() = default;

    BinE(string o, EP a, EP b)
        : op(std::move(o)), l(std::move(a)), r(std::move(b)) {}
};

struct IndexE : Expr {
    EP obj;
    EP key;
};

struct CallE : Expr {
    EP callee;
    string method;
    vector<EP> args;
};

struct LocalS : Stmt {
    string name;
    EP init;
};

struct AssignS : Stmt {
    EP target;
    EP value;
};

struct ExprS : Stmt {
    EP e;
};

struct BlockStmt : Stmt {
    vector<SP> stmts;
};

struct IfS : Stmt {
    EP cond;
    SP then_b;
    SP else_b;
};

struct WhileS : Stmt {
    EP cond;
    SP body;
};

struct ForS : Stmt {
    string var;
    EP start, stop, step;
    SP body;
};

struct ReturnS : Stmt {
    EP e;
};

struct BreakS : Stmt {};

struct DoS : Stmt {
    SP body;
};

// ============================================================
// Parser
// ============================================================
struct Parser {
    vector<Token> ts;
    size_t p = 0;

    explicit Parser(vector<Token> t) : ts(std::move(t)) {}

    Token& peek(size_t o = 0) { return ts[p + o]; }
    bool end() { return peek().k == TK::END; }

    // 关键修复：原来只排除 NUM，于是字符串字面量 "-" / ")" / "+" 会被
    // 当成运算符 token 匹配掉，导致 print("-") 直接解析失败。
    bool is(const string& s) {
        auto k = peek().k;
        if (k != TK::SYM && k != TK::NAME) return false;
        return peek().s == s;
    }

    bool m(const string& s) {
        if (is(s)) {
            ++p;
            return true;
        }
        return false;
    }

    void ex(const string& s) {
        if (!m(s)) {
            throw runtime_error("line " + to_string(peek().line) +
                                ": expect '" + s + "', got '" + peek().s + "'");
        }
    }

    string id() {
        if (peek().k != TK::NAME) {
            throw runtime_error("line " + to_string(peek().line) +
                                ": expect name");
        }
        return ts[p++].s;
    }

    EP parse_expr() { return parse_or(); }

    EP parse_or() {
        auto l = parse_and();
        while (m("or")) {
            auto r = parse_and();
            auto e = make_shared<BinE>();
            e->op = "or";
            e->l = l;
            e->r = r;
            e->line = l->line;
            l = e;
        }
        return l;
    }

    EP parse_and() {
        auto l = parse_cmp();
        while (m("and")) {
            auto r = parse_cmp();
            auto e = make_shared<BinE>();
            e->op = "and";
            e->l = l;
            e->r = r;
            e->line = l->line;
            l = e;
        }
        return l;
    }

    EP parse_cmp() {
        auto l = parse_concat();
        while (true) {
            string op;
            if (m("<")) op = "<";
            else if (m("<=")) op = "<=";
            else if (m(">")) op = ">";
            else if (m(">=")) op = ">=";
            else if (m("==")) op = "==";
            else if (m("~=")) op = "~=";
            else break;

            auto r = parse_concat();
            auto e = make_shared<BinE>();
            e->op = op;
            e->l = l;
            e->r = r;
            e->line = l->line;
            l = e;
        }
        return l;
    }

    EP parse_concat() {
        auto l = parse_add();
        if (m("..")) {
            auto r = parse_concat();
            auto e = make_shared<BinE>();
            e->op = "..";
            e->l = l;
            e->r = r;
            e->line = l->line;
            return e;
        }
        return l;
    }

    EP parse_add() {
        auto l = parse_mul();
        while (true) {
            string op;
            if (m("+")) op = "+";
            else if (m("-")) op = "-";
            else break;

            auto r = parse_mul();
            auto e = make_shared<BinE>();
            e->op = op;
            e->l = l;
            e->r = r;
            e->line = l->line;
            l = e;
        }
        return l;
    }

    EP parse_mul() {
        auto l = parse_unary();
        while (true) {
            string op;
            if (m("*")) op = "*";
            else if (m("/")) op = "/";
            else if (m("%")) op = "%";
            else break;

            auto r = parse_unary();
            auto e = make_shared<BinE>();
            e->op = op;
            e->l = l;
            e->r = r;
            e->line = l->line;
            l = e;
        }
        return l;
    }

    EP parse_unary() {
        if (m("not")) {
            auto e = make_shared<UnE>();
            e->op = "not";
            e->e = parse_unary();
            e->line = e->e->line;
            return e;
        }

        if (m("-")) {
            auto e = make_shared<UnE>();
            e->op = "-";
            e->e = parse_unary();
            e->line = e->e->line;
            return e;
        }

        if (m("#")) {
            auto e = make_shared<UnE>();
            e->op = "#";
            e->e = parse_unary();
            e->line = e->e->line;
            return e;
        }

        return parse_pow();
    }

    EP parse_pow() {
        auto l = parse_postfix();
        if (m("^")) {
            auto r = parse_unary();
            auto e = make_shared<BinE>();
            e->op = "^";
            e->l = l;
            e->r = r;
            e->line = l->line;
            return e;
        }
        return l;
    }

    EP parse_postfix() {
        auto e = parse_primary();
        while (true) {
            if (m(".")) {
                string name = id();
                auto k = make_shared<StrE>();
                k->v = name;
                k->line = e->line;
                auto ix = make_shared<IndexE>();
                ix->obj = e;
                ix->key = k;
                ix->line = e->line;
                e = ix;
            } else if (m("[")) {
                auto k = parse_expr();
                ex("]");
                auto ix = make_shared<IndexE>();
                ix->obj = e;
                ix->key = k;
                ix->line = e->line;
                e = ix;
            } else if (m(":")) {
                string name = id();
                ex("(");
                vector<EP> args;
                if (!is(")")) {
                    do {
                        args.push_back(parse_expr());
                    } while (m(","));
                }
                ex(")");
                auto c = make_shared<CallE>();
                c->callee = e;
                c->method = name;
                c->args = args;
                c->line = e->line;
                e = c;
            } else if (m("(")) {
                vector<EP> args;
                if (!is(")")) {
                    do {
                        args.push_back(parse_expr());
                    } while (m(","));
                }
                ex(")");
                auto c = make_shared<CallE>();
                c->callee = e;
                c->args = args;
                c->line = e->line;
                e = c;
            } else {
                break;
            }
        }
        return e;
    }

    EP parse_primary() {
        if (peek().k == TK::NUM) {
            auto t = ts[p++];
            auto e = make_shared<NumE>();
            e->v = t.n;
            e->line = t.line;
            return e;
        }

        if (peek().k == TK::STR) {
            auto t = ts[p++];
            auto e = make_shared<StrE>();
            e->v = t.s;
            e->line = t.line;
            return e;
        }

        if (m("nil")) {
            auto e = make_shared<NilE>();
            e->line = peek().line;
            return e;
        }

        if (m("true")) {
            auto e = make_shared<BoolE>();
            e->v = true;
            e->line = peek().line;
            return e;
        }

        if (m("false")) {
            auto e = make_shared<BoolE>();
            e->v = false;
            e->line = peek().line;
            return e;
        }

        if (m("function")) {
            ex("(");
            vector<string> params;
            if (!is(")")) {
                do {
                    params.push_back(id());
                } while (m(","));
            }
            ex(")");
            auto body = parse_body();
            auto e = make_shared<FuncE>();
            e->params = params;
            e->body = body;
            return e;
        }

        if (peek().k == TK::NAME) {
            auto t = ts[p++];
            auto e = make_shared<VarE>();
            e->name = t.s;
            e->line = t.line;
            return e;
        }

        if (m("(")) {
            auto e = parse_expr();
            ex(")");
            return e;
        }

        if (m("{")) {
            auto e = make_shared<TableE>();
            while (!is("}") && !end()) {
                EP key, val;
                if (m("[")) {
                    key = parse_expr();
                    ex("]");
                    ex("=");
                    val = parse_expr();
                } else if (peek().k == TK::NAME && peek(1).k == TK::SYM && peek(1).s == "=") {
                    string name = id();
                    ex("=");
                    auto k = make_shared<StrE>();
                    k->v = name;
                    key = k;
                    val = parse_expr();
                } else {
                    val = parse_expr();
                    auto k = make_shared<NumE>();
                    k->v = (double)(e->fields.size() + 1);
                    key = k;
                }
                e->fields.push_back({key, val});
                if (!m(",") && !m(";")) break;
            }
            ex("}");
            return e;
        }

        throw runtime_error("line " + to_string(peek().line) +
                            ": unexpected token '" + peek().s + "'");
    }

    // 解析语句序列，遇到任一终止词停下（不消费）
    shared_ptr<BlockStmt> parse_body_until(const vector<string>& terms) {
        auto b = make_shared<BlockStmt>();
        while (!end()) {
            bool stop = false;
            for (auto& t : terms)
                if (is(t)) { stop = true; break; }
            if (stop) break;
            b->stmts.push_back(parse_stmt());
        }
        return b;
    }

    // Lua 风格：function / if-then 的块体不写 do
    shared_ptr<BlockStmt> parse_body() {
        auto b = parse_body_until({"end", "else", "elseif"});
        ex("end");
        return b;
    }

    shared_ptr<BlockStmt> parse_block() {
        ex("do");
        auto b = make_shared<BlockStmt>();
        while (!is("end") && !end()) {
            b->stmts.push_back(parse_stmt());
        }
        ex("end");
        return b;
    }

    SP parse_stmt() {
        if (m("local")) {
            if (m("function")) {
                string name = id();
                ex("(");
                vector<string> params;
                if (!is(")")) {
                    do {
                        params.push_back(id());
                    } while (m(","));
                }
                ex(")");
                auto body = parse_body();
                auto fn = make_shared<FuncE>();
                fn->params = params;
                fn->body = body;
                auto s = make_shared<LocalS>();
                s->name = name;
                s->init = fn;
                return s;
            }

            string name = id();
            EP init;
            if (m("=")) init = parse_expr();
            else init = make_shared<NilE>();

            auto s = make_shared<LocalS>();
            s->name = name;
            s->init = init;
            return s;
        }

        if (m("function")) {
            string base = id();
            auto base_e = make_shared<VarE>();
            base_e->name = base;
            EP target = base_e;

            bool method = false;

            while (true) {
                if (m(".")) {
                    string name = id();
                    auto k = make_shared<StrE>();
                    k->v = name;
                    auto ix = make_shared<IndexE>();
                    ix->obj = target;
                    ix->key = k;
                    target = ix;
                } else if (m(":")) {
                    string name = id();
                    auto k = make_shared<StrE>();
                    k->v = name;
                    auto ix = make_shared<IndexE>();
                    ix->obj = target;
                    ix->key = k;
                    target = ix;
                    method = true;
                    break;
                } else {
                    break;
                }
            }

            ex("(");
            vector<string> params;
            if (method) params.push_back("self");
            if (!is(")")) {
                do {
                    params.push_back(id());
                } while (m(","));
            }
            ex(")");

            auto body = parse_body();
            auto fn = make_shared<FuncE>();
            fn->params = params;
            fn->body = body;

            auto s = make_shared<AssignS>();
            s->target = target;
            s->value = fn;
            return s;
        }

        if (m("if")) {
            auto cond = parse_expr();
            ex("then");
            auto then_b = parse_body_until({"end", "else", "elseif"});

            vector<shared_ptr<IfS>> chain;
            while (m("elseif")) {
                auto c2 = parse_expr();
                ex("then");
                auto s2 = make_shared<IfS>();
                s2->cond = c2;
                s2->then_b = parse_body_until({"end", "else", "elseif"});
                chain.push_back(s2);
            }

            SP else_b;
            if (m("else")) {
                else_b = parse_body_until({"end"});
            }
            ex("end");

            // elseif 链从后往前挂到 else_b 上
            for (int i = (int)chain.size() - 1; i >= 0; --i) {
                chain[i]->else_b = else_b;
                else_b = chain[i];
            }

            auto s = make_shared<IfS>();
            s->cond = cond;
            s->then_b = then_b;
            s->else_b = else_b;
            return s;
        }

        if (m("while")) {
            auto cond = parse_expr();
            auto body = parse_block();
            auto s = make_shared<WhileS>();
            s->cond = cond;
            s->body = body;
            return s;
        }

        if (m("for")) {
            string var = id();
            ex("=");
            auto start = parse_expr();
            ex(",");
            auto stop = parse_expr();

            EP step;
            if (m(",")) {
                step = parse_expr();
            } else {
                auto n = make_shared<NumE>();
                n->v = 1.0;
                step = n;
            }

            auto body = parse_block();
            auto s = make_shared<ForS>();
            s->var = var;
            s->start = start;
            s->stop = stop;
            s->step = step;
            s->body = body;
            return s;
        }

        if (m("return")) {
            auto s = make_shared<ReturnS>();
            if (!is("end") && !is(";") && !is("}")) {
                s->e = parse_expr();
            }
            m(";");
            return s;
        }

        if (m("break")) {
            m(";");
            return make_shared<BreakS>();
        }

        if (m("do")) {
            auto b = make_shared<BlockStmt>();
            while (!is("end") && !end()) {
                b->stmts.push_back(parse_stmt());
            }
            ex("end");
            auto s = make_shared<DoS>();
            s->body = b;
            return s;
        }

        auto e = parse_expr();
        if (m("=")) {
            auto v = parse_expr();
            auto s = make_shared<AssignS>();
            s->target = e;
            s->value = v;
            return s;
        }

        m(";");
        auto s = make_shared<ExprS>();
        s->e = e;
        return s;
    }

    shared_ptr<BlockStmt> parse_program() {
        auto b = make_shared<BlockStmt>();
        while (!end()) {
            b->stmts.push_back(parse_stmt());
        }
        return b;
    }
};

// ============================================================
// Interpreter
// ============================================================
struct ReturnSig {
    VP v;
};

struct BreakSig {};

struct Interp {
    EnvP root;

    Interp() {
        root = make_shared<Env>();
        install_builtins();
    }

    static bool truthy(const VP& v) {
        if (!v || v->t == VT::NIL) return false;
        if (v->t == VT::BOOL) return v->b;
        return true;
    }

    static string tostr(const VP& v) {
        if (!v || v->t == VT::NIL) return "nil";
        if (v->t == VT::BOOL) return v->b ? "true" : "false";
        if (v->t == VT::NUM) {
            ostringstream oss;
            oss << v->n;
            return oss.str();
        }
        if (v->t == VT::STR) return v->s;
        if (v->t == VT::TAB) return "table";
        if (v->t == VT::FUNC) return "function";
        if (v->t == VT::TEN) return "tensor";
        return "?";
    }

    // 数字参数：既接受字面量数字，也接受 1x1 张量
    static double numv(const VP& v) {
        if (!v) throw runtime_error("number expected, got nil");
        if (v->t == VT::NUM) return v->n;
        if (v->t == VT::TEN) return sv(v->ten);
        if (v->t == VT::BOOL) return v->b ? 1.0 : 0.0;
        if (v->t == VT::STR) return stod(v->s);
        throw runtime_error("number expected, got " + tostr(v));
    }

    VP native(function<VP(const vector<VP>&)> fn) {
        auto c = make_shared<Closure>();
        c->is_native = true;
        c->native = std::move(fn);
        return Value::func(c);
    }

    void install_builtins() {
        root->define("print", native([](const vector<VP>& a) {
            for (size_t i = 0; i < a.size(); ++i) {
                if (i) cout << "\t";
                auto& v = a[i];
                if (v->t == VT::TEN) {
                    auto t = v->ten;
                    cout << "Tensor(" << t->r << "x" << t->c << ")\n";
                    for (int r = 0; r < t->r; ++r) {
                        for (int c = 0; c < t->c; ++c) {
                            cout << setw(9) << fixed << setprecision(4)
                                 << t->d[(size_t)r * t->c + c];
                        }
                        cout << "\n";
                    }
                } else {
                    cout << tostr(v);
                }
            }
            cout << "\n";
            return Value::nil();
        }));

        root->define("tostring", native([](const vector<VP>& a) {
            return Value::str(a.empty() ? "" : tostr(a[0]));
        }));

        root->define("set_threads", native([](const vector<VP>& a) {
            if (a.empty()) return Value::num(get_threads());
            int n = (int)numv(a[0]);
            set_threads(n);
            return Value::num(get_threads());
        }));

        root->define("get_threads", native([](const vector<VP>&) {
            return Value::num(get_threads());
        }));

        auto tensor_tab = make_shared<Table>();

        tensor_tab->hash["zeros"] = native([](const vector<VP>& a) {
            if (a.size() != 2) throw runtime_error("zeros(r,c)");
            int r = (int)numv(a[0]);
            int c = (int)numv(a[1]);
            return Value::tensor(mk(r, c));
        });

        tensor_tab->hash["ones"] = native([](const vector<VP>& a) {
            if (a.size() != 2) throw runtime_error("ones(r,c)");
            int r = (int)numv(a[0]);
            int c = (int)numv(a[1]);
            auto t = mk(r, c);
            for (double& v : t->d) v = 1.0;
            return Value::tensor(t);
        });

        tensor_tab->hash["randn"] = native([](const vector<VP>& a) {
            if (a.size() != 2) throw runtime_error("randn(r,c)");
            int r = (int)numv(a[0]);
            int c = (int)numv(a[1]);
            auto t = mk(r, c);
            normal_distribution<double> nd(0.0, 0.5);
            for (double& v : t->d) v = nd(rng);
            return Value::tensor(t);
        });

        tensor_tab->hash["from"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::TAB) {
                throw runtime_error("tensor.from(table)");
            }

            auto tab = a[0]->tab;
            if (tab->arr.empty()) return Value::tensor(mk(0, 0));

            bool nested = tab->arr[0]->t == VT::TAB;

            if (!nested) {
                int C = (int)tab->arr.size();
                vector<double> d(C);
                for (int j = 0; j < C; ++j) {
                    d[j] = tab->arr[j]->n;
                }
                return Value::tensor(leaf(1, C, d));
            }

            int R = (int)tab->arr.size();
            int C = -1;
            vector<double> d;

            for (int i = 0; i < R; ++i) {
                auto row = tab->arr[i]->tab;
                if (!row) throw runtime_error("bad 2D table");
                int rc = (int)row->arr.size();
                if (C < 0) C = rc;
                if (rc != C) throw runtime_error("row length mismatch");
                for (int j = 0; j < rc; ++j) {
                    d.push_back(row->arr[j]->n);
                }
            }

            return Value::tensor(leaf(R, C, d));
        });

        root->define("tensor", Value::table(tensor_tab));
        root->define("torch", Value::table(tensor_tab));

        auto tab_tab = make_shared<Table>();
        tab_tab->hash["insert"] = native([](const vector<VP>& a) {
            if (a.size() < 2 || a[0]->t != VT::TAB) {
                throw runtime_error("table.insert");
            }
            a[0]->tab->arr.push_back(a[1]);
            return Value::nil();
        });

        tab_tab->hash["remove"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::TAB) throw runtime_error("table.remove");
            auto& arr = a[0]->tab->arr;
            if (arr.empty()) return Value::nil();
            auto last = arr.back();
            arr.pop_back();
            return last;
        });

        tab_tab->hash["concat"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::TAB) throw runtime_error("table.concat");
            string sep = a.size() > 1 ? tostr(a[1]) : "";
            string out;
            auto& arr = a[0]->tab->arr;
            for (size_t i = 0; i < arr.size(); ++i) {
                if (i) out += sep;
                out += tostr(arr[i]);
            }
            return Value::str(out);
        });

        // 词表反查用：按 hash 键取（vocab.load_map 的逆表）
        tab_tab->hash["get"] = native([](const vector<VP>& a) {
            if (a.size() < 2 || a[0]->t != VT::TAB) throw runtime_error("table.get");
            auto& h = a[0]->tab->hash;
            auto it = h.find(tostr(a[1]));
            return it == h.end() ? Value::nil() : it->second;
        });
        root->define("table", Value::table(tab_tab));

        auto math_tab = make_shared<Table>();

        auto m1 = [this](double(*f)(double)) {
            return native([f](const vector<VP>& a) {
                if (a.empty() || a[0]->t != VT::NUM)
                    throw runtime_error("math: number expected");
                return Value::num(f(a[0]->n));
            });
        };

        math_tab->hash["exp"] = m1(exp);
        math_tab->hash["log"] = m1(log);
        math_tab->hash["sqrt"] = m1(sqrt);
        math_tab->hash["abs"] = m1(fabs);
        math_tab->hash["floor"] = m1(floor);
        math_tab->hash["ceil"] = m1(ceil);
        math_tab->hash["sin"] = m1(sin);
        math_tab->hash["cos"] = m1(cos);
        root->define("math", Value::table(math_tab));

        auto wrap1 = [&](TP(*fn)(const TP&)) {
            return native([fn](const vector<VP>& a) {
                if (a.empty() || a[0]->t != VT::TEN) {
                    throw runtime_error("tensor arg required");
                }
                return Value::tensor(fn(a[0]->ten));
            });
        };

        root->define("relu", wrap1(relu));
        root->define("sigmoid", wrap1(sigmoid));
        root->define("tanh", wrap1(tanh_act));
        root->define("softmax", wrap1(softmax_row));
        root->define("transpose", wrap1(transpose));

        root->define("matmul", native([](const vector<VP>& a) {
            return Value::tensor(matmul(a[0]->ten, a[1]->ten));
        }));

        root->define("reshape", native([](const vector<VP>& a) {
            return Value::tensor(
                reshape_t(a[0]->ten,
                          (int)numv(a[1]),
                          (int)numv(a[2]))
            );
        }));

        root->define("slice", native([](const vector<VP>& a) {
            return Value::tensor(
                slice_t(
                    a[0]->ten,
                    (int)numv(a[1]),
                    (int)numv(a[2]),
                    (int)numv(a[3]),
                    (int)numv(a[4])
                )
            );
        }));

        root->define("cat", native([](const vector<VP>& a) {
            return Value::tensor(
                cat_t(a[0]->ten, a[1]->ten, (int)numv(a[2]))
            );
        }));

        root->define("sum", native([](const vector<VP>& a) {
            return Value::tensor(sum_t(a[0]->ten, (int)numv(a[1])));
        }));

        root->define("mean", native([](const vector<VP>& a) {
            return Value::tensor(mean_t(a[0]->ten, (int)numv(a[1])));
        }));

        root->define("argmax", native([](const vector<VP>& a) {
            return Value::tensor(argmax_t(a[0]->ten, (int)numv(a[1])));
        }));

        root->define("softmax_mask", native([](const vector<VP>& a) {
            return Value::tensor(softmax_mask(a[0]->ten, a[1]->ten));
        }));

        root->define("layernorm", native([](const vector<VP>& a) {
            double eps = a.size() > 3 ? numv(a[3]) : 1e-5;
            return Value::tensor(
                layernorm(a[0]->ten, a[1]->ten, a[2]->ten, eps)
            );
        }));

        root->define("embedding", native([](const vector<VP>& a) {
            return Value::tensor(embedding_t(a[0]->ten, a[1]->ten));
        }));

        root->define("mse", native([](const vector<VP>& a) {
            return Value::tensor(mse(a[0]->ten, a[1]->ten));
        }));

        root->define("cross_entropy", native([](const vector<VP>& a) {
            return Value::tensor(cross_entropy(a[0]->ten, a[1]->ten));
        }));

        root->define("backward", native([](const vector<VP>& a) {
            backward(a[0]->ten);
            return Value::nil();
        }));

        root->define("zero_grad", native([](const vector<VP>& a) {
            zero_grad(a[0]->ten);
            return Value::nil();
        }));

        root->define("sgd_step", native([](const vector<VP>& a) {
            sgd_step(a[0]->ten, a[1]->n);
            return Value::nil();
        }));

        root->define("adamw_step", native([](const vector<VP>& a) {
            adamw_step(
                a[0]->ten,
                a[1]->n,
                a[2]->n,
                a[3]->n,
                a[4]->n,
                a[5]->n
            );
            return Value::nil();
        }));

        root->define("grad_norm_sq", native([](const vector<VP>& a) {
            return Value::num(grad_norm_sq(a[0]->ten));
        }));

        root->define("scale_grad", native([](const vector<VP>& a) {
            scale_grad(a[0]->ten, a[1]->n);
            return Value::nil();
        }));

        // ================= 文件 IO =================
        // 原版本一个读文件的能力都没有，所以脚本侧永远拿不到 vocab.txt
        auto io_tab = make_shared<Table>();

        io_tab->hash["exists"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.exists(path)");
            return Value::boolean(path_exists(a[0]->s));
        });

        io_tab->hash["is_file"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.is_file(path)");
            return Value::boolean(path_is_file(a[0]->s));
        });

        io_tab->hash["is_dir"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.is_dir(path)");
            return Value::boolean(path_is_dir(a[0]->s));
        });

        io_tab->hash["abs"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.abs(path)");
            return Value::str(path_abs(a[0]->s));
        });

        io_tab->hash["mkdir"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.mkdir(path)");
            return Value::boolean(path_make_dirs(a[0]->s));
        });

        io_tab->hash["size"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.size(path)");
            return Value::num((double)path_size(a[0]->s));
        });

        io_tab->hash["read_text"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.read_text(path)");
            ifstream in(a[0]->s, ios::binary);
            if (!in) throw runtime_error("cannot open: " + a[0]->s);
            ostringstream ss;
            ss << in.rdbuf();
            return Value::str(ss.str());
        });

        io_tab->hash["write_text"] = native([](const vector<VP>& a) {
            if (a.size() < 2 || a[0]->t != VT::STR) throw runtime_error("io.write_text(path, text)");
            ofstream out(a[0]->s, ios::binary | ios::trunc);
            if (!out) throw runtime_error("cannot write: " + a[0]->s);
            out << tostr(a[1]);
            out.close();
            return Value::boolean(true);
        });

        io_tab->hash["lines"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.lines(path)");
            ifstream in(a[0]->s);
            if (!in) throw runtime_error("cannot open: " + a[0]->s);
            auto tb = make_shared<Table>();
            string line;
            while (getline(in, line)) {
                if (!line.empty() && line.back() == '\r') line.pop_back();
                tb->arr.push_back(Value::str(line));
            }
            return Value::table(tb);
        });

        // 权重存档：小端 + ZNPC 魔数，r/c/double[]
        io_tab->hash["save_params"] = native([](const vector<VP>& a) {
            if (a.size() < 2 || a[0]->t != VT::STR || a[1]->t != VT::TAB)
                throw runtime_error("io.save_params(path, params)");
            path_make_dirs(path_parent(a[0]->s));
            ofstream out(a[0]->s, ios::binary | ios::trunc);
            if (!out) throw runtime_error("cannot write: " + a[0]->s);
            out.write("ZNPC", 4);
            int32_t n = (int32_t)a[1]->tab->arr.size();
            out.write((const char*)&n, sizeof(int32_t));
            for (auto& v : a[1]->tab->arr) {
                if (v->t != VT::TEN) throw runtime_error("save_params: element is not a tensor");
                TP t = v->ten;
                int32_t r = t->r, c = t->c;
                out.write((const char*)&r, sizeof(int32_t));
                out.write((const char*)&c, sizeof(int32_t));
                out.write((const char*)t->d.data(), (streamsize)(t->d.size() * sizeof(double)));
            }
            out.close();
            return Value::boolean(true);
        });

        io_tab->hash["load_params"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("io.load_params(path)");
            ifstream in(a[0]->s, ios::binary);
            if (!in) throw runtime_error("cannot open: " + a[0]->s);
            char magic[4] = {0};
            in.read(magic, 4);
            if (memcmp(magic, "ZNPC", 4) != 0) throw runtime_error("bad checkpoint magic: " + a[0]->s);
            int32_t n = 0;
            in.read((char*)&n, sizeof(int32_t));
            if (n < 0 || n > 100000) throw runtime_error("bad tensor count");
            auto tb = make_shared<Table>();
            for (int32_t i = 0; i < n; ++i) {
                int32_t r = 0, c = 0;
                in.read((char*)&r, sizeof(int32_t));
                in.read((char*)&c, sizeof(int32_t));
                auto t = mk(r, c);
                in.read((char*)t->d.data(), (streamsize)((size_t)r * c * sizeof(double)));
                if (!in) throw runtime_error("checkpoint truncated at tensor " + to_string(i));
                tb->arr.push_back(Value::tensor(t));
            }
            return Value::table(tb);
        });

        // ================= string（原版没有任何字符串库，连 sub 都没有）=================
        auto str_tab = make_shared<Table>();

        str_tab->hash["sub"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("string.sub(s, i[, j])");
            const string& s = a[0]->s;
            int len = (int)s.size();
            int i = a.size() > 1 ? (int)numv(a[1]) : 1;
            int j = a.size() > 2 ? (int)numv(a[2]) : len;
            if (i < 0) i = len + i + 1;
            if (j < 0) j = len + j + 1;
            if (i < 1) i = 1;
            if (i > len) return Value::str("");
            if (j > len) j = len;
            if (j < i) return Value::str("");
            return Value::str(s.substr(i - 1, j - i + 1));
        });

        str_tab->hash["len"] = native([](const vector<VP>& a) {
            if (a.empty()) throw runtime_error("string.len(s)");
            return Value::num((double)tostr(a[0]).size());
        });

        // 纯文本查找，返回 1 基下标，找不到返回 0
        str_tab->hash["find"] = native([](const vector<VP>& a) {
            if (a.size() < 2 || a[0]->t != VT::STR) throw runtime_error("string.find(s, pat)");
            auto pos = a[0]->s.find(a[1]->t == VT::STR ? a[1]->s : tostr(a[1]));
            return Value::num(pos == string::npos ? 0.0 : (double)(pos + 1));
        });

        str_tab->hash["split"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("string.split(s[, sep])");
            string sep = (a.size() > 1 && a[1]->t == VT::STR) ? a[1]->s : "\n";
            auto tb = make_shared<Table>();
            if (sep.empty()) {
                for (char ch : a[0]->s) tb->arr.push_back(Value::str(string(1, ch)));
                return Value::table(tb);
            }
            const string& s = a[0]->s;
            size_t start = 0;
            while (true) {
                size_t p = s.find(sep, start);
                if (p == string::npos) {
                    tb->arr.push_back(Value::str(s.substr(start)));
                    break;
                }
                tb->arr.push_back(Value::str(s.substr(start, p - start)));
                start = p + sep.size();
            }
            return Value::table(tb);
        });

        str_tab->hash["trim"] = native([](const vector<VP>& a) {
            if (a.empty()) throw runtime_error("string.trim(s)");
            string s = tostr(a[0]);
            size_t b = s.find_first_not_of(" \t\r\n");
            if (b == string::npos) return Value::str("");
            size_t e = s.find_last_not_of(" \t\r\n");
            return Value::str(s.substr(b, e - b + 1));
        });

        str_tab->hash["startswith"] = native([](const vector<VP>& a) {
            if (a.size() < 2) throw runtime_error("string.startswith(s, p)");
            string s = tostr(a[0]), p = tostr(a[1]);
            return Value::boolean(s.size() >= p.size() && s.compare(0, p.size(), p) == 0);
        });

        root->define("string", Value::table(str_tab));

        root->define("io", Value::table(io_tab));

        // ================= os =================
        auto os_tab = make_shared<Table>();

        os_tab->hash["getenv"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("os.getenv(name)");
            const char* v = getenv(a[0]->s.c_str());
            return v ? Value::str(v) : Value::nil();
        });

        os_tab->hash["args"] = native([](const vector<VP>&) {
            auto tb = make_shared<Table>();
            for (auto& s : g_argv) tb->arr.push_back(Value::str(s));
            return Value::table(tb);
        });

        os_tab->hash["time"] = native([](const vector<VP>&) {
            auto ms = chrono::duration_cast<chrono::milliseconds>(
                          chrono::steady_clock::now().time_since_epoch()).count();
            return Value::num((double)ms);
        });

        root->define("os", Value::table(os_tab));

        // ================= vocab =================
        // 这条链路就是 "未找到 vocab.txt，沿用 vocab_size=32000" 的正面解法
        auto vocab_tab = make_shared<Table>();

        vocab_tab->hash["count"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("vocab.count(path)");
            ifstream in(a[0]->s);
            if (!in) throw runtime_error("cannot open: " + a[0]->s);
            string line;
            int n = 0;
            while (getline(in, line)) {
                if (!line.empty() && line.back() == '\r') line.pop_back();
                if (!line.empty()) ++n;
            }
            return Value::num((double)n);
        });

        vocab_tab->hash["tokens"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("vocab.tokens(path)");
            ifstream in(a[0]->s);
            if (!in) throw runtime_error("cannot open: " + a[0]->s);
            auto tb = make_shared<Table>();
            string line;
            while (getline(in, line)) {
                if (!line.empty() && line.back() == '\r') line.pop_back();
                if (!line.empty()) tb->arr.push_back(Value::str(line));
            }
            return Value::table(tb);
        });

        // token -> 0 基下标
        vocab_tab->hash["load_map"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR) throw runtime_error("vocab.load_map(path)");
            ifstream in(a[0]->s);
            if (!in) throw runtime_error("cannot open: " + a[0]->s);
            auto tb = make_shared<Table>();
            string line;
            int idx = 0;
            while (getline(in, line)) {
                if (!line.empty() && line.back() == '\r') line.pop_back();
                if (line.empty()) continue;
                tb->hash[line] = Value::num((double)idx++);
            }
            return Value::table(tb);
        });

        root->define("vocab", Value::table(vocab_tab));

        // ================= 二进制 token 流 =================
        tensor_tab->hash["copy_from"] = native([](const vector<VP>& a) {
            if (a.size() < 2 || a[0]->t != VT::TEN || a[1]->t != VT::TEN)
                throw runtime_error("tensor.copy_from(dst, src)");
            TP dst = a[0]->ten, src = a[1]->ten;
            if (dst->d.size() != src->d.size())
                throw runtime_error("tensor.copy_from: size mismatch " +
                                    to_string(dst->d.size()) + " vs " + to_string(src->d.size()));
            dst->d = src->d;
            dst->r = src->r;
            dst->c = src->c;
            return Value::tensor(dst);
        });

        tensor_tab->hash["load_tokens"] = native([](const vector<VP>& a) {
            if (a.empty() || a[0]->t != VT::STR)
                throw runtime_error("tensor.load_tokens(path[, dtype])");
            string dt = (a.size() > 1 && a[1]->t == VT::STR) ? a[1]->s : "uint16";
            ifstream in(a[0]->s, ios::binary);
            if (!in) throw runtime_error("cannot open: " + a[0]->s);
            vector<char> buf((istreambuf_iterator<char>(in)), istreambuf_iterator<char>());
            size_t esz = 2;
            if (dt == "uint16" || dt == "i16") esz = 2;
            else if (dt == "uint32" || dt == "i32") esz = 4;
            else if (dt == "i64") esz = 8;
            else throw runtime_error("dtype must be uint16/i16/uint32/i32/i64");

            size_t n = buf.size() / esz;
            auto t = mk((int)n, 1);
            for (size_t i = 0; i < n; ++i) {
                const char* p = buf.data() + i * esz;
                double v = 0;
                if (esz == 2) {
                    uint16_t u; memcpy(&u, p, 2);
                    v = (dt == "i16") ? (double)(int16_t)u : (double)u;
                } else if (esz == 4) {
                    uint32_t u; memcpy(&u, p, 4);
                    v = (dt == "i32") ? (double)(int32_t)u : (double)u;
                } else {
                    uint64_t u; memcpy(&u, p, 8);
                    v = (double)(int64_t)u;
                }
                t->d[i] = v;
            }
            return Value::tensor(t);
        });

        root->define("tonumber", native([](const vector<VP>& a) {
            if (a.empty()) return Value::nil();
            try {
                if (a[0]->t == VT::NUM) return Value::num(a[0]->n);
                if (a[0]->t == VT::STR) {
                    const string& s = a[0]->s;
                    size_t b = s.find_first_not_of(" \t\r\n");
                    if (b == string::npos) return Value::nil();
                    return Value::num(stod(s.substr(b)));
                }
                return Value::num(numv(a[0]));
            } catch (...) {
                return Value::nil();
            }
        }));

        root->define("assert", native([](const vector<VP>& a) {
            if (a.empty() || !truthy(a[0])) {
                string msg = a.size() > 1 ? tostr(a[1]) : "assert failed";
                throw runtime_error(msg);
            }
            return Value::nil();
        }));
    }

    VP tensor_method(const TP& t, const string& name, const vector<VP>&) {
        if (name == "item") return Value::num(sv(t));

        if (name == "shape") {
            auto tb = make_shared<Table>();
            tb->arr = {Value::num(t->r), Value::num(t->c)};
            return Value::table(tb);
        }

        if (name == "numel") return Value::num((double)(t->r * t->c));
        if (name == "max") {
            double mx = -1e300;
            for (double v : t->d) if (v > mx) mx = v;
            return Value::num(mx);
        }
        if (name == "min") {
            double mn = 1e300;
            for (double v : t->d) if (v < mn) mn = v;
            return Value::num(mn);
        }
        if (name == "mean") {
            double s = 0;
            for (double v : t->d) s += v;
            return Value::num(t->d.empty() ? 0.0 : s / (double)t->d.size());
        }
        if (name == "backward") { backward(t); return Value::nil(); }
        if (name == "zero_grad") { zero_grad(t); return Value::nil(); }
        if (name == "t") return Value::tensor(transpose(t));
        if (name == "relu") return Value::tensor(relu(t));
        if (name == "sigmoid") return Value::tensor(sigmoid(t));
        if (name == "softmax") return Value::tensor(softmax_row(t));

        throw runtime_error("unknown tensor method: " + name);
    }

    VP get_index(const VP& obj, const VP& key) {
        if (!obj || obj->t == VT::NIL) throw runtime_error("index nil");

        if (obj->t == VT::TEN) {
            if (key->t != VT::NUM) throw runtime_error("tensor index must be a number");
            int i = (int)key->n;
            if (i >= 1 && i <= (int)obj->ten->d.size()) {
                return Value::num(obj->ten->d[(size_t)(i - 1)]);
            }
            return Value::nil();
        }

        if (obj->t == VT::STR) {
            if (key->t != VT::NUM) throw runtime_error("string index must be a number");
            int i = (int)key->n;
            if (i >= 1 && i <= (int)obj->s.size()) {
                return Value::str(string(1, obj->s[(size_t)(i - 1)]));
            }
            return Value::nil();
        }

        if (obj->t == VT::TAB) {
            if (key->t == VT::NUM) {
                int i = (int)key->n;
                if (i >= 1 && i <= (int)obj->tab->arr.size()) {
                    return obj->tab->arr[i - 1];
                }
                return Value::nil();
            }

            if (key->t == VT::STR) {
                auto it = obj->tab->hash.find(key->s);
                return it == obj->tab->hash.end() ? Value::nil() : it->second;
            }
        }

        throw runtime_error("index on non-table");
    }

    void set_index(const VP& obj, const VP& key, const VP& val) {
        if (!obj || obj->t != VT::TAB) {
            throw runtime_error("set index on non-table");
        }

        if (key->t == VT::NUM) {
            int i = (int)key->n;
            while ((int)obj->tab->arr.size() < i) {
                obj->tab->arr.push_back(Value::nil());
            }
            obj->tab->arr[i - 1] = val;
            return;
        }

        if (key->t == VT::STR) {
            obj->tab->hash[key->s] = val;
            return;
        }

        throw runtime_error("unsupported table key");
    }

    VP call(VP callee, const vector<VP>& args) {
        if (!callee || callee->t != VT::FUNC) {
            throw runtime_error("not callable");
        }

        auto c = callee->fn;

        if (c->is_native) return c->native(args);

        auto env = make_shared<Env>();
        env->parent = c->env;

        for (size_t i = 0; i < c->params.size(); ++i) {
            env->define(c->params[i], i < args.size() ? args[i] : Value::nil());
        }

        try {
            exec(c->body, env);
        } catch (ReturnSig& r) {
            return r.v;
        }

        return Value::nil();
    }

    VP eval(EP e, EnvP env) {
        if (auto x = dynamic_pointer_cast<NilE>(e)) return Value::nil();
        if (auto x = dynamic_pointer_cast<BoolE>(e)) return Value::boolean(x->v);
        if (auto x = dynamic_pointer_cast<NumE>(e)) return Value::num(x->v);
        if (auto x = dynamic_pointer_cast<StrE>(e)) return Value::str(x->v);
        if (auto x = dynamic_pointer_cast<VarE>(e)) return env->get(x->name);

        if (auto x = dynamic_pointer_cast<TableE>(e)) {
            auto tb = make_shared<Table>();
            for (auto& kv : x->fields) {
                auto k = eval(kv.first, env);
                auto v = eval(kv.second, env);
                set_index(Value::table(tb), k, v);
            }
            return Value::table(tb);
        }

        if (auto x = dynamic_pointer_cast<FuncE>(e)) {
            auto c = make_shared<Closure>();
            c->params = x->params;
            c->body = x->body;
            c->env = env;
            return Value::func(c);
        }

        if (auto x = dynamic_pointer_cast<UnE>(e)) {
            auto v = eval(x->e, env);

            if (x->op == "not") {
                return Value::boolean(!truthy(v));
            }

            if (x->op == "-") {
                if (v->t == VT::TEN) {
                    auto o = mk(v->ten->r, v->ten->c);
                    parallel_for(v->ten->r, [&](int i0, int i1) {
                        for (int i = i0; i < i1; ++i) {
                            for (int j = 0; j < v->ten->c; ++j) {
                                size_t idx = (size_t)i * v->ten->c + j;
                                o->d[idx] = -v->ten->d[idx];
                            }
                        }
                    });

                    o->in = {v->ten};
                    o->bw = [v](const vector<double>& g) {
                        vector<double> dx(g.size(), 0.0);
                        for (size_t i = 0; i < g.size(); ++i) dx[i] = -g[i];
                        addg(v->ten, dx);
                    };

                    return Value::tensor(o);
                }

                return Value::num(-v->n);
            }

            if (x->op == "#") {
                if (v->t == VT::TAB) {
                    return Value::num((double)v->tab->arr.size());
                }
                if (v->t == VT::STR) {
                    return Value::num((double)v->s.size());
                }
                if (v->t == VT::TEN) {
                    return Value::num((double)v->ten->d.size());
                }
                throw runtime_error("length on unsupported type");
            }
        }

        if (auto x = dynamic_pointer_cast<BinE>(e)) {
            if (x->op == "and") {
                auto l = eval(x->l, env);
                if (!truthy(l)) return l;
                return eval(x->r, env);
            }

            if (x->op == "or") {
                auto l = eval(x->l, env);
                if (truthy(l)) return l;
                return eval(x->r, env);
            }

            auto l = eval(x->l, env);
            auto r = eval(x->r, env);

            if (l->t == VT::TEN || r->t == VT::TEN) {
                TP a = l->t == VT::TEN ? l->ten : scalar(l->n);
                TP b = r->t == VT::TEN ? r->ten : scalar(r->n);

                if (x->op == "+") return Value::tensor(elem(a, b, 0));
                if (x->op == "-") return Value::tensor(elem(a, b, 1));
                if (x->op == "*") return Value::tensor(elem(a, b, 2));
                if (x->op == "/") return Value::tensor(elem(a, b, 3));

                throw runtime_error("unsupported tensor op: " + x->op);
            }

            if (x->op == "..") return Value::str(tostr(l) + tostr(r));
            if (x->op == "+") return Value::num(l->n + r->n);
            if (x->op == "-") return Value::num(l->n - r->n);
            if (x->op == "*") return Value::num(l->n * r->n);
            if (x->op == "/") return Value::num(l->n / r->n);
            if (x->op == "%") return Value::num(l->n - floor(l->n / r->n) * r->n);
            if (x->op == "^") return Value::num(pow(l->n, r->n));

            if (x->op == "==") {
                bool eq = false;
                if (l->t == r->t) {
                    if (l->t == VT::NUM) eq = l->n == r->n;
                    else if (l->t == VT::BOOL) eq = l->b == r->b;
                    else if (l->t == VT::STR) eq = l->s == r->s;
                    else if (l->t == VT::NIL) eq = true;
                    else eq = l.get() == r.get();
                }
                return Value::boolean(eq);
            }

            if (x->op == "~=") {
                // 原来这里 make_shared<BinE>(op, l, r) 重新构造 AST 节点再求值：
                // 一旦 BinE 没有三参构造函数就编不过（截图里那条 error），
                // 而且会对子表达式重复求值。改成直接复用已算好的 l / r。
                bool eq = false;
                if (l->t == r->t) {
                    if (l->t == VT::NUM) eq = l->n == r->n;
                    else if (l->t == VT::BOOL) eq = l->b == r->b;
                    else if (l->t == VT::STR) eq = l->s == r->s;
                    else if (l->t == VT::NIL) eq = true;
                    else eq = l.get() == r.get();
                }
                return Value::boolean(!eq);
            }

            if (l->t == VT::STR && r->t == VT::STR) {
                if (x->op == "<") return Value::boolean(l->s < r->s);
                if (x->op == "<=") return Value::boolean(l->s <= r->s);
                if (x->op == ">") return Value::boolean(l->s > r->s);
                if (x->op == ">=") return Value::boolean(l->s >= r->s);
            }

            double a = l->n;
            double b = r->n;

            if (x->op == "<") return Value::boolean(a < b);
            if (x->op == "<=") return Value::boolean(a <= b);
            if (x->op == ">") return Value::boolean(a > b);
            if (x->op == ">=") return Value::boolean(a >= b);

            throw runtime_error("unknown binary op: " + x->op);
        }

        if (auto x = dynamic_pointer_cast<IndexE>(e)) {
            auto o = eval(x->obj, env);
            auto k = eval(x->key, env);
            return get_index(o, k);
        }

        if (auto x = dynamic_pointer_cast<CallE>(e)) {
            vector<VP> args;
            for (auto& a : x->args) args.push_back(eval(a, env));

            if (!x->method.empty()) {
                auto obj = eval(x->callee, env);

                if (obj->t == VT::TEN) {
                    return tensor_method(obj->ten, x->method, args);
                }

                if (obj->t == VT::STR) {
                    auto lib = root->get("string");
                    if (lib->t != VT::TAB) throw runtime_error("string lib missing");
                    auto it = lib->tab->hash.find(x->method);
                    if (it == lib->tab->hash.end()) {
                        throw runtime_error("unknown string method: " + x->method);
                    }
                    vector<VP> full;
                    full.push_back(obj);
                    full.insert(full.end(), args.begin(), args.end());
                    return call(it->second, full);
                }

                if (obj->t == VT::TAB) {
                    auto it = obj->tab->hash.find(x->method);
                    if (it == obj->tab->hash.end()) {
                        throw runtime_error("method not found: " + x->method);
                    }

                    vector<VP> full;
                    full.push_back(obj);
                    full.insert(full.end(), args.begin(), args.end());
                    return call(it->second, full);
                }

                throw runtime_error("method call on non-table/tensor");
            }

            auto callee = eval(x->callee, env);
            return call(callee, args);
        }

        throw runtime_error("unknown expr");
    }

    void exec(SP s, EnvP env) {
        if (auto x = dynamic_pointer_cast<LocalS>(s)) {
            env->define(x->name, eval(x->init, env));
            return;
        }

        if (auto x = dynamic_pointer_cast<AssignS>(s)) {
            auto v = eval(x->value, env);

            if (auto ve = dynamic_pointer_cast<VarE>(x->target)) {
                env->assign(ve->name, v);
                return;
            }

            if (auto ix = dynamic_pointer_cast<IndexE>(x->target)) {
                auto o = eval(ix->obj, env);
                auto k = eval(ix->key, env);
                set_index(o, k, v);
                return;
            }

            throw runtime_error("invalid assignment target");
        }

        if (auto x = dynamic_pointer_cast<ExprS>(s)) {
            eval(x->e, env);
            return;
        }

        if (auto x = dynamic_pointer_cast<BlockStmt>(s)) {
            auto child = make_shared<Env>();
            child->parent = env;
            for (auto& st : x->stmts) exec(st, child);
            return;
        }

        if (auto x = dynamic_pointer_cast<IfS>(s)) {
            if (truthy(eval(x->cond, env))) {
                exec(x->then_b, env);
            } else if (x->else_b) {
                exec(x->else_b, env);
            }
            return;
        }

        if (auto x = dynamic_pointer_cast<WhileS>(s)) {
            while (truthy(eval(x->cond, env))) {
                try {
                    exec(x->body, env);
                } catch (BreakSig&) {
                    break;
                }
            }
            return;
        }

        if (auto x = dynamic_pointer_cast<ForS>(s)) {
            double a = eval(x->start, env)->n;
            double b = eval(x->stop, env)->n;
            double st = eval(x->step, env)->n;

            if (st == 0) throw runtime_error("for step 0");

            for (double i = a; (st > 0 ? i <= b : i >= b); i += st) {
                auto loop_env = make_shared<Env>();
                loop_env->parent = env;
                loop_env->define(x->var, Value::num(i));

                try {
                    exec(x->body, loop_env);
                } catch (BreakSig&) {
                    break;
                }
            }
            return;
        }

        if (auto x = dynamic_pointer_cast<ReturnS>(s)) {
            VP v = x->e ? eval(x->e, env) : Value::nil();
            throw ReturnSig{v};
        }

        if (dynamic_pointer_cast<BreakS>(s)) {
            throw BreakSig{};
        }

        if (auto x = dynamic_pointer_cast<DoS>(s)) {
            exec(x->body, env);
            return;
        }

        throw runtime_error("unknown stmt");
    }

    void run(const string& src, EnvP env) {
        auto toks = lex(src);
        Parser parser(std::move(toks));
        auto prog = parser.parse_program();

        for (auto& s : prog->stmts) {
            exec(s, env);
        }
    }
};

// ============================================================
// Prelude
// ============================================================
static const char* PRELUDE = R"LUA(
nn = {}
optim = {}

function nn.Linear(in_dim, out_dim, bias)
    local w = tensor.randn(in_dim, out_dim) * 0.3
    local b = nil
    if bias ~= false then b = tensor.zeros(1, out_dim) end

    local m = {w = w, b = b}

    function m:forward(x)
        local y = matmul(x, self.w)
        if self.b then y = y + self.b end
        return y
    end

    function m:parameters()
        if self.b then return {self.w, self.b} end
        return {self.w}
    end

    return m
end

function nn.ReLU()
    local m = {}
    function m:forward(x) return relu(x) end
    function m:parameters() return {} end
    return m
end

function nn.Sigmoid()
    local m = {}
    function m:forward(x) return sigmoid(x) end
    function m:parameters() return {} end
    return m
end

function nn.Tanh()
    local m = {}
    function m:forward(x) return tanh(x) end
    function m:parameters() return {} end
    return m
end

function nn.LayerNorm(dim)
    local g = tensor.ones(1, dim)
    local b = tensor.zeros(1, dim)
    local m = {g = g, b = b}

    function m:forward(x)
        return layernorm(x, self.g, self.b, 1e-5)
    end

    function m:parameters() return {self.g, self.b} end

    return m
end

function nn.Embedding(vocab, dim)
    local w = tensor.randn(vocab, dim) * 0.02
    local m = {w = w}

    function m:forward(idx) return embedding(self.w, idx) end
    function m:parameters() return {self.w} end

    return m
end

function nn.Sequential(layers)
    local m = {layers = layers}

    function m:forward(x)
        local y = x
        for i = 1, #self.layers do
            y = self.layers[i]:forward(y)
        end
        return y
    end

    function m:parameters()
        local ps = {}
        for i = 1, #self.layers do
            local sub = self.layers[i]:parameters()
            for j = 1, #sub do
                table.insert(ps, sub[j])
            end
        end
        return ps
    end

    return m
end

function nn.MSELoss()
    local m = {}
    function m:forward(pred, target) return mse(pred, target) end
    return m
end

function nn.CrossEntropyLoss()
    local m = {}
    function m:forward(logits, target) return cross_entropy(logits, target) end
    return m
end

function make_causal_mask(T)
    local rows = {}
    for i = 1, T do
        local row = {}
        for j = 1, T do
            if j <= i then table.insert(row, 1) else table.insert(row, 0) end
        end
        table.insert(rows, row)
    end
    return tensor.from(rows)
end

function nn.MultiHeadAttention(embed_dim, num_heads)
    local head_dim = math.floor(embed_dim / num_heads)
    local wq = tensor.randn(embed_dim, embed_dim) * 0.1
    local wk = tensor.randn(embed_dim, embed_dim) * 0.1
    local wv = tensor.randn(embed_dim, embed_dim) * 0.1
    local wo = tensor.randn(embed_dim, embed_dim) * 0.1

    local m = {
        wq = wq, wk = wk, wv = wv, wo = wo,
        embed_dim = embed_dim,
        num_heads = num_heads,
        head_dim = head_dim
    }

    function m:forward(x)
        local T = x:shape()[1]
        local q = matmul(x, self.wq)
        local k = matmul(x, self.wk)
        local v = matmul(x, self.wv)

        local mask = make_causal_mask(T)
        local heads = {}

        for h = 0, self.num_heads - 1 do
            local c0 = h * self.head_dim
            local c1 = (h + 1) * self.head_dim
            local qh = slice(q, 0, T, c0, c1)
            local kh = slice(k, 0, T, c0, c1)
            local vh = slice(v, 0, T, c0, c1)

            local scores = matmul(qh, transpose(kh)) / math.sqrt(self.head_dim)
            local att = softmax_mask(scores, mask)
            local out_h = matmul(att, vh)
            table.insert(heads, out_h)
        end

        local out = heads[1]
        for h = 2, self.num_heads do
            out = cat(out, heads[h], 1)
        end

        return matmul(out, self.wo)
    end

    function m:parameters() return {self.wq, self.wk, self.wv, self.wo} end

    return m
end

function optim.SGD(params, lr)
    local o = {params = params, lr = lr}

    function o:zero_grad()
        for i = 1, #self.params do zero_grad(self.params[i]) end
    end

    function o:step()
        for i = 1, #self.params do sgd_step(self.params[i], self.lr) end
    end

    return o
end

function optim.AdamW(params, lr)
    local o = {params = params, lr = lr}

    function o:zero_grad()
        for i = 1, #self.params do zero_grad(self.params[i]) end
    end

    function o:step()
        for i = 1, #self.params do
            adamw_step(self.params[i], self.lr, 0.9, 0.999, 1e-8, 0.01)
        end
    end

    return o
end

function optim.clip_grad_norm(params, max_norm)
    local total = 0
    for i = 1, #params do
        total = total + grad_norm_sq(params[i])
    end
    local total_norm = math.sqrt(total)
    if total_norm > max_norm then
        local s = max_norm / (total_norm + 1e-6)
        for i = 1, #params do
            scale_grad(params[i], s)
        end
    end
    return total_norm
end

-- ============================================================
-- 路径 / 参数 / 词表（解决 "未找到 vocab.txt，沿用 vocab_size=32000"）
-- ============================================================
function dirname(p)
    local last = 0
    local i = 1
    while i <= #p do
        if string.sub(p, i, i) == "/" then last = i end
        i = i + 1
    end
    if last == 0 then return "" end
    if last == 1 then return "/" end
    return string.sub(p, 1, last - 1)
end

function basename(p)
    local d = dirname(p)
    if d == "" then return p end
    return string.sub(p, #d + 2)
end

-- 把 ["--data","/a/b.bin","--steps=2"] 解析成 {data="/a/b.bin", steps="2"}
function parse_args(argv)
    local out = {}
    local i = 1
    while i <= #argv do
        local a = tostring(argv[i])
        if string.startswith(a, "--") then
            local key = string.sub(a, 3)
            local eq = string.find(key, "=")
            if eq > 0 then
                out[string.sub(key, 1, eq - 1)] = string.sub(key, eq + 1)
            else
                out[key] = tostring(argv[i + 1])
                i = i + 1
            end
        end
        i = i + 1
    end
    return out
end

-- 依次尝试候选路径，返回第一个真实存在的文件
function first_existing(cands)
    for i = 1, #cands do
        local p = cands[i]
        if p ~= nil and p ~= "" and io.is_file(p) then return p end
    end
    return nil
end

-- 核心：不管 --vocab 传的是文件、目录、还是根本不存在，都能兜住
function find_vocab(preferred, project_root)
    local cands = {}

    if preferred ~= nil and preferred ~= "" then
        table.insert(cands, preferred)
        if io.is_dir(preferred) then
            table.insert(cands, preferred .. "/vocab.txt")
            table.insert(cands, preferred .. "/tokenizer/vocab.txt")
        end
        local d = dirname(preferred)
        if d ~= "" then
            table.insert(cands, d .. "/vocab.txt")
            table.insert(cands, d .. "/tokenizer/vocab.txt")
        end
        local b = basename(preferred)
        if b ~= "vocab.txt" then
            table.insert(cands, dirname(preferred) .. "/vocab.txt")
        end
    end

    if project_root ~= nil and project_root ~= "" then
        table.insert(cands, project_root .. "/tokenizer/vocab.txt")
        table.insert(cands, project_root .. "/vocab.txt")
        table.insert(cands, project_root .. "/data/vocab.txt")
    end

    table.insert(cands, "vocab.txt")
    table.insert(cands, "tokenizer/vocab.txt")
    table.insert(cands, "./tokenizer/vocab.txt")

    local found = first_existing(cands)
    if found ~= nil then return found end

    print("[ERROR] vocab.txt 定位失败。已尝试以下路径：")
    for i = 1, #cands do
        if cands[i] ~= nil and cands[i] ~= "" then
            print("        - " .. cands[i])
        end
    end
    print("[HINT] 先跑 ls -l 确认文件真名；Android 共享存储需先执行 termux-setup-storage")
    return nil
end

-- 返回 {path=..., size=...}；失败返回 nil（而不是悄悄用 32000）
function resolve_vocab(preferred, project_root)
    local p = find_vocab(preferred, project_root)
    if p == nil then return nil end

    local n = vocab.count(p)
    if n <= 0 then
        print("[ERROR] 词表为空（0 行）: " .. p)
        return nil
    end

    -- 数据里的最大 token id 必须 < 词表大小，否则 embedding 会越界/错位
    print("[INFO] vocab: " .. p .. "  tokens=" .. n)
    return {path = p, size = n}
end

function check_tokens_vs_vocab(tokens, vocab_size)
    local mx = tokens:max()
    if mx < 0 then
        print("[ERROR] 语料为空，无法校验 token id 范围")
        return false
    end
    if mx >= vocab_size then
        print("[ERROR] token 最大值 " .. mx .. " >= vocab_size " .. vocab_size ..
              "，词表与语料不匹配，训练会静默错位")
        return false
    end
    print("[INFO] token id 范围 0.." .. mx .. "，与 vocab_size=" .. vocab_size .. " 匹配")
    return true
end
)LUA";

int main(int argc, char** argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: zinc_ml <script.zml> [args...]\n");
        return 1;
    }

    for (int i = 1; i < argc; ++i) g_argv.emplace_back(argv[i]);

    ifstream f(argv[1]);
    if (!f) {
        fprintf(stderr, "cannot open %s\n", argv[1]);
        return 1;
    }

    string src((istreambuf_iterator<char>(f)), istreambuf_iterator<char>());

    try {
        Interp interp;
        interp.run(PRELUDE, interp.root);
        interp.run(src, interp.root);
    } catch (const exception& e) {
        fprintf(stderr, "[ZincML error] %s\n", e.what());
        return 1;
    }

    return 0;
}