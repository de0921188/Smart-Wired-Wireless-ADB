# Smart Wired & Wireless ADB

由 QingCode 維護的 KernelSU 模組，透過管理器內的 WebUI 管理 USB ADB、TLS 無線偵錯、固定 TCP 連接埠與信任 Wi-Fi 自動化。介面提供繁體中文、簡體中文、英文與跟隨系統語言。

| 項目 | 內容 |
| --- | --- |
| 模組名稱 | Smart Wired & Wireless ADB |
| 模組 ID | smart_wired_wireless_adb |
| 作者 | QingCode |
| 目前版本 | 0.2.9 |
| 版本碼 | 13 |
| 授權 | Apache-2.0 |

目前提供模組原始碼。安裝套件可依下方指令在本機產生。

WebUI 的操作分為四個分頁。

| 分頁 | 功能 |
| --- | --- |
| 狀態 | TLS 開關、TLS 埠、TCP 設定埠、Wi-Fi 名稱、區域 IP、Root 狀態、背景心跳、ADB 位址複製、15／60 分鐘限時計時 |
| 無線 | 多個信任 SSID、目前網路加入信任、已儲存與可用網路清單、搜尋與排序、固定 TCP 埠、系統配對入口與配對指令複製 |
| 有線 | USB 偵錯手動開關、連接時自動開啟、拔除時自動關閉、已授權主機金鑰指紋、個別與批次信任 |
| 設定 | Wi-Fi 自動化、開機首次解鎖後執行、自動複製位址、固定 TCP 模式、桌面 WebUI 捷徑、語言與診斷入口 |

診斷畫面提供背景心跳、實際監聽資訊、最近事件與報告複製。區域 IP 從 wlan0 讀取，Tailscale IP 從 tailscale0 讀取，各自提供 ADB 位址複製按鈕。

執行環境需要具備 Root 與模組支援的 KernelSU、可開啟模組 WebUI 的管理器，以及提供 settings、cmd wifi、dumpsys usb、getprop、setprop、ss 等指令的 Android 系統。腳本使用 KernelSU 內建的 BusyBox。限時計時另需要可寫入的 /sys/power/wake_lock 與 /sys/power/wake_unlock。已實測平台為 Xiaomi 17 Ultra、Android 16，其他 ROM 的指令輸出與核心支援情況需要另外驗證。

本專案的控制流程由 KernelSU 腳本與 WebUI 執行。系統產生配對碼後，使用者將配對資料填入 WebUI，組合並複製 adb pair 指令。

從原始碼產生安裝套件時，請將 module/ 內的檔案放到 ZIP 根目錄，使 module.prop 位於根層。

桌面捷徑由 Java 原始碼編譯成 DEX，由 Android app_process 執行，無須額外 APK。建置需要 JDK 17 或更新版本、Android SDK Platform 36、Build-Tools 36.0.0。產生的 DEX 需放入安裝 ZIP，原始碼庫不追蹤此建置產物。

Windows PowerShell 可在專案根目錄執行。

~~~powershell
$ErrorActionPreference = 'Stop'
./scripts/build-shortcut.ps1
Push-Location module
tar.exe -a -cf ../Smart-Wired-Wireless-ADB-0.2.9.zip module.prop control.sh extra.sh service.sh uninstall.sh customize.sh migrate.sh shortcut.sh wifi-events.sh lib LICENSE webroot
Pop-Location
~~~

Linux 或 macOS 可在專案根目錄執行。

~~~sh
set -e
mkdir -p work/shortcut/classes work/shortcut/dex module/lib
javac --release 8 -classpath "$ANDROID_HOME/platforms/android-36/android.jar" -d work/shortcut/classes shortcut/ShortcutInstaller.java
"$ANDROID_HOME/build-tools/36.0.0/d8" --lib "$ANDROID_HOME/platforms/android-36/android.jar" --min-api 30 --output work/shortcut/dex work/shortcut/classes/org/qingcode/smartadb/ShortcutInstaller.class
cp work/shortcut/dex/classes.dex module/lib/shortcut.dex
cd module
zip -r ../Smart-Wired-Wireless-ADB-0.2.9.zip module.prop control.sh extra.sh service.sh uninstall.sh customize.sh migrate.sh shortcut.sh wifi-events.sh lib LICENSE webroot
~~~

產生套件後，依序完成安裝。

1. 在 KernelSU 管理器的模組頁選取本機產生的 ZIP。
2. 確認安裝資訊中的名稱、作者與模組 ID。
3. 重開機並完成首次解鎖。
4. 點選桌面自動建立的 Smart Wired & Wireless ADB 捷徑開啟 WebUI，或從管理器進入。
5. 在無線頁選擇信任的 Wi-Fi，在有線頁設定需要的 USB 規則。

