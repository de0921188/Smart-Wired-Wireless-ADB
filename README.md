# Smart Wired & Wireless ADB

由 QingCode 維護的 KernelSU 模組，透過管理器內的 WebUI 管理 USB ADB、TLS 無線偵錯、固定 TCP 連接埠與信任 Wi-Fi 自動化。介面提供繁體中文、簡體中文、英文與跟隨系統語言。

| 項目 | 內容 |
| --- | --- |
| 模組名稱 | Smart Wired & Wireless ADB |
| 模組 ID | smart_wired_wireless_adb |
| 作者 | QingCode |
| 目前版本 | 0.2.6 |
| 版本碼 | 10 |
| 授權 | Apache-2.0 |

目前提供模組原始碼。安裝套件可依下方指令在本機產生。

WebUI 的操作分為四個分頁。

| 分頁 | 功能 |
| --- | --- |
| 狀態 | TLS 開關、TLS 埠、TCP 設定埠、Wi-Fi 名稱、區域 IP、Root 狀態、背景心跳、ADB 位址複製、15／60 分鐘限時計時 |
| 無線 | 多個信任 SSID、目前網路加入信任、已儲存與可用網路清單、搜尋與排序、固定 TCP 埠、系統配對入口與配對指令複製 |
| 有線 | USB 偵錯手動開關、連接時自動開啟、拔除時自動關閉、已授權主機金鑰指紋、個別與批次信任 |
| 設定 | Wi-Fi 自動化、開機首次解鎖後執行、自動複製位址、固定 TCP 模式、語言與診斷入口 |

診斷畫面提供背景心跳、實際監聽資訊、最近事件與報告複製。區域 IP 從 wlan0 讀取，Tailscale IP 從 tailscale0 讀取，各自提供 ADB 位址複製按鈕。

執行環境需要具備 Root 與模組支援的 KernelSU、可開啟模組 WebUI 的管理器，以及提供 settings、cmd wifi、dumpsys usb、getprop、setprop、ss 等指令的 Android 系統。腳本使用 KernelSU 內建的 BusyBox。限時計時另需要可寫入的 /sys/power/wake_lock 與 /sys/power/wake_unlock。已實測平台為 Xiaomi 17 Ultra、Android 16，其他 ROM 的指令輸出與核心支援情況需要另外驗證。

本專案的控制流程由 KernelSU 腳本與 WebUI 執行。系統產生配對碼後，使用者將配對資料填入 WebUI，組合並複製 adb pair 指令。

從原始碼產生安裝套件時，請將 module/ 內的檔案放到 ZIP 根目錄，使 module.prop 位於根層。

Windows PowerShell 可在專案根目錄執行。

~~~powershell
Push-Location module
tar.exe -a -cf ../Smart-Wired-Wireless-ADB-0.2.6.zip module.prop control.sh extra.sh service.sh uninstall.sh customize.sh migrate.sh LICENSE webroot
Pop-Location
~~~

Linux 或 macOS 可在專案根目錄執行。

~~~sh
cd module
zip -r ../Smart-Wired-Wireless-ADB-0.2.6.zip module.prop control.sh extra.sh service.sh uninstall.sh customize.sh migrate.sh LICENSE webroot
~~~

產生套件後，依序完成安裝。

1. 在 KernelSU 管理器的模組頁選取本機產生的 ZIP。
2. 確認安裝資訊中的名稱、作者與模組 ID。
3. 重開機並完成首次解鎖。
4. 回到管理器，開啟 Smart Wired & Wireless ADB 的 WebUI。
5. 在無線頁選擇信任的 Wi-Fi，在有線頁設定需要的 USB 規則。

開機背景程序會等待 sys.boot_completed 與主要使用者的 RUNNING_UNLOCKED 狀態，再套用自動化。背景每五秒檢查一次規則。關閉「開機首次解鎖後執行自動化」後，手動開啟 WebUI 可啟用本次執行的監測。

TLS 無線偵錯與固定 TCP 分別由系統開關與 adbd 連接埠設定管理。

| 模式 | 操作與連線 |
| --- | --- |
| TLS 無線偵錯 | 使用系統配對碼建立授權，連線埠由 Android 分配，從 WebUI 讀取目前埠號 |
| 固定 TCP | 在無線頁套用 1024 至 65535 的埠號，常用設定為 5555；套用時會重新啟動 adbd，現有偵錯連線會短暫中斷 |

