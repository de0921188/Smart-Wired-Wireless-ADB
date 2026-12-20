"""Exercise actual WebUI scripts with a stateful mock KSU bridge in Chrome."""
from pathlib import Path
import argparse,subprocess,tempfile,uuid,re,sys,json
def main():
 parser=argparse.ArgumentParser()
 parser.add_argument('--chrome',default=r'C:\Program Files\Google\Chrome\Application\chrome.exe')
 args=parser.parse_args()
 root=Path(__file__).resolve().parents[1]
 try:
  folder=Path('T:/GPT-Temp')/('smart-adb-ui-test-'+uuid.uuid4().hex)
  folder.mkdir(parents=True)
 except OSError:
  folder=root/'work'/('ui-test-'+uuid.uuid4().hex);folder.mkdir(parents=True)
 html=(root/'module/webroot/index.html').read_text(encoding='utf-8')
 fixture="""<script>
const fixture={locale:'zh-Hant',runtime:'1',usb_mode:'trusted',usb_pause_mode:'game',wireless_pause_mode:'landscape',usb_context_paused:'0',context_paused:'0',ports:'5555',tcp:'5555',tcp_configured:'5555',wifi:'1',usb:'1',tls:'44444',ip:'192.0.2.1',heartbeat:String(Date.now()/1000),remaining:'0',timer_active:'0',game_list:'com.example.game'};
const calls=[];let failNext=false;
const enc=s=>btoa(String.fromCharCode(...new TextEncoder().encode(s)));
window.confirm=()=>true;
window.ksu={exec(command,options,callback){
 calls.push(command);
 const tokens=[...command.matchAll(/'([^']*)'/g)].map(m=>m[1]), action=tokens[0];
 const snapshot=enc(Object.entries(fixture).flat().join('\\0')+'\\0');
 const fail=action==='config'&&failNext;if(fail)failNext=false;
 setTimeout(()=>{
  if(fail){window[callback](1,'','intentional test failure');return;}
  if(action==='config')fixture[tokens[1]]=tokens[2];
  if(action==='set_game_list')fixture.game_list=new TextDecoder().decode(Uint8Array.from(atob(tokens[1]),c=>c.charCodeAt(0)));
  window[callback](0,action==='snapshot_ui'?snapshot:'','');
 },action==='config'?120:30);
}};
</script>"""
 html=html.replace('<script src="language.js"></script>',fixture+'<script>'+(root/'module/webroot/language.js').read_text(encoding='utf-8')+'</script>')
 html=html.replace('<script src="app.js"></script>','<script>'+(root/'module/webroot/app.js').read_text(encoding='utf-8')+'</script>')
 tests="""<script>
(async()=>{
 const passed=[];const sleep=t=>new Promise(r=>setTimeout(r,t));
 const check=(name,value)=>{if(!value)throw Error(name);passed.push(name);};
 const page=name=>document.querySelector('[data-page="'+name+'"]').click();
 const setMode=async(id,value)=>{$(id).value=value;await $(id).onchange();};
 try{
 await sleep(150);
 check('wireless selector belongs to wireless',$('wirelessPauseMode').closest('main').id==='wireless');
 check('USB selector belongs to wired',$('usbPauseMode').closest('main').id==='wired');
 check('wireless page has no USB mode selector',!$('wireless').querySelector('#usbPauseMode'));
 check('wired page has no wireless mode selector',!$('wired').querySelector('#wirelessPauseMode'));
 page('wireless');await setMode('wirelessPauseMode','off');
 check('wireless off persisted',fixture.wireless_pause_mode==='off');
 check('wireless off preserves USB game',fixture.usb_pause_mode==='game');
 fixture.wireless_pause_mode='landscape';await update();
 page('wired');await setMode('usbPauseMode','off');
 check('USB off persisted',fixture.usb_pause_mode==='off');
 check('USB off preserves wireless landscape',fixture.wireless_pause_mode==='landscape');
 $('wirelessPauseMode').value='game';const first=$('wirelessPauseMode').onchange();
 $('usbPauseMode').value='landscape';const second=$('usbPauseMode').onchange();
 await Promise.all([first,second]);
 check('rapid independent choices both persist',fixture.wireless_pause_mode==='game'&&fixture.usb_pause_mode==='landscape');
 const saving=update('config','automatic','0');
 $('wirelessPauseMode').value='off';const waiting=$('wirelessPauseMode').onchange();
 await Promise.all([saving,waiting]);
 check('pause save waits for unrelated action',fixture.wireless_pause_mode==='off'&&fixture.automatic==='0');
 const fast=[];
 for(const value of ['game','landscape','off']){$('usbPauseMode').value=value;fast.push($('usbPauseMode').onchange());}
 await Promise.all(fast);
 check('last rapid USB selection wins',fixture.usb_pause_mode==='off');
 check('rapid USB selection preserves wireless',fixture.wireless_pause_mode==='off');
 for(const value of ['off','game','landscape']){
  await setMode('usbPauseMode',value);
  check('USB accepts '+value,fixture.usb_pause_mode===value);
  await setMode('wirelessPauseMode',value);
  check('wireless accepts '+value,fixture.wireless_pause_mode===value);
 }
 page('wireless');$('wirelessPauseMode').focus();$('wirelessPauseMode').value='off';await refresh();
 check('polling preserves focused selection',$('wirelessPauseMode').value==='off');
 await $('wirelessPauseMode').onchange();
 check('focused selection saves',fixture.wireless_pause_mode==='off');
 failNext=true;await setMode('wirelessPauseMode','game');
 check('failed save rolls back field',$('wirelessPauseMode').value==='off'&&fixture.wireless_pause_mode==='off');
 check('failed save displays error',$('error').textContent.includes('intentional test failure'));
 $('wirelessGameList').value='com.example.saved';await $('saveWirelessGameList').onclick();
 check('wireless game editor saves common list',fixture.game_list==='com.example.saved');
 check('wired game editor refreshes common list',$('gameList').value==='com.example.saved');
 page('wired');$('gameList').focus();$('gameList').value='com.example.draft';await refresh();
 check('editing game list remains intact',$('gameList').value==='com.example.draft');
 fixture.tcp='0';fixture.ports='';await refresh();
 check('configured TCP remains enabled while paused',$('fixedPort').checked&&$('settingsTcp').checked);
 fixture.usb_context_paused='1';fixture.context_paused='0';await refresh();
 check('USB-only pause banner',$('pauseStatus').textContent.includes('USB')&&!$('pauseStatus').textContent.includes('TLS'));
 fixture.usb_context_paused='0';fixture.context_paused='1';fixture.tls_paused='1';await refresh();
 check('wireless-only pause banner',$('pauseStatus').textContent.includes('TLS')&&!$('pauseStatus').textContent.includes('USB'));
 fixture.tcp_configured='6789';fixture.last_tcp_port='6789';await refresh();
 check('custom TCP port survives refresh',$('port').value==='6789');
 $('gameList').value='com.example.pending';$('gameList').oninput();$('gameList').blur();await refresh();
 check('unfocused draft survives refresh',$('wirelessGameList').value==='com.example.pending');
 fixture.context_paused='1';fixture.tls_paused='0';fixture.tcp_paused='0';await refresh();
 check('context alone does not claim paused channels',$('pauseStatus').textContent==='');
 fixture.usb_conflict='USB_CONTROLLER_CONFLICT';await refresh();
 check('controller conflict is visible',$('usbConflict').textContent.includes('USB_Auto'));
 fixture.locale='en';await refresh();
 check('English separate labels',document.body.textContent.includes('Wireless pause mode')&&document.body.textContent.includes('USB pause mode'));
 fixture.locale='zh-CN';await refresh();
 check('Simplified separate labels',document.body.textContent.includes('无线暂停模式')&&document.body.textContent.includes('USB 暂停模式'));
 page('settings');
 const colors=new Set();
 for(const option of $('theme').options){
  $('theme').value=option.value;
  $('theme').onchange();
  const accent=getComputedStyle($('openDiagnostics')).backgroundColor;
  colors.add(accent);
  check('stored and rendered theme '+option.value,localStorage.getItem('smart-adb.theme')===option.value&&document.documentElement.dataset.theme===option.value);
 }
 check('five distinct primary colors',colors.size===5);
 for(const name of ['status','wireless','wired','settings']){
  page(name);
  check('mobile width fits '+name,document.documentElement.scrollWidth<=innerWidth);
 }
 page('settings');
 const themeTrigger=selectButtons.get($('theme'));
 themeTrigger.click();
 check('theme popup opens',selectDialog.open);
 selectOptions.children[1].click();await new Promise(resolve=>setTimeout(resolve,50));
 check('theme popup changes color',document.documentElement.dataset.theme==='blue'&&!selectDialog.open);
 const trigger=selectButtons.get($('wirelessPauseMode'));
 page('wireless');trigger.click();
 check('wireless uses themed popup',selectDialog.open&&selectOptions.children.length===3);
 selectOptions.children[0].click();await pauseSaveQueue;
 check('popup saves independent mode',fixture.wireless_pause_mode==='off');
 trigger.click();cancelSelect.click();
 check('cancel closes themed popup',!selectDialog.open);
 fixture.hold='all';fixture.usb_kind='power';fixture.options='5656 1 0 off 30';fixture.wifi_session='test';fixture.app_rules='com.example.game keep pause keep';
 await refresh();
 check('hold offers resume',!$('releaseHold').hidden);
 check('USB confirmation blocked on power', $('approve').hidden);
 check('network specific controls', $('netPort').value==='5656'&&!$('netSleep').checked&&$('netLimit').value==='30');
 check('per-app channel rule', $('ruleRows').children.length===1);
 check('live channel status', $('channels').children.length===3);
 $('black').click();check('AMOLED theme',document.documentElement.dataset.black==='1');
 $('netPort').value='6666';$('netPort').oninput();await refresh();
 check('network draft retained',$('netPort').value==='6666');
 fixture.wifi_session='changed';await refresh();
 check('draft cannot move to different network',$('netPort').value==='5656');
 document.body.dataset.result=JSON.stringify({ok:true,checks:passed});
 }catch(e){document.body.dataset.result=JSON.stringify({ok:false,error:e.message,checks:passed});}
})();
</script>"""
 html=html.replace('</html>',tests+'</html>')
 pagefile=folder/'test.html';pagefile.write_bytes(html.encode('utf-8'))
 command=[args.chrome,'--headless=new','--window-size=360,800','--disable-gpu','--disable-extensions','--no-first-run','--disable-background-networking','--user-data-dir='+str(folder/'profile'),'--virtual-time-budget=15000','--dump-dom',pagefile.as_uri()]
 result=subprocess.run(command,capture_output=True,timeout=50,creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
 document=result.stdout.decode('utf-8',errors='replace')
 (folder/'result.html').write_bytes(document.encode('utf-8'))
 match=re.search(r'data-result="([^"]*)"',document)
 if not match:raise RuntimeError('No WebUI test result')
 import html as html_module
 data=json.loads(html_module.unescape(match.group(1)))
 output=root/'test-results';output.mkdir(exist_ok=True)
 (output/'webui-development.json').write_bytes(json.dumps(data,ensure_ascii=False,indent=2).encode('utf-8'))
 print(json.dumps(data,ensure_ascii=False))
 return 0 if data['ok'] else 1
if __name__=='__main__':sys.exit(main())
