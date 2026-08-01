#!/usr/bin/env bash
#
# Antel·AI 客户端品牌化预填补丁 (适用本 fork)
# ---------------------------------------------------------------------------
# 本 fork 的预填默认值不在 src/config.rs（主树无此文件），也不走编译期环境变量，
# 而是硬编码在子模块 libs/hbb_common/src/config.rs 的常量里。本脚本精确替换这些常量，
# 让编译出的客户端默认连到 Antel·AI 服务器、预填 Key，朋友无需手动配置。
#
# 用法:
#   ./apply_client_brand.sh                自动定位 config.rs 并打补丁
#   ./apply_client_brand.sh --check        仅检查当前是否已打补丁 (不改文件)
#   ./apply_client_brand.sh /path/config.rs 指定文件 (用于自测/CI)
#
# 依赖: python3 (或设置环境变量 PYTHON_BIN 指向解释器)
# ---------------------------------------------------------------------------
set -euo pipefail

CHECK=0
CONFIG=""
for a in "$@"; do
  case "$a" in
    --check) CHECK=1 ;;
    *) CONFIG="$a" ;;
  esac
done

# 定位 config.rs
if [[ -z "$CONFIG" ]]; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  for c in \
    "$HERE/client-src/libs/hbb_common/src/config.rs" \
    "$HERE/../client-src/libs/hbb_common/src/config.rs" \
    "$HERE/../../client-src/libs/hbb_common/src/config.rs" \
    "$HERE/libs/hbb_common/src/config.rs" \
    "$HERE/../libs/hbb_common/src/config.rs" ; do
    if [[ -f "$c" ]]; then CONFIG="$c"; break; fi
  done
  if [[ -z "$CONFIG" ]]; then
    echo "ERROR: 找不到 libs/hbb_common/src/config.rs，请手动指定路径作为参数。" >&2
    exit 1
  fi
fi

# 规范化路径: 消除 ".." 与相对段, 并兼容 Windows 原生 python (它读不懂 /tmp 与含 .. 的路径)
# 优先用 pwd -W 得到 Windows 盘符路径 (E:/...); 非 Windows 环境回退到 pwd (/home/...)
if [[ -n "$CONFIG" ]]; then
  if d="$(cd "$(dirname "$CONFIG")" 2>/dev/null && pwd -W 2>/dev/null)"; then
    :
  else
    d="$(cd "$(dirname "$CONFIG")" 2>/dev/null && pwd)" || { echo "ERROR: 无法解析路径 $CONFIG" >&2; exit 1; }
  fi
  CONFIG="$d/$(basename "$CONFIG")"
fi

echo "目标文件: $CONFIG"

# python 解释器探测
PY="${PYTHON_BIN:-}"
if [[ -z "$PY" ]]; then
  if command -v python3 >/dev/null 2>&1; then PY=python3
  elif command -v python >/dev/null 2>&1; then PY=python
  else echo "ERROR: 需要 python3，请安装或设置 PYTHON_BIN。" >&2; exit 1; fi
fi

# 已打补丁?
if "$PY" - "$CONFIG" <<'PY'
import sys
if hasattr(sys.stdout,'reconfigure'): sys.stdout.reconfigure(encoding='utf-8')
p=sys.argv[1]
t=open(p,encoding='utf-8').read()
if 'ANTEL_BRAND' in t:
    print('状态: 已打过 Antel·AI 品牌补丁 (检测到 ANTEL_BRAND 标记)')
    sys.exit(42)
PY
then :; else
  code=$?
  if [[ "$code" == "42" ]]; then
    if [[ "$CHECK" == "1" ]]; then exit 0; fi
    echo "如需重新打补丁，请先: git -C libs/hbb_common checkout src/config.rs"; exit 0
  else exit "$code"; fi
fi

if [[ "$CHECK" == "1" ]]; then
  echo "状态: 未打补丁 (可安全执行本脚本进行品牌化)"
  exit 0
fi

"$PY" - "$CONFIG" <<'PY'
import sys
if hasattr(sys.stdout,'reconfigure'): sys.stdout.reconfigure(encoding='utf-8')
p=sys.argv[1]
src=open(p,encoding='utf-8').read()

KEY="ICTKDCxxDqtDjGvk8nT9zNPNh62VDFQXnCfeOBf2Iso="

repls=[
 # (原始精确串, 品牌化串)
 ('pub const RENDEZVOUS_SERVERS: &[&str] = &["rs-ny.rustdesk.com"];',
  'pub const RENDEZVOUS_SERVERS: &[&str] = &["106.12.160.21"]; // ANTEL_BRAND'),
 ('pub const RS_PUB_KEY: &str = "OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw=";',
  'pub const RS_PUB_KEY: &str = "%s"; // ANTEL_BRAND' % KEY),
 ('pub const RENDEZVOUS_PORT: i32 = 21116;',
  'pub const RENDEZVOUS_PORT: i32 = 52216; // ANTEL_BRAND'),
 ('pub const RELAY_PORT: i32 = 21117;',
  'pub const RELAY_PORT: i32 = 52217; // ANTEL_BRAND'),
]
bad=False
for old,new in repls:
    n=src.count(old)
    if n!=1:
        print("WARN: 期望精确匹配1次, 实际 %d 次: %r" % (n, old[:48]))
        bad=True
    src=src.replace(old,new)
if bad:
    print("ERROR: 存在不确定匹配, 已终止, 未写入文件。请检查 hbb_common 版本是否漂移。"); sys.exit(1)
open(p,'w',encoding='utf-8').write(src)
print("OK: 已写入 Antel·AI 品牌化默认值 (RENDEZVOUS_SERVERS/RS_PUB_KEY/PORT x2)")
PY

echo "完成。接下来运行 build_antel_client.sh 编译对应平台安装包。"
