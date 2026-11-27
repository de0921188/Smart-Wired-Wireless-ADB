# Smart Wired & Wireless ADB

由 QingCode 維護的 KernelSU 模組，透過管理器內的 WebUI 管理 USB ADB、TLS 無線偵錯、固定 TCP 連接埠與信任 Wi-Fi 自動化。介面提供繁體中文、簡體中文、英文與跟隨系統語言。

| 項目 | 內容 |
| --- | --- |
| 模組名稱 | Smart Wired & Wireless ADB |
| 模組 ID | smart_wired_wireless_adb |
| 作者 | QingCode |
| 目前版本 | 0.3.0 |
| 版本碼 | 14 |
| 授權 | Apache-2.0 |

安裝套件可從 [Releases](https://github.com/de0921188/Smart-Wired-Wireless-ADB/releases) 下載。選擇 Assets 中的 Smart-Wired-Wireless-ADB-0.3.0.zip。GitHub 自動產生的 Source code 壓縮檔需依下方步驟建置捷徑 DEX。

WebUI 的操作分為四個分頁。

| 分頁 | 功能 |
| --- | --- |
| 狀態 | TLS 開關、TLS 埠、TCP 設定埠、Wi-Fi 名稱、區域 IP、Root 狀態、背景心跳、ADB 位址複製、15／60 分鐘限時計時 |
| 無線 | 多個信任 SSID、目前網路加入信任、已儲存與可用網路清單、搜尋與排序、固定 TCP 埠、系統配對入口與配對指令複製 |
| 有線 | USB 插入模式、拔除關閉、MTP 與解鎖等待、前景遊戲／橫屏暫停、遊戲套件清單、已授權金鑰指紋與信任管理 |
| 設定 | Wi-Fi 自動化、開機首次解鎖後執行、自動複製位址、固定 TCP 模式、桌面 WebUI 捷徑、語言與診斷入口 |

診斷畫面提供 RAM 中的背景健康狀態、實際監聽資訊、最近事件與報告複製。區域 IP 從 wlan0 讀取，Tailscale IP 從 tailscale0 讀取，各自提供 ADB 位址複製按鈕。

執行環境需要具備 Root 與模組支援的 KernelSU、可開啟模組 WebUI 的管理器，以及提供 settings、cmd wifi、dumpsys usb、getprop、setprop、ss 等指令的 Android 系統。腳本使用 KernelSU 內建的 BusyBox。限時計時另需要可寫入的 /sys/power/wake_lock 與 /sys/power/wake_unlock。已實測平台為 Xiaomi 17 Ultra、Android 16，其他 ROM 的指令輸出與核心支援情況需要另外驗證。

本專案的控制流程由 KernelSU 腳本與 WebUI 執行。系統產生配對碼後，使用者將配對資料填入 WebUI，組合並複製 adb pair 指令。

從原始碼產生安裝套件時，請將 module/ 內的檔案放到 ZIP 根目錄，使 module.prop 位於根層。

桌面捷徑由 Java 原始碼編譯成 DEX，由 Android app_process 執行，無須額外 APK。建置需要 JDK 17 或更新版本、Android SDK Platform 36、Build-Tools 36.0.0。產生的 DEX 需放入安裝 ZIP，原始碼庫不追蹤此建置產物。

Windows PowerShell 可在專案根目錄執行。

~~~powershell
$ErrorActionPreference = 'Stop'
./scripts/build-shortcut.ps1
Push-Location module
tar.exe -a -cf ../Smart-Wired-Wireless-ADB-0.3.0.zip module.prop control.sh extra.sh usb-rules.sh service.sh uninstall.sh customize.sh migrate.sh shortcut.sh wifi-events.sh lib LICENSE webroot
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
zip -r ../Smart-Wired-Wireless-ADB-0.3.0.zip module.prop control.sh extra.sh usb-rules.sh service.sh uninstall.sh customize.sh migrate.sh shortcut.sh wifi-events.sh lib LICENSE webroot
~~~

產生套件後，依序完成安裝。

1. 在 KernelSU 管理器的模組頁選取本機產生的 ZIP。
2. 確認安裝資訊中的名稱、作者與模組 ID。
3. 重開機並完成首次解鎖。
4. 點選桌面自動建立的 Smart Wired & Wireless ADB 捷徑開啟 WebUI，或從管理器進入。
5. 停用其他會控制 ADB 的模組或背景程序，重新開機後再設定信任 Wi-Fi 與 USB 規則。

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

信任 Wi-Fi 依 SSID 名稱比對，可從目前連線、網路清單或手動輸入新增。背景偵測到網路變更時，會依信任規則開啟或關閉 TLS 偵錯。變更信任清單或重新啟用自動化，也會重新評估目前網路。未暫停的信任連線會校正實際 TLS 開關，直接從 Android 設定關閉 TLS 後可能再次開啟，需暫停請使用模組按鈕。

限時計時提供 15 與 60 分鐘。固定 TCP 啟用時，按開始計時會詢問是否切換；反向切換也會要求確認。可以選擇暫停目前連線的信任自動化，或停用自動開啟。到期或手動關閉後，目前同一連線會保持暫停，之後切換網路時重新判斷規則。限時計時管理 TLS 開關，固定 TCP 的開關由無線頁管理。

計時使用裝置 uptime 與 boot ID，期限保存於設定目錄。重開機會讓原有工作階段進入關閉處理，於首次解鎖後由背景程序執行。計時期間會持有具核心逾時上限的喚醒鎖，使螢幕關閉後仍可繼續執行，並增加耗電。到期會釋放喚醒鎖，實際動作可能有約一個背景檢查週期的延遲。

**USB 插入、MTP 與暫停規則**

| 選項 | 行為與預設 |
| --- | --- |
| 插入時開啟 USB ADB | 關閉、僅信任金鑰、不限信任金鑰三選一。升級時沿用舊 usb_auto_on 偏好，沒有舊偏好時預設關閉 |
| 拔除 USB 時自動關閉 | 獨立選項，沿用既有值，新安裝預設關閉 |
| 插入後自動切換 MTP | 預設關閉，每次插入確認成功後記錄完成，重新插入或重新啟用選項會重新評估 |
| 解鎖後才切換 MTP | 預設開啟，需同時啟用自動 MTP。無法確認已解鎖時繼續等待 |
| 暫停 USB 偵錯 | 預設關閉，可選前景遊戲或橫屏或前景遊戲 |
| 遊戲套件清單 | 每行一個套件名稱，需按儲存。初始提供常見套件，可自行編輯或清空 |

USB 信任使用 Android 已授權主機金鑰的 MD5 指紋。信任模式在仍有已授權且設為信任的金鑰時允許開啟 USB 偵錯，手機無法據此辨識目前接線的電腦。不限信任金鑰模式省略模組的信任清單判斷，實際連線授權仍由 Android 處理。重新產生電腦金鑰後需重新確認指紋。

前景遊戲模式只比對目前前景套件，遊戲退到背景後便可恢復。橫屏或前景遊戲模式也會在實際螢幕旋轉至 90°／270° 時暫停，因此 YouTube 等影片應用的橫屏也會觸發。只希望遊戲觸發時，請選前景遊戲模式，並確認影片應用沒有列入遊戲清單。

模組只恢復自己暫停前已開啟的 USB 偵錯，原本關閉時退出遊戲仍保持關閉。使用模組手動開關的覆寫持續至實體拔插，新的插入會重新評估。若其他程序在暫停期間重新開啟偵錯，會顯示 USB_PAUSE_OVERRIDDEN 並停止反覆關閉。

MTP 切換會讀回實際 functions，非同步完成會在後續檢查確認，失敗約 15 秒後重試。手動重新啟用自動 MTP 會清除本次完成旗標。USB 與視窗輸出格式依 ROM 而異，無法確認實體連線時會略過 USB 自動操作。

**其他 USB 控制器衝突**

USB_Auto（USB-智能控制）的常駐程序已在實機對照確認會重新開啟 USB 偵錯。暫停其程序時 USB=0 維持不變，恢復程序後回到 USB=1。單純在管理器停用，既有程序可能仍運行至重開機，建議停用後重新開機。有線頁會提示 USB_Auto 仍啟用的狀態，模組不會自動移除其他控制器。原 LSPosed ADB_X 與舊開機輔助也應避免同時控制 ADB。

**背景查詢與儲存調整**

主服務用 flock 防重入。健康狀態寫入 /dev/smart_adb_runtime/alive，以程序身分、存活狀態及最近 RAM 時戳判斷。舊永久 heartbeat 檔案可保留作歷史資料，0.3.0 不再每輪更新它。設定、錯誤與事件仍會保存於永久目錄。

USB 專用 tick 省略 Wi-Fi 名稱查詢。USB present 節點可讀且維持未接線時，略過例行 USB Binder 查詢，缺少節點則補查。為保留小米重連可靠性，wifi-events.sh 約每秒觀察 Wi-Fi 狀態，主服務仍定期校正 TLS。主迴圈每輪處理完成後等待五秒，實際反應時間也受系統查詢耗時影響。

以上調整減少固定寫入與重複查詢，長時間耗電與電池改善幅度尚未量測。短於觀察間隔的 Wi-Fi 斷線仍可能漏判。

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
| usb_mode、usb_auto_on、usb_auto_off | USB 插入模式、舊信任偏好與拔除規則 |
| usb_auto_mtp、usb_mtp_unlock | MTP 與解鎖等待 |
| usb_pause_mode、game_list | 暫停模式與遊戲套件清單 |
| auto_copy、locale、tcp_port | 位址複製、介面語言與固定埠 |
| deadline、timer_boot、timer_uptime | 限時工作階段 |
| previous、runtime_active、usb_link | 自動化執行狀態 |
| events、last_trigger | 最近事件與上次觸發 |
| radio_error、usb_error、mtp_error | 最近操作錯誤 |
| wifi_generation | Wi-Fi 斷線代次 |
| shortcut_requested、shortcut_status、shortcut_error | 桌面捷徑請求、結果與錯誤 |

RAM 目錄 /dev/smart_adb_runtime 保存主服務鎖、健康時戳、手動覆寫、暫停擁有權、MTP 完成與重試狀態，重新開機後清除。

日誌最多保留 100 筆事件，本機事件可能包含 Wi-Fi 名稱。診斷分享使用固定欄位產生預覽，預設包含版本、模式、埠號與錯誤碼，位址及監聽明細可自行勾選加入。

安裝本版可從舊 ID adbx_webui 遷移。安裝器會在鎖保護下備份舊設定與模組，於新目錄尚未存在時建立設定副本，保留 Wi-Fi 信任、USB 指紋、偏好和日誌。既有新 ID 設定會繼續使用。舊 ID 模組會停用，於重開機時移除；舊卸載流程會退役，避免移除時干擾新模組。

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
| USB_PAUSE_OVERRIDDEN 或控制器衝突 | 停用 USB_Auto 等重複控制器並重開機，再拔插重新評估 |
| MTP_PENDING | 等待非同步切換或重試，確認解鎖與 USB functions |
| 開關被重新改動 | 檢查其他 ADB 自動化工具或系統設定是否同時控制偵錯 |

**實機驗證**

測試平台為 Xiaomi 17 Ultra（2512BPNDAG）、Android 16、BakaSU 與小米桌面，日期為 2026-11-27。表中以本版已完成項目為主。

| 0.3.0 項目 | 實測結果 |
| --- | --- |
| 安裝一致性 | 手機現行及待重開機目錄各 14 個執行檔與安裝 ZIP 相符，既有信任與偏好已比對備份 |
| USB 實體插入 | 拔線後關閉 USB 偵錯，插回後啟用且成功取得 USB shell |
| MTP | 從 none 切為 mtp 並讀回成功，ADB 保留。鎖定等待及失敗重試以手機隔離測試驗證 |
| 完整 15 分鐘 | 第 903 秒 TLS=0、adbd 無網路監聽，六秒後仍關閉，再還原原連線設定 |
| Wi-Fi | 模組暫停保持關閉，實際關閉 Wi-Fi 再重連信任網路後啟用 TLS |
| USB 衝突來源 | USB_Auto 程序暫停／恢復對照確認。停用並停止該程序後，固定前景套件測試通過 |
| 重開機後真實遊戲 | Ninja com.hg.takashi.ninjagames 4.1.0，兩輪前景 USB=0、回桌面 USB=1。原本關閉保持關閉，測後還原偏好 |
| 左右橫屏 | 實際 ROTATION_90／270 均 USB=0，回直屏恢復 USB=1，原本關閉保護通過 |
| YouTube 介面 | 前景遊戲模式橫屏保持 USB=1，橫屏模式 USB=0，直屏恢復 |
| YouTube 實際播放 | Big Buck Bunny，MediaSession 確認 PLAYING。兩模式行為與介面測試一致，直屏播放 USB 恢復。首輪轉向暫停後重新測試，第二輪全部斷言通過 |
| 隔離回歸測試 | 8 項涵蓋暫停恢復擁有權、MTP 鎖定、失敗節流、實際成功、信任與不限金鑰模式、插入清除舊覆寫 |
| WebUI | 7 項瀏覽器斷言通過，涵蓋新設定、輸入保留、命令傳遞與語言。使用模擬管理器橋接 |
| 永久 heartbeat | 測試期間舊檔案修改時間未變，健康時戳改在 RAM 更新 |

旋轉測試暫時以 WindowManager 控制實際顯示角度，已還原原旋轉策略。遊戲測試驗證前景與 USB 規則，未評估遊戲反偵測能力。

0.3.0 尚未完成完整 60 分鐘、長時間耗電、Tailscale 跨網 ADB 端到端連線及其他 ROM／核心／管理器／桌面測試。鎖定安裝後首次解鎖才補建新捷徑也仍需實機驗證。先前 0.2.8 的 60 分鐘曾在第 3600 秒到期，但當時舊 LSPosed ADB_X 仍啟用，不能列為本版獨立通過項目。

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
    ├── usb-rules.sh
    ├── extra.sh
    ├── uninstall.sh
    ├── LICENSE
    └── webroot/
        ├── index.html
        ├── app.js
        └── language.js
~~~

customize.sh 負責安裝時呼叫遷移與建立桌面捷徑；shortcut.sh 管理解鎖判斷、捷徑鎖與重試，ShortcutInstaller.java 使用 Android 捷徑 API 透過管理器開啟 WebUI；migrate.sh 執行備份與舊 ID 退役；service.sh 等待開機及首次解鎖後，每五秒呼叫控制層。control.sh 負責鎖、狀態寫入與控制入口，extra.sh 提供自動化、USB 金鑰、網路清單與診斷操作，usb-rules.sh 管理 USB 插入、MTP 與暫停擁有權，wifi-events.sh 記錄 Wi-Fi 斷線代次。WebUI 透過管理器的 ksu.exec 呼叫控制入口。

JavaScript 可使用 Node.js 進行語法檢查。

~~~sh
node --check module/webroot/app.js
node --check module/webroot/language.js
~~~

Shell 會使用 Android /system/bin/sh 與 KernelSU BusyBox 執行，裝置上的語法與操作驗證應配合目標 ROM 進行。貢獻問題回報時，請提供手機型號、Android 版本、管理器版本、模組版本、重現步驟與處理過的診斷資訊。

本專案依 Apache License 2.0 授權，完整條文見 LICENSE。

管理器整合方式可參考 KernelSU 官方文件。[模組文件](https://kernelsu.org/guide/module.html)、[WebUI 文件](https://kernelsu.org/guide/module-webui.html)
