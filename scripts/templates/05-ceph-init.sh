#!/bin/bash
# 04-ceph-init.sh
#
# 用途：在 pve01 上初始化 Ceph cluster
#       - public network  = vmbr1.30 (10.10.30.0/24)
#       - cluster network = vmbr1.40 (10.10.40.0/24)
#       - 建立第一個 MON + MGR（在 pve01 上）
#
# 使用方式（只在 pve01 上執行一次）：
#   1. 確認三台都已執行 03-ceph-install.sh
#   2. 確認 vmbr1.30 / vmbr1.40 已生效
#   3. chmod +x 04-ceph-init.sh
#   4. ./04-ceph-init.sh
#
# 完成後，請到 pve02 / pve03 執行 05-ceph-mon-mgr-add.sh，
# 為 cluster 增加額外的 MON/MGR（建議 3 個 MON 以確保 quorum）。

set -euo pipefail

PUBLIC_NETWORK="10.10.30.0/24"
CLUSTER_NETWORK="10.10.40.0/24"
PUBLIC_IP="10.10.30.11"
CLUSTER_IP="10.10.40.11"

echo ">>> 確認 vmbr1.30 / vmbr1.40 是否已設定..."
if ! ip -br addr show vmbr1.30 | grep -q "${PUBLIC_IP}"; then
  echo "!!! vmbr1.30 尚未正確設定為 ${PUBLIC_IP}/24，請先確認網路設定（01-network-setup.sh）已套用。"
  exit 1
fi
if ! ip -br addr show vmbr1.40 | grep -q "${CLUSTER_IP}"; then
  echo "!!! vmbr1.40 尚未正確設定為 ${CLUSTER_IP}/24，請先確認網路設定（01-network-setup.sh）已套用。"
  exit 1
fi

echo ">>> 初始化 Ceph cluster"
echo "    public network  = ${PUBLIC_NETWORK}"
echo "    cluster network = ${CLUSTER_NETWORK}"

pveceph init --network "${PUBLIC_NETWORK}" --cluster-network "${CLUSTER_NETWORK}"

echo ""
echo ">>> 在 pve01 上建立第一個 MON..."
pveceph mon create

echo ""
echo ">>> 在 pve01 上建立第一個 MGR..."
pveceph mgr create

echo ""
echo ">>> 完成。確認 Ceph 狀態："
ceph -s

echo ""
echo ">>> 接下來請到 pve02 / pve03 執行 05-ceph-mon-mgr-add.sh，"
echo "    為 cluster 增加 MON（建議湊到 3 個以確保 quorum）。"