安裝時會嘗試建立 WebUI 桌面捷徑；手機尚未首次解鎖時，會延至首次解鎖後建立。升級使用固定捷徑 ID 更新名稱、圖示與目標，避免重複新增。支援的管理器套件為 BakaSU、KernelSU 與 KernelSU Next，實際相容性由管理器 WebUI Activity 與桌面捷徑 API 決定。小米 ROM 會為對應管理器允許「建立桌面捷徑」權限（AppOp 10017），已在 BakaSU 與小米桌面驗證自動新增。其他桌面可能要求使用者確認，Android 無法通用保證靜默新增。

手動刪除圖示後，可在 WebUI 設定頁按「建立或更新 WebUI 捷徑」。已送出的自動新增請求會記錄，避免每次開機反覆要求新增；重新安裝或手動操作會重新嘗試。新增失敗不會中止 ADB 自動化，錯誤保存於設定目錄 shortcut_error。卸載會嘗試停用捷徑，桌面可能留下需要手動移除的失效圖示。

開機背景程序會等待 sys.boot_completed 與主要使用者的 RUNNING_UNLOCKED 狀態，再套用自動化。背景每五秒檢查一次規則。關閉「開機首次解鎖後執行自動化」後，仍可查看狀態或診斷；按首頁「開始本次監測」才會啟用規則。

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

限時計時提供 15 與 60 分鐘。固定 TCP 啟用時，按開始計時會詢問是否切換；反向切換也會要求確認。可以選擇暫停目前連線的信任自動化，或停用自動開啟。到期或手動關閉後，目前同一連線會保持暫停，之後切換網路時重新判斷規則。限時計時管理 TLS 開關，固定 TCP 的開關由無線頁管理。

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
| wifi_generation | Wi-Fi 斷線代次 |
| shortcut_requested、shortcut_status、shortcut_error | 桌面捷徑請求、結果與錯誤 |

日誌最多保留 100 筆事件。本機事件可能包含 Wi-Fi 名稱；WebUI 複製診斷報告時，會遮蔽 SSID、IPv4 與帶括號的 IPv6 位址。

安裝 0.2.7 可從舊 ID adbx_webui 遷移。安裝器會在鎖保護下備份舊設定與模組，於新目錄尚未存在時建立設定副本，保留 Wi-Fi 信任、USB 指紋、偏好和日誌。既有新 ID 設定會繼續使用。舊 ID 模組會停用，於重開機時移除；舊卸載流程會退役，避免移除時干擾新模組。

遷移備份位於 /data/adb/smart_wired_wireless_adb-backups。舊設定目錄 /data/adb/adbx_webui 亦保留供回復。遷移程式中的舊 ID 用於辨識既有安裝。

升級目前的新 ID 版本時，可在管理器重新安裝本機產生的套件，再重開機與首次解鎖。若要連同結束偵錯一起移除模組，可先透過 WebUI 關閉 TLS、停用固定 TCP，再使用 KernelSU 的移除流程。卸載腳本會清理新 ID 的設定目錄，遷移備份保留供使用者管理。

問題排查可從診斷頁的心跳、錯誤與監聽資訊開始。

| 現象 | 檢查方式 |
| --- | --- |
| 開機後尚未執行自動化 | 完成首次解鎖，確認模組啟用與開機偏好 |
| 桌面沒有 WebUI 捷徑 | 完成首次解鎖；確認桌面支援新增捷徑與管理器權限，從 WebUI 設定頁重新建立，檢查 shortcut_error |
| WebUI 顯示讀取失敗 | 從 KernelSU 管理器重新開啟，檢查模組 ID 及錯誤文字 |
| 限時計時啟動失敗 | 停用固定 TCP，確認核心喚醒鎖介面與錯誤資訊 |
| 信任 Wi-Fi 未觸發 | 確認目前 SSID、信任清單、自動化開關，以及同一連線的暫停狀態 |
| USB 未自動開啟 | 確認線材支援資料傳輸、Android 已授權主機金鑰、指紋信任和自動化開關 |
| TLS 已關閉但仍可連線 | 檢查固定 TCP 設定埠及實際監聽資訊，透過無線頁管理 TCP |
| Tailscale 連線逾時 | 確認兩端 Tailnet 狀態、路由、ACL 與 ADB 監聽埠 |
| 開關被重新改動 | 檢查其他 ADB 自動化工具或系統設定是否同時控制偵錯 |

0.2.8 首頁顯示最近一次 TLS 操作原因及各通道的監聽狀態。首頁可一鍵複製完整的 adb connect 指令。連線位址須由 adbd 實際監聽才可複製；同時可用時優先使用固定 TCP。暫停僅針對目前 Wi-Fi 連線的 TLS 規則；支援的裝置也比對 Wi-Fi 介面索引、路由標記與 carrier_changes 次數以辨識快速重連。未提供計數時，以可觀察到的斷線及 SSID 變化判斷。診斷分享預設只包含版本、狀態、連接埠與錯誤碼，勾選位址或監聽明細後才會加入預覽。

0.2.9 修正信任 Wi-Fi 已處理後，TLS 被系統延遲關閉而無法自動恢復的問題。啟用自動化且目前連線未暫停時，背景會比對實際 TLS 開關並校正。小米可能在關閉 Wi-Fi 時保留位址、介面與計數，因此新增 wifi-events.sh，約每秒觀察 Wi-Fi 狀態，記錄斷線代次供主規則辨識重連。

