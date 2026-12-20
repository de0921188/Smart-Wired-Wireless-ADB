# Smart Wired & Wireless ADB

### 0.4.0 正式版

管理器支援熱安裝時可直接套用。安裝前會在 /data/adb/smart-adb-before-update.tgz 留一份僅供本機復原的舊設定。該檔可能包含網路名稱，請勿公開。

- **狀態** 顯示三個通道、USB 類型與最近事件。關閉全部 ADB 會中斷目前連線、取消限時並持續阻擋模組自動開啟，須在手機 WebUI 解除。解除後重新評估原有自動化，不會無條件重開 USB。無線暫停可選 15／60 分鐘、下次解鎖、重開機或手動恢復。
- **有線** 新增解鎖且信任、每次在有線頁確認、鎖屏關閉模組啟用的 MTP。重新確認 USB 資料枚舉後才執行自動恢復。金鑰清單顯示 SHA-256、首次在此清單觀察到的日期和本機別名。讀取金鑰或新連線時同步已撤銷項目。Android 仍負責實際對端授權。
- **無線** 信任網路支援 TLS 加 TCP、網路專屬埠、熄屏維持、連線上限、修復開關及遊戲規則。曾見過的 BSSID 僅供選擇，需儲存才會限制漫遊。網路上限由週期檢查執行，深度休眠可能延後，與獨立 TLS 限時計時不同。全域固定 TCP 不受專屬網路上限約束。切換失敗會嘗試回復並驗證舊埠。
- **設定** 可修改強調色、純黑背景、起始頁、0／3／5／10 秒恢復延遲。App 規則依前景套件分別設定 USB、TLS、TCP，選擇保持原狀代表不因該 App 暫停，網路及手動限制仍有效。設定移轉使用文字框和剪貼簿，只轉移一般偏好、外觀和 App 規則，不包含主機金鑰、信任網路和事件。App 清單可能透露個人偏好，請自行保管。
- **連線診斷** 可篩選事件、檢查服務、網路取樣時間與監聽狀態。網路連線數為 adbd 的 ESTABLISHED socket 數，並非已授權主機數。mDNS 顯示本機服務狀態，不能保證電腦收到廣播。聆聽異常時先等待系統處理，再依序重試，必要時可能重啟共用 adbd，既有連線會短暫中斷。
- **選配磁磚** 正式附件使用專用發布金鑰簽署。先前安裝測試 APK 的使用者需先移除測試 APK，再安裝正式 APK。安裝後在系統控制中心編輯磁磚加入 Smart ADB · TLS。需解鎖並由使用者單獨授予該 App Root。僅切換 TLS，開啟時需符合信任網路及模組規則。可獨立移除。

### 0.3.5 新增與修正

- 充電器連線不會觸發 USB 偵錯或 MTP 自動化，只有確認 USB 資料枚舉後才套用插線規則。
- 信任模式要求仍有 Android 已授權並被模組標為信任的金鑰。實際電腦的金鑰由 Android 在 ADB 握手時驗證。
- USB 切換造成共用 adbd 停止時，模組會依現有無線規則恢復 TLS 或已設定的固定 TCP。診斷紀錄也會標示關閉與恢復的原因。
- 小米 17 Ultra 已驗證充電器與電腦資料線的不同結果。紅米 Note 11T Pro 已驗證實體拔線、信任 Wi-Fi 重連與三分鐘未充電熄屏待機期間的無線恢復。完整 60 分鐘計時本版未測。[實測、測試限制及下載資訊](docs/releases/0.3.5.md)。

### 0.3.4 新增與修正

- 支援熱安裝的 KernelSU 管理器可在同一次開機啟用模組及 WebUI。更新時交接原有背景程序，解鎖後建立或更新桌面捷徑。
- 修正 Android Toybox 程序清單格式差異，改善改名的 WebUI 管理器的捷徑相容性。捷徑失敗時可在設定重試及查看本機診斷。
- 本次開機曾略過自動化時，重新啟用信任 Wi-Fi 或開機自動化會恢復本次監測。
- 已在平板、小米 17 Ultra 和 POCO X4 GT 完成熱更新、桌面捷徑開啟與背景監測驗收。完整 60 分鐘計時本版未測。[三台裝置實測與限制](docs/releases/0.3.4.md)。

### 0.3.3 新增與修正

