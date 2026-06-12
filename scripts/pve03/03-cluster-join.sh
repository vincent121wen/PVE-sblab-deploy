#!/bin/bash
# 02b-cluster-join.sh
#
# 用途：讓 pve02 / pve03 加入 sblab cluster
#       corosync 走 vmbr1.10（10.10.10.x/24）
#
# 使用方式：
#   1. 確認本機 01-network-setup.sh 已執行完畢，且 vmbr1.10 已生效
#      （ip -br addr show vmbr1.10 應顯示 10.10.10.12/24 或 10.10.10.13/24）
#   2. 編輯下方 LOCAL_COROSYNC_IP，設定為本機的 corosync IP
#   3. chmod +x 02b-cluster-join.sh
#   4. ./02b-cluster-join.sh
#
# 執行時會要求輸入 pve01 的 root 密碼。

set -euo pipefail

CLUSTER_LEADER_IP="10.10.10.11"   # pve01 的 corosync IP，固定不變

# ============================
# 請依節點修改這裡：
#   pve02 -> 10.10.10.12
#   pve03 -> 10.10.10.13
# ============================
LOCAL_COROSYNC_IP="10.10.10.13"
# ============================

echo ">>> 確認本機 vmbr1.10 是否已設定為 ${LOCAL_COROSYNC_IP}..."
if ! ip -br addr show vmbr1.10 | grep -q "${LOCAL_COROSYNC_IP}"; then
  echo "!!! vmbr1.10 尚未正確設定為 ${LOCAL_COROSYNC_IP}/24，請先確認網路設定（01-network-setup.sh）已套用。"
  exit 1
fi

echo ">>> 加入 cluster，leader（pve01）corosync IP：${CLUSTER_LEADER_IP}"
echo "    本機 corosync IP（link0）：${LOCAL_COROSYNC_IP}"
echo ""
echo ">>> 將會提示輸入 pve01 的 root 密碼"

pvecm add "${CLUSTER_LEADER_IP}" --link0 "${LOCAL_COROSYNC_IP}"

echo ""
echo ">>> 完成。請執行 pvecm status 確認 cluster 狀態："
pvecm status