如果直接在 Android 設定關閉 TLS，信任自動化會重新開啟。希望在目前網路保持關閉時，請使用模組「關閉 TLS 並暫停到重連」或關閉信任自動化。計時到期的暫停也繼續適用。

| 0.2.9 驗證 | 結果 |
| --- | --- |
| Wi-Fi 實際重連 | 三次關閉兩秒再重連信任網路，TLS 自動啟用 |
| 延遲關閉 | 已處理的信任連線中模擬系統關閉 TLS，後續檢查重新啟用 |
| 手動暫停 | 模組暫停後保持關閉，重連後恢復判斷 |
| USB 信任插入 | 原已信任的主機金鑰，拔線後經無線關閉 USB 偵錯，插回自動開啟並成功取得 USB shell |

本版新增約每秒一次查詢，長時間耗電尚未量測，短於監測間隔的斷線仍可能漏判。0.2.9 完整計時與重新開機尚未重跑。下方 0.2.8 測試保留其版本及隔離條件。

實機驗證於 2026-11-26 至 2026-11-27，以 Xiaomi 17 Ultra、Android 16、BakaSU 與小米桌面進行。

| 項目 | 驗證結果 |
| --- | --- |
| 舊模組隔離 | LSPosed ADB_X enabled=0、舊 KSU 輔助停用，重開後本次舊掛鉤載入紀錄 0 筆 |
| 獨立開機恢復 | 首次解鎖後觀察 38 秒，四次取樣心跳、信任規則及 TLS／TCP 監聽正常 |
| 隔離完整 15 分鐘 | 第 901 秒 TLS 關閉、adbd 無網路監聽，六秒後仍關閉，之後還原原連線設定 |
| 完整 60 分鐘 | 第 3600 秒關閉，六秒後仍關閉。此測試當時舊 LSPosed 模組仍啟用，隔離後尚未重跑 60 分鐘 |
| Wi-Fi 重連 | 確認實際斷線後重連信任網路，自動開啟 TLS |
| USB 實體拔插 | 拔除後關閉、插回後開啟，電腦重新取得 USB shell |
| 模式切換 | TCP／限時 TLS 雙向切換通過，計時中直接開 TCP 的請求被拒絕 |
| WebUI | 12 項瀏覽器斷言涵蓋實際監聽位址、一鍵指令、輸入焦點、診斷預覽與確認切換，使用模擬管理器橋接；手機畫面已核對可見狀態 |
| 異常及快速重連 | 手機隔離測試涵蓋只讀快照、暫停、同名網路連線變更、查詢失敗、斷線及停用 USB 規則 |
| 安裝內容 | 0.2.8 手機現行及待重開機目錄各 12 個執行檔與 ZIP 核對一致 |
| 桌面捷徑 | 0.2.7 已實測自動建立、重複更新及直達 WebUI，0.2.8 已確認原捷徑仍有效 |
| ID 遷移 | 0.2.6 已驗證設定與金鑰保留、舊 ID 移除與新路徑查詢 |

尚待完成的驗證包含隔離後完整 60 分鐘、Tailscale 跨網 ADB 端到端連線，以及其他手機、ROM、核心、管理器與桌面。鎖定安裝後首次解鎖補建新捷徑仍需另測。

原始碼配置如下。

~~~text
.
├── README.md
├── LICENSE
├── shortcut/ShortcutInstaller.java
├── scripts/build-shortcut.ps1
└── module/
    ├── module.prop
    ├── customize.sh
    ├── migrate.sh
    ├── shortcut.sh
    ├── lib/shortcut.dex（建置產物）
    ├── wifi-events.sh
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

customize.sh 負責安裝時呼叫遷移與建立桌面捷徑；shortcut.sh 管理解鎖判斷、捷徑鎖與重試，ShortcutInstaller.java 使用 Android 捷徑 API 透過管理器開啟 WebUI；migrate.sh 執行備份與舊 ID 退役；service.sh 等待開機及首次解鎖後，每五秒呼叫控制層。control.sh 負責鎖、狀態寫入與控制入口，extra.sh 提供自動化、USB 金鑰、網路清單與診斷操作。WebUI 透過管理器的 ksu.exec 呼叫控制入口。

JavaScript 可使用 Node.js 進行語法檢查。

~~~sh
node --check module/webroot/app.js
node --check module/webroot/language.js
~~~

Shell 會使用 Android /system/bin/sh 與 KernelSU BusyBox 執行，裝置上的語法與操作驗證應配合目標 ROM 進行。貢獻問題回報時，請提供手機型號、Android 版本、管理器版本、模組版本、重現步驟與處理過的診斷資訊。

本專案依 Apache License 2.0 授權，完整條文見 LICENSE。

管理器整合方式可參考 KernelSU 官方文件。[模組文件](https://kernelsu.org/guide/module.html)、[WebUI 文件](https://kernelsu.org/guide/module-webui.html)