2026-11-28 已更新同版附件，修正冷啟動時先閃預設綠再套用保存主題。重裝最新 ZIP 後生效，請使用更新後的 SHA256SUMS.txt。

在「設定 → 外觀 → 主題色」可選翡翠綠、海洋藍、紫羅蘭、琥珀金或玫瑰紅。色彩隨系統明暗調整，選擇保存在目前 WebUI 的本機儲存空間。

- 狀態頁可分別複製目前監聽中的 TLS 與固定 TCP 連線指令。固定埠會記住上次使用的號碼。
- 在無線頁的「目前信任網路的自動化」選擇 TLS、固定 TCP 或關閉自動 TLS。可每行填一個基地台 BSSID，留空沿用 SSID 判斷。固定 TCP 規則離開時會回復由該規則變更的埠。
- 在無線頁點選已安裝的 App，可搜尋桌面 App 的名稱或套件名，選好後儲存遊戲清單。橫屏例外可每行填入一個套件，例如 `com.google.android.youtube`。明確加入遊戲清單的套件仍依遊戲規則暫停。
- 有線頁可顯示 USB_Auto 衝突提示。暫停提示分別顯示 USB、TLS、TCP。遊戲清單草稿在分頁切換與輪詢間保留。
- 所有下拉選單使用跟隨主題的彈窗，選取標記、背景與邊框統一。

- 同次開機重建服務會保留目前連線的手動暫停。Wi-Fi 觀察程序可在主服務中止後重新檢查到期計時。完整 15 分鐘已在主服務停止下驗證；60 分鐘未完成，耗電數據待補。

由 QingCode 維護的 KernelSU 模組，透過管理器內的 WebUI 管理 USB ADB、TLS 無線偵錯、固定 TCP 連接埠與信任 Wi-Fi 自動化。介面提供繁體中文、簡體中文、英文與跟隨系統語言。

| 項目 | 內容 |
| --- | --- |
| 模組名稱 | Smart Wired & Wireless ADB |
| 模組 ID | smart_wired_wireless_adb |
| 作者 | QingCode |
| 目前版本 | 0.4.0 |
| 版本碼 | 21 |
| 授權 | Apache-2.0 |

