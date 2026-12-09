#!/usr/bin/env bash
# ShipLog 一键部署到 Onyx 测试网 (chain ID onyx-1)
# 用法：
#   ./deploy.sh            # 先部署 p/shiplogic，再部署 r/shiplog（会广播上链）
#   ./deploy.sh --dry-run  # 只模拟，不广播
#
# 前置：已领 faucet 测试币到部署地址 g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7
#      （https://faucet.gno.land 选 onyx-1）
# 部署钥 shiplog-deploy 的助记词与口令保存在 .deploy/key-output.txt（600 权限，永不进仓库）
set -euo pipefail
cd "$(dirname "$0")"

# 本机 gnokey 直连 Onyx RPC 会被出口网络挡掉（TLS 握手失败），
# 须经本地反向代理中转：代理走系统出口代理访问 https://rpc.onyx.testnets.gno.land。
PROXY_BIN="$HOME/workspace/gnome-tavern/tools/gnoproxy/gnoproxy"
PROXY_PID=""
start_proxy() {
  if curl -s -m 5 -o /dev/null http://127.0.0.1:26657/status; then
    return 0 # 已在跑
  fi
  if [[ ! -x "$PROXY_BIN" ]]; then
    echo "缺少反向代理（$PROXY_BIN），先去 tools/gnoproxy 下 go build" >&2
    exit 1
  fi
  "$PROXY_BIN" > /tmp/gnoproxy-deploy.log 2>&1 &
  PROXY_PID=$!
  for _ in $(seq 1 10); do
    sleep 1
    curl -s -m 5 -o /dev/null http://127.0.0.1:26657/status && return 0
  done
  echo "反向代理启动失败，见 /tmp/gnoproxy-deploy.log" >&2
  exit 1
}
stop_proxy() {
  [[ -n "$PROXY_PID" ]] && kill "$PROXY_PID" 2>/dev/null || true
}
trap stop_proxy EXIT
start_proxy

REMOTE="http://127.0.0.1:26657"
CHAINID="onyx-1"
KEY="shiplog-deploy"
GAS_FEE="10000000ugnot"
GAS_WANTED="50000000"

DRY_RUN=""
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN="--simulate only"
fi

export PATH="$HOME/.gno/bin:$PATH"
PASS="$(grep '^PASSPHRASE:' .deploy/key-output.txt | cut -d: -f2)"
if [[ -z "$PASS" ]]; then
  echo "找不到部署钥口令（.deploy/key-output.txt），先跑 gnokey add shiplog-deploy" >&2
  exit 1
fi

echo "==> 部署 p/shiplogic ..."
printf '%s\n' "$PASS" | gnokey maketx addpkg "$KEY" \
  --pkgpath "gno.land/p/g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7/shiplogic" \
  --pkgdir "./p/shiplogic" \
  --remote "$REMOTE" --chainid "$CHAINID" \
  --gas-fee "$GAS_FEE" --gas-wanted "$GAS_WANTED" \
  --insecure-password-stdin $DRY_RUN

echo "==> 部署 r/shiplog ..."
printf '%s\n' "$PASS" | gnokey maketx addpkg "$KEY" \
  --pkgpath "gno.land/r/g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7/shiplog" \
  --pkgdir "./r/shiplog" \
  --remote "$REMOTE" --chainid "$CHAINID" \
  --gas-fee "$GAS_FEE" --gas-wanted "$GAS_WANTED" \
  --insecure-password-stdin $DRY_RUN

echo "==> 部署完成。上链后新包初始为 inert，需等 GPAS 自动审批激活。"
echo "    查看：https://onyx.testnets.gno.land/r/g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7/shiplog （Onyx 测试网浏览器）"
