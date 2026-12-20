const $ = id => document.getElementById(id);
let sequence=0, busy=false, state={}, address='', tailscaleAddress='', expiry;
const pendingPauseModes=new Map();
let apsNetwork=null,apsDirty=false;
let excludeDirty=false;
let gameDraft=null,portEdited=false;
let pauseSaveQueue=Promise.resolve(),pauseSaveSequence=0;
const actions=new Set(['hold','approve_usb','options','preference','export_options','import_options','repair','profile_aps','wifi_profile','landscape_exclude','packages','set_game_list','resume_monitor','diagnostics','snapshot_ui','snapshot','start','stop','enable','trust','remove_ssid','add_ssid','config','tcp','usb','keys','key_all','key','networks','pairing','shortcut']);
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
    const ports=(state.ports||'').split(/\s+/);
    const ready=p=>Number(p)>0 && ports.includes(p);
    const active=ready(state.tcp)?state.tcp:state.wifi==='1'&&ready(state.tls)?state.tls:'';
    address=active&&state.ip?state.ip+':'+active:'';
    tailscaleAddress=active&&state.tailscale_ip?state.tailscale_ip+':'+active:'';
    const preferred=Number(state.last_tcp_port)>0?state.last_tcp_port:Number(state.tcp_configured)>0?state.tcp_configured:'5555';
    if(!portEdited)$('port').value=preferred;
    if(!excludeDirty)$('excludeApps').value=state.landscape_exclude||'';
    $('wifiProfile').disabled=!(state.trusted||'').split('\n').includes(state.current)||!state.current;
    if(document.activeElement!==$('wifiProfile'))$('wifiProfile').value=state.wifi_profile||'default';
    if(apsNetwork!==state.current){apsDirty=false;apsNetwork=state.current;}
    if(!apsDirty)$('profileAps').value=state.profile_aps||'';
    $('saveAps').disabled=$('wifiProfile').disabled;
    $('usbConflict').textContent=state.usb_conflict?tr(state.usb_conflict):'';
    const endpoints=$('endpoints');
    endpoints.replaceChildren();
    for(const [label,p] of [['TLS',state.wifi==='1'&&state.tls],['TCP',state.tcp]]){
        if(ready(p)&&state.ip)endpoints.append(button(label+' · '+state.ip+':'+p,()=>copy('adb connect '+state.ip+':'+p)));
    }
    $('copyConnect').hidden=!address;
    $('resumeMonitor').hidden=state.runtime!=='0';
    $('why').textContent=tr(reasonText[state.reason]||'尚無觸發紀錄')+' · TCP '+(ready(state.tcp)?tr('監聽中'):Number(state.tcp)>0?tr('等待監聽'):tr('已關閉'))+' · TLS '+(ready(state.tls)?tr('監聽中'):tr('未監聽'));
    $('summary').textContent=tr('TLS 無線偵錯 ')+on(state.wifi)+tr('\nTLS 連接埠 ')+port(state.tls)+tr('\n傳統 TCP 設定埠 ')+port(state.tcp)+'\nWi-Fi '+(state.current||tr(state.link_state==='unknown'?'未能讀取 Wi-Fi':'未連線'))+tr('\n區域 IP ')+(state.ip||'—')+tr('\nRoot 可用');
    drawRemaining();
    $('current').textContent=tr('目前 Wi-Fi ')+(state.current||tr('未連線'));
    if($('trusted').dataset.value!==state.trusted){
        $('trusted').dataset.value=state.trusted;
        $('trusted').replaceChildren();
        for(const ssid of (state.trusted||'').split('\n').filter(Boolean)){
            $('trusted').append(button(ssid+' ×',()=>update('remove_ssid',encode(ssid))));
        }
    }
    document.querySelectorAll('[data-setting]').forEach(i=>i.checked=state[i.dataset.setting]==='1');
    $('address').textContent=address||tr('等待可用連線位址');
    $('wirelessAddress').textContent=address||tr('等待可用連線位址');
    $('tailscaleAddress').textContent=tailscaleAddress||tr('等待可用連線位址');
    $('wirelessTailscaleAddress').textContent=tailscaleAddress||tr('等待可用連線位址');
    $('fixedPort').checked=Number(state.tcp_configured??state.tcp)>0;
    $('settingsTcp').checked=Number(state.tcp_configured??state.tcp)>0;
    $('lastTrigger').textContent=state.last_trigger?tr('上次觸發 ')+state.last_trigger:tr('尚未觸發');
    const pausedChannels=[state.usb_context_paused==='1'?'USB':'',state.tls_paused==='1'?'TLS':'',state.tcp_paused==='1'?'TCP':''].filter(Boolean);
    $('pauseStatus').textContent=state.pause_error?tr(state.pause_error):pausedChannels.length?tr('遊戲／橫屏暫停中')+' · '+pausedChannels.join('、'):'';
    $('usbMode').value=state.usb_mode||'off';
    for(const [id,key] of [['usbPauseMode','usb_pause_mode'],['wirelessPauseMode','wireless_pause_mode']]){
        const pending=pendingPauseModes.get(key);
        if(pending)$(id).value=pending.value;
        else if(document.activeElement!==$(id))$(id).value=state[key]||'off';
    }
    for(const id of ['gameList','wirelessGameList']){
        if(document.activeElement!==$(id))$(id).value=gameDraft??state.game_list??'';
    }
    $('mtpStatus').textContent=state.mtp_error?tr(state.mtp_error):'';
    $('usbStatus').textContent=tr('USB 偵錯')+on(state.usb);
    $('health').textContent=state.runtime==='0'?tr('本次監測已暫停'):Date.now()/1000-Number(state.heartbeat)<20?tr('背景監測運作中'):tr('背景監測未回報');
    $('report').textContent=shareableReport();
    $('events').textContent=state.events?state.events.split('\n').map(line=>{
        const event=line.match(/^(\d\d-\d\d \d\d:\d\d:\d\d) (.*)$/);
        return event?event[1]+' '+tr(event[2]):line;
    }).join('\n'):tr('尚無事件');
}
const reasonText={network_tcp:'信任網路使用固定 TCP',network_off:'信任網路已關閉自動 TLS',manual:'手動開啟',trusted:'信任 Wi-Fi 自動開啟',outside:'已離開信任 Wi-Fi',expired:'計時到期，等待重連',paused:'已暫停到重連',timed:'限時開啟',switched:'已切換固定 TCP'};
let epoch=0, reading=false, sampled=0;
function drawRemaining(){
    const left=Math.max(0,Number(state.remaining||0)-Math.floor((performance.now()-sampled)/1000));
    $('remaining').textContent=left?Math.floor(left/60)+tr(' 分 ')+left%60+tr(' 秒'):Number(state.timer_active)>0?tr('正在重試關閉'):tr('未啟動');
}
async function refresh(){
    const current=++epoch;
    const fields=decode((await run('snapshot_ui')).trim()).split('\0');
    const next={};
    for(let i=0;i+1<fields.length;i+=2)next[fields[i]]=fields[i+1];
    if(!$('diagnostics').hidden)Object.assign(next,records(await run('diagnostics')));
    if(current!==epoch)return;
    state=next;sampled=performance.now();render();
    if(state.automation_error||state.tcp_error)$('error').textContent=tr(state.automation_error||state.tcp_error);
}
async function update(action,...args){
    if(!action){
        if(reading||busy)return;
        reading=true;
        try{await refresh();}catch(e){$('error').textContent=e.message;}finally{reading=false;}
        return;
    }
    if(busy){
        $('error').textContent=tr('正在套用上一個操作');
        return;
    }
    busy=true;++epoch;
    const control=document.activeElement;
    if(control?.matches('button,input,select'))control.disabled=true;
    try{
        await run(action,...args);
        await refresh();
        if(['enable','start','tcp'].includes(action)&&state.auto_copy==='1'&&state.ip){
            const p=action==='tcp'?args[0]:state.tls;
            if(Number(p)>0&&(state.ports||'').split(/\s+/).includes(p))copy(state.ip+':'+p);
        }
        $('error').textContent=tr(state.automation_error||state.tcp_error||'');
    }catch(e){$('error').textContent=e.message;try{await refresh();}catch{}}
    finally{busy=false;if(control?.matches('button,input,select'))control.disabled=false;}
}
function switchTcp(port){
    let mode='';
    if(port>0&&Number(state.timer_active)>0){
        if(!confirm(tr('結束限時並切換固定 TCP？'))){render();return;}
        mode='switch';
    }else if(!confirm(tr('將重新啟動 adbd，繼續？'))){render();return;}
    update('tcp',String(port),mode);
}
document.querySelectorAll('[data-call]').forEach(b=>b.onclick=()=>{
    if(b.dataset.call==='usb'&&b.dataset.arg==='0'&&!confirm(tr('關閉會中斷 USB 偵錯，繼續？')))return;
    const args=b.dataset.arg?[b.dataset.arg]:[];
    if(b.dataset.call==='start'){
        args.push($('timerPause').value);
        if(Number(state.tcp_configured??state.tcp)>0){
            if(!confirm(tr('停用固定 TCP 並開始限時？')))return;
            args.push('switch');
        }
    }
    update(b.dataset.call,...args);
});
document.querySelectorAll('[data-setting]').forEach(i=>i.onchange=()=>update('config',i.dataset.setting,i.checked?'1':'0'));
document.querySelectorAll('[data-page]').forEach(b=>b.onclick=()=>{
    document.querySelectorAll('main').forEach(p=>p.hidden=p.id!==b.dataset.page);
    document.querySelectorAll('[data-page]').forEach(p=>p.setAttribute('aria-selected',String(p===b)));
    if(b.dataset.page==='wired')loadKeys();window.scrollTo(0,0);
});
$('openDiagnostics').onclick=()=>{
    document.querySelectorAll('main').forEach(p=>p.hidden=p.id!=='diagnostics');update();window.scrollTo(0,0);
};
$('backSettings').onclick=()=>{
    document.querySelectorAll('main').forEach(p=>p.hidden=p.id!=='settings');window.scrollTo(0,0);
};
$('applyPort').onclick=()=>{
    const port=Number($('port').value);
    if(!Number.isInteger(port)||port<1024||port>65535){$('error').textContent=tr('連接埠須介於 1024 至 65535');return;}
    switchTcp(port);
};
$('fixedPort').onchange=()=>{
    const enable=$('fixedPort').checked;
    const port=enable?Number($('port').value):0;
    if(enable&&(!Number.isInteger(port)||port<1024||port>65535)){
        $('fixedPort').checked=Number(state.tcp_configured??state.tcp)>0;
        $('error').textContent=tr('連接埠須介於 1024 至 65535');return;
    }
    switchTcp(port);
};
$('copyConnect').onclick=()=>{
    try{if(address)copy('adb connect '+address);}
    catch(e){$('error').textContent=e.message;}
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
    const lines=['Smart Wired & Wireless ADB 0.4.0-dev','Android '+(state.android||'—'),'TLS '+(state.tls||'—'),'TCP '+(state.tcp||'—'),tr('監聽中')+' '+(state.ports||'—').trim().replace(/\s+/g,', '),tr(reasonText[state.reason]||'尚無觸發紀錄'),'Wi-Fi '+(state.link_state||'unknown'),'Error '+([state.tcp_error,state.radio_failed==='1'?'TLS_CONTROL_ERROR':'',state.usb_failed==='1'?'USB_CONTROL_ERROR':''].filter(Boolean).join(', ')||'—')];
    if($('includeAddress').checked)lines.push(address,tailscaleAddress);
    if($('includeListeners').checked)lines.push(state.listener||'—');
    return lines.filter(Boolean).join('\n');
}
for(const id of ['includeAddress','includeListeners'])$(id).onchange=()=>{$('report').textContent=shareableReport();};
for(const [id,source] of [['copyAddress',()=>address],['copyReport',shareableReport]]) $(id).onclick=()=>{try{copy(source());}catch(e){$('error').textContent=e.message;}};
$('addSsid').onclick=()=>{const s=$('ssidInput').value;if(s&&!s.includes('\n'))update('add_ssid',encode(s));};
async function loadKeys(){
    try{
        const keys=records(await run('keys'));$('keys').replaceChildren();
        for(const [id,name] of Object.entries(keys)){
            const [fp,trust,sha,seen]=id.split(':');
            const alias=localStorage.getItem('host.'+sha);
            $('keys').append(button((alias||name||tr('無註解'))+' '+fp.toUpperCase().match(/../g).join(':')+(trust==='1'?tr(' ✓ 已信任'):tr(' 設為信任')),async()=>{await update('key',fp);await loadKeys();}));
            if(sha){
                const meta=document.createElement('small');
                meta.textContent='SHA-256 · '+sha+' · '+new Date(Number(seen)*1000).toLocaleDateString();
                $('keys').append(meta,button(tr('自訂名稱'),()=>{
                    const v=prompt(tr('自訂名稱'),alias||name);
                    if(v!==null){localStorage.setItem('host.'+sha,v.slice(0,60));loadKeys();}
                }));
            }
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
setInterval(()=>{if(!document.hidden)drawRemaining();},1000);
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

$('port').oninput=()=>{portEdited=true;};
for(const id of ['gameList','wirelessGameList'])$(id).oninput=()=>{
    gameDraft=$(id).value;
    $(id==='gameList'?'wirelessGameList':'gameList').value=gameDraft;
};
async function saveGames(id){
    const value=$(id).value;
    await update('set_game_list',encode(value));
    if(state.game_list===value&&gameDraft===value)gameDraft=null;
}
$('profileAps').oninput=()=>{apsDirty=true;};
$('saveAps').onclick=async()=>{
    const value=$('profileAps').value.trim();
    await update('profile_aps',encode(value),encode(state.wifi_session));
    if(state.profile_aps===value)apsDirty=false;
};
$('wifiProfile').onchange=()=>update('wifi_profile',$('wifiProfile').value,encode(state.wifi_session));
$('excludeApps').oninput=()=>{excludeDirty=true;};
$('saveExclude').onclick=async()=>{
    const value=$('excludeApps').value.trim();
    await update('landscape_exclude',encode(value));
    if(state.landscape_exclude===value&&$('excludeApps').value.trim()===value)excludeDirty=false;
};
$('appSearch').oninput=()=>{
    const query=$('appSearch').value.trim().toLowerCase();
    for(const item of $('apps').children)item.hidden=!item.textContent.toLowerCase().includes(query);
};
$('listApps').onclick=async()=>{
    try{
        const names=(await run('packages')).trim().split('\n').filter(Boolean);
        const list=$('apps');list.replaceChildren();
        for(const row of names){
            const [name,label]=row.split('\t');
            list.append(button(label?label+' · '+name:name,()=>{
            const field=$('wirelessGameList');
            field.value=[...new Set([...field.value.split('\n').filter(Boolean),name])].join('\n');
            field.oninput();
            }));
        }
        $('appSearch').oninput();
    }catch(e){$('error').textContent=e.message;}
};
$('usbMode').onchange=()=>update('config','usb_mode',$('usbMode').value);

$('saveGameList').onclick=()=>saveGames('gameList');



// Each page owns one mode. Capture values before async refreshes and serialize
// writes so a quick second selection is not dropped by the global busy guard.
function savePauseMode(id,key){
    const value=$(id).value,sequence=++pauseSaveSequence;
    pendingPauseModes.set(key,{value,sequence});
    pauseSaveQueue=pauseSaveQueue.catch(()=>{}).then(async()=>{
        while(busy)await new Promise(resolve=>setTimeout(resolve,25));
        await update('config',key,value);
        if(pendingPauseModes.get(key)?.sequence===sequence){
            pendingPauseModes.delete(key);
            $(id).value=state[key]||'off';
        }
    });
    return pauseSaveQueue;
}
$('usbPauseMode').onchange=()=>savePauseMode('usbPauseMode','usb_pause_mode');
$('wirelessPauseMode').onchange=()=>savePauseMode('wirelessPauseMode','wireless_pause_mode');
$('saveWirelessGameList').onclick=()=>saveGames('wirelessGameList');

const themePicker=$('theme');
function applyTheme(value){
    themePicker.value=value;
    if(!themePicker.value)themePicker.value='jade';
    document.documentElement.dataset.theme=themePicker.value;
}
try{applyTheme(localStorage.getItem('smart-adb.theme')||'jade');}catch{applyTheme('jade');}
themePicker.onchange=()=>{
    document.documentElement.style.removeProperty('--accent');
    localStorage.removeItem('smart.accent');
    applyTheme(themePicker.value);
    try{localStorage.setItem('smart-adb.theme',themePicker.value);}catch{}
};

const selectDialog=document.createElement('dialog');
selectDialog.className='select-dialog';
const selectTitle=document.createElement('h2');
selectTitle.id='selectDialogTitle';
selectDialog.setAttribute('aria-labelledby',selectTitle.id);
const selectOptions=document.createElement('div');
selectOptions.className='select-options';
selectOptions.setAttribute('role','radiogroup');
const cancelSelect=button('',()=>selectDialog.close());
cancelSelect.className='select-cancel';
selectDialog.append(selectTitle,selectOptions,cancelSelect);
document.body.append(selectDialog);
let activeSelect=null;
const selectButtons=new Map();
function syncSelectButtons(){
    for(const [select,trigger] of selectButtons){
        trigger.textContent=select.selectedOptions[0]?.textContent||'';
        trigger.disabled=select.disabled;
    }
}
function openSelect(select,trigger){
    if(select.disabled)return;
    activeSelect=select;
    selectTitle.textContent=select.closest('label')?.firstChild.textContent.trim()||select.id;
    cancelSelect.textContent=tr('取消');
    selectOptions.replaceChildren();
    for(const option of select.options){
        const row=button(option.textContent,()=>{
            select.value=option.value;
            select.dispatchEvent(new Event('change',{bubbles:true}));
            syncSelectButtons();
            selectDialog.close();
        });
        row.setAttribute('role','radio');
        row.setAttribute('aria-checked',String(option.selected));
        row.disabled=option.disabled;
        selectOptions.append(row);
    }
    selectDialog.showModal();
    trigger.setAttribute('aria-expanded','true');
    (selectOptions.querySelector('[aria-checked=true]')||cancelSelect).focus();
}
for(const select of document.querySelectorAll('select')){
    const trigger=button('',()=>openSelect(select,trigger));
    trigger.type='button';
    trigger.className='select-trigger';
    trigger.setAttribute('aria-haspopup','dialog');
    trigger.setAttribute('aria-expanded','false');
    select.classList.add('themable-select');
    select.tabIndex=-1;
    select.after(trigger);
    selectButtons.set(select,trigger);
}
selectDialog.addEventListener('close',()=>{
    const trigger=selectButtons.get(activeSelect);
    trigger?.setAttribute('aria-expanded','false');
    trigger?.focus();
    activeSelect=null;
});
selectDialog.addEventListener('click',event=>{
    if(event.target===selectDialog){
        const rect=selectDialog.getBoundingClientRect();
        if(event.clientX<rect.left||event.clientX>rect.right||event.clientY<rect.top||event.clientY>rect.bottom)selectDialog.close();
    }
});
const renderState=render;
render=function(){renderState();renderAdvanced();syncSelectButtons();};
syncSelectButtons();

const netIds=['netPort','netRepair','netSleep','netPause','netLimit'];
let netDraft=false,netSession;
function preference(k,v){return update('preference',k,encode(v));}
for(const id of netIds)$(id).oninput=$(id).onchange=()=>netDraft=true;
$('saveOptions').onclick=async()=>{
    const port=Number($('netPort').value);
    if(!Number.isInteger(port)||port!==0&&(port<1024||port>65535))return $('error').textContent=tr('連接埠須介於 1024 至 65535');
    const opts=[port,+$('netRepair').checked,+$('netSleep').checked,$('netPause').value,$('netLimit').value].join(' ');
    await update('options',opts,encode(netSession));
    if(state.options===opts)netDraft=false;
};
function addAP(ap){
    if(!ap)return;
    const list=new Set($('profileAps').value.split('\n').filter(Boolean));
    list.add(ap);$('profileAps').value=[...list].join('\n');apsDirty=true;
}
$('addAp').onclick=()=>addAP(state.bssid);
$('emergency').onclick=()=>{if(confirm(tr('所有 ADB 將中斷，直到手動解除。')))update('hold','all');};
$('releaseHold').onclick=()=>update('hold','resume');
$('doHold').onclick=()=>{if(confirm(tr('暫停 TLS 和 TCP')))update('hold',$('holdMode').value);};
$('approve').onclick=()=>update('approve_usb');
$('recheck').onclick=()=>update();
$('filter').onchange=()=>render();
$('delay').onchange=()=>preference('resume_delay',$('delay').value);
for(const [id,key] of [['lockMtp','lock_mtp'],['heal','heal']])$(id).onchange=()=>preference(key,String(+$(id).checked));
$('getApps').onclick=async()=>{
    try{
        const entries=(await run('packages')).trim().split('\n').map(row=>{
            const [pkg,label]=row.split('\t');return new Option(label||pkg,pkg);
        });$('pkgNames').replaceChildren(...entries);
    }catch(e){$('error').textContent=e.message;}
};
function appRules(){return (state.app_rules||'').split('\n').filter(Boolean);}
function saveRule(pkg,row){
    const rows=appRules().filter(r=>r.split(' ')[0]!==pkg);
    if(row)rows.push(row);
    return preference('app_rules',rows.join('\n'));
}
$('ruleSave').onclick=()=>{
    const pkg=$('rulePkg').value.trim();
    if(!/^[A-Za-z][\w]*(\.[\w]+)+$/.test(pkg))return $('error').textContent=tr('套件名稱');
    saveRule(pkg,[pkg,...['USB','TLS','TCP'].map(c=>$('rule'+c).value)].join(' '));
};
$('exportPrefs').onclick=async()=>{
    try{
        const prefs=await run('export_options');
        $('portable').value=JSON.stringify({version:1,prefs,theme:themePicker.value,black:$('black').checked,accent:localStorage.getItem('smart.accent')});
        copy($('portable').value);
    }catch(e){$('error').textContent=e.message;}
};
$('importPrefs').onclick=async()=>{
    try{
        const d=JSON.parse($('portable').value);
        if(d.version!==1||typeof d.prefs!=='string'||d.prefs.length>49152)throw Error(tr('操作失敗'));
        if(!confirm(tr('匯入設定')))return;
        await run('import_options',encode(d.prefs));
        applyTheme(d.theme);localStorage.setItem('smart-adb.theme',themePicker.value);
        localStorage.setItem('smart.black',d.black?'1':'0');
        if(/^#[a-f0-9]{6}$/i.test(d.accent))localStorage.setItem('smart.accent',d.accent);
        else localStorage.removeItem('smart.accent');
        location.reload();
    }catch(e){$('error').textContent=e.message;}
};
$('black').checked=document.documentElement.dataset.black==='1';
$('black').onchange=()=>localStorage.setItem('smart.black',document.documentElement.dataset.black=String(+$('black').checked));
$('accent').oninput=()=>{
    localStorage.setItem('smart.accent',$('accent').value);
    document.documentElement.style.setProperty('--accent',$('accent').value);
};
$('homePage').onchange=()=>localStorage.setItem('smart.home',$('homePage').value);
try{
    $('homePage').value=localStorage.getItem('smart.home')||'status';
    $('accent').value=localStorage.getItem('smart.accent')||'#76dccb';
    if($('homePage').value!=='status')document.querySelector('[data-page="'+$('homePage').value+'"]')?.click();
}catch{}
function renderAdvanced(){
    const live=p=>Number(p)>0&&(state.ports||'').split(/\s+/).includes(p);
    const kinds={detached:'未連接',data:'USB 資料連線',power:'僅供電或尚未建立資料連線',OTG:'OTG',unknown:'未知'};
    const kind=tr(kinds[state.usb_kind]||'未知');
    $('channels').replaceChildren(...[['USB',state.usb==='1'],['TLS',live(state.tls)],['TCP',live(state.tcp)]].map(([name,on])=>{
        const el=document.createElement('div'),h=document.createElement('b');
        h.textContent=name;el.classList.toggle('live',on);el.append(h,tr(on?(name==='USB'?'已開啟':'監聽中'):'已關閉'));return el;
    }));
    $('latest').textContent=kind+' · '+tr(reasonText[state.reason]||'尚無觸發紀錄')+(state.latest?'\n'+state.latest:'');
    $('held').textContent=state.hold?tr('已暫停')+' · '+tr(({all:'關閉全部 ADB',boot:'下次開機',unlock:'下次解鎖',forever:'直到手動恢復',timed:'暫停時間'})[state.hold]):'';
    $('releaseHold').hidden=!state.hold;
    $('approve').hidden=state.ask_usb!=='1'||state.usb_kind!=='data';
    $('usbDetail').textContent=[kind,tr('外部供電')+' · '+(state.power||'—'),'MTP · '+tr((state.mtp||'').split(',').includes('mtp')?'已開啟':'已關閉'),tr('信任金鑰')+' · '+(state.trusted_key==='1'?'✓':'—')].join('\n');
    $('checks').textContent=['adbd · '+state.daemon,'mDNS · '+(state.mdns||'—'),'Wi-Fi · '+(Number(state.wifi_age)<40?'✓':'⚠')+' '+state.wifi_age+' s','TCP · '+(live(state.tcp)?'✓':'—'),'TLS · '+(live(state.tls)?'✓':'—'),tr('網路連線數')+' · '+(state.sockets||0),tr('重試次數')+' · '+(state.repair?.split(' ')[1]||0),tr('計時器')+' · '+(Number(state.timer_active)?state.timer_engine:'—')].join('\n');
    if($('filter').value)$('events').textContent=(state.events||'').split('\n').filter(l=>new RegExp($('filter').value).test(l)).join('\n')||tr('尚無事件');
    $('heal').checked=state.heal!=='0';$('lockMtp').checked=state.lock_mtp==='1';$('delay').value=state.resume_delay||'0';
    if(netSession!==state.wifi_session){netDraft=false;netSession=state.wifi_session;}
    if(!netDraft){
        const opts=(state.options||'0 1 1 inherit 0').split(' ');
        netIds.forEach((id,i)=>{if(i===1||i===2)$(id).checked=opts[i]==='1';else $(id).value=!i&&opts[i]==='0'?'':opts[i];});
    }
    $('saveOptions').disabled=$('wifiProfile').disabled;
    $('seenAps').replaceChildren(...(state.seen_aps||'').split('\n').filter(Boolean).map(ap=>button('+ '+ap,()=>addAP(ap))));
    $('ruleRows').replaceChildren(...appRules().map(row=>{
        const [pkg,...values]=row.split(' '),el=document.createElement('div');
        el.append(button(pkg+' · '+values.map(x=>({pause:'Ⅱ',keep:'✓',inherit:'–'})[x]).join(' / '),()=>{
            $('rulePkg').value=pkg;['USB','TLS','TCP'].forEach((c,i)=>$('rule'+c).value=values[i]);syncSelectButtons();
        }),button('×',()=>saveRule(pkg)));return el;
    }));
}