請從 [v0.4.0 Release](https://github.com/de0921188/Smart-Wired-Wireless-ADB/releases/tag/v0.4.0) 下載模組 ZIP 與選配磁磚 APK，並以同頁 SHA256SUMS.txt 核對。[本版修正與實測結果](docs/releases/0.4.0.md)。從原始碼打包需先建置捷徑 DEX 和 ARM64 輔助程式。

WebUI 的操作分為四個分頁。

| 分頁 | 功能 |
| --- | --- |
| 狀態 | TLS 開關、TLS 埠、TCP 設定埠、Wi-Fi 名稱、區域 IP、Root 狀態、背景心跳、ADB 位址複製、5／15／30／60／120 分鐘限時計時 |
| 無線 | 無線暫停模式、多個信任 SSID、目前網路加入信任、已儲存與可用網路清單、搜尋與排序、固定 TCP 埠、系統配對入口與配對指令複製 |
| 有線 | USB 暫停模式、USB 插入模式、拔除關閉、MTP 與解鎖等待、前景遊戲／橫屏暫停、遊戲套件清單、已授權金鑰指紋與信任管理 |
| 設定 | Wi-Fi 自動化、開機首次解鎖後執行、自動複製位址、固定 TCP 模式、桌面 WebUI 捷徑、語言與診斷入口 |

診斷畫面提供 RAM 中的背景健康狀態、實際監聽資訊、最近事件與報告複製。區域 IP 從 wlan0 讀取，Tailscale IP 從 tailscale0 讀取，各自提供 ADB 位址複製按鈕。

執行環境需要具備 Root 與模組支援的 KernelSU、可開啟模組 WebUI 的管理器，以及提供 settings、cmd wifi、dumpsys usb、getprop、setprop、ss 等指令的 Android 系統。腳本使用 KernelSU 內建的 BusyBox。限時計時另需要可寫入的 /sys/power/wake_lock 與 /sys/power/wake_unlock。本版熱安裝已在 平板、小米 17 Ultra（Android 16）與 POCO X4 GT（Android 13）驗證。其他 ROM、核心或管理器的相容性依其實際支援而定。

本專案的控制流程由 KernelSU 腳本與 WebUI 執行。系統產生配對碼後，使用者將配對資料填入 WebUI，組合並複製 adb pair 指令。

從原始碼產生安裝套件時，請將 module/ 內的檔案放到 ZIP 根目錄，使 module.prop 位於根層。

桌面捷徑由 Java 原始碼編譯成 DEX，由 Android app_process 執行，無須額外 APK。建置需要 JDK 17 或更新版本、Android SDK Platform 36、Build-Tools 36.0.0。產生的 DEX 需放入安裝 ZIP，原始碼庫不追蹤此建置產物。

Windows PowerShell 可在專案根目錄執行。

~~~powershell
$ErrorActionPreference = 'Stop'
./scripts/build-shortcut.ps1
./scripts/build-alarm.ps1  # 需要 Android NDK，產生 arm64-v8a 監測與喚醒元件
Push-Location module
tar.exe -a -cf ../Smart-Wired-Wireless-ADB-0.4.0.zip module.prop control.sh extra.sh policy.sh usb-rules.sh pause-rules.sh service.sh hotinstall.sh uninstall.sh customize.sh migrate.sh shortcut.sh wifi-events.sh lib LICENSE webroot
Pop-Location
~~~

Linux 或 macOS 可在專案根目錄執行。

~~~sh
set -e
mkdir -p work/shortcut/classes work/shortcut/dex module/lib
javac --release 8 -classpath "$ANDROID_HOME/platforms/android-36/android.jar" -d work/shortcut/classes shortcut/ShortcutInstaller.java
"$ANDROID_HOME/build-tools/36.0.0/d8" --lib "$ANDROID_HOME/platforms/android-36/android.jar" --min-api 30 --output work/shortcut/dex work/shortcut/classes/org/qingcode/smartadb/ShortcutInstaller.class
cp work/shortcut/dex/classes.dex module/lib/shortcut.dex
"$ANDROID_NDK_HOME"/toolchains/llvm/prebuilt/*/bin/aarch64-linux-android30-clang -Os -s shortcut/wake.c -o module/lib/wake
cd module
zip -r ../Smart-Wired-Wireless-ADB-0.4.0.zip module.prop control.sh extra.sh policy.sh usb-rules.sh pause-rules.sh service.sh hotinstall.sh uninstall.sh customize.sh migrate.sh shortcut.sh wifi-events.sh lib LICENSE webroot
~~~

產生套件後，依序完成安裝。

1. 在 KernelSU 管理器的模組頁選取本機產生的 ZIP。
2. 確認安裝資訊中的名稱、作者與模組 ID。
3. 安裝器支援熱安裝時，安裝完成即可從管理器開啟 WebUI。首次解鎖後會啟動背景服務並建立桌面捷徑。若安裝器顯示待更新或要求重開機，請完成重開機及首次解鎖。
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

計時使用裝置 uptime 與 boot ID，期限保存於設定目錄。重開機會讓原有工作階段進入關閉處理，於首次解鎖後由背景程序執行。5／15／30／60／120 分鐘限時優先使用 CLOCK_BOOTTIME_ALARM 喚醒，核心或 ROM 不支援時改用具逾時上限的喚醒鎖，後者會增加耗電。到期會釋放喚醒鎖，實際動作可能有約一個背景檢查週期的延遲。

**USB 插入、MTP 與有線／無線暫停規則**

| 選項 | 行為與預設 |
| --- | --- |
| 插入時開啟 USB ADB | 關閉、有信任的授權金鑰才啟用、不限信任金鑰三選一。升級時沿用舊 usb_auto_on 偏好，沒有舊偏好時預設關閉 |
| 拔除 USB 時自動關閉 | 獨立選項，沿用既有值，新安裝預設關閉 |
| 插入後自動切換 MTP | 預設關閉，每次插入確認成功後記錄完成，重新插入或重新啟用選項會重新評估 |
| 解鎖後才切換 MTP | 預設開啟，需同時啟用自動 MTP。無法確認已解鎖時繼續等待 |
| 有線 USB 暫停 | 保留原 USB 暫停偏好，可選關閉、前景遊戲、橫屏或前景遊戲 |
| 無線 TLS／固定 TCP 暫停 | 獨立設定，預設關閉；可選前景遊戲或橫屏或前景遊戲，同時管理 TLS 與固定 TCP |
| 遊戲套件清單 | 每行一個套件名稱，需按儲存。初始提供常見套件，可自行編輯或清空 |

自動開啟 USB ADB 和自動切換 MTP 都需先偵測到 USB 資料枚舉。一般充電器即使顯示 USB 已連接，沒有資料枚舉也不觸發。USB 信任使用 Android 已授權主機金鑰的 MD5 指紋。信任模式在仍有已授權且設為信任的金鑰時允許開啟 USB 偵錯，手機無法據此辨識目前接線的電腦。不限信任金鑰模式省略模組的信任清單判斷，實際連線授權仍由 Android 處理。重新產生電腦金鑰後需重新確認指紋。

前景遊戲模式只比對目前前景套件，遊戲退到背景後便可恢復。橫屏或前景遊戲模式也會在實際螢幕旋轉至 90°／270° 時暫停，因此 YouTube 等影片應用的橫屏也會觸發。只希望遊戲觸發時，請選前景遊戲模式，並確認影片應用沒有列入遊戲清單。

在「無線」或「有線」頁的「遊戲與橫屏暫停」卡片選擇模式，無線頁只顯示無線暫停選單，有線頁只顯示 USB 暫停選單，各自儲存。暫停條件不依賴是否接上 USB，有線與無線可選不同模式，例如有線關閉、無線僅遊戲；兩者共用遊戲套件清單。無線模式同時套用 TLS 與固定 TCP。WebUI 頁首會顯示暫停狀態。若升級後管理器仍顯示舊頁面，完全關閉並重開管理器即可重新載入。

設定遊戲／橫屏暫停時：

1. 開啟「無線」或「有線」頁，頂端各有該分頁的「遊戲與橫屏暫停」卡片。
2. 在有線頁設定「USB 暫停模式」，在無線頁設定「無線暫停模式」。選單變更會依序儲存，不需另外按儲存；背景於下一個檢查週期套用。
3. 使用前景遊戲模式時，把自己的遊戲套件名稱加入共用清單，一行一個，再按「儲存遊戲清單」。加入套件不會自動開啟暫停模式。
4. 新增的無線暫停預設關閉；USB 暫停沿用舊偏好，新安裝預設關閉。升級不會自動把 USB 模式套用到無線。

「關閉」代表停用該通道的遊戲／橫屏暫停規則，不是直接關閉 ADB；手動關閉 ADB 請使用對應的通道按鈕。

| 範例 | 有線 USB 暫停 | 無線 TLS／固定 TCP 暫停 |
| --- | --- | --- |
| 只在遊戲時暫停無線，USB 持續可用 | 關閉 | 前景遊戲 |
| USB 只在遊戲暫停，無線也在影片橫屏暫停 | 前景遊戲 | 橫屏或前景遊戲 |
| 所有 ADB 都在橫屏或遊戲暫停 | 橫屏或前景遊戲 | 橫屏或前景遊戲 |

無線選單同時管理 TLS 與固定 TCP；TLS、TCP 尚未提供各自獨立的暫停模式。前景遊戲模式不會因單純 YouTube 橫屏觸發，除非自行把 YouTube 加進遊戲清單。遊戲退到背景後即不再符合遊戲條件。

模組會在 RAM 記住自己暫停前已開啟的通道；離開條件後只恢復這些通道，原本關閉的通道保持關閉。TCP 暫停只更改執行中的埠，保留已儲存的固定埠設定。TLS 恢復後由 Android 分配埠號，可能與暫停前不同，需重新讀取連線位址。

暫停期間信任 Wi-Fi 校正不會把 TLS 再次開啟。15／60 分鐘計時持續流逝，到期後不會因離開遊戲而重新開啟。使用模組手動關閉或切換通道時，該通道的待恢復狀態會取消。USB 手動覆寫持續至實體拔插，新的插入會重新評估。外部程序重新開啟通道時，模組保留此變更並顯示對應提示，避免互相反覆覆寫。暫時無法讀取前景／旋轉狀態時，已暫停的通道繼續暫停，等待下次確認。

同次開機內重建常駐程序保留 RAM 的暫停擁有權。手機重新開機後 RAM 會清空，首次解鎖後仍依開機、自動化及固定埠偏好重新評估。

MTP 切換會讀回實際 functions，非同步完成會在後續檢查確認，失敗約 15 秒後重試。手動重新啟用自動 MTP 會清除本次完成旗標。USB 與視窗輸出格式依 ROM 而異，無法確認實體連線時會略過 USB 自動操作。

**其他 USB 控制器衝突**

USB_Auto（USB-智能控制）的常駐程序已在實機對照確認會重新開啟 USB 偵錯。暫停其程序時 USB=0 維持不變，恢復程序後回到 USB=1。單純在管理器停用，既有程序可能仍運行至重開機，建議停用後重新開機。有線頁會提示 USB_Auto 仍啟用的狀態，模組不會自動移除其他控制器。原 LSPosed ADB_X 與舊開機輔助也應避免同時控制 ADB。

**背景查詢與儲存調整**

主服務用 flock 防重入，鎖由等待的父程序持有，主服務與子程序關閉繼承的鎖描述符，避免主服務終止後阻擋重新啟動。健康狀態寫入 /dev/smart_adb_runtime/alive，以程序身分、存活狀態及最近 RAM 時戳判斷。舊永久 heartbeat 檔案可保留作歷史資料，0.3.0 不再每輪更新它。設定、錯誤與事件仍會保存於永久目錄。

USB 專用 tick 省略 Wi-Fi 名稱查詢。USB present 節點可讀且維持未接線時，略過例行 USB Binder 查詢，缺少節點則補查。wifi-events.sh 監聽網路變化，並於狀態未知、正常或熄屏時約每 1、5 或 25 秒重新取樣。主服務依狀態等待 2、5 或 15 秒，adbd 狀態或 USB 供電變化可提早觸發。介面不支援時回退至輪詢。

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
| usb_pause_mode | 有線 USB 暫停模式，off／game／landscape |
| wireless_pause_mode | 無線 TLS／固定 TCP 暫停模式，獨立於 USB，預設 off |
| game_list | 共用的前景遊戲套件清單 |
| auto_copy、locale、tcp_port | 位址複製、介面語言與固定埠 |
| deadline、timer_boot、timer_uptime | 限時工作階段 |
| previous、runtime_active、usb_link | 自動化執行狀態 |
| events、last_trigger | 最近事件與上次觸發 |
| radio_error、usb_error、mtp_error、tcp_error、pause_error | 最近操作與暫停覆寫錯誤 |
| wifi_generation | Wi-Fi 斷線代次 |
| shortcut_requested、shortcut_status、shortcut_error | 桌面捷徑請求、結果與錯誤 |

RAM 目錄 /dev/smart_adb_runtime 保存主服務鎖、健康時戳、手動覆寫、暫停擁有權、MTP 完成與重試狀態，重新開機後清除。

日誌最多保留 100 筆事件，本機事件可能包含 Wi-Fi 名稱。診斷分享使用固定欄位產生預覽，預設包含版本、模式、埠號與錯誤碼，位址及監聽明細可自行勾選加入。

安裝本版可從舊 ID adbx_webui 遷移。安裝器會在鎖保護下備份舊設定與模組，於新目錄尚未存在時建立設定副本，保留 Wi-Fi 信任、USB 指紋、偏好和日誌。既有新 ID 設定會繼續使用。舊 ID 模組會停用，於重開機時移除；舊卸載流程會退役，避免移除時干擾新模組。

遷移備份位於 /data/adb/smart_wired_wireless_adb-backups。舊設定目錄 /data/adb/adbx_webui 亦保留供回復。遷移程式中的舊 ID 用於辨識既有安裝。

升級目前的新 ID 版本時，可在管理器重新安裝本機產生的套件，依安裝結果立即使用或完成重開機與首次解鎖。若要連同結束偵錯一起移除模組，可先透過 WebUI 關閉 TLS、停用固定 TCP，再使用 KernelSU 的移除流程。卸載腳本會清理新 ID 的設定目錄，遷移備份保留供使用者管理。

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
| 找不到遊戲／橫屏設定或仍顯示舊頁面 | 無線頁頂端只有無線暫停模式，有線頁頂端只有 USB 暫停模式；完全關閉再重開管理器以重新載入 |
| 已加入遊戲仍未暫停 | 確認遊戲在前景、套件名稱正確且已儲存，並分別啟用所需有線／無線模式 |
| TLS_PAUSE_OVERRIDDEN／TCP_PAUSE_OVERRIDDEN | 暫停期間被外部重新開啟，模組保留此變更；檢查其他控制器與手動操作 |
| 開關被重新改動 | 檢查其他 ADB 自動化工具或系統設定是否同時控制偵錯 |

**實機驗證**

測試平台為 Xiaomi 17 Ultra（2512BPNDAG）、Android 16、BakaSU 與小米桌面，日期為 2026-11-27。以下分列 0.3.0、0.3.1 歷史驗證及 0.3.2 本次結果；未重新驗證的項目不列為本版新增通過。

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

**0.3.1 全通道暫停實測（2026-11-27）**

同一台 Xiaomi Android 16 實機，12 項主情境與 3 項 YouTube 播放情境均通過。由背景常駐服務自動套用規則，兩邊都啟用時 USB／TLS／TCP 會實際全部斷線；單獨啟用則保留另一邊。手機端獨立驗收程序保存結果並還原原設定。

| 項目 | 結果 |
| --- | --- |
| 有線／無線獨立模式 | 僅 USB 暫停、僅無線暫停、USB 僅遊戲而無線橫屏三種設定均通過，另一邊維持原狀 |
| Ninja 前景遊戲 | USB、TLS、TCP 全部關閉，adbd 無殘留監聽；離開恢復三個原本已開通道 |
| TLS 單獨開啟 | 暫停／恢復 TLS，TCP 保持關閉；15 分鐘計時在暫停中持續流逝 |
| TCP 單獨開啟 | 恢復原本 5555，TLS 保持關閉；儲存埠不被暫停覆寫 |
| 原本全部關閉 | 離開遊戲仍維持關閉，信任 Wi-Fi 校正不誤開 |
| 僅遊戲模式 | Settings 與 YouTube 橫屏不會觸發 |
| 橫屏模式 | 90°／270° 均暫停，回直屏恢復 |
| 暫停中手動關閉 | 取消通道待恢復狀態，離開後維持手動關閉 |
| 暫停中 TLS 到期 | 採縮短裝置期限驗證真實到期路徑，離開後不再開啟；本次未重跑完整 15／60 分鐘 |
| 常駐程序重建 | 同次開機終止後手動重啟服務，維持暫停並於離開後恢復；非自動監護重啟測試 |
| YouTube 實際播放 | 媒體回報 PLAYING，影片畫面持續變化；橫屏模式暫停三通道，直屏恢復 |
| WebUI | 19 項隔離瀏覽器檢查通過，使用模擬管理器橋接；另在手機確認兩個選單可見及無線設定指令可成功寫入 |
| 連線與安裝一致性 | TLS 與 TCP 皆實際取得 shell；現行 16 檔與下次開機 15 檔逐一比對 ZIP，安裝器正常移除已執行的 customize.sh |
| 資料保留 | 原信任 SSID、金鑰指紋、模式、語言、固定埠與遊戲清單已比對還原；測試影片最終為 PAUSED |

本次未重跑完整 15／60 分鐘，亦未新增 0.3.1 重開機驗證。限時暫停／恢復樣本持續約 18 秒，到期邊界以縮短內部期限驗證。保留 0.3.0 的完整 15 分鐘等歷史結果，不將其列為本版新增驗證。實機腳本位於 tests/，會修改測試期間的偏好、切換前景／旋轉並暫停偵錯連線，已針對本次 Xiaomi 環境設計。執行時需要 Root、指定 Ninja 遊戲及 YouTube，應以手機端獨立程序執行，勿只依賴即將被關閉的 ADB 工作階段。腳本具有退出還原流程；受控測試仍應先另行保存設定。

**0.3.2 分頁獨立控制修正與實測（2026-11-27）**

0.3.1 的兩個分頁共用並搬動同一張設定卡片，導致在不同分頁修改同一個選單時畫面同步，介面不符合各分頁獨立控制的預期。0.3.2 移除這張共用卡片：

- 無線頁只顯示「無線暫停模式」，管理 TLS 與固定 TCP。
- 有線頁只顯示「USB 暫停模式」，管理 USB 偵錯。
- 兩個選單皆提供關閉、前景遊戲、橫屏或前景遊戲，各自儲存。
- 僅遊戲套件清單共用；兩頁提供自己的清單編輯器，儲存後更新同一份清單。
- 選單取得焦點時保留正在選擇的值，快速連續變更以順序佇列儲存，不會因另一操作進行中而丟棄。
- 儲存失敗時回復實際值並顯示錯誤。

本機 WebUI 回歸檢查 30 項通過。手機原生選單 7 次獨立儲存操作及遊戲／橫屏 7 項執行情境通過；包含各自關閉時另一邊保持原設定、遊戲退出後恢復、遊戲中停用暫停立即恢復、90°／270° 橫屏及回直屏恢復。無線暫停時無殘留網路監聽，最終 TLS／TCP 均實際取得 shell。原偏好與旋轉策略已還原。此次未重跑完整 15／60 分鐘或新增重開機驗證。

完整逐項結果見 [0.3.2 release notes](docs/releases/0.3.2.md)。原生選單 7 次操作、執行情境 7 項與模擬橋接 WebUI 30 項分別計算。實測時現行 16 檔及下次開機 15 檔已與 ZIP 比對，差異為安裝器移除 customize.sh；16 欄偏好與信任資料亦已比對還原。本次未重測完整 15／60 分鐘、重開機、USB 實體拔插、Wi-Fi 重連或 YouTube 實播，舊版結果保留為歷史記錄。

原始碼配置如下。

~~~text
.
├── README.md
├── LICENSE
├── shortcut/ShortcutInstaller.java
├── scripts/build-shortcut.ps1
├── docs/releases/0.3.1.md
├── docs/releases/0.3.2.md
├── tests/test_webui_pause.py
├── tests/device-context-pause.sh
├── tests/device-youtube-context-pause.sh
└── module/
    ├── module.prop
    ├── customize.sh
    ├── migrate.sh
    ├── shortcut.sh
    ├── lib/shortcut.dex（建置產物）
    ├── wifi-events.sh
    ├── hotinstall.sh
    ├── service.sh
    ├── control.sh
    ├── usb-rules.sh
    ├── pause-rules.sh
    ├── extra.sh
    ├── uninstall.sh
    ├── LICENSE
    └── webroot/
        ├── index.html
        ├── app.js
        └── language.js
~~~

customize.sh 負責遷移與請求 KernelSU 熱安裝；hotinstall.sh 在新版檔案生效後交接背景程序，service.sh 於解鎖後安排桌面捷徑；shortcut.sh 管理解鎖判斷、捷徑鎖與重試，ShortcutInstaller.java 使用 Android 捷徑 API 透過管理器開啟 WebUI；migrate.sh 執行備份與舊 ID 退役；service.sh 等待開機及首次解鎖後，每五秒呼叫控制層。control.sh 負責鎖、狀態寫入與控制入口，extra.sh 提供自動化、USB 金鑰、網路清單與診斷操作，usb-rules.sh 管理 USB 插入、MTP 與前景／旋轉辨識，pause-rules.sh 管理全通道暫停擁有權與恢復，wifi-events.sh 記錄 Wi-Fi 斷線代次。WebUI 透過管理器的 ksu.exec 呼叫控制入口。

JavaScript 可使用 Node.js 進行語法檢查。

~~~sh
node --check module/webroot/app.js
node --check module/webroot/language.js
~~~

WebUI 回歸測試可執行 python tests/test_webui_pause.py，預設使用 Windows 已安裝的 Chrome，其他 Chromium 可用 --chrome 指定。測試載入實際 HTML／JavaScript，使用有狀態模擬 KSU 橋接，不操作手機。暫存優先放 RAM Disk，結果寫入被 Git 忽略的 test-results/。

Shell 會使用 Android /system/bin/sh 與 KernelSU BusyBox 執行，裝置上的語法與操作驗證應配合目標 ROM 進行。貢獻問題回報時，請提供手機型號、Android 版本、管理器版本、模組版本、重現步驟與處理過的診斷資訊。

本專案依 Apache License 2.0 授權，完整條文見 LICENSE。

管理器整合方式可參考 KernelSU 官方文件。[模組文件](https://kernelsu.org/guide/module.html)、[WebUI 文件](https://kernelsu.org/guide/module-webui.html)
\n## 0.3.3 本次驗收（2026-11-28）

同 SSID 重連自動 TLS、TCP 切換失敗後原埠取得 shell、YouTube 橫屏實播例外均已在小米驗證。主服務中止後完整 15 分鐘於第 903 秒觀察到 TLS 關閉與原監聽埠消失。期間面板 OFF 與 AOD DOZE 交替。60 分鐘途中螢幕 ON 使腳本退出，未完成驗收，依使用者要求停止且還原設定。本機 WebUI 49 項檢查通過，屬模擬 KSU 橋接測試。詳細範圍及限制見 [0.3.3 release notes](docs/releases/0.3.3.md)。

## 0.3.3 啟動主題修正（2026-11-28）

修正從桌面捷徑冷啟動時，先顯示預設翡翠綠、等待主要腳本載入後才套用保存主題的閃色。頁面現在於樣式繪製前讀取 localStorage，驗證為五種支援值後立即套用，無效值或儲存不可用時沿用預設色。

小米冷啟動實測確認，在連線資訊仍顯示「讀取中」時便已套用原先保存的玫瑰紅。本機 49 項 WebUI 回歸檢查通過。本次沒有新增 60 分鐘測試。

正式版重開機驗收亦已完成。版本 0.3.3／版本碼 17、WebUI 關於與載入檔案確認正確；重開機後原翡翠綠保存，五色可切換，有線及無線主題彈窗正常，背景程序心跳持續更新，TLS 與 TCP 正常監聽。

本次沿用 0.3.3 版本與附件名稱，重新下載 ZIP 並以更新後的 SHA256SUMS.txt 核對。已安裝舊附件的使用者可重新安裝新版附件。Release 下方的啟動修正提交連結提供本次完整原始碼，v0.3.3 標籤保留初次發布狀態。


## 管理器改名後的桌面捷徑相容性修正

捷徑偵測可從已安裝套件的 Activity 宣告尋找已啟用的 WebUI 入口，捷徑以管理器本身名義註冊，支援 reSukiSU 等管理器隱藏後的隨機套件名。保留原有管理器優先順序，補上其他已安裝的 WebUI 入口。

建立失敗時畫面顯示簡短錯誤，完整框架警告與例外保存在 /data/adb/smart_wired_wireless_adb/shortcut_diagnostics.log。小米缺少 theme_compatibility.xml 的警告會留在診斷檔，捷徑建立結果仍以實際狀態回覆為準。

本次已確認 POCO X4 GT、Android 13 的 ReSukiSU v4.1.0-spoofed 使用隨機套件名，包含 WebUIActivity。修正版可從 WebUI 設定重試建立捷徑。POCO 實測 r3 安裝時成功註冊到改名 reSukiSU 套件；使用者確認可從新桌面捷徑開啟。初版相容包曾誤認鎖屏畫報的通用 WebUiActivity，r3 已限縮至 .ui.webui.WebUIActivity 並停用該錯誤捷徑。舊 WebUI 在重開機載入新版前，仍可能保留舊錯誤文字。


## 開機後啟用自動化的監測恢復修正

若開機時未啟用自動化，本次監測原先會維持暫停，即使之後開啟「開機首次解鎖後執行自動化」，也未立即恢復信任 Wi-Fi 規則。現在開啟 Wi-Fi 自動化或開機自動化時，會一併恢復本次監測。關閉開機自動化仍只影響下次開機，手動暫停到重連的工作階段保留。

POCO 現場已確認背景程序存活、runtime_active=0 與 boot_start=1 的組合。套用修正後 runtime_active=1，已確認一次 同 SSID 重連由背景自動開啟 TLS。本版未重跑完整 Wi-Fi 重連矩陣。
## Public Demo

Try the [browser demo](https://de0921188.github.io/Smart-Wired-Wireless-ADB/) without signing in. It simulates USB ADB, trusted Wi-Fi TLS automation, and a TCP port conflict. It cannot access a phone or an ADB service. English is the default, with Traditional and Simplified Chinese selected from browser preferences or the language menu.

The demo was added for Merry Shipmas Open Build. The Android module and previous releases are existing work. The web simulator, multilingual tour, and public visitor badge are the new work. The badge measures public page visits through a third-party service and does not represent the event's official outside-user count.

[GitHub Pages deployment history](https://github.com/de0921188/Smart-Wired-Wireless-ADB/deployments/github-pages) records the public launch.
