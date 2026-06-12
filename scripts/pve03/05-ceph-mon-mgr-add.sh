#!/bin/bash
# 05-ceph-mon-mgr-add.sh
#
# 用途：在 pve02 / pve03 上各增加一個 MON（與一個 MGR）
#       使 cluster 共有 3 個 MON，確保 quorum（容許單點故障）
#
# 使用方式：
#   1. 確認 pve01 已執行 04-ceph-init.sh 並成功
#   2. 確認本機 vmbr1.30 已生效（10.10.30.12 或 10.10.30.13）
#   3. chmod +x 05-ceph-mon-mgr-add.sh
#   4. ./05-ceph-mon-mgr-add.sh
#
# 註：MGR 不一定每台都需要，但建議至少 2 個（active + standby）。
#     此腳本預設兩台都建立 MGR，可依需求調整。

set -euo pipefail

echo ">>> 在本機建立 MON..."
pveceph mon create

echo ""
echo ">>> 在本機建立 MGR..."
pveceph mgr create

echo ""
echo ">>> 完成。確認 Ceph 狀態（quorum 應顯示多個 MON）："
ceph -s

echo ""
echo ">>> 三台 MON 都建立完成後，接下來請到三台分別執行 06-ceph-osd-create.sh，"
echo "    把 virtio1/2/3（共 9 顆磁碟）建立為 OSD。"
