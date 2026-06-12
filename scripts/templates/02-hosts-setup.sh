#!/bin/bash
# 02-hosts-setup.sh
#
# 用途：在 pve01 / pve02 / pve03 三台上，把彼此在各個網段的 IP
#       對應加入 /etc/hosts，方便辨識與後續設定。
#
# 使用方式（三台都要跑）：
#   1. 確認 Step 1（vmbr1 + VLAN 子介面）已完成且三台互通
#   2. chmod +x 02-hosts-setup.sh
#   3. ./02-hosts-setup.sh

set -euo pipefail

HOSTS_FILE="/etc/hosts"
MARKER="# ===== sblab hosts ====="

if grep -q "${MARKER}" "${HOSTS_FILE}"; then
  echo ">>> /etc/hosts 已包含 sblab 區塊，跳過寫入。"
  exit 0
fi

echo ">>> 寫入 /etc/hosts..."

cat >> "${HOSTS_FILE}" <<EOF

${MARKER}
# 管理網路 (vmbr0)
192.168.168.11 pve01
192.168.168.12 pve02
192.168.168.13 pve03

# corosync (VLAN10)
10.10.10.11 pve01-corosync
10.10.10.12 pve02-corosync
10.10.10.13 pve03-corosync

# ceph public (VLAN30)
10.10.30.11 pve01-ceph-public
10.10.30.12 pve02-ceph-public
10.10.30.13 pve03-ceph-public

# ceph cluster (VLAN40)
10.10.40.11 pve01-ceph-cluster
10.10.40.12 pve02-ceph-cluster
10.10.40.13 pve03-ceph-cluster
# ===== end sblab hosts =====
EOF

echo ">>> 完成。內容如下："
echo "-----------------------------------"
tail -n 20 "${HOSTS_FILE}"
echo "-----------------------------------"

echo ""
echo ">>> 驗證（從本機測試其他兩台的各網段是否可解析+互通）："
echo "    範例：ping -c 2 pve02-corosync"
echo "          ping -c 2 pve03-ceph-public"
