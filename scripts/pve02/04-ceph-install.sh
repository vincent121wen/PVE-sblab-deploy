#!/bin/bash
# 03-ceph-install.sh
#
# 用途：在 pve01 / pve02 / pve03 三台上都安裝 Ceph 套件
#       （此腳本三台都要跑一次）
#
# 使用方式：
#   1. 確認 cluster 已經建立完成（pvecm status 顯示三個節點都在線）
#   2. chmod +x 03-ceph-install.sh
#   3. ./03-ceph-install.sh
#
# 註：
#   - 這裡使用 pveceph install 安裝指定版本（squid，對應 PVE 9.x 的預設 Ceph 版本）
#   - 若 pveceph install 詢問是否繼續，請輸入 y
#   - --repository no-subscription 表示使用免訂閱的 Ceph repo（lab 環境適用）

set -euo pipefail

CEPH_VERSION="squid"

echo ">>> 安裝 Ceph（版本：${CEPH_VERSION}，repository：no-subscription）"
echo "    這個過程會需要一些時間，請耐心等候..."

pveceph install --version "${CEPH_VERSION}" --repository no-subscription

echo ""
echo ">>> 安裝完成。確認 ceph 版本："
ceph --version

echo ""
echo ">>> 三台都跑完此腳本後，請到 pve01 執行 04-ceph-init.sh 初始化 Ceph cluster。"