以下命令在電腦上執行，PHONE_IP、PAIRING_PORT、PAIRING_CODE 與 TLS_PORT 請替換為手機系統畫面和 WebUI 顯示的值。

~~~sh
adb pair PHONE_IP:PAIRING_PORT PAIRING_CODE
adb connect PHONE_IP:TLS_PORT
adb devices -l
~~~

固定 TCP 可使用套用的埠號連線，例如以下命令。

~~~sh
adb connect PHONE_IP:5555
~~~

配對操作從「開始系統配對」進入開發人員選項，再選擇「無線偵錯 → 使用配對碼配對裝置」。WebUI 中的配對欄位會在最後一次輸入兩分鐘後清除。

信任 Wi-Fi 依 SSID 名稱比對，可從目前連線、網路清單或手動輸入新增。背景偵測到網路變更時，會依信任規則開啟或關閉 TLS 偵錯。變更信任清單或重新啟用自動化，也會重新評估目前網路。

限時計時提供 15 與 60 分鐘。啟動前，先在無線頁停用固定 TCP。可以選擇暫停目前連線的信任自動化，或停用自動開啟。到期或手動關閉後，目前同一連線會保持暫停，之後切換網路時重新判斷規則。限時計時管理 TLS 開關，固定 TCP 的開關由無線頁管理。

計時使用裝置 uptime 與 boot ID，期限保存於設定目錄。重開機會讓原有工作階段進入關閉處理，於首次解鎖後由背景程序執行。計時期間會持有具核心逾時上限的喚醒鎖，使螢幕關閉後仍可繼續執行，並增加耗電。到期會釋放喚醒鎖，實際動作可能有約一個背景檢查週期的延遲。

USB 信任清單使用 Android 已授權 ADB 主機金鑰的 MD5 指紋。接入 USB 時，只要仍有已授權且被設為信任的金鑰，自動規則便可開啟 USB 偵錯。連線電腦的存取權仍由 Android 授權機制判斷。拔除自動關閉由獨立開關控制。指紋代表授權金鑰，電腦重新產生金鑰後需要重新確認信任設定。

Tailscale ADB 位址由手機現有的 tailscale0 介面取得。跨網使用時，電腦與手機需要具備可互通的 Tailnet 連線、路由與存取規則，再使用顯示的位址連線。

~~~sh
adb connect TAILSCALE_IP:ADB_PORT
~~~

位址顯示與複製已驗證，跨網 ADB 端到端連線仍待驗證。本機位址讀取使用 ip 指令，網路資訊查詢集中在手機本機介面。

設定與執行狀態保存在 /data/adb/smart_wired_wireless_adb。

| 檔案 | 用途 |
| --- | --- |
| ssids | 信任的 Wi-Fi 名稱 |
| keys | 被設為信任的授權主機金鑰指紋 |
| automatic、boot_start | Wi-Fi 自動化與開機偏好 |
| usb_auto_on、usb_auto_off | USB 接入與拔除規則 |
| auto_copy、locale、tcp_port | 位址複製、介面語言與固定埠 |
| deadline、timer_boot、timer_uptime | 限時工作階段 |
| previous、runtime_active、usb_link | 自動化執行狀態 |
| events、last_trigger、heartbeat | 最近事件、上次觸發與背景心跳 |
| radio_error、usb_error | 最近操作錯誤 |

日誌最多保留 100 筆事件。本機事件可能包含 Wi-Fi 名稱；WebUI 複製診斷報告時，會遮蔽 SSID、IPv4 與帶括號的 IPv6 位址。

安裝 0.2.6 可從舊 ID adbx_webui 遷移。安裝器會在鎖保護下備份舊設定與模組，於新目錄尚未存在時建立設定副本，保留 Wi-Fi 信任、USB 指紋、偏好和日誌。既有新 ID 設定會繼續使用。舊 ID 模組會停用，於重開機時移除；舊卸載流程會退役，避免移除時干擾新模組。

遷移備份位於 /data/adb/smart_wired_wireless_adb-backups。舊設定目錄 /data/adb/adbx_webui 亦保留供回復。遷移程式中的舊 ID 用於辨識既有安裝。

