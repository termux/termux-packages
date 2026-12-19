#!/data/data/com.termux/files/usr/bin/bash
#
# build.sh - ZML 解释器 Termux 构建脚本
set -e

TERMUX_PKG_NAME="zml"

# 进入源码目录（Termux 构建时会把整个包目录复制到构建环境）
cd "$TERMUX_PKG_SRCDIR"

# 编译解释器
clang++ zinc_ml.cpp -O2 -std=c++17 -pthread -o zinc_ml

# 安装二进制到 $PREFIX/bin
mkdir -p "$TERMUX_PKG_DESTDIR/$PREFIX/bin"
cp zinc_ml "$TERMUX_PKG_DESTDIR/$PREFIX/bin/zinc_ml"

# 安装示例脚本到 $PREFIX/share/zml（可选）
mkdir -p "$TERMUX_PKG_DESTDIR/$PREFIX/share/zml"
cp xor.zml "$TERMUX_PKG_DESTDIR/$PREFIX/share/zml/" 2>/dev/null || true