const $ = id => document.getElementById(id);
let sequence=0, busy=false, state={}, address='', tailscaleAddress='', expiry;
const actions=new Set(['snapshot','start','stop','enable','trust','remove_ssid','add_ssid','config','tcp','usb','keys','key_all','key','networks','pairing','shortcut']);
const encode=s=>btoa(String.fromCharCode(...new TextEncoder().encode(s)));
const decode=s=>new TextDecoder().decode(Uint8Array.from(atob(s),c=>c.charCodeAt(0)));
const quote=s=>"'"+String(s).replaceAll("'","'\\''")+"'";
function run(action,...args) {
    if(!actions.has(action)||!window.ksu) return Promise.reject(Error(tr('請從 KernelSU 管理器開啟')));
    return new Promise((resolve,reject)=>{
        const name='smart_wired_wireless_adb_callback_'+(++sequence);
        const timer=setTimeout(()=>{delete window[name];reject(Error(tr('操作逾時')));},20000);
        window[name]=(code,out,err)=>{clearTimeout(timer);delete window[name];Number(code)===0?resolve(out):reject(Error(err?tr(err.trim()):tr('操作失敗')));};
        try{window.ksu.exec('sh /data/adb/modules/smart_wired_wireless_adb/control.sh '+[action,...args].map(quote).join(' '),'{}',name);}
        catch(e){clearTimeout(timer);delete window[name];reject(e);}
    });
}
function records(text) {
    return Object.fromEntries(text.trim().split('\n').filter(Boolean).map(line=>{
        const [k,v='']=line.split('\t');return [k,decode(v)];
    }));
}
function copy(text) {
    const box=document.createElement('textarea');box.value=text;document.body.append(box);box.select();
    const ok=document.execCommand('copy');box.remove();
    if(!ok) throw Error(tr('複製失敗，請手動選取文字'));
}
function button(label,fn) {const b=document.createElement('button');b.textContent=label;b.onclick=fn;return b;}
function render() {
    applyLanguage(state.locale || 'system');
    const on=s=>s==='1'?tr('已開啟'):tr('已關閉');
    const port=p=>Number(p)>0?p:tr('未設定');
    address=state.ip&&(Number(state.tcp)>0||Number(state.tls)>0)?state.ip+':'+(Number(state.tcp)>0?state.tcp:state.tls):'';
    tailscaleAddress=state.tailscale_ip&&(Number(state.tcp)>0||Number(state.tls)>0)?state.tailscale_ip+':'+(Number(state.tcp)>0?state.tcp:state.tls):'';
    $('summary').textContent=tr('TLS 無線偵錯 ')+on(state.wifi)+tr('\nTLS 連接埠 ')+port(state.tls)+tr('\n傳統 TCP 設定埠 ')+port(state.tcp)+'\nWi-Fi '+(state.current||tr('未連線'))+tr('\n區域 IP ')+(state.ip||'—')+tr('\nRoot 可用');
    $('remaining').textContent=Number(state.remaining)>0?Math.floor(state.remaining/60)+tr(' 分 ')+state.remaining%60+tr(' 秒'):Number(state.timer_active)>0?tr('正在重試關閉'):tr('未啟動');
    $('current').textContent=tr('目前 Wi-Fi ')+(state.current||tr('未連線'));
    $('trusted').replaceChildren();
    for(const ssid of (state.trusted||'').split('\n').filter(Boolean)) $('trusted').append(button(ssid+' ×',()=>update('remove_ssid',encode(ssid))));
    document.querySelectorAll('[data-setting]').forEach(i=>i.checked=state[i.dataset.setting]==='1');
    $('address').textContent=address||tr('等待可用連線位址');
    $('wirelessAddress').textContent=address||tr('等待可用連線位址');
    $('tailscaleAddress').textContent=tailscaleAddress||tr('等待可用連線位址');
    $('wirelessTailscaleAddress').textContent=tailscaleAddress||tr('等待可用連線位址');
    $('fixedPort').checked=Number(state.tcp)>0;
    $('settingsTcp').checked=Number(state.tcp)>0;
    $('lastTrigger').textContent=state.last_trigger?tr('上次觸發 ')+state.last_trigger:tr('尚未觸發');
    $('usbStatus').textContent=tr('USB 偵錯')+on(state.usb);
    $('health').textContent=Date.now()/1000-Number(state.heartbeat)<20?tr('背景監測運作中'):tr('背景監測未回報');
    $('report').textContent=state.model+' / Android '+state.android+'\n'+$('summary').textContent+'\nTailscale '+(state.tailscale_ip||tr('未連線'))+'\n\n'+state.listener;
    $('events').textContent=state.events?state.events.split('\n').map(line=>{
        const event=line.match(/^(\d\d-\d\d \d\d:\d\d:\d\d) (.*)$/);
        return event?event[1]+' '+tr(event[2]):line;
    }).join('\n'):tr('尚無事件');
}
async function update(action,...args) {
    if(busy)return;busy=true;
    const controls=document.querySelectorAll('button,input,select');controls.forEach(c=>c.disabled=true);
    try{
        if(action)await run(action,...args);
        state=records(await run('snapshot'));render();
        if(action&&state.auto_copy==='1'&&address)copy(address);
        $('error').textContent=state.automation_error?tr(state.automation_error):'';
    }catch(e){$('error').textContent=e.message;}
    finally{busy=false;controls.forEach(c=>c.disabled=false);}
}
document.querySelectorAll('[data-call]').forEach(b=>b.onclick=()=>{
    if(b.dataset.call==='usb'&&b.dataset.arg==='0'&&!confirm(tr('關閉會中斷 USB 偵錯，繼續？')))return;
    const args=b.dataset.arg?[b.dataset.arg]:[];
    if(b.dataset.call==='start')args.push($('timerPause').value);
    update(b.dataset.call,...args);
});
document.querySelectorAll('[data-setting]').forEach(i=>i.onchange=()=>update('config',i.dataset.setting,i.checked?'1':'0'));
document.querySelectorAll('[data-page]').forEach(b=>b.onclick=()=>{
    document.querySelectorAll('main').forEach(p=>p.hidden=p.id!==b.dataset.page);
    document.querySelectorAll('[data-page]').forEach(p=>p.setAttribute('aria-selected',String(p===b)));
    if(b.dataset.page==='wired')loadKeys();window.scrollTo(0,0);
});
$('openDiagnostics').onclick=()=>{
    document.querySelectorAll('main').forEach(p=>p.hidden=p.id!=='diagnostics');window.scrollTo(0,0);
};
$('backSettings').onclick=()=>{
    document.querySelectorAll('main').forEach(p=>p.hidden=p.id!=='settings');window.scrollTo(0,0);
};
$('applyPort').onclick=()=>{
    const port=Number($('port').value);
    if(!Number.isInteger(port)||port<1024||port>65535){$('error').textContent=tr('連接埠須介於 1024 至 65535');return;}
    if(confirm(tr('將重新啟動 adbd，繼續？')))update('tcp',String(port));
};
$('fixedPort').onchange=()=>{
    const enable=$('fixedPort').checked;
    if(!confirm(tr('套用會重新啟動 adbd，連線會短暫中斷，繼續？'))){
        $('fixedPort').checked=Number(state.tcp)>0;
        return;
    }
    const port=enable?Number($('port').value):0;
    if(enable&&(!Number.isInteger(port)||port<1024||port>65535)){
        $('fixedPort').checked=Number(state.tcp)>0;
        $('error').textContent=tr('連接埠須介於 1024 至 65535');return;
    }
    update('tcp',String(port));
};
$('copyWirelessAddress').onclick=()=>{
    try{if(!address)throw Error(tr('尚無可用的連線位址'));copy(address);}
    catch(e){$('error').textContent=e.message;}
};
for(const id of ['copyTailscaleAddress','copyWirelessTailscaleAddress'])$(id).onclick=()=>{
    try{if(!tailscaleAddress)throw Error(tr('尚無可用的連線位址'));copy(tailscaleAddress);}
    catch(e){$('error').textContent=e.message;}
};
$('settingsTcp').onchange=()=>{
    $('fixedPort').checked=$('settingsTcp').checked;
    $('fixedPort').onchange();
};
function shareableReport(){
    let text=$('report').textContent;
    if(state.current)text=text.replaceAll(state.current,'[SSID]');
    return text.replace(/\b(?:\d{1,3}\.){3}\d{1,3}\b/g,'[IP]').replace(/\[[0-9a-f:]+(?:%[^\]]+)?\]/gi,'[IPv6]');
}
for(const [id,source] of [['copyAddress',()=>address],['copyReport',shareableReport]]) $(id).onclick=()=>{try{copy(source());}catch(e){$('error').textContent=e.message;}};
$('addSsid').onclick=()=>{const s=$('ssidInput').value;if(s&&!s.includes('\n'))update('add_ssid',encode(s));};
async function loadKeys(){
    try{
        const keys=records(await run('keys'));$('keys').replaceChildren();
        for(const [id,name] of Object.entries(keys)){
            const [fp,trust]=id.split(':');
            $('keys').append(button((name||tr('無註解'))+' '+fp.toUpperCase().match(/../g).join(':')+(trust==='1'?tr(' ✓ 已信任'):tr(' 設為信任')),async()=>{await update('key',fp);await loadKeys();}));
        }
        if(!Object.keys(keys).length)$('keys').textContent=tr('尚無已授權金鑰');
    }catch(e){$('error').textContent=e.message;}
}
$('refreshKeys').onclick=loadKeys;
$('trustAllKeys').onclick=async()=>{await update('key_all','1');await loadKeys();};
$('untrustAllKeys').onclick=async()=>{await update('key_all','0');await loadKeys();};
$('networks').onclick=async()=>{try{$('networkList').textContent=await run('networks');}catch(e){$('error').textContent=e.message;}};
$('copyPair').onclick=()=>{
    const port=Number($('pairPort').value),code=$('pairCode').value;
    if(!state.ip||!Number.isInteger(port)||port<1||port>65535||!/^\d{6}$/.test(code)){$('error').textContent=tr('請填入有效連接埠及六位配對碼');return;}
    try{copy('adb pair '+state.ip+':'+port+' '+code);}catch(e){$('error').textContent=e.message;}
};
for(const id of ['pairPort','pairCode'])$(id).oninput=()=>{clearTimeout(expiry);expiry=setTimeout(()=>{$('pairPort').value='';$('pairCode').value='';},120000);};
update();setInterval(()=>{if(!document.hidden)update();},5000);
$('locale').onchange=()=>update('config','locale',$('locale').value);
let networks=[];
function renderNetworks() {
    const term=$('searchWifi').value.toLocaleLowerCase();
    const list=networks.filter(n=>n.name.toLocaleLowerCase().includes(term));
    list.sort((a,b)=>$('sortWifi').value==='signal'?b.rssi-a.rssi:a.name.localeCompare(b.name));
    $('networkList').replaceChildren();
    for(const group of [tr('目前連線'),tr('已儲存'),tr('可用網路')]) {
        const rows=list.filter(n=>(n.name===state.current?tr('目前連線'):n.saved?tr('已儲存'):tr('可用網路'))===group);
        if(!rows.length)continue;
        const h=document.createElement('h3');h.textContent=group;$('networkList').append(h);
        for(const n of rows){
            const isTrusted=(state.trusted||'').split('\n').includes(n.name);
            const label=n.name+(n.rssi>-127?' '+n.rssi+' dBm':'')+(isTrusted?' ✓':'');
            $('networkList').append(button(label,()=>update(isTrusted?'remove_ssid':'add_ssid',encode(n.name))));
        }
    }
}
$('networks').onclick=async()=>{
    try{
        const raw=await run('networks'), map=new Map();
        for(const line of raw.split('\n')){
            const saved=line.match(/^\s*\d+\s+(.+?)\s{2,}(\S+)\s*$/);
            if(saved)map.set(saved[1],{name:saved[1],saved:true,rssi:-127});
            const scan=line.match(/^\s*[0-9a-f:]{17}\s+\d+\s+(-?\d+)(?:\S*)\s+\S+\s{2,}(.+?)\s{2,}\[/i);
            if(scan){
                const n=map.get(scan[2])||{name:scan[2],saved:false,rssi:-127};
                n.rssi=Math.max(n.rssi,Number(scan[1]));map.set(n.name,n);
            }
        }
        networks=[...map.values()];renderNetworks();
        if(!networks.length)$('networkList').textContent=raw||tr('未取得網路清單');
    }catch(e){$('error').textContent=e.message;}
};
$('searchWifi').oninput=renderNetworks;$('sortWifi').onchange=renderNetworks;

$('createShortcut').onclick=async()=>{
    if(busy)return;
    busy=true;$('createShortcut').disabled=true;
    try{
        const result=await run('shortcut');
        $('error').textContent=tr(result.includes('STATUS PINNED')?'桌面捷徑已建立':result.includes('STATUS DEFERRED')?'請先解鎖手機後再試':'已送出桌面捷徑請求，請依桌面提示確認');
    }catch(e){$('error').textContent=e.message;}
    finally{busy=false;$('createShortcut').disabled=false;}
};
