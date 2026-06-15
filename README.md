# sblab-deploy

在 pve-5（家用Lab機）上的 2011/2012/2013（pve01/pve02/pve03）三台 VM 上，
建立一個小型 PVE Cluster + Ceph 環境，命名為 **sblab**。

目的：練習 PVE Cluster 與 Ceph 的建置流程，環境設計貼近 production
（pve-071~075）的 public/cluster network 分離概念，方便對照學習。

## 環境規劃

### 節點

| 節點   | VMID | vmbr0（管理）       |
|--------|------|---------------------|
| pve01  | 2011 | 192.168.168.11/24    |
| pve02  | 2012 | 192.168.168.12/24    |
| pve03  | 2013 | 192.168.168.13/24    |

### vmbr1（VLAN aware）+ VLAN 子介面

net1 設定為 trunk（VLAN aware），三台都建立以下 VLAN 子介面：

| VLAN | 用途           | 網段           | pve01           | pve02           | pve03           |
|------|----------------|----------------|-----------------|-----------------|-----------------|
| 10   | corosync       | 10.10.10.0/24  | 10.10.10.11/24  | 10.10.10.12/24  | 10.10.10.13/24  |
| 30   | ceph-public    | 10.10.30.0/24  | 10.10.30.11/24  | 10.10.30.12/24  | 10.10.30.13/24  |
| 40   | ceph-cluster   | 10.10.40.0/24  | 10.10.40.11/24  | 10.10.40.12/24  | 10.10.40.13/24  |

（VLAN 20 預留未使用）

### 磁碟 / OSD

每台 VM 有 3 顆額外的 10GB 磁碟（virtio1/2/3），三台共 9 顆，
全部建立為 Ceph OSD，replica size = 3、failure domain = host。

### Cluster 名稱

`sblab`

## 執行順序

腳本依節點分別放在 `scripts/pve01/`、`scripts/pve02/`、`scripts/pve03/`，
檔名前的數字代表執行順序。**所有腳本都需要用 root 在對應節點的 Shell 中執行。**

### Step 1：網路設定（三台都要跑）

```bash
./01-network-setup.sh
ifreload -a
```

執行後確認：

```bash
ip -br addr show vmbr1.10
ip -br addr show vmbr1.30
ip -br addr show vmbr1.40
```

三台都應該能看到對應的 IP，且互相 ping 得到（例如在 pve01 上
`ping 10.10.10.12`、`ping 10.10.10.13`）。

> 若遇到 `bonding_masters` 相關錯誤或 IP 設定錯誤，請參考下方
> 「執行記錄 / 已知問題」章節。

### Step 2：設定 /etc/hosts（三台都要跑）

```bash
./02-hosts-setup.sh
```

三台內容相同，會把彼此在管理網路、corosync、ceph-public、ceph-cluster
四個網段的 IP 對應寫入 `/etc/hosts`。執行後可測試：

```bash
ping -c 2 pve02-corosync
ping -c 2 pve03-ceph-public
```

### Step 3：建立 Cluster

先在 **pve01** 執行：

```bash
./03-cluster-create.sh
```

再到 **pve02** 和 **pve03** 分別執行：

```bash
./03-cluster-join.sh
```

執行後在任一節點用 `pvecm status` 確認三個節點都在 cluster 中。

### Step 4：安裝 Ceph（三台都要跑）

```bash
./04-ceph-install.sh
```

### Step 5：初始化 Ceph（只在 pve01）

```bash
./05-ceph-init.sh
```

這會設定 public/cluster network，並在 pve01 建立第一個 MON + MGR。

### Step 5b：增加 MON/MGR（pve02、pve03）

```bash
./05-ceph-mon-mgr-add.sh
```

完成後用 `ceph -s` 確認有 3 個 MON 且 quorum 正常。

### Step 6：建立 OSD（三台都要跑）

```bash
./06-ceph-osd-create.sh
```

腳本會自動找出 10GB 的磁碟並詢問確認，三台跑完後共有 9 個 OSD。

完成後可用：

```bash
ceph -s
ceph osd tree
ceph osd df
```

確認叢集狀態為 `HEALTH_OK`。

## 後續

