#!/bin/bash
# 03-cluster-join.sh
#
# 用途：讓 pve02 / pve03 加入 sblab cluster
#       API 連線走 vmbr0 管理 IP（192.168.168.11），避免 SSL hostname 驗證失敗
#       corosync 心跳走 vmbr1.10（10.10.10.x/24）
#
# 使用方式：
#   1. 確認本機 01-network-setup.sh 已執行完畢，且 vmbr1.10 已生效
#   2. 編輯下方 LOCAL_COROSYNC_IP，設定為本機的 corosync IP
#   3. chmod +x 03-cluster-join.sh
#   4. ./03-cluster-join.sh
#
# 執行時會要求輸入 pve01 的 root 密碼。
#
# 注意：
#   pvecm add 的第一個參數是 pve01 的「管理 IP」（192.168.168.11），
#   不是 corosync IP（10.10.10.11）。
#   若用 corosync IP 連線，會因為 SSL 憑證 hostname 不符合而失敗：
#   "500 Can't connect to 10.10.10.11:8006 (hostname verification failed)"

set -euo pipefail

CLUSTER_LEADER_MGMT_IP="192.168.168.11"   # pve01 的管理 IP（API 連線用）

# ============================
# 請依節點修改這裡：
#   pve02 -> 10.10.10.12
#   pve03 -> 10.10.10.13
# ============================
LOCAL_COROSYNC_IP="10.10.10.12"
# ============================

echo ">>> 確認本機 vmbr1.10 是否已設定為 ${LOCAL_COROSYNC_IP}..."
if ! ip -br addr show vmbr1.10 | grep -q "${LOCAL_COROSYNC_IP}"; then
  echo "!!! vmbr1.10 尚未正確設定為 ${LOCAL_COROSYNC_IP}/24，請先確認網路設定（01-network-setup.sh）已套用。"
  exit 1
fi

echo ">>> 加入 cluster"
echo "    API 連線：${CLUSTER_LEADER_MGMT_IP}（管理網路）"
echo "    本機 corosync IP（link0）：${LOCAL_COROSYNC_IP}"
echo ""
echo ">>> 將會提示輸入 pve01 的 root 密碼"

pvecm add "${CLUSTER_LEADER_MGMT_IP}" --link0 "${LOCAL_COROSYNC_IP}"

echo ""
echo ">>> 完成。請執行 pvecm status 確認 cluster 狀態："
pvecm status
