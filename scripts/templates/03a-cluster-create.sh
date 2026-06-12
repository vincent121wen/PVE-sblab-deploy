#!/bin/bash
# 02a-cluster-create.sh
#
# 用途：在 pve01 上建立 PVE cluster「sblab」
#       corosync 走 vmbr1.10（10.10.10.x/24）
#
# 使用方式（只在 pve01 上執行一次）：
#   1. 確認 01-network-setup.sh 已執行完畢，且 vmbr1.10 已生效
#      （ip -br addr show vmbr1.10 應顯示 10.10.10.11/24）
#   2. chmod +x 02a-cluster-create.sh
#   3. ./02a-cluster-create.sh

set -euo pipefail

CLUSTER_NAME="sblab"
COROSYNC_IP="10.10.10.11"

echo ">>> 確認 vmbr1.10 是否已設定..."
if ! ip -br addr show vmbr1.10 | grep -q "${COROSYNC_IP}"; then
  echo "!!! vmbr1.10 尚未正確設定為 ${COROSYNC_IP}/24，請先確認網路設定（01-network-setup.sh）已套用。"
  exit 1
fi

echo ">>> 建立 cluster：${CLUSTER_NAME}，corosync link0 使用 ${COROSYNC_IP}"

pvecm create "${CLUSTER_NAME}" --link0 "${COROSYNC_IP}"

echo ""
echo ">>> 完成。請執行 pvecm status 確認 cluster 狀態："
pvecm status

echo ""
echo ">>> 接下來請到 pve02 / pve03 執行 02b-cluster-join.sh，"
echo "    join 時請使用此節點（pve01）的 corosync IP：${COROSYNC_IP}"