建立完成後即可開始 [ceph-notes](https://github.com/vincent121wen/ceph-notes)
的學習計畫，在這個 sblab 環境上做：

- 第一週：`ceph -s` / `osd df` / `osd tree` 健康檢查
- 第二週：模擬 OSD 故障，觀察 peering / recovery / backfill
- 第三週：`rados bench` 效能測試、PG 數量檢視
- 第四週：監控整合（可考慮對接 Zabbix）

## 目錄結構

```
sblab-deploy/
├── README.md
└── scripts/
    ├── templates/          # 通用範本（含註解說明，未填入特定節點參數）
    ├── pve01/
    │   ├── 01-network-setup.sh
    │   ├── 02-hosts-setup.sh
    │   ├── 03-cluster-create.sh
    │   ├── 04-ceph-install.sh
    │   ├── 05-ceph-init.sh
    │   └── 06-ceph-osd-create.sh
    ├── pve02/
    │   ├── 01-network-setup.sh
    │   ├── 02-hosts-setup.sh
    │   ├── 03-cluster-join.sh
    │   ├── 04-ceph-install.sh
    │   ├── 05-ceph-mon-mgr-add.sh
    │   └── 06-ceph-osd-create.sh
    └── pve03/
        ├── 01-network-setup.sh
        ├── 02-hosts-setup.sh
        ├── 03-cluster-join.sh
        ├── 04-ceph-install.sh
        ├── 05-ceph-mon-mgr-add.sh
        └── 06-ceph-osd-create.sh
```

## 注意事項

- 所有腳本執行前都會做基本檢查（例如確認 VLAN 介面 IP 是否正確），
  但仍建議**先讀過腳本內容**再執行，尤其是 `05-ceph-osd-create.sh`
  會直接 wipe 磁碟。
- `01-network-setup.sh` 會自動偵測「除了 vmbr0 之外的網卡」作為
  vmbr1 的 port，執行前建議先確認 `lsblk` / `ip -br link` 輸出符合預期。
- 若中途某一步失敗，建議先排查、修正後再繼續下一步，不要跳過。

## 執行記錄 / 已知問題（Step 1：網路設定）

實際在 sblab 三台上執行時，遇到並修正了以下問題，記錄供之後參考：

### 問題 1：`bonding_masters` 被誤判為網卡

舊版腳本用 `ls /sys/class/net | grep -Ev '^(lo|vmbr|veth|tap|fwbr|fwln|fwpr)'`
偵測「第二張網卡」，但 `/sys/class/net/bonding_masters` 是系統的虛擬檔案、
不是真實網卡，導致被誤判為要拿來當 vmbr1 的 port，產生以下錯誤：

```
error: vmbr1: bridge port bonding_masters does not exist
error: netlink: bonding_masters: cannot enslave link bonding_masters to vmbr1 ...
```

**已修正**：`templates/01-network-setup.sh`（及各節點對應腳本）的偵測 regex
已加入 `bonding_masters` 排除：

```
ALL_NICS=$(ls /sys/class/net | grep -Ev '^(lo|vmbr|veth|tap|fwbr|fwln|fwpr|bonding_masters)')
```

若是用舊版腳本已經產生問題的環境，手動修正方式（將 `bonding_masters`
替換為實際的第二張網卡名稱，例如 `ens19`）：

```bash
sed -i \
  -e 's/iface bonding_masters inet manual/iface ens19 inet manual/' \
  -e 's/bridge-ports bonding_masters/bridge-ports ens19/' \
  /etc/network/interfaces
ifreload -a
```

### 問題 2：pve03 原始 `/etc/network/interfaces` 含有孤立的 `:` 字元

pve03 的原始檔案在 `iface lo inet loopback` 之後多了一行單獨的 `:`，
套用新設定後被 `ifreload` 檢查出來：

```
error: /etc/network/interfaces: line2: iface lo: invalid syntax ':'
```

**處理方式**：刪除該行後即可正常 `ifreload -a`：

```bash
sed -i '/^:$/d' /etc/network/interfaces
ifreload -a
```

### 問題 3：pve02 / pve03 誤用 pve01 的設定（IP 都變成 `.11`）

實際操作時，pve02 / pve03 是直接複製 pve01 已經修改過的
`/etc/network/interfaces`（或使用了 `NODE_NUM="11"` 的腳本），
導致三台的 VLAN 子介面 IP 都變成 `.11`，造成 IP 衝突。

**正確做法**：務必使用各節點專屬的腳本（`scripts/pve02/01-network-setup.sh`
內建 `NODE_NUM="12"`，`scripts/pve03/01-network-setup.sh` 內建
`NODE_NUM="13"`），不要互相複製已產生的 `/etc/network/interfaces`。

若已經發生 IP 衝突，修正方式（以 pve02 改回 `.12` 為例）：

```bash
sed -i \
  -e 's/10.10.10.11\/24/10.10.10.12\/24/' \
  -e 's/10.10.30.11\/24/10.10.30.12\/24/' \
  -e 's/10.10.40.11\/24/10.10.40.12\/24/' \
  /etc/network/interfaces
ifreload -a
```

### 最終驗證結果

三台 VLAN 10/30/40 子介面互通測試（從 pve01 ping pve02/pve03）全部
成功，0% packet loss。**Step 1 已完成。**

## 待辦 / 下一步（Step 3：建立 Cluster）

- [ ] 在 pve01 執行 `pvecm create sblab --link0 10.10.10.11`
- [ ] 在 pve02 執行 `pvecm add 10.10.10.11 --link0 10.10.10.12`
- [ ] 在 pve03 執行 `pvecm add 10.10.10.11 --link0 10.10.10.13`
- [ ] `pvecm status` 確認三節點 quorum 正常


## 執行記錄 / 已知問題（Step 3：Cluster Join）

### 問題：pvecm add 用 corosync IP 會導致 SSL hostname 驗證失敗

原版腳本的 `pvecm add` 使用 corosync IP（`10.10.10.11`）連線，
但 pve01 的 SSL 憑證是用 hostname `pve01` 或管理 IP（`192.168.168.11`）
簽發的，導致以下錯誤：

```
500 Can't connect to 10.10.10.11:8006 (hostname verification failed)
```

**已修正**：`03-cluster-join.sh` 的 `pvecm add` 改為使用管理 IP：

```bash
pvecm add 192.168.168.11 --link0 10.10.10.12   # pve02
pvecm add 192.168.168.11 --link0 10.10.10.13   # pve03
```

API 連線走管理網路（`192.168.168.11`），corosync 心跳仍走 VLAN10（`--link0`）。

### 備註：也可以用 GUI 方式 join

若腳本方式有問題，可在 pve02/pve03 的 GUI 上透過
`Datacenter` → `Cluster` → `Join Information` 的方式加入，
GUI 會自動處理 API 連線與 corosync link 的設定。

## 執行記錄（Step 7：Ceph Pool + VM Storage 建立與驗證）

### Pool 建立

在 pve01 GUI 的 `pve01` → `Ceph` → `Pools` 建立：
- **Pool 名稱**：`vm-pool`
- **Size**：3（三副本）
- **Min. Size**：2
- **PG Autoscale**：on

### Storage 建立

在 `Datacenter` → `Storage` → `Add` → `RBD` 建立：
- **ID**：`ceph-vm`（PVE 層 storage 名稱）
- **Pool**：`vm-pool`（對應的 Ceph pool）
- **Monitor(s)**：pve01, pve02, pve03
- **Content**：Disk image

### PVE 層 vs Ceph 層的關係

```
PVE 層（GUI/API 操作）
  └── ceph-vm（Storage ID）
        ↓ 指向
Ceph 層（實際儲存）
  └── vm-pool（Ceph Pool）
        ↓ 分散存放於
        osd.0 ~ osd.8（pve01/pve02/pve03 各 3 顆磁碟）
```

- `ceph-vm` 是建 VM 時選的 storage 名稱（PVE 層）
- `vm-pool` 是 Ceph 指令操作的 pool 名稱（Ceph 層）
- PVE 自動產生的 `vm-pool` storage entry 已停用，避免混淆

### 驗證結果

建立測試 VM（VMID 9001），確認磁碟存在 Ceph pool 中：

```bash
rbd ls vm-pool
# 輸出：vm-9001-disk-0
```

**整個建置流程驗證完成，HEALTH_OK。**
