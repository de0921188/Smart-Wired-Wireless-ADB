"use strict";
const copy = {
 install:["Install","安裝","安装"], intro:["For Android developers switching between a USB cable and Wi-Fi. Try the debugging workflow in your browser before installing the module.","給在 USB 資料線與 Wi-Fi 之間切換的 Android 開發者。安裝模組前，先在瀏覽器體驗偵錯流程。","给在 USB 数据线与 Wi-Fi 之间切换的 Android 开发者。安装模块前，先在浏览器体验调试流程。"],
 try:["Try in your browser ↓","直接在瀏覽器試用 ↓","直接在浏览器试用 ↓"],
 viewModule:["Android module & installation ↗","Android 模組與安裝 ↗","Android 模块与安装 ↗"],
 demoAccess:["No login, download, or phone needed. Start with the USB ADB switch below.","免登入、免下載，也不用接手機。先試試下方的 USB ADB 開關。","无需登录、下载或连接手机。先试试下方的 USB ADB 开关。"],
 connectTitle:["Sample connection commands","連線指令範例","连接命令示例"],
 connectInfo:["Enable simulated Wi-Fi TLS or TCP to copy an example. Replace the example address and port with your own device details before using it.","開啟模擬 Wi-Fi TLS 或 TCP 就能複製範例。實際使用前，請將範例位址和連接埠換成你的裝置資料。","开启模拟 Wi-Fi TLS 或 TCP 即可复制示例。实际使用前，请将示例地址和端口换成你的设备信息。"],
 noEndpoints:["No wireless endpoint active. USB ADB does not use a network address.","目前沒有啟用的無線端點。USB ADB 不使用網路位址。","当前没有启用的无线端点。USB ADB 不使用网络地址。"],
 copyCommand:["Copy command","複製指令","复制命令"],
 copied:["Example command copied.","已複製範例指令。","已复制示例命令。"],
 copyFallback:["Not copied. The command is selected. Use your browser’s Copy action.","尚未複製。已選取指令，請使用瀏覽器的複製功能。","尚未复制。已选中命令，请使用浏览器的复制功能。"], panel:["ADB control panel","ADB 控制面板","ADB 控制面板"],reset:["Reset demo","重設 Demo","重置 Demo"],
 notice:["Demo only. All controls simulate ADB in this browser. They cannot control or connect to your phone.","僅供 Demo。操作只會改變瀏覽器中的模擬狀態，無法連線或控制你的手機。","仅供 Demo。操作只会改变浏览器中的模拟状态，无法连接或控制你的手机。"],
 usbInfo:["Toggle debugging on a simulated USB data connection.","在模擬的 USB 資料連線上切換偵錯。","在模拟的 USB 数据连接上切换调试。"],enableUsb:["Enable USB ADB","開啟 USB ADB","开启 USB ADB"],disableUsb:["Disable USB ADB","關閉 USB ADB","关闭 USB ADB"],
 wifiTitle:["Trusted Wi-Fi","信任 Wi-Fi","受信任 Wi-Fi"],wifiInfo:["Turn on automation, then connect to the trusted network to see TLS start automatically.","啟用自動化，再選擇信任網路，查看 TLS 如何自動開啟。","启用自动化，再选择受信任网络，查看 TLS 如何自动开启。"],
 auto:["Enable Wi-Fi automation","啟用 Wi-Fi 自動化","启用 Wi-Fi 自动化"],network:["Simulated network","模擬網路","模拟网络"],offline:["Disconnected","未連線","未连接"],trusted:["Dev Lab · trusted","Dev Lab · 已信任","Dev Lab · 已信任"],guest:["Guest Wi-Fi · untrusted","訪客 Wi-Fi · 未信任","访客 Wi-Fi · 未信任"],
 tcpTitle:["Fixed TCP port","固定 TCP 連接埠","固定 TCP 端口"],tcpInfo:["Set a port from 1024 to 65535. Try 5556 to simulate a port conflict and rollback.","設定 1024 至 65535 的連接埠。輸入 5556 可模擬埠號衝突與還原。","设置 1024 至 65535 的端口。输入 5556 可模拟端口冲突与回滚。"],port:["Port","連接埠","端口"],apply:["Apply port","套用連接埠","应用端口"],stop:["Turn off TCP","關閉 TCP","关闭 TCP"],events:["Activity","操作紀錄","操作记录"],
 real:["Install the Android module","安裝 Android 模組","安装 Android 模块"],how:["Download the ZIP and install it from your compatible module manager. Restart and unlock if the manager requests it. The optional APK adds a Quick Settings button for wireless TLS ADB.","下載 ZIP 後，透過相容的模組管理器安裝。若管理器要求重啟，請重開機並解鎖。選配 APK 可在控制中心加入無線 TLS ADB 按鈕。","下载 ZIP 后，通过兼容的模块管理器安装。如果管理器要求重启，请重启并解锁。可选 APK 可在控制中心添加无线 TLS ADB 按钮。"],
 release:["Downloads & release notes ↗","下載與發布說明 ↗","下载与发布说明 ↗"],source:["Source & install guide ↗","原始碼與安裝指南 ↗","源代码与安装指南 ↗"],
 built:["What shipped this week","本週完成的功能","本周完成的功能"],new:["A public, no-signup simulator built on top of the existing open-source module project. Visitors can try USB, trusted Wi-Fi and TCP rollback without connecting a device.","以既有的開源模組為起點，新增免註冊的公開模擬頁。不用接裝置，也能體驗 USB、信任 Wi-Fi 和 TCP 還原。","以现有的开源模块为起点，新增免注册的公开模拟页。不用连接设备，也能体验 USB、受信任 Wi-Fi 和 TCP 回滚。"],
 lessonTitle:["One thing I learned","一項開發心得","一项开发心得"],lesson:["Showing why a channel changed makes automation easier to trust. A port conflict is a useful way to show what recovery actually looks like.","把通道狀態改變的原因寫入紀錄，能幫助使用者理解自動化。用埠號衝突示範，訪客可以直接看到還原結果。","把通道状态改变的原因写入记录，能帮助用户了解自动化。用端口冲突演示，访客可以直接看到回滚结果。"],
 visits:["Demo visits","Demo 造訪次數","Demo 访问次数"],counterError:["Counter unavailable","暫時無法取得次數","暂时无法获取次数"],on:["On","開啟","开启"],off:["Off","關閉","关闭"],
 ready:["Demo ready. Start with USB ADB or try Wi-Fi automation.","Demo 已就緒。試試 USB ADB 或 Wi-Fi 自動化。","Demo 已就绪。试试 USB ADB 或 Wi-Fi 自动化。"],
 usbOn:["Simulated USB ADB enabled.","模擬 USB ADB 已開啟。","模拟 USB ADB 已开启。"],usbOff:["Simulated USB ADB disabled.","模擬 USB ADB 已關閉。","模拟 USB ADB 已关闭。"],
 wifiOn:["Trusted network detected. Simulated TLS is on.","已連上信任網路，模擬 TLS 已開啟。","已连接受信任网络，模拟 TLS 已开启。"],wifiOff:["TLS is off. Automation only activates on trusted Wi-Fi.","TLS 已關閉。自動化只在信任 Wi-Fi 生效。","TLS 已关闭。自动化只在受信任 Wi-Fi 生效。"],
 tcpOn:["Simulated TCP is listening on port {port}.","模擬 TCP 正在監聽 {port} 埠。","模拟 TCP 正在监听 {port} 端口。"],
 conflict:["Port 5556 is occupied. Restored port {port}.","5556 已被占用，已還原 {port} 埠。","5556 已被占用，已恢复 {port} 端口。"],
 conflictOff:["Port 5556 is occupied. TCP remains off.","5556 已被占用，TCP 維持關閉。","5556 已被占用，TCP 保持关闭。"],
 tcpOff:["Simulated TCP is off.","模擬 TCP 已關閉。","模拟 TCP 已关闭。"]
};
const get = id => document.getElementById(id);
const supported = ["en", "zh-Hant", "zh-Hans"];
function browserLanguage() {
 const parts = (navigator.languages?.[0] || navigator.language || "en").toLowerCase().split("-");
 if (parts[0] !== "zh") return "en";
 if (parts.includes("hant")) return "zh-Hant";
 if (parts.includes("hans")) return "zh-Hans";
 return parts.some(part => ["tw","hk","mo"].includes(part)) ? "zh-Hant" : "zh-Hans";
}
let language = browserLanguage();
try {
 const saved = localStorage.getItem("smart-adb-demo-language");
 if (supported.includes(saved)) language = saved;
} catch {}
const t = (key, port) => copy[key][supported.indexOf(language)].replace("{port}", String(port ?? ""));
let usb = false, tcp = null;
let events = [];
const tls = () => get("auto").checked && get("network").value === "trusted";
const exampleHost = "192.0.2.10"; // Documentation-only address.
const exampleTlsPort = 37099;
let copyStatus = null;
let copyTimer;
let endpointRevision = 0;
function renderCopyStatus() {
 const toast = get("copy-status");
 toast.textContent = copyStatus ? t(copyStatus) : "";
 toast.dataset.outcome = copyStatus || "";
}
function showCopyStatus(outcome) {
 clearTimeout(copyTimer);
 copyStatus = outcome;
 renderCopyStatus();
 // Leave manual-copy instructions visible while the user needs them.
 if (outcome === "copied") {
  copyTimer = setTimeout(() => {
   copyStatus = null;
   renderCopyStatus();
  }, 4500);
 }
}
for (const channel of ["tls", "tcp"]) {
 const input = get("command-" + channel);
 get("copy-" + channel).addEventListener("click", async () => {
  if (!input.value) return;
  const revision = ++endpointRevision;
  try {
   await navigator.clipboard.writeText(input.value);
   if (revision !== endpointRevision) return;
   showCopyStatus("copied");
  } catch {
   if (revision !== endpointRevision) return;
   input.focus();
   input.select();
   showCopyStatus("copyFallback");
  }
 });
}
function update() {
 document.documentElement.lang = language;
 document.querySelectorAll("[data-t]").forEach(el => {el.textContent = t(el.dataset.t);});
 get("language").value = language;
 get("usb").textContent = t(usb ? "disableUsb" : "enableUsb");
 get("usb").setAttribute("aria-pressed", String(usb));
 for (const [id, status, label] of [["usb-state",usb,t(usb ? "on":"off")],["wifi-state",tls(),t(tls() ? "on":"off")],["tcp-state",tcp!==null,tcp ?? t("off")]]) {
  get(id).textContent = label;
  get(id).classList.toggle("active", status);
 }
 get("stop").disabled = tcp === null;
 get("no-endpoints").hidden = tls() || tcp !== null;
 for (const [channel, port] of [["tls", tls() ? exampleTlsPort : null], ["tcp", tcp]]) {
  get("endpoint-" + channel).hidden = port === null;
  get("command-" + channel).value = port === null ? "" : "adb connect " + exampleHost + ":" + port;
 }
 renderCopyStatus();
 get("events").replaceChildren(...events.map(({key, port, at}) => {
  const item = document.createElement("li"), time = document.createElement("time");
  time.dateTime = at.toISOString();
  time.textContent = new Intl.DateTimeFormat(language,{timeStyle:"medium"}).format(at);
  item.append(time,t(key,port));
  return item;
 }));
}
function record(key, port) {
 clearTimeout(copyTimer);
 copyStatus = null;
 endpointRevision++;
 events = [{key,port,at:new Date()}, ...events].slice(0,8);
 update();
 get("announcement").textContent = t(key,port);
}
get("language").addEventListener("change", e => {
 language = e.target.value;
 try {localStorage.setItem("smart-adb-demo-language",language);} catch {}
 update();
});
get("usb").addEventListener("click", () => {usb = !usb; record(usb ? "usbOn" : "usbOff");});
for (const id of ["auto","network"]) get(id).addEventListener("change", () => record(tls() ? "wifiOn":"wifiOff"));
get("tcp-form").addEventListener("submit", e => {
 e.preventDefault();
 const port = get("port").valueAsNumber;
 if (!Number.isInteger(port) || port < 1024 || port > 65535) return;
 if (port === 5556) return record(tcp === null ? "conflictOff" : "conflict",tcp);
 tcp = port;
 record("tcpOn",tcp);
});
get("stop").addEventListener("click", () => {tcp = null; record("tcpOff");});
get("reset").addEventListener("click", () => {
 usb = false; tcp = null; events = [];
 get("auto").checked = false; get("network").value = "offline"; get("port").value = "5555";
 record("ready");
});
const badge = get("visitor-counter");
function counterFailed() {badge.hidden = true; get("counter-error").hidden = false;}
badge.addEventListener("error",counterFailed);
if (badge.complete && !badge.naturalWidth) counterFailed();
record("ready");
