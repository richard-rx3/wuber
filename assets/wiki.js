'use strict'
const $=s=>document.querySelector(s), $$=s=>Array.from(document.querySelectorAll(s)),icon=id=>'<svg class="icon" aria-hidden="true"><use href="#'+id+'"/></svg>'
const names={'quick-setup':'Quick setup',videos:'Video guides',commands:'Commands',faq:'FAQ','beta-testing':'Test plan'}
const steps={
setup:[
 ['Back up the old folder','Exit WoW completely and pause automatic Wuber updates. Move the entire old <code>Wuber</code> folder outside <code>AddOns</code>. Keep your saved variables and a backup for rollback.'],
 ['Install the private build','Use the Live Screens LS3 ZIP from your test host. Extract its single <code>Wuber</code> folder into the active Forever installation. Check that the file below is one folder deep. The GitHub base branch predates these screens.','_forever_\\Interface\\AddOns\\Wuber\\Wuber.toc'],
 ['Check the gold button','Restart WoW. At character selection, enable <strong>Wuber RX3 Live Screens LS3 (Private Test)</strong>. Log in and run the command below outside combat. Look for <strong>Where to?</strong> and <strong>Find a live driver</strong> above the Practice row.','/wuber home'],
 ['Choose a role','<a href="#quick-setup/rider">Riders</a> pick Ratchet and tap <strong>Find a live driver</strong>. <a href="#quick-setup/driver">Warlocks</a> open <strong>Drive → Drive live</strong>. Wait for your test partner before you join the shared channel. For a solo run, tap <strong>Quick ride</strong>. <button id="practiceStep" class="labText" aria-haspopup="dialog">Try the lesson here</button>']
],
beta:[
 ['Agree on a pickup','Use Ratchet for this example. Both players check for <strong>Live Screens LS3</strong> on Ride. Agree on names and a time. Anyone in the shared channel can see its members. Joining alone starts no search.'],
 ['Driver · Check in','Open Drive live and tap <strong>Join</strong>. Set two riders ahead and three minutes per summon. Check your Soul Shards and combat state. Verify the spot, Ritual and both helpers before confirming readiness. Tap <strong>Go online</strong>. Keep the driver inbox open.','/wuber duty Ratchet'],
 ['Rider · Find the driver','Open Live drivers and tap <strong>Join</strong>. Once joined, tap <strong>Find drivers</strong>. This shares your character and destination with the test channel. Check for your partner within ten seconds and an estimate of about nine minutes, including your own summon.','/wuber network Ratchet'],
 ['Both · Compare chat windows','Choose <strong>Request</strong> once to attempt one real whisper, or switch to <strong>Draft</strong> and press Enter in WoW chat. Check both windows. The driver taps <strong>Accept</strong>, tests Escape, taps Accept again and sends the unchanged draft with Enter. Look for <strong>Replied</strong>.'],
 ['Driver · Change the wait','Choose <strong>Edit wait</strong>, lower riders ahead to one and tap <strong>Save wait</strong>. Check that the inbox stays open. The rider can tap <strong>Back to drivers</strong> and search again after the 12-second cooldown. Expect about six minutes.'],
 ['Both · Finish the test','The rider taps <strong>Stop</strong>. On Ride, use <strong>Your request → Done</strong> to clear the receipt. The driver taps <strong>Stop live</strong> and checks the shift totals. Both players can leave the channel with the command below.','/leave WuberRX3PvE']
]}
const commands=[
['/wuber home','Open Ride directly, including from the solo lesson. Check for Live Screens LS3.',['/wuber ride']],
['/wuber network Ratchet','Open live driver search. Join and Find drivers are separate steps.'],
['/wuber duty Ratchet','Open the Warlock readiness and queue controls. Confirm before going online.'],
['/leave WuberRX3PvE','Leave the shared test channel using WoW chat. Closing Wuber alone keeps your membership.'],
['/wuber','Toggle the phone. A pending shift summary can appear when you reopen it.',['/ride']],
['/wuber drivers Ratchet','See simulated drivers and practice a decline or timeout.',['/wuber discover SM']],
['/wuber practice','Open the six-step solo lesson. All players and fares are simulated.',['/wuber pickup']],
['/wuber flight','Watch or scrub through the Ironforge practice flight.'],
['/wuber drive','Review Warlock shards and Mage supplies. Choose Drive live to check in.',['/wuber driver']],
['/wuber private SM','Open the separate private whisper test for Scarlet Monastery. Only enable with a willing partner.'],
['/wuber live SM','Preview matching English Services offers. Listening is opt-in. Keep private testing with your own group.'],
['/wuber quiet','Adjust notices, DND, repeat filtering and ignored players. Opening Quiet tools ends live activity.'],
['/wuber find DM','Resolve an ambiguous destination or browse places.'],
['/wuber map Ratchet','Preview a personal map pin when available.'],
['/wuber eats','Practice a Mage order or check food and water in your bags.'],
['/wuber trips','Enter a personal trip note or amount manually.',['/wuber history']],
['/wuber studio','Change size, motion, colors and the minimap launcher.',['/wuber theme','/wuber settings']],
['/wuber privacy','Copy a journal export or review older saved data.'],
['/wuber help','Open the in-game guide.',['/wuber setup','/wuber welcome']],
['/wuber reset','Center the window and open Ride.'],
['/wuber close','Close the phone and end live activity. An enabled repeat filter stays on.']]
const faq=[
['Why do I still see “Summon me”?','The solo lesson still uses that button. Run <code>/wuber home</code> out of combat and look for <strong>Live Screens LS3</strong>. If that label is missing, check that you installed the private ZIP in the active Forever folder. A version number of 4.6.0 alone cannot identify this update. <a href="#quick-setup">Check the installation</a>.'],
['Where do I get the private build?','Ask your test host for the Live Screens LS3 build. This public guide contains videos and simulations. The public 4.6.0 base source predates the new screens. Live delivery and Blizzard approval remain unconfirmed.'],
['When does Wuber send a message?','Opening the phone sends nothing. <strong>Join</strong> makes your channel membership visible. <strong>Find drivers</strong> shares your name and destination with members. Ready drivers return queue and pace directly. <strong>Request</strong> attempts one real whisper. <strong>Draft</strong> opens it in WoW chat for you to send or discard.'],
['What does the tick on Your request mean?','Wuber saw your next outgoing whisper match the driver and request text. Delivery, a reply and a booking are still unconfirmed. Read chat before trying again. <strong>Done</strong> clears your local receipt. It cannot recall a message.'],
['Why is Go online unavailable?','Join the channel, check the summon point and make sure your Warlock is alive, out of combat and has a Soul Shard. Confirm your Ritual, location and two willing helpers yourself. The add-on cannot check the helpers for you.'],
['Nobody answered. What should I check?','Use the same version, faction, realm and exact destination. Check <strong>Test channel joined</strong> on both phones. If Join failed, try <code>/join WuberRX3PvE</code> in WoW chat. The driver must stay Available with DND off. WoW may restrict channel traffic. Avoid repeated requests.'],
['How long is a wait estimate valid?','The wait includes your own summon. Two ahead at three minutes each means about nine minutes. Drivers have ten seconds to respond. Search again after 12 seconds for a fresh estimate. Results expire 45 seconds after the search.'],
['Why does the button say Wait?','Request and Draft start a five-second pause across drivers and a 30-second pause for the same driver. Check your chat before retrying. Wuber never retries automatically.'],
['What does Accept do in the driver inbox?','<strong>Accept</strong> opens an editable reply. Enter sends it and Escape discards it. <strong>Replied</strong> needs an exact match on the next outgoing whisper. If you edited the draft, check chat. Invite and summon the rider manually after agreeing.'],
['How do I update or pause my queue?','Choose <strong>Edit wait</strong>. Set 0–9 riders ahead and 1–10 minutes per summon, then save. Busy, Away and DND clear the inbox and pause replies while the clock runs. To resume, select Available with DND off.'],
['Why did my shift end?','A shift lasts up to 15 minutes. Combat, leaving the area, losing readiness, closing the phone or switching tabs can end it sooner. Reopen Wuber or return to Drive to see why. Expired or cleared requests count as unanswered unless replied to or dismissed. Check in again keeps your place and wait and asks for a fresh confirmation.'],
['Do I need a party, a code or Discord?','Discovery works without a pre-existing party, booking code or Discord account. Arrange the actual group, Ritual and helpers in WoW. You can also <a href="https://discord.gg/tBtGrssFT2" target="_blank" rel="noopener noreferrer">ask RX3 Labs for help</a>.'],
['Does the wiki contact other players?','The phone guide and practice ride use fictional players. Only checklist progress is saved in this browser. The report form copies text locally. Review it before sharing.'],
['How do I leave the test channel?','Stop discovery or your shift, then type <code>/leave WuberRX3PvE</code>. Membership is separate from the phone. Ignore affects Wuber for the session. Normal WoW chat and the game’s ignore list stay unchanged.'],
['How do fares and Wuber Eats work?','The solo lesson uses sample fares. Arrange any real trade yourself in WoW. Tap <strong>Eats</strong> or type <code>/wuber eats</code>. Choose Miarosalind, tap <strong>Order</strong> and add food or water. Each stack costs 15 simulated silver. Done clears the example. Nothing is sent, spent or shared. <strong>Bag checklist</strong> shows your own items. <a href="#quick-setup/eats/1">Try the phone</a> or <a href="#videos/eats">watch the video</a>.'],
['How do I see the tab animations?','In the gear menu, choose <strong>Classic</strong> and turn <strong>Motion on</strong>. Tap Ride, Trips, Drive or Eats. Look for the Warlock hood, travel scroll, Soul Shard and swinging sign. Other themes use still icons. If you still see the old tabs, check for Live Screens LS3 above them and restart WoW after replacing the folder.'],
['Can I roll back or keep both builds?','Use a single <code>AddOns\\Wuber\\Wuber.toc</code> in the active client. To roll back, exit WoW, move the current folder out of AddOns and restore the previous one from your backup. Preserve your saved variables.']]
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
const copyBtn=v=>'<button class="copy" title="Copy '+esc(v)+'" aria-label="Copy '+esc(v)+'" data-copy="'+esc(v)+'">'+icon('dup')+'</button>'
const key='wuber-rx3-wiki-460-v1'
const state={setup:steps.setup.map(()=>false),beta:steps.beta.map(()=>false)}
try{const stored=JSON.parse(localStorage.getItem(key));if(stored) for(const kind of ['setup','beta']) if(Array.isArray(stored[kind])&&stored[kind].length===steps[kind].length)state[kind]=stored[kind].map(Boolean)}catch{}
function progress(kind){
 const values=state[kind],n=values.filter(Boolean).length
 const meter=$('[data-progress="'+kind+'"]')
 meter.setAttribute('aria-live','polite')
 meter.innerHTML='<span>'+n+' of '+values.length+' complete</span><span class="track" aria-hidden="true">'+values.map((_,j)=>'<i class="'+(j<n?'done':'')+'"></i>').join('')+'</span>'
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
 '<p class="hint">This exercise stays in your browser. Live requests use the separate Find a live driver screen.</p>',
 'Check the landing, driver and fare. Cancelling now leaves the inbox empty.')
 const confirm=view.querySelector('[data-action="confirm"]')
 confirm.disabled=true;unlock=setTimeout(()=>{confirm.disabled=false},650)
 if(untimed){$('#seconds').textContent='Untimed practice · You can also turn off the timer in the solo lesson.';return}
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
 showLesson(2,'Practice request',
 '<p class="lesson">This is a simulation. <strong>'+selected.driver+'</strong> received one simulated request.</p>'+
 '<p>In this scenario, you have a group invite. Check who sent it before joining.</p>'+
 facts([['Invited by',selected.driver],['Agreed landing',selected.place],['Agreed fare',selected.fare+'g']])+
 buttons(action('invite','Accept invite')),
 'This sample costs no Soul Shards. In a live test, the driver sends the invitation manually.',true)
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
   '<p>'+(selected===offers[0]?'You saved 1g and still need to walk into Ironforge.':'You landed in the city with your group.')+'</p><p class="hint">Use <code>/wuber practice</code> to try the in-game lesson with its own simulated flight.</p>'+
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
  showLesson(2,'Summon declined','<p>You stayed in Stormwind. Your sample request is still in the practice inbox. Check with a real driver before asking again.</p>'+buttons(action('again','Try again',false),action('finish','Done')),'Declining a summon can’t recover a spent Soul Shard.',true)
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
 const lines=['Wuber RX3 4.6.0 Live Screens LS3 private test • WoW Forever 1.60.1','US Normal (PvE) • '+data.role+' • '+data.result,'Step — '+data.step,'Expected — '+data.expected.trim(),'Actual — '+data.actual.trim()]
 const ok=await copyText(lines.join('\n'),'Report copied')
 $('#reportStatus').textContent=ok?'Copied locally. Review before sharing with your group.':'Copy the report manually. Nothing has been sent.'
}
const idx=[],query=$('#query')
for(const section in names){
 $('#'+section).querySelectorAll('.step,.command,.question,[data-keywords],.report').forEach(el=>{
 if(el.id==='phone-guide'||el.hasAttribute('data-cut'))return
 const title=el.querySelector('h3,summary,code')?.textContent||'Group requirements'
 const summary=[...el.querySelectorAll('p, .path code, .extra button, .notice')].map(t=>t.textContent.trim()).join(' ')
 idx.push({section,el,title,summary,words:[names[section],title,summary,el.dataset.keywords||''].join(' ').toLowerCase()})
 })
}
for(const row of guide.results()){
 row.words=[names[row.section],row.title,row.summary,row.keywords].join(' ').toLowerCase()
 idx.push(row)
}
let active='quick-setup',route=active
function select(target){
 const section=target.split('/')[0]
 route=Object.hasOwn(names,section)?target:'quick-setup'
 active=route.split('/')[0]
 query.value=''
 $('#clear').hidden=true
 $('#shortcut').hidden=false
 $('#results').hidden=true
 $$('.layout').forEach(e=>e.hidden=e.id!==active)
 $$('.navbtn').forEach(b=>b.setAttribute('aria-current',String(b.dataset.for===active)))
 guide.open(route)
}
function scrollToPage(el,clicked){
 if(el){
  if(el.matches('details'))el.open=true
  el.tabIndex=-1
  el.focus({preventScroll:true})
  el.scrollIntoView({block:'center'})
  el.classList.remove('highlight')
  void el.offsetWidth
  el.classList.add('highlight')
 }else if(route.startsWith('quick-setup/')){
  $('#phone-guide').scrollIntoView({block:'start'})
 }else if(clicked||location.hash){
  $('main').scrollIntoView({block:'start'})
 }
}
function navigate(target,el){
 select(target)
 if(location.hash!=='#'+route)try{history.pushState(null,'','#'+route)}catch{location.hash=route}
 scrollToPage(el,true)
}
document.addEventListener('click',e=>{
 const a=e.target.closest('a[href^="#"]')
 if(!a||e.metaKey||e.ctrlKey||e.shiftKey||e.altKey)return
 e.preventDefault()
 navigate(a.hash.slice(1))
 if(a.classList.contains('brand'))window.scrollTo(0,0)
})
function restorePage(){
 select(location.hash.slice(1))
 scrollToPage(null,false)
}
window.addEventListener('hashchange',restorePage)
restorePage()
function resetSearch(){select(location.hash.slice(1)||route);query.focus()}
$('#clear').onclick=resetSearch;$('#back').onclick=resetSearch
query.oninput=()=>{
 const value=query.value.trim().toLowerCase(),words=value.split(/\s+/)
 if(!value){select(location.hash.slice(1)||route);return}
 guide.pause()
 $('#clear').hidden=false;$('#shortcut').hidden=true;$('#results').hidden=false
 $$('.layout').forEach(p=>p.hidden=true);$$('.navbtn').forEach(a=>a.setAttribute('aria-current','false'))
 const list=$('#matches');list.replaceChildren()
 const matches=idx.filter(item=>words.every(w=>item.words.includes(w))).sort((a,b)=>Number(b.title.toLowerCase().includes(value))-Number(a.title.toLowerCase().includes(value)))
 $('#found').textContent=matches.length?matches.length+' matching '+(matches.length===1?'entry':'entries'):'No match. Try “Ratchet”, “Edit wait”, “Soul Shard” or “/wuber”.'
 matches.forEach(item=>{
 const b=document.createElement('button');b.className='hit';b.innerHTML='<small>'+names[item.section]+'</small><b>'+esc(item.title)+'</b><span>'+esc(item.summary.slice(0,144))+(item.summary.length>144?'…':'')+'</span>'
 b.onclick=()=>navigate(item.path||item.section,item.el);list.appendChild(b)
 })
}
$('#report').oninput=()=>$('#reportStatus').textContent='This form doesn’t send or save your report.'
document.addEventListener('keydown',e=>{
 if(lab.open||$('#manual').open)return
 if(e.key==='Escape'&&query.value&&!$('#manual').open){resetSearch();return}
 if(e.key==='Enter'&&e.target===query&&!$('#results').hidden){e.preventDefault();$('.hit')?.click();return}
 if(e.key==='/'&&!e.ctrlKey&&!e.altKey&&!e.metaKey&&!e.target.closest('textarea,select,input,dialog')){e.preventDefault();query.focus();query.select()}
})
let previous=[]
window.addEventListener('beforeprint',()=>{previous=details.map(d=>d.open);details.forEach(d=>d.open=true)})
window.addEventListener('afterprint',()=>details.forEach((d,i)=>d.open=previous[i]))
$('#print').onclick=()=>window.print()
