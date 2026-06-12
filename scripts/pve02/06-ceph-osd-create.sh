#!/bin/bash
# 06-ceph-osd-create.sh
#
# 用途：在 pve01 / pve02 / pve03 三台上，把 virtio1/virtio2/virtio3
#       （三顆 10GB 的額外磁碟）建立為 Ceph OSD。
#       三台都跑完後，共會有 9 個 OSD。
#
# 使用方式（三台都要跑）：
#   1. 確認 MON/MGR 已建立完成（ceph -s 顯示 quorum 正常）
#   2. chmod +x 06-ceph-osd-create.sh
#   3. ./06-ceph-osd-create.sh
#
# 注意：
#   - 此腳本會自動找出 /dev/sdb, /dev/sdc, /dev/sdd（或 vdb/vdc/vdd，
#     依 virtio-scsi 對應的裝置名稱而定）並建立為 OSD。
#   - 執行前務必確認這些磁碟「沒有」任何資料，腳本會直接 wipe 並建立 OSD。
#   - lsblk 會列出目前磁碟，腳本執行前會先顯示供確認。

set -euo pipefail

echo ">>> 目前磁碟狀態（lsblk）："
lsblk -d -o NAME,SIZE,TYPE,MOUNTPOINT

echo ""
echo ">>> 找出系統碟（通常是 36G 的那顆）以外的磁碟..."

# 找出所有 type=disk 且大小約為 10G 的裝置
CANDIDATES=$(lsblk -dn -o NAME,SIZE,TYPE | awk '$3=="disk" && $2 ~ /^10G/ {print $1}')

if [ -z "${CANDIDATES}" ]; then
  echo "!!! 找不到大小為 10G 的候選磁碟，請手動確認 lsblk 輸出後再調整本腳本。"
  exit 1
fi

echo ">>> 找到以下候選磁碟（將建立為 OSD）："
for dev in ${CANDIDATES}; do
  echo "    /dev/${dev}"
done

echo ""
read -p ">>> 確認以上磁碟皆可安全清空並建立為 OSD？(yes/no): " CONFIRM
if [ "${CONFIRM}" != "yes" ]; then
  echo "已取消。"
  exit 0
fi

for dev in ${CANDIDATES}; do
  echo ""
  echo ">>> 建立 OSD：/dev/${dev}"
  pveceph osd create "/dev/${dev}"
done

echo ""
echo ">>> 完成。確認 Ceph 狀態："
ceph -s

echo ""
echo ">>> 三台都跑完後，共應有 9 個 OSD。可用以下指令確認分布："
echo "    ceph osd tree"
echo "    ceph osd df"
echo ""
echo ">>> 接下來可以建立 pool 並開始測試，例如："
echo "    ceph osd pool create testpool 32 32"
echo "    ceph osd pool application enable testpool rbd"