升級目前的新 ID 版本時，可在管理器重新安裝本機產生的套件，再重開機與首次解鎖。若要連同結束偵錯一起移除模組，可先透過 WebUI 關閉 TLS、停用固定 TCP，再使用 KernelSU 的移除流程。卸載腳本會清理新 ID 的設定目錄，遷移備份保留供使用者管理。

問題排查可從診斷頁的心跳、錯誤與監聽資訊開始。

| 現象 | 檢查方式 |
| --- | --- |
| 開機後尚未執行自動化 | 完成首次解鎖，確認模組啟用與開機偏好 |
| WebUI 顯示讀取失敗 | 從 KernelSU 管理器重新開啟，檢查模組 ID 及錯誤文字 |
| 限時計時啟動失敗 | 停用固定 TCP，確認核心喚醒鎖介面與錯誤資訊 |
| 信任 Wi-Fi 未觸發 | 確認目前 SSID、信任清單、自動化開關，以及同一連線的暫停狀態 |
| USB 未自動開啟 | 確認線材支援資料傳輸、Android 已授權主機金鑰、指紋信任和自動化開關 |
| TLS 已關閉但仍可連線 | 檢查固定 TCP 設定埠及實際監聽資訊，透過無線頁管理 TCP |
| Tailscale 連線逾時 | 確認兩端 Tailnet 狀態、路由、ACL 與 ADB 監聽埠 |
| 開關被重新改動 | 檢查其他 ADB 自動化工具或系統設定是否同時控制偵錯 |

實機驗證記錄以 2026-11-26、Xiaomi 17 Ultra、Android 16 為基礎。

| 項目 | 驗證結果 |
| --- | --- |
| Wi-Fi 重連 | 重新連上信任網路後，自動開啟 TLS |
| USB 實體拔插 | 拔除後關閉、插回後開啟 |
| 首次解鎖後恢復 | 0.2.4 調整啟動時機後，觀察超過 30 秒維持啟用 |
| 完整 15 分鐘 | 到期後約四秒關閉，TLS 埠消失，之後 129 秒保持關閉 |
| ID 遷移 | 0.2.6 已驗證設定與金鑰一致、舊 ID 移除、新路徑狀態查詢成功 |
| 安裝內容 | 0.2.6 手機上的執行檔與套件原始碼逐檔核對一致 |
| 語言與版面 | 三種語言的動態狀態、事件與倒數通過渲染檢查 |
| 60 分鐘與跨網 ADB | 持續列為待完成的端到端驗證項目 |

0.2.6 的首次解鎖後背景啟動驗證仍待完成。其他手機、ROM 與核心的相容性可透過實際操作及診斷資訊確認。

原始碼配置如下。

~~~text
.
├── README.md
├── LICENSE
└── module/
    ├── module.prop
    ├── customize.sh
    ├── migrate.sh
    ├── service.sh
    ├── control.sh
    ├── extra.sh
    ├── uninstall.sh
    ├── LICENSE
    └── webroot/
        ├── index.html
        ├── app.js
        └── language.js
~~~

customize.sh 負責安裝時呼叫遷移；migrate.sh 執行備份與舊 ID 退役；service.sh 等待開機及首次解鎖後，每五秒呼叫控制層。control.sh 負責鎖、狀態寫入與控制入口，extra.sh 提供自動化、USB 金鑰、網路清單與診斷操作。WebUI 透過管理器的 ksu.exec 呼叫控制入口。

JavaScript 可使用 Node.js 進行語法檢查。

~~~sh
node --check module/webroot/app.js
node --check module/webroot/language.js
~~~

Shell 會使用 Android /system/bin/sh 與 KernelSU BusyBox 執行，裝置上的語法與操作驗證應配合目標 ROM 進行。貢獻問題回報時，請提供手機型號、Android 版本、管理器版本、模組版本、重現步驟與處理過的診斷資訊。

本專案依 Apache License 2.0 授權，完整條文見 LICENSE。

管理器整合方式可參考 KernelSU 官方文件。[模組文件](https://kernelsu.org/guide/module.html)、[WebUI 文件](https://kernelsu.org/guide/module-webui.html)