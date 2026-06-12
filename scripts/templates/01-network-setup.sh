#!/bin/bash
# 01-network-setup.sh
#
# 用途：在 pve01 / pve02 / pve03 上設定 vmbr1（VLAN aware）
#       並建立三個 VLAN 子介面：
#         - vmbr1.10  -> corosync     10.10.10.X/24
#         - vmbr1.30  -> ceph-public  10.10.30.X/24
#         - vmbr1.40  -> ceph-cluster 10.10.40.X/24
#
# 使用方式：
#   1. 把這個檔案複製到目標節點（pve01/pve02/pve03）
#   2. 編輯下方 NODE_NUM 變數，設定為對應節點編號（11/12/13）
#   3. chmod +x 01-network-setup.sh
#   4. ./01-network-setup.sh
#
# 注意：
#   - 此腳本會在 /etc/network/interfaces 尾端加上新的設定，
#     並建立 /etc/network/interfaces.d/ 下的備份。
#   - 執行後需要 ifreload -a 或 reboot 才會生效。
#   - net1（第二張網卡）目前應為「未使用」狀態，腳本會自動偵測。

set -euo pipefail

# ============================
# 請依節點修改這裡：11 / 12 / 13
# ============================
NODE_NUM="11"
# ============================

IF_FILE="/etc/network/interfaces"
BACKUP_FILE="/etc/network/interfaces.bak.$(date +%Y%m%d-%H%M%S)"

echo ">>> 備份目前的 ${IF_FILE} 到 ${BACKUP_FILE}"
cp "${IF_FILE}" "${BACKUP_FILE}"

echo ">>> 偵測第二張網卡（除了已用於 vmbr0 的那張之外）..."

# 找出目前 vmbr0 使用的 bridge-ports（例如 nic0 或 ens18）
USED_NIC=$(grep -A5 'iface vmbr0' "${IF_FILE}" | grep 'bridge-ports' | awk '{print $2}')
echo "    vmbr0 目前使用：${USED_NIC}"

# 列出所有實體網卡（排除 lo, vmbr*, veth* 等虛擬介面，以及 bonding_masters 等系統虛擬檔案）
ALL_NICS=$(ls /sys/class/net | grep -Ev '^(lo|vmbr|veth|tap|fwbr|fwln|fwpr|bonding_masters)')
echo "    系統上找到的網卡：${ALL_NICS}"

# 找出尚未被使用的那張網卡
SECOND_NIC=""
for nic in ${ALL_NICS}; do
  if [ "${nic}" != "${USED_NIC}" ]; then
    SECOND_NIC="${nic}"
    break
  fi
done

if [ -z "${SECOND_NIC}" ]; then
  echo "!!! 找不到第二張網卡，請手動確認 /sys/class/net 內容後再執行。"
  exit 1
fi

echo "    >>> 將使用 ${SECOND_NIC} 作為 vmbr1 的 port"

# 確認此網卡目前沒有被其他設定引用
if grep -q "${SECOND_NIC}" "${IF_FILE}"; then
  echo "!!! ${SECOND_NIC} 似乎已經出現在 ${IF_FILE} 中，請先確認，避免重複設定。"
  exit 1
fi

echo ">>> 寫入 vmbr1 與 VLAN 子介面設定..."

cat >> "${IF_FILE}" <<EOF

# ===== sblab: vmbr1 (VLAN aware) + VLAN sub-interfaces =====
iface ${SECOND_NIC} inet manual

auto vmbr1
iface vmbr1 inet manual
        bridge-ports ${SECOND_NIC}
        bridge-stp off
        bridge-fd 0
        bridge-vlan-aware yes
        bridge-vids 2-4094

# corosync network
auto vmbr1.10
iface vmbr1.10 inet static
        address 10.10.10.${NODE_NUM}/24

# ceph public network
auto vmbr1.30
iface vmbr1.30 inet static
        address 10.10.30.${NODE_NUM}/24

# ceph cluster network
auto vmbr1.40
iface vmbr1.40 inet static
        address 10.10.40.${NODE_NUM}/24
# ===== end sblab =====
EOF

echo ">>> 完成。設定內容如下："
echo "-----------------------------------"
tail -n 25 "${IF_FILE}"
echo "-----------------------------------"
echo ""
echo ">>> 接下來請執行：ifreload -a"
echo "    （如果 ifreload 不存在，改用：systemctl restart networking 或直接 reboot）"
echo ""
echo ">>> 套用後可用以下指令確認："
echo "    ip -br addr show vmbr1.10"
echo "    ip -br addr show vmbr1.30"
echo "    ip -br addr show vmbr1.40"
