const translations = {
    '桌面捷徑':['Home screen shortcut','桌面快捷方式'],
    '安裝後自動建立；若桌面要求確認，請允許新增。':['Created automatically after installation. Confirm if your launcher asks.','安装后自动创建；若桌面要求确认，请允许添加。'],
    '建立或更新 WebUI 捷徑':['Create or update WebUI shortcut','创建或更新 WebUI 快捷方式'],
    '桌面捷徑已建立':['Home screen shortcut is ready','桌面快捷方式已创建'],
    '請先解鎖手機後再試':['Unlock the phone and try again','请先解锁手机后重试'],
    '已送出桌面捷徑請求，請依桌面提示確認':['Shortcut requested. Follow your launcher confirmation prompt.','已发送桌面快捷方式请求，请按桌面提示确认'],
    '狀態':['Status','状态'],'無線':['Wireless','无线'],'有線':['USB','有线'],'設定':['Settings','设置'],
    '開啟 ADB':['Enable ADB','开启 ADB'],'關閉 ADB':['Disable ADB','关闭 ADB'],
    '複製 ADB 位址':['Copy ADB address','复制 ADB 地址'],
    '限時無線偵錯':['Timed wireless debugging','限时无线调试'],'開啟 15 分鐘':['Enable for 15 minutes','开启 15 分钟'],
    '開啟 60 分鐘':['Enable for 60 minutes','开启 60 分钟'],
    '到期關閉 TLS 無線偵錯，固定 TCP 由無線頁管理。':['Expiry disables TLS debugging. Manage fixed TCP on the Wireless page.','到期关闭 TLS 无线调试，固定 TCP 由无线页管理。'],
    '管理 Wi-Fi':['Manage Wi-Fi','管理 Wi-Fi'],'信任目前 Wi-Fi':['Trust current Wi-Fi','信任当前 Wi-Fi'],
    '連上信任的 Wi-Fi 時自動開啟':['Enable automatically on trusted Wi-Fi','连接受信任的 Wi-Fi 时自动开启'],
    '查看已儲存與可用 Wi-Fi':['View saved and available networks','查看已保存与可用 Wi-Fi'],
    '搜尋 Wi-Fi':['Search Wi-Fi','搜索 Wi-Fi'],'排序':['Sort','排序'],'名稱':['Name','名称'],'訊號':['Signal','信号'],
    '新增信任名稱':['Add a trusted SSID','新增信任名称'],'新增':['Add','新增'],
    '依 SSID 判斷。限時到期或手動關閉後，下次切換網路才會再次開啟。':['Trust uses the SSID. After expiry or manual shutdown, automatic enabling resumes on the next network change.','依 SSID 判断。限时到期或手动关闭后，下次切换网络才会再次开启。'],
    '固定 ADB 連接埠':['Fixed ADB port','固定 ADB 端口'],'啟用固定連接埠':['Enable fixed port','启用固定端口'],
    '1024 至 65535':['1024 to 65535','1024 至 65535'],'套用 TCP 連接埠':['Apply TCP port','应用 TCP 端口'],
    '停用固定 TCP':['Disable fixed TCP','停用固定 TCP'],
    '套用會重新啟動 adbd，連線會短暫中斷。':['Applying restarts adbd and briefly interrupts debugging connections.','应用会重新启动 adbd，连接会短暂中断。'],
    '連接埠':['Port','端口'],'複製位址':['Copy address','复制地址'],'配對':['Pairing','配对'],
    '開始系統配對':['Open system pairing','开始系统配对'],
    '在「無線偵錯 → 使用配對碼配對裝置」取得資料後填入。':['Enter the details shown under Wireless debugging → Pair device with pairing code.','在“无线调试 → 使用配对码配对设备”取得信息后填入。'],
    '配對連接埠':['Pairing port','配对端口'],'六位配對碼':['Six-digit pairing code','六位配对码'],
    '複製配對指令':['Copy pairing command','复制配对命令'],
    '純 KSU 版需手動輸入系統配對資料，欄位會在兩分鐘後清除。':['Enter system pairing details manually. These fields clear after two minutes.','纯 KSU 版需手动输入系统配对信息，字段会在两分钟后清除。'],
    '有線 USB':['USB debugging','有线 USB'],
    '有信任且已授權的金鑰時自動開啟 ADB':['Enable ADB when a trusted authorized key exists','有信任且已授权的密钥时自动开启 ADB'],
    '拔除 USB 時自動關閉 ADB':['Disable ADB when USB disconnects','拔除 USB 时自动关闭 ADB'],
    '確認 USB 資料連線後，信任模式才檢查手機是否存有已授權且設為信任的金鑰。Android 會在連線握手時驗證目前電腦的金鑰。':['After USB data enumeration, trusted mode checks for a saved key that is authorized and marked trusted. Android authenticates the connected host during the ADB handshake.','确认 USB 数据连接后，信任模式才检查手机是否存有已授权且设为信任的密钥。Android 会在连接握手时验证当前电脑的密钥。'],
    '立即開啟 USB ADB':['Enable USB ADB now','立即开启 USB ADB'],'關閉 USB ADB':['Disable USB ADB','关闭 USB ADB'],
    '已授權的 ADB 主機金鑰':['Authorized ADB host keys','已授权的 ADB 主机密钥'],'重新整理金鑰':['Refresh keys','刷新密钥'],
    '自動化':['Automation','自动化'],'使用固定 TCP 連接埠模式':['Use fixed TCP port mode','使用固定 TCP 端口模式'],
    '開機首次解鎖後執行自動化':['Run automation after first unlock','开机首次解锁后执行自动化'],
    '操作後自動複製 ADB 位址':['Copy ADB address after operations','操作后自动复制 ADB 地址'],
    '背景每五秒檢查規則，已啟動的限時計時持續執行。':['Background rules run every five seconds. Active timed sessions continue until expiry.','后台每五秒检查规则，已启动的限时计时持续执行。'],
    '連線診斷':['Connection diagnostics','连接诊断'],'複製診斷報告':['Copy diagnostic report','复制诊断报告'],
    '最近事件':['Recent events','最近事件'],'關於':['About','关于'],'語言':['Language','语言']
};
Object.assign(translations, {
    'Tailscale ADB 位址':['Tailscale ADB address','Tailscale ADB 地址'],
    '複製 Tailscale 位址':['Copy Tailscale address','复制 Tailscale 地址'],
    '已套用信任 Wi-Fi 規則':['Applied trusted Wi-Fi rules','已应用信任 Wi-Fi 规则'],
    '已新增信任 Wi-Fi':['Added trusted Wi-Fi','已新增信任 Wi-Fi'],
    '手動開啟 TLS 無線偵錯':['Manually enabled TLS wireless debugging','手动开启 TLS 无线调试'],
    '限時結束，已關閉 TLS 無線偵錯':['Timer expired, TLS wireless debugging disabled','限时结束，已关闭 TLS 无线调试'],
    '無線偵錯操作失敗，等待重試':['Wireless debugging operation failed, retry pending','无线调试操作失败，等待重试'],
    'USB 偵錯操作失敗，等待重試':['USB debugging operation failed, retry pending','USB 调试操作失败，等待重试'],
    '無線偵錯開關驗證失敗，等待重試':['Wireless debugging verification failed, retry pending','无线调试开关验证失败，等待重试'],
    'USB 偵錯開關驗證失敗，等待重試':['USB debugging verification failed, retry pending','USB 调试开关验证失败，等待重试'],
    '正在重試關閉':['Retrying shutdown','正在重试关闭'],
    '核心不支援限時計時喚醒':['Kernel does not support timer wake locks','内核不支持限时计时唤醒'],
    '無法開啟 TLS 無線偵錯':['Cannot enable TLS wireless debugging','无法开启 TLS 无线调试'],
    '目前沒有連線的 Wi-Fi 名稱':['No connected Wi-Fi network name','当前没有连接的 Wi-Fi 名称'],
    '無線偵錯開關驗證失敗':['Wireless debugging state verification failed','无线调试开关验证失败'],
    'USB 偵錯開關驗證失敗':['USB debugging state verification failed','USB 调试开关验证失败'],
    '限時期間維持背景計時，螢幕關閉後仍會關閉偵錯，會增加耗電。':['During timed sessions, a wake lock keeps the timer running with the screen off and increases power use.','限时期间维持后台计时，屏幕关闭后仍会关闭调试，会增加耗电。'],
    '請從 KernelSU 管理器開啟':['Open this page in KernelSU Manager','请从 KernelSU 管理器打开'],
    '操作逾時':['Operation timed out','操作超时'],'操作失敗':['Operation failed','操作失败'],
    '複製失敗，請手動選取文字':['Copy failed. Select the text manually.','复制失败，请手动选择文字'],
    '已開啟':['Enabled','已开启'],'已關閉':['Disabled','已关闭'],'未設定':['Not set','未设置'],
    'TLS 無線偵錯 ':['TLS wireless debugging ','TLS 无线调试 '],
    '\nTLS 連接埠 ':['\nTLS port ','\nTLS 端口 '],
    '\n傳統 TCP 設定埠 ':['\nLegacy TCP port ','\n传统 TCP 端口 '],
    '未連線':['Disconnected','未连接'],'\n區域 IP ':['\nLocal IP ','\n局域网 IP '],
    '\nRoot 可用':['\nRoot available','\nRoot 可用'],' 分 ':[' min ',' 分 '],' 秒':[' sec',' 秒'],
    '未啟動':['Inactive','未启动'],'目前 Wi-Fi ':['Current Wi-Fi ','当前 Wi-Fi '],
    '等待可用連線位址':['Waiting for a connection address','等待可用连接地址'],
    '上次觸發 ':['Last triggered ','上次触发 '],'尚未觸發':['Never triggered','尚未触发'],
    'USB 偵錯':['USB debugging ','USB 调试'],
    '背景監測運作中':['Background monitor running','后台监测运行中'],
    '背景監測未回報':['No recent monitor heartbeat','后台监测未报告'],
    '尚無事件':['No events yet','尚无事件'],
    '關閉會中斷 USB 偵錯，繼續？':['Disabling USB debugging disconnects USB ADB. Continue?','关闭会中断 USB 调试，继续？'],
    '連接埠須介於 1024 至 65535':['Port must be between 1024 and 65535','端口须介于 1024 至 65535'],
    '將重新啟動 adbd，繼續？':['This restarts adbd. Continue?','将重新启动 adbd，继续？'],
    '套用會重新啟動 adbd，連線會短暫中斷，繼續？':['Applying restarts adbd and briefly disconnects ADB. Continue?','应用会重新启动 adbd，连接会短暂中断，继续？'],
    '尚無可用的連線位址':['No connection address available','尚无可用的连接地址'],
    '無註解':['No comment','无备注'],' ✓ 已信任':[' ✓ Trusted',' ✓ 已信任'],' 設為信任':[' Trust',' 设为信任'],
    '尚無已授權金鑰':['No authorized host keys','尚无已授权密钥'],
    '請填入有效連接埠及六位配對碼':['Enter a valid port and six-digit pairing code','请填入有效端口及六位配对码'],
    '目前連線':['Connected network','当前连接'],'已儲存':['Saved networks','已保存'],'可用網路':['Available networks','可用网络'],
    '未取得網路清單':['Network list unavailable','未取得网络列表'],
    '信任所有金鑰':['Trust all keys','信任所有密钥'],'取消所有金鑰信任':['Untrust all keys','取消所有密钥信任'],
    '返回設定':['Back to settings','返回设置'],
    '信任 Wi-Fi 自動化':['Trusted Wi-Fi automation','信任 Wi-Fi 自动化'],
    '僅暫停目前連線':['Pause for this connection','仅暂停当前连接'],'停用自動開啟':['Disable automatic enabling','停用自动开启'],
    '請先停用固定 TCP 模式，再啟動 TLS 限時計時':['Disable fixed TCP mode before starting a TLS timer','请先停用固定 TCP 模式，再启动 TLS 限时计时']
});
Object.assign(translations,{
  "開始本次監測": [
    "Start monitoring",
    "开始本次监测"
  ],
  "關閉 TLS 並暫停到重連": [
    "Pause TLS until reconnect",
    "关闭 TLS 并暂停到重连"
  ],
  "包含連線位址": [
    "Include connection addresses",
    "包含连接地址"
  ],
  "包含監聽明細": [
    "Include listener details",
    "包含监听明细"
  ],
  "監聽中": [
    "Listening",
    "监听中"
  ],
  "等待監聽": [
    "Waiting for listener",
    "等待监听"
  ],
  "未監聽": [
    "Not listening",
    "未监听"
  ],
  "尚無觸發紀錄": [
    "No recorded trigger",
    "尚无触发记录"
  ],
  "手動開啟": [
    "Manually enabled",
    "手动开启"
  ],
  "信任 Wi-Fi 自動開啟": [
    "Enabled on trusted Wi-Fi",
    "信任 Wi-Fi 自动开启"
  ],
  "已離開信任 Wi-Fi": [
    "Outside trusted Wi-Fi",
    "已离开信任 Wi-Fi"
  ],
  "計時到期，等待重連": [
    "Timer expired; waiting for reconnect",
    "计时到期，等待重连"
  ],
  "已暫停到重連": [
    "Paused until reconnect",
    "已暂停到重连"
  ],
  "限時開啟": [
    "Timer active",
    "限时开启"
  ],
  "已切換固定 TCP": [
    "Switched to fixed TCP",
    "已切换固定 TCP"
  ],
  "結束限時並切換固定 TCP？": [
    "End timer and switch to fixed TCP?",
    "结束限时并切换固定 TCP？"
  ]
});
translations['停用固定 TCP 並開始限時？']=['Disable fixed TCP and start the timer?','停用固定 TCP 并开始限时？'];
Object.assign(translations,{
    '複製連線指令':['Copy connect command','复制连接命令'],
    '正在套用上一個操作':['Applying the previous action','正在应用上一个操作'],
    '本次監測已暫停':['Monitoring paused for this session','本次监测已暂停'],
    '未能讀取 Wi-Fi':['Wi-Fi state unavailable','无法读取 Wi-Fi'],
    TCP_LISTENER_TIMEOUT:['TCP listener timed out','等待 TCP 监听超时'],
    TIMER_ACTIVE:['End the active timer before enabling fixed TCP','请先结束限时再开启固定 TCP']
});
Object.assign(translations,{"插入時開啟 USB ADB": ["Enable USB ADB on insertion", "插入时开启 USB ADB"], "關閉": ["Off", "关闭"], "有信任的授權金鑰才啟用": ["Require a saved trusted key", "有信任的授权密钥才启用"], "不限信任金鑰": ["Any authorized host", "不限信任密钥"], "插入後自動切換 MTP": ["Switch to MTP on insertion", "插入后自动切换 MTP"], "解鎖後才切換 MTP": ["Wait for unlock before MTP", "解锁后才切换 MTP"], "暫停 USB 偵錯": ["Pause USB debugging", "暂停 USB 调试"], "前景遊戲": ["Foreground games", "前台游戏"], "橫屏或前景遊戲": ["Landscape or foreground games", "横屏或前台游戏"], "遊戲套件清單": ["Game packages", "游戏软件包列表"], "儲存遊戲清單": ["Save game packages", "保存游戏列表"], "MTP_PENDING": ["Waiting for MTP verification", "等待 MTP 验证"]});
translations.USB_PAUSE_OVERRIDDEN=['USB debugging was re-enabled externally. Unplug to reset the override.','USB 调试被外部重新开启，拔插后重新评估'];
translations['新增 USB 功能需自行啟用。遊戲清單使用套件名稱，一行一個。']=['Enable optional USB features as needed. Enter one game package per line.','新增 USB 功能需自行启用。游戏列表使用软件包名，每行一个。'];
translations.USB_CONTROLLER_CONFLICT=['USB_Auto is enabled and may override USB rules. Disable it and restart before testing.','USB_Auto 仍启用，可能覆盖 USB 规则。请停用并重启后测试。'];
Object.assign(translations,{"暫停 ADB（USB／TLS／TCP）": ["Pause ADB (USB / TLS / TCP)", "暂停 ADB（USB／TLS／TCP）"], "遊戲或橫屏時暫停已開啟的 ADB 通道，離開後恢復。計時到期或手動變更優先。": ["Pause active ADB channels during games or landscape. Restore on exit; timer expiry and manual changes take priority.", "游戏或横屏时暂停已开启的 ADB 通道，退出后恢复。计时到期或手动更改优先。"], "遊戲／橫屏暫停中": ["Paused for game / landscape", "游戏／横屏暂停中"], "TLS_PAUSE_OVERRIDDEN": ["TLS was re-enabled externally", "TLS 被外部重新开启"], "TCP_PAUSE_OVERRIDDEN": ["TCP was re-enabled externally", "TCP 被外部重新开启"]});
Object.assign(translations,{"遊戲與橫屏暫停": ["Game and landscape pause", "游戏与横屏暂停"], "選擇模式後即套用 USB、TLS 與固定 TCP。遊戲套件每行一個，修改後請儲存。": ["The selected mode applies to USB, TLS and fixed TCP. Enter one game package per line, then save changes.", "选择模式后即适用 USB、TLS 与固定 TCP。游戏软件包每行一个，修改后请保存。"]});
Object.assign(translations,{"有線 USB 暫停": ["Wired USB pause", "有线 USB 暂停"], "無線 TLS／固定 TCP 暫停": ["Wireless TLS / fixed TCP pause", "无线 TLS／固定 TCP 暂停"], "有線與無線可分別設定，遊戲套件清單共用。遊戲套件每行一個，修改後請儲存。": ["Wired and wireless modes are independent and share the game list. Enter one package per line, then save changes.", "有线与无线可分别设置，共用游戏列表。游戏软件包每行一个，修改后请保存。"]});
Object.assign(translations,{"無線 ADB 遊戲與橫屏暫停": ["Wireless ADB game and landscape pause", "无线 ADB 游戏与横屏暂停"], "有線 USB 遊戲與橫屏暫停": ["Wired USB game and landscape pause", "有线 USB 游戏与横屏暂停"], "無線暫停模式": ["Wireless pause mode", "无线暂停模式"], "USB 暫停模式": ["USB pause mode", "USB 暂停模式"], "只控制 TLS 與固定 TCP。有線 USB 請至「有線」頁設定。": ["Controls TLS and fixed TCP only. Configure USB in Wired.", "仅控制 TLS 与固定 TCP。有线 USB 请到「有线」分页设置。"], "只控制 USB 偵錯。無線 TLS／TCP 請至「無線」頁設定。": ["Controls USB debugging only. Configure TLS / TCP in Wireless.", "仅控制 USB 调试。无线 TLS／TCP 请到「无线」分页设置。"], "遊戲套件清單共用；暫停模式各自儲存。修改清單後請儲存。": ["The game list is shared; pause modes are saved separately. Save game-list changes.", "共用游戏列表；暂停模式分别保存。修改列表后请保存。"], "離開遊戲或橫屏後，只恢復此通道原本已開啟的狀態。": ["On exit, restore only this channel if it was originally enabled.", "退出游戏或横屏后，仅恢复此通道原先已开启的状态。"]});
function tr(text) {
    if(document.documentElement.lang==='zh-Hant'){
        if(text==='SHORTCUT_MANAGER_NOT_FOUND')return '找不到已啟用的 WebUI 管理器，請在主使用者開啟管理器後重試。';
        if(text==='SHORTCUT_CREATE_FAILED')return '捷徑建立失敗，詳情已保存至 shortcut_diagnostics.log。';
        if(text==='SHORTCUT_INVALID_MANAGER')return '管理器套件名稱無效。';
        if(text==='TLS_PAUSE_OVERRIDDEN')return 'TLS 被外部重新開啟，已保留手動變更。';
        if(text==='TCP_PAUSE_OVERRIDDEN')return 'TCP 被外部重新開啟，已保留手動變更。';
        if(text==='USB_CONTROLLER_CONFLICT')return 'USB_Auto 仍啟用，可能覆寫 USB 規則。請停用並重新啟動後測試。';
        if(text==='USB_PAUSE_OVERRIDDEN')return 'USB 偵錯被外部重新開啟，已停止重試，拔插後重新評估。';
    }
    const values=translations[text];
    if(!values)return text;
    return document.documentElement.lang==='en'?values[0]:document.documentElement.lang==='zh-CN'?values[1]:text;
}
Object.assign(translations,{'選取已安裝的 App':['Choose installed apps','选择已安装的 App'],'搜尋套件':['Search packages','搜索包名'],'橫屏例外套件':['Landscape exceptions','横屏例外应用'],'儲存橫屏例外':['Save landscape exceptions','保存横屏例外']});
Object.assign(translations,{'目前信任網路的自動化':['Current trusted network rule','当前受信网络规则'],'沿用預設':['Use default','使用默认值'],'開啟 TLS':['Enable TLS','开启 TLS'],'改用固定 TCP':['Use fixed TCP','改用固定 TCP'],'關閉自動 TLS':['Turn off automatic TLS','关闭自动 TLS']});
Object.assign(translations,{'信任網路使用固定 TCP':['Trusted network uses fixed TCP','信任网络使用固定 TCP'],'信任網路已關閉自動 TLS':['Automatic TLS disabled on this network','信任网络已关闭自动 TLS'],'儲存基地台清單':['Save access points','保存接入点列表'],'BSSID（每行一個，留空接受所有基地台）':['BSSIDs (one per line, leave empty for all access points)','BSSID（每行一个，留空接受所有接入点）']});
Object.assign(translations,{'外觀':['Appearance','外观'],'主題色':['Accent color','主题色'],'翡翠綠':['Jade','翡翠绿'],'海洋藍':['Ocean','海洋蓝'],'紫羅蘭':['Violet','紫罗兰'],'琥珀金':['Amber','琥珀金'],'玫瑰紅':['Rose','玫瑰红']});
Object.assign(translations,{'取消':['Cancel','取消']});
Object.assign(translations,{
 'SHORTCUT_MANAGER_NOT_FOUND':['No enabled WebUI manager found. Open the KernelSU manager in the main user and retry.','未找到已启用的 WebUI 管理器，请在主用户打开管理器后重试。'],
 'SHORTCUT_CREATE_FAILED':['Shortcut creation failed. Details are saved in shortcut_diagnostics.log.','快捷方式创建失败，详情保存在 shortcut_diagnostics.log。'],
 'SHORTCUT_INVALID_MANAGER':['Invalid manager package name.','管理器包名无效。']
});
Object.assign(translations,{
  "關閉全部 ADB": [
    "Turn off all ADB",
    "关闭全部 ADB"
  ],
  "解除暫停": [
    "Resume",
    "解除暂停"
  ],
  "暫停無線自動化": [
    "Suspend wireless automation",
    "暂停无线自动化"
  ],
  "暫停時間": [
    "Pause duration",
    "暂停时间"
  ],
  "下次解鎖": [
    "Until next unlock",
    "下次解锁"
  ],
  "下次開機": [
    "Until reboot",
    "下次开机"
  ],
  "直到手動恢復": [
    "Until manually resumed",
    "直到手动恢复"
  ],
  "暫停 TLS 和 TCP": [
    "Pause TLS and TCP",
    "暂停 TLS 和 TCP"
  ],
  "加入目前基地台": [
    "Add current access point",
    "加入当前接入点"
  ],
  "此 Wi-Fi 專屬規則": [
    "Network rules",
    "此 Wi-Fi 专属规则"
  ],
  "僅管理此網路自動開啟的通道，全域固定 TCP 仍依原設定。": [
    "Applies to network-managed channels. Global TCP follows its own setting.",
    "仅管理此网络自动开启的通道，全局固定 TCP 仍按原设置。"
  ],
  "自動修復監聽": [
    "Repair missing listeners",
    "自动修复监听"
  ],
  "熄屏維持": [
    "Keep on with display off",
    "熄屏维持"
  ],
  "每次連線上限": [
    "Per-session limit",
    "每次连接上限"
  ],
  "不限時": [
    "Unlimited",
    "不限时"
  ],
  "儲存網路規則": [
    "Save network rules",
    "保存网络规则"
  ],
  "允許本次 USB 偵錯": [
    "Allow USB debugging this time",
    "允许本次 USB 调试"
  ],
  "鎖屏關閉自動開啟的 MTP": [
    "Stop automatic MTP on lock",
    "锁屏关闭自动开启的 MTP"
  ],
  "信任且已解鎖": [
    "Trusted and unlocked",
    "信任且已解锁"
  ],
  "每次在此確認": [
    "Confirm here each time",
    "每次在此确认"
  ],
  "AMOLED 純黑": [
    "AMOLED black",
    "AMOLED 纯黑"
  ],
  "自訂強調色": [
    "Custom accent",
    "自定义强调色"
  ],
  "捷徑預設分頁": [
    "Start page",
    "快捷方式默认分页"
  ],
  "App 獨立規則": [
    "Per-app rules",
    "App 独立规则"
  ],
  "恢復延遲": [
    "Resume delay",
    "恢复延迟"
  ],
  "套件名稱": [
    "Package name",
    "软件包名称"
  ],
  "讀取已安裝 App": [
    "Read installed apps",
    "读取已安装 App"
  ],
  "暫停": [
    "Pause",
    "暂停"
  ],
  "保持原狀": [
    "Keep",
    "保持原状"
  ],
  "新增或更新": [
    "Add or update",
    "新增或更新"
  ],
  "設定移轉": [
    "Transfer preferences",
    "设置迁移"
  ],
  "不包含信任資料、金鑰、位址及紀錄。": [
    "Excludes trust, keys, addresses and logs.",
    "不包含信任数据、密钥、地址及记录。"
  ],
  "匯入設定": [
    "Import preferences",
    "导入设置"
  ],
  "匯出設定": [
    "Export preferences",
    "导出设置"
  ],
  "重新檢查": [
    "Check again",
    "重新检查"
  ],
  "修復異常": [
    "Repair",
    "修复异常"
  ],
  "事件篩選": [
    "Filter events",
    "事件筛选"
  ],
  "全部": [
    "All",
    "全部"
  ],
  "異常": [
    "Errors",
    "异常"
  ],
  "自訂名稱": [
    "Computer name",
    "自定义名称"
  ],
  "所有 ADB 將中斷，直到手動解除。": [
    "Disconnect all ADB until manually resumed?",
    "所有 ADB 将中断，直到手动解除。"
  ],
  "未連接": [
    "Disconnected",
    "未连接"
  ],
  "USB 資料連線": [
    "USB data",
    "USB 数据连接"
  ],
  "僅供電或尚未建立資料連線": [
    "Power only or waiting for USB data",
    "仅供电或尚未建立数据连接"
  ],
  "未知": [
    "Unknown",
    "未知"
  ],
  "已暫停": [
    "Paused",
    "已暂停"
  ],
  "信任金鑰": [
    "Trusted key",
    "信任密钥"
  ],
  "網路連線數": [
    "Network sockets",
    "网络连接数"
  ],
  "重試次數": [
    "Retries",
    "重试次数"
  ],
  "計時器": [
    "Timer",
    "计时器"
  ],
  "TCP_RESTORED": [
    "Change failed. Previous port restored.",
    "切换失败，已恢复原端口"
  ],
  "TCP_ROLLBACK_FAILED": [
    "Could not restore TCP port",
    "无法恢复原端口"
  ],
  "請先解除暫停": [
    "Resume automation first",
    "请先解除暂停"
  ],
  "智慧監測會依連線與螢幕狀態調整頻率。": [
    "Monitoring adapts to connectivity and screen state.",
    "智能监测会根据连接和屏幕状态调整频率。"
  ],
  "優先採用系統喚醒鬧鐘，不支援時改用限時喚醒鎖。": [
    "Uses a wake alarm where supported, otherwise a timed wake lock.",
    "优先采用系统唤醒闹钟，不支持时改用限时唤醒锁。"
  ]
});
translations['外部供電']=['External power','外部供电'];
const staticText=[];
const walker=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);
while(walker.nextNode()){
    const node=walker.currentNode, text=node.textContent.trim();
    if(translations[text])staticText.push({node,text});
}
function applyLanguage(locale){
    const selected=locale==='system'?(navigator.language.startsWith('zh')?(navigator.language.match(/TW|HK|Hant/i)?'zh-Hant':'zh-CN'):'en'):locale;
    if(applyLanguage.previous===locale)return;
    applyLanguage.previous=locale;
    for(const {node,text} of staticText){
        node.textContent=selected==='en'?translations[text][0]:selected==='zh-CN'?translations[text][1]:text;
    }
    document.documentElement.lang=selected;
    document.getElementById('locale').value=locale;
}
