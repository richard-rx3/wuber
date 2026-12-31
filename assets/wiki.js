'use strict'
const $=s=>document.querySelector(s), $$=s=>Array.from(document.querySelectorAll(s)),icon=id=>'<svg class="icon" aria-hidden="true"><use href="#'+id+'"/></svg>'
const names={'quick-setup':'Quick setup',commands:'Commands',faq:'FAQ','beta-testing':'Beta testing'}
const steps={
setup:[
 ['Back up your current addon','Exit WoW and pause automatic Wuber updates. Move the old <code>Wuber</code> folder outside AddOns. Back up <code>Wuber.lua</code> and <code>Wuber.lua.bak</code> if present.',String.raw`_forever_\WTF\Account\<account>\SavedVariables`],
 ['Install the test build','Extract <code>Wuber-RX3-4.3.0-test.zip</code> into <code>_forever_\\Interface\\AddOns\\</code>. Make sure the path contains only one Wuber folder.',String.raw`AddOns\Wuber\Wuber.toc`],
 ['Enable Wuber in WoW','Restart WoW Forever. At character selection, enable <strong>Wuber (RX3 Test)</strong>. Log in and verify region, realm type and faction in setup.'],
 ['Practice a pickup','Type <code>/wuber practice</code> and select <strong>Try sample pickup</strong>. Look for <strong>Practice complete</strong>. The sample ride sends no booking, whisper or invite. For a longer walkthrough, try the <button class="labText" id="practiceStep" aria-haspopup="dialog">wiki simulator</button>.','/wuber practice']
],
beta:[
 ['Prepare the group','The Warlock groups with both helpers and records the shard count. Choose <strong>Quiet</strong>. Turn off <strong>Invite riders who whisper me</strong> and <strong>Guild rides on the house</strong>, then open a <strong>1g</strong> listing. The rider starts solo in a different zone with 1g available for the fare check.'],
 ['Check without casting','Open <strong>Summon me</strong> and cancel after five seconds. Let a second review expire after 30 seconds. Open <strong>Summon me</strong> a third time and choose <strong>Practice instead</strong>. Stop if you see an order, buyer whisper, invite, cast or shard loss.'],
 ['Confirm one gift ride','All four say <strong>READY</strong>. Helper 1 calls <strong>GO</strong>. The rider opens a fresh review, checks the landing and fare, then confirms once. The Warlock checks for one order, invites the rider, verifies all four are grouped and chooses <strong>Gift ride</strong>. Allow five seconds for Undo. Wait for the rider to confirm they see <strong>Gift</strong> before calling <strong>CAST</strong>. Stop if the gift is missing. No fare trade.'],
 ['Cast once and record the result','Only the rider calls <strong>CAST</strong>. The Warlock checks the target and casts once. Both helpers click once. The rider checks the destination before accepting. Close the listing. Helper 2 records the landing, shard count and the rider’s confirmation of one Gift in Trips with zero fare due.']
]}
const commands=[
['/wuber','Toggle the main window.',['/ride']],
['/wuber setup','Reopen first-time setup.'],
['/wuber practice','Try a fictional pickup without sending a booking.'],
['/wuber drive','Open the Warlock’s driver controls.'],
['/wuber eats','Check Wuber Eats status. Use on or off to change it.',['/wuber eats on','/wuber eats off']],
['/wuber studio','Preview, save and share themes.'],
['/wuber status','Check the version, network and visible drivers.'],
['/wuber test','Run local diagnostic checks.'],
['/wuber bug','Open a local bug report. You choose what to share.']]
const faq=[
['Where can I get help or join the Discord?','<a href="https://discord.gg/tBtGrssFT2" target="_blank" rel="noopener noreferrer"><strong>Join the RX3 Labs Discord ↗</strong></a> for Wuber updates, beta sessions and support. To test, share your role, realm, faction and availability. For bugs, include your build, the step, what you expected and what happened. Hide player names and private chat.'],
['When does the Warlock get pinged?','<strong>Summon me</strong> opens a 30-second review. Check the driver, landing and fare. Cancel or let the review expire to send no request. <strong>Confirm pickup</strong> contacts the selected driver immediately.'],
['Does the wiki send a real request?','No. The wiki simulates a full trip in your browser. The in-game <code>/wuber practice</code> command uses a shorter fictional ride. Both let you learn without contacting a driver. A real listing in WoW is different. Only confirm it when you’re ready.'],
['How do I pay?','After landing, check the agreed fare and enter the gold yourself in WoW’s Trade window. The group beta uses a gift ride, so no fare changes hands.'],
['Is Wuber Eats still available?','Yes. Open <strong>Eats</strong> and choose <strong>Order food</strong> or <strong>Order water</strong> when a Mage is delivering. Use <code>/wuber eats</code> to check whether Eats is enabled.'],
['Can I keep both versions installed?','Use one at a time. Both versions use the same <code>Wuber</code> folder and saved data. To roll back, exit WoW, remove the test folder, restore the old folder and saved files, then restart.'],
['Why does my build say 4.3.0-dev?','The test package lists version 4.3.0 locally. It identifies itself as <code>4.3.0-dev</code> to other clients so they won’t mistake it for a public release.'],
['What if Wuber doesn’t appear?','Check for <code>AddOns\\Wuber\\Wuber.toc</code> in the active Forever installation. A nested <code>Wuber\\Wuber</code> folder prevents loading. Exit fully and restart, then check the AddOns list again.']]
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
const copyBtn=v=>'<button class="copy" title="Copy '+esc(v)+'" aria-label="Copy '+esc(v)+'" data-copy="'+esc(v)+'">'+icon('dup')+'</button>'
const key='wuber-rx3-wiki-430-v1'
let state={setup:[false,false,false,false],beta:[false,false,false,false]}
try{const stored=JSON.parse(localStorage.getItem(key));if(stored) for(const kind of ['setup','beta']) if(Array.isArray(stored[kind])&&stored[kind].length===4)state[kind]=stored[kind].map(Boolean)}catch{}
function progress(kind){
 const values=state[kind],n=values.filter(Boolean).length
 const meter=$('[data-progress="'+kind+'"]')
 meter.setAttribute('aria-live','polite')
 meter.innerHTML='<span>'+n+' of 4 complete</span><span class="track" aria-hidden="true">'+values.map((_,j)=>'<i class="'+(j<n?'done':'')+'"></i>').join('')+'</span>'
 values.forEach((checked,i)=>{let el=$('#'+kind+i);el.classList.toggle('complete',checked);el.querySelector('button').setAttribute('aria-pressed',String(checked))})
 const reset=$('[data-reset="'+kind+'"]');reset.disabled=!n;reset.style.opacity=n?'1':'.6';reset.style.cursor=n?'pointer':'default'
 try{localStorage.setItem(key,JSON.stringify(state))}catch{}
}
for(const kind of ['setup','beta']){
 const el=$(kind==='setup'?'#install':'#beta-steps')
 el.innerHTML=steps[kind].map(([title,desc,path],i)=>'<article class="step" id="'+kind+i+'"><button class="tick" aria-label="Step '+(i+1)+'. '+title+'" title="Mark step complete or incomplete"><span>'+(i+1)+'</span>'+icon('check')+'</button><div><h3>'+title+'</h3><p>'+desc+'</p>'+(path?'<div class="path"><code>'+esc(path)+'</code>'+copyBtn(path)+'</div>':'')+'</div></article>').join('')
 el.querySelectorAll('.tick').forEach((b,i)=>b.onclick=()=>{state[kind][i]=!state[kind][i];progress(kind)})
 $('[data-reset="'+kind+'"]').onclick=()=>{state[kind].fill(false);progress(kind)}
 progress(kind)
}
$('#command-list').innerHTML=commands.map(([cmd,desc,extra],i)=>'<div class="command" id="command'+i+'"><div><code>'+cmd+'</code>'+(extra?'<div class="extra">'+extra.map(v=>'<button data-copy="'+v+'" title="Copy '+v+'" aria-label="Copy '+v+'">'+v+'</button>').join('')+'</div>':'')+'</div><p>'+desc+'</p>'+copyBtn(cmd)+'</div>').join('')
$('#questions').innerHTML=faq.map(([title,answer],i)=>'<details class="question" id="question'+i+'" '+(i===0?'open':'')+'><summary>'+title+icon('down')+'</summary><p>'+answer+'</p></details>').join('')
const details=$$('.question')
function faqToggle(){$('#all').textContent=details.every(d=>d.open)?'Collapse all':'Expand all'}
details.forEach(el=>el.ontoggle=faqToggle)
$('#all').onclick=()=>{const set=!details.every(d=>d.open);details.forEach(el=>el.open=set);faqToggle()}
// This teaching exercise stays entirely within the page.
const lab=$('#rideLab'),view=$('#rideView')
const offers=[
 {place:'Kharanos',driver:'Ashveil',fare:1,detail:'Outside the city'},
 {place:'Ironforge',driver:'Ember',fare:2,detail:'Inside the city'}
]
let selected=null,phase='offers',clock=null,unlock=null,expiry=0,untimed=false
function clearLabTimers(){
 clearInterval(clock);clearTimeout(unlock);clock=null;unlock=null;expiry=0
}
function showLesson(step,title,markup,footer,sent=false){
 clearLabTimers()
 const parts=$$('.mile li')
 parts.forEach((node,i)=>{
  node.className=step===4?'finished':i<step?'past':i===step?'here':''
  if(i===step)node.setAttribute('aria-current','step')
  else node.removeAttribute('aria-current')
 })
 $('#rideHeading').textContent=title;view.innerHTML=markup
 $('#requests').textContent=sent?'1 request':'0 requests'
 lab.classList.toggle('sent',sent);$('#whyRequest').textContent=footer
 $('#rideHeading').focus({preventScroll:true});lab.scrollTop=0
}
function action(name,label,primary=true){return '<button type="button" data-action="'+name+'" class="action'+(primary?' hot':'')+'">'+label+'</button>'}
function buttons(...items){return '<div class="labActions">'+items.join('')+'</div>'}
function facts(rows){return '<div class="labFacts">'+rows.map(([term,val])=>'<div class="split"><span>'+term+'</span><b>'+val+'</b></div>').join('')+'</div>'}
function showOffers(feedback=''){
 phase='offers';selected=null
 const list=offers.map((o,i)=>'<div class="offer"><div><b>'+o.place+' · '+o.fare+'g</b><small>'+o.driver+' · '+o.detail+'</small></div><button class="action" type="button" data-action="offer'+i+'" aria-label="Summon me, '+o.place+', '+o.fare+' gold">Summon me</button></div>').join('')
 showLesson(0,'Choose a landing',
 (feedback?'<p class="lesson">'+feedback+'</p>':'')+
 '<p>You’re in Stormwind. Your group is waiting <strong>inside Ironforge</strong>. Which offer gets you closest?</p><div class="offerBox">'+list+'</div><p class="hint">Try the cheaper offer first. You can still cancel during review.</p><label class="hint"><input type="checkbox" id="untimed" '+(untimed?'checked':'')+'> Take your time in this simulation</label>',
 '“Summon me” opens a review. It won’t send a request yet.')
 $('#untimed').onchange=e=>untimed=e.target.checked
}
function review(index){
 selected=offers[index];phase='review'
 const o=selected
 showLesson(1,'Ready for pickup?',
 facts([['Driver',o.driver],['From','Stormwind'],['Landing',o.place],['Fare',o.fare+'g']])+
 '<p class="lesson">'+(o===offers[0]?'This lands outside Ironforge. Cancel to choose the city, or save 1g and walk from Kharanos.':'This lands inside Ironforge. Check the fare and driver before you confirm.')+'</p><div class="labTime" id="seconds"></div>'+
 buttons(action('cancel','Cancel',false),action('confirm','Confirm pickup'))+
 '<p class="hint">In WoW, confirmation contacts the driver. They may spend a Soul Shard right away.</p>',
 'Check the landing, driver and fare. Cancelling now leaves the inbox empty.')
 const confirm=view.querySelector('[data-action="confirm"]')
 confirm.disabled=true;unlock=setTimeout(()=>{confirm.disabled=false},650)
 if(untimed){$('#seconds').textContent='Untimed preview · In-game reviews expire in 30 seconds.';return}
 expiry=Date.now()+30000
 function tick(){
  const left=Math.ceil((expiry-Date.now())/1000)
  if(left<=0){showOffers('The review expired. No request went out. Pick an offer to review it again.');return}
  $('#seconds').textContent=left+'s left to review'
 }
 tick();clock=setInterval(tick,200)
}
function invitation(){
 if(phase!=='review'||!selected||view.querySelector('[data-action="confirm"]').disabled)return
 if(expiry&&Date.now()>=expiry){showOffers('The review expired. No request went out.');return}
 phase='invite'
 showLesson(2,'Request sent',
 '<p class="lesson">This is the click that pings the Warlock. <strong>'+selected.driver+'</strong> received one simulated request.</p>'+
 '<p>In this scenario, you have a group invite. Check who sent it before joining.</p>'+
 facts([['Invited by',selected.driver],['Agreed landing',selected.place],['Agreed fare',selected.fare+'g']])+
 buttons(action('invite','Accept invite')),
 'You already confirmed. The Warlock may have spent a shard.',true)
}
function summon(){
 phase='summon'
 showLesson(2,'Check the summon',
 '<p>You joined the group. Compare the summoner and destination with your booking.</p>'+
 facts([['Summoner',selected.driver],['Destination',selected.place]])+
 '<p class="hint">If something looks wrong in WoW, decline and check with the driver before continuing.</p>'+
 buttons(action('decline','Decline',false),action('land','Accept summon')),
 'Accepting the summon does not pay the driver.',true)
}
function trade(){
 phase='trade'
 showLesson(3,'Enter the fare',
 '<p>You landed in <strong>'+selected.place+'</strong>. Check the recipient and type the agreed gold amount yourself.</p>'+
 facts([['Trade with',selected.driver],['Fare due',selected.fare+'g']])+
 '<form id="mockTrade"><label for="amount">Gold to offer</label><input type="text" inputmode="numeric" autocomplete="off" id="amount" maxlength="6" placeholder="0" aria-describedby="amountError"><p id="amountError" role="alert"></p><div class="labActions"><button class="action hot" type="submit">Check practice trade</button></div></form>'+
 '<p class="hint">In WoW, both players must accept the trade.</p>',
 'The addon never enters the gold for you. No real trade takes place here.',true)
 $('#mockTrade').onsubmit=e=>{
  e.preventDefault()
  const raw=$('#amount').value.trim()
  if(!/^\d+$/.test(raw)||Number(raw)!==selected.fare){
   $('#amountError').textContent='The agreed fare is '+selected.fare+'g. Enter '+selected.fare+' in the gold field before you trade.'
   $('#amount').focus();$('#amount').select();return
  }
  phase='done'
  showLesson(4,'Practice complete',
   '<p class="lesson">You checked the driver, accepted the summon and entered the correct fare.</p>'+
   facts([['Landing',selected.place],['Sample fare',selected.fare+'g'],['Real gold spent','0g']])+
   '<p>'+(selected===offers[0]?'You saved 1g and still need to walk into Ironforge.':'You landed in the city with your group.')+'</p><p class="hint">The in-game <code>/wuber practice</code> command runs a shorter sample. This wiki walks through the full sequence.</p>'+
   buttons(action('again','Try again',false),action('finish','Done')),
   'Reviewing was free. Only Confirm pickup sent the simulated request.',true)
 }
}
function openLab(){untimed=false;lab.showModal();showOffers()}
$('#practiceStep').onclick=openLab;$('#practice').onclick=openLab;$('#practiceFAQ').onclick=openLab
$('#closeLab').onclick=()=>lab.close()
lab.addEventListener('close',()=>{clearLabTimers();phase='closed';selected=null;view.replaceChildren()})
$('#restartLab').onclick=()=>showOffers()
view.addEventListener('click',e=>{
 const a=e.target.closest('[data-action]')?.dataset.action
 if(!a)return
 if(a==='finish'){lab.close();return}
 if(a==='again'){showOffers();return}
 if(phase==='offers'&&(a==='offer0'||a==='offer1')){review(a==='offer0'?0:1);return}
 if(phase==='review'){
  if(a==='cancel')showOffers('Cancelled before confirmation. No request, invite or shard spent. Choose another offer.')
  else if(a==='confirm')invitation()
  return
 }
 if(phase==='invite'&&a==='invite'){summon();return}
 if(phase==='summon'&&a==='land'){trade();return}
 if(phase==='summon'&&a==='decline'){
  phase='declined'
  showLesson(2,'Summon declined','<p>You stayed in Stormwind. Your earlier request already reached the Warlock. In game, contact them before asking for another summon.</p>'+buttons(action('again','Try again',false),action('finish','Done')),'Declining a summon can’t recover a spent Soul Shard.',true)
 }
})
let toastTimer
function notify(text){$('#toast').textContent=text;clearTimeout(toastTimer);toastTimer=setTimeout(()=>$('#toast').textContent='',2100)}
async function copyText(text,message){
 let copied=false
 try{await navigator.clipboard.writeText(text);copied=true}catch{
 const tmp=document.createElement('textarea');tmp.value=text;tmp.style.cssText='position:fixed;left:-2000px;top:0;opacity:0';document.body.append(tmp)
 const before=document.activeElement;tmp.focus();tmp.select();try{copied=document.execCommand('copy')}catch{}tmp.remove();before?.focus({preventScroll:true})}
 if(copied)notify(message)
 else{$('#selection').value=text;$('#manual').showModal();$('#selection').select()}
 return copied
}
$('#dismiss').onclick=()=>$('#manual').close()
document.addEventListener('click',e=>{
 const b=e.target.closest('[data-copy]');if(b)copyText(b.dataset.copy,b.dataset.copy.startsWith('/')?'Copied '+b.dataset.copy:b.dataset.copy.startsWith('https:')?'Discord invite copied':'Path copied')
})
$('#report').onsubmit=async e=>{
 e.preventDefault()
 const data=Object.fromEntries(new FormData(e.target))
 if(!data.expected.trim()||!data.actual.trim()){$('#reportStatus').textContent='Enter both expected and actual results.';return}
 const lines=['Wuber RX3 4.3.0 beta • WoW Forever 1.60.1','US Normal (PvE) • '+data.role+' • '+data.result,'Step — '+data.step,'Expected — '+data.expected.trim(),'Actual — '+data.actual.trim()]
 const ok=await copyText(lines.join('\n'),'Report copied')
 $('#reportStatus').textContent=ok?'Copied locally. Review before sharing in Discord.':'Copy the report manually. Nothing has been sent.'
}
const idx=[],query=$('#query')
for(const section in names){
 $('#'+section).querySelectorAll('.step,.command,.question,[data-keywords],.report').forEach(el=>{
 const title=el.querySelector('h3,summary,code')?.textContent||'Group requirements'
 const summary=[...el.querySelectorAll('p, .path code, .extra button, .notice')].map(t=>t.textContent.trim()).join(' ')
 idx.push({section,el,title,summary,words:[names[section],title,summary,el.dataset.keywords||''].join(' ').toLowerCase()})
 })
}
let active='quick-setup'
function select(target){
 active=Object.hasOwn(names,target)?target:'quick-setup'
 query.value='';$('#clear').hidden=true;$('#shortcut').hidden=false;$('#results').hidden=true
 $$('.layout').forEach(e=>e.hidden=e.id!==active)
 $$('.navbtn').forEach(b=>b.setAttribute('aria-current',String(b.dataset.for===active)))
}
function navigate(target,el){
 const wasDown=$('main').getBoundingClientRect().top<70
 select(target)
 if(location.hash!=='#'+active)try{history.pushState(null,'','#'+active)}catch{location.hash=active}
 if(el){
 if(el.matches('details'))el.open=true
 el.tabIndex=-1;el.focus({preventScroll:true});el.scrollIntoView({block:'center'})
 el.classList.remove('highlight');void el.offsetWidth;el.classList.add('highlight')
 }else if(wasDown||window.innerWidth<601)$('main').scrollIntoView({block:'start'})
}
document.addEventListener('click',e=>{
 const a=e.target.closest('a[href^="#"]')
 if(!a||e.metaKey||e.ctrlKey)return
 e.preventDefault();navigate(a.hash.slice(1))
 if(a.classList.contains('brand'))window.scrollTo(0,0)
})
window.addEventListener('hashchange',()=>select(location.hash.slice(1)))
select(location.hash.slice(1))
function resetSearch(){select(active);query.focus()}
$('#clear').onclick=resetSearch;$('#back').onclick=resetSearch
query.oninput=()=>{
 const value=query.value.trim().toLowerCase(),words=value.split(/\s+/)
 if(!value){select(active);return}
 $('#clear').hidden=false;$('#shortcut').hidden=true;$('#results').hidden=false
 $$('.layout').forEach(p=>p.hidden=true);$$('.navbtn').forEach(a=>a.setAttribute('aria-current','false'))
 const list=$('#matches');list.replaceChildren()
 const matches=idx.filter(item=>words.every(w=>item.words.includes(w))).sort((a,b)=>Number(b.title.toLowerCase().includes(value))-Number(a.title.toLowerCase().includes(value)))
 $('#found').textContent=matches.length?matches.length+' matching '+(matches.length===1?'entry':'entries'):'No match. Try “pickup”, “food”, “gift” or “/wuber”.'
 matches.forEach(item=>{
 const b=document.createElement('button');b.className='hit';b.innerHTML='<small>'+names[item.section]+'</small><b>'+esc(item.title)+'</b><span>'+esc(item.summary.slice(0,144))+(item.summary.length>144?'…':'')+'</span>'
 b.onclick=()=>navigate(item.section,item.el);list.appendChild(b)
 })
}
$('#report').oninput=()=>$('#reportStatus').textContent='This form doesn’t send or save your report.'
document.addEventListener('keydown',e=>{
 if(lab.open)return
 if(e.key==='Escape'&&query.value&&!$('#manual').open){resetSearch();return}
 if(e.key==='Enter'&&e.target===query&&!$('#results').hidden){e.preventDefault();$('.hit')?.click();return}
 if(e.key==='/'&&!e.ctrlKey&&!e.altKey&&!e.metaKey&&!e.target.closest('textarea,select,input,dialog')){e.preventDefault();query.focus();query.select()}
})
let previous=[]
window.addEventListener('beforeprint',()=>{previous=details.map(d=>d.open);details.forEach(d=>d.open=true)})
window.addEventListener('afterprint',()=>details.forEach((d,i)=>d.open=previous[i]))
$('#print').onclick=()=>window.print()
