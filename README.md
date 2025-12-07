# LibreSpeed Zabbix 監視テンプレート

このリポジトリは **LibreSpeed CLI** を用いた回線速度測定結果を  
Windows クライアントから **Zabbix Server へ `zabbix_sender` によって送信し監視するためのテンプレート**です。

LibreSpeed の計測結果（Download / Upload / Ping / Jitter）を  
**Zabbix のトラッパーアイテムとして受信し、速度低下や遅延増加の異常を検知できます。**

イントラネットにある各拠点とデータセンター間の HTTP 通信速度を監視する用途を想定しています。

計測の集中により計測サーバー側の負荷が高まると正しい結果が得られない可能性が考えられたため、計測タイミングを分散させるためにタスクスケジューラでランダム遅延1時間を設定しています。

---

## 🚀 主な機能

- LibreSpeed CLI による速度計測（Windows）
- 計測結果を Zabbix へ送信（zabbix_sender）
- Download / Upload / Ping / Jitter を Zabbix で可視化
- 異常検知トリガーを標準搭載
- Windows タスクスケジューラにより **ログオン不要で自動測定可能**
- 測定間隔 1 時間 + ランダム遅延 1 時間でサーバー負荷を分散

---

## 📁 リポジトリ構成

```
librespeed-zabbix-template/
├─ templates/
│   └─ librespeed_template.yaml       # Zabbix テンプレート
├─ scripts/
│   └─ librespeed_zabbix.ps1          # LibreSpeed計測＋Zabbix送信スクリプト
├─ scheduler/
│   └─ register_librespeed_task.ps1   # タスク登録スクリプト（SYSTEM 実行）
└─ README.md
```

---

## 🧰 必要環境

- Zabbix Server 7.x
- Windows + Zabbix Agent 2
- LibreSpeed CLI  
  https://github.com/librespeed/speedtest

---

## 🛠️ セットアップ手順

---

### **1. LibreSpeed CLI の配置**

LibreSpeed CLI をダウンロードし、以下へ配置します：

```
C:\Program Files\Zabbix Agent 2\scripts\LibreSpeed\
```

---

### **2. PowerShell スクリプトの配置**

`scripts/librespeed_zabbix.ps1` を上記フォルダへ配置します。

⚠ **このスクリプトには必ず以下の値を自分の環境に合わせて修正してください**：

| 変数名 | 説明 |
|--------|------|
| `CHANGE_THIS_PATH_TO_librespeed-cli.exe` | LibreSpeed CLI の実行パス |
| `CHANGE_THIS_PATH_TO_server.json` | server.json のパス |
| `CHANGE_THIS_PATH_TO_zabbix_sender.exe` | zabbix_sender.exe のパス |
| `CHANGE_THIS_ZABBIX_SERVER_IP` | Zabbix サーバーの IP アドレス |

例（書き換え前）：

```
$libre = "CHANGE_THIS_PATH_TO_librespeed-cli.exe"
$serverJson = "CHANGE_THIS_PATH_TO_server.json"
$zbxSender = "CHANGE_THIS_PATH_TO_zabbix_sender.exe"
$zbxSrv = "CHANGE_THIS_ZABBIX_SERVER_IP"
```

---

### **3. server.json の作成**

以下を作成し同じフォルダへ配置します：

```
C:\Program Files\Zabbix Agent 2\scripts\LibreSpeed\server.json
```

テンプレート：

```json
[
  {
    "id": 1,
    "name": "CHANGE_THIS_SERVER_NAME",
    "server": "http://CHANGE_THIS_SERVER_ADDRESS/speedtest/backend/",
    "dlURL": "garbage.php",
    "ulURL": "empty.php",
    "pingURL": "empty.php",
    "getIpURL": "getIP_util.php"
  }
]
```

⚠ 必ず下記を自分の環境に変更してください：

| 項目 | 説明 |
|------|------|
| `CHANGE_THIS_SERVER_NAME` | 好きなサーバー名 |
| `CHANGE_THIS_SERVER_ADDRESS` | LibreSpeed ホストの IP or FQDN |

⚠ getIpURL：``getIP.php``はphp 8.1以上が必要なため、この例では``getIP_util.php``を使用しています。


---

### **4. タスクスケジューラの自動登録**

管理者権限の PowerShell で以下を実行：

```
scheduler/register_librespeed_task.ps1
```

これにより以下のタスクが作成されます：

| 内容 | 設定 |
|------|------|
| タスク名 | LibreSpeed Zabbix Sender |
| 実行ユーザー | SYSTEM（ログオン不要） |
| 実行間隔 | 毎時 1 回 |
| ランダム遅延 | 最大 1 時間 |

---

## 📊 Zabbix テンプレートの登録

`templates/librespeed_template.yaml` を Zabbix 管理画面からインポートし、  
監視対象ホストにリンクしてください。

---

## 📝 テンプレートのアイテム

| Item | Key | 単位 | 説明 |
|------|-----|------|------|
| Download | librespeed.download | Mbps | 下り速度 |
| Upload | librespeed.upload | Mbps | 上り速度 |
| Ping | librespeed.ping | 秒 | RTT |
| Jitter | librespeed.jitter | 秒 | ジッター |

※ LibreSpeed CLI の JSON 出力は **常に Mbps（download/upload）・秒（ping/jitter）で返される仕様**です。

---

## ⚠️ トリガー一覧

### 速度低下
- `{$DOWNLOAD_MIN}` 未満  
- `{$UPLOAD_MIN}` 未満

### レイテンシ異常
- `{$PING_MAX}` 超え
- `{$JITTER_MAX}` 超え

### データ未取得（nodata）
- **2 時間データなしで警告**

理由：タスク実行が  
**1時間間隔 + ランダム遅延1時間**  
のため最長 2 時間値が来なくても通常。

---

## 🔧 マクロ（しきい値）

| マクロ | 初期値 | 説明 |
|--------|--------|------|
| `{$DOWNLOAD_MIN}` | 300 | 300Mbps 未満で警告 |
| `{$UPLOAD_MIN}`   | 300 | 300Mbps 未満で警告 |
| `{$PING_MAX}`     | 0.050 | 50ms 超えで警告 |
| `{$JITTER_MAX}`   | 0.050 | 50ms 超えで警告 |

---

## 📈 グラフ

- WAN Speed（Download / Upload）
- Ping & Jitter

Zabbix の標準グラフとして自動生成されます。

---

## 🎯 推奨ユースケース

- 拠点ネットワーク品質モニタリング
- 夜間の帯域劣化監視
- ISP 品質監視
- 拠点 × データセンター間の速度比較

---

## 📝 ライセンス

MIT License

---

## 🤝 コントリビュート

PR・Issue 歓迎します！

---

