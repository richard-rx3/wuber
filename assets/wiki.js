'use strict'
const $=s=>document.querySelector(s), $$=s=>Array.from(document.querySelectorAll(s)),icon=id=>'<svg class="icon" aria-hidden="true"><use href="#'+id+'"/></svg>'
const names={'quick-setup':'Quick setup',screens:'Screens',videos:'Video guides · 4.8.0',updates:'What’s new',commands:'Commands',faq:'FAQ','beta-testing':'Test plan'}
const steps={
setup:[
 ['Install the 4.8.0 private build','Exit WoW and pause automatic Wuber updates. Move your old Wuber folder outside AddOns as a backup. Put the new Wuber folder from your host in the Forever installation you launch. Leave saved variables alone.','_forever_\\Interface\\AddOns\\Wuber\\Wuber.toc'],
 ['Open the five-step guide','Enable Wuber RX3 Private Test and type <code>/wuber</code> out of combat. New players can choose <strong>Show me around</strong>. An upgrade keeps your layout and offers setup once. Replay with <strong>Help → Set up Wuber</strong>. <a href="#videos">Watch setup</a>.','/wuber setup'],
 ['Check motion before testing','On step 2, look for <strong>Animations disabled by Quiet Mode</strong>. To see movement, turn Quiet off, choose Full, then Preview motion. Do not disturb can stay on. <a href="#screens/setup/phone/setup-quiet">See the control</a>.','/wuber studio'],
 ['Start with a practice ride','On Phone tap <strong>Quick ride</strong>, or use <strong>Practice</strong> in the Window title bar. Both take eight seconds. For the six-step version, use <strong>Pickup lesson</strong> at the end of setup. <a href="#videos/tour">Watch the entire pickup</a>. <button id="practiceStep" class="labText" aria-haspopup="dialog">Try the lesson here</button>','/wuber practice'],
 ['Test with a partner','<a href="#quick-setup/rider">Riders</a> choose a destination on Ride. <a href="#quick-setup/driver">Warlocks</a> open Drive. Agree on a spot before joining. Channel members can see your name. <strong>Find drivers</strong> also shares your destination. <a href="#beta-testing">Follow the live test</a>.']
],
beta:[
 ['Choose a spot and compare builds','Use Ratchet for this example. Check 4.8.0 on both clients. Agree on the characters and time. Use Phone on one side and Window on the other. Leave Quiet mode off to check animations. Turn off Do not disturb for incoming requests.'],
 ['Warlock · Go online','Join the shared channel. Set 2 riders ahead and 3 minutes each. Check your class, Soul Shards and combat state. Confirm your Ritual, location and two helpers, then choose <strong>Go online</strong>. Keep the inbox open.','/wuber duty Ratchet'],
 ['Rider · Compare the layouts','Choose <strong>Join</strong> and then <strong>Find drivers</strong>. Your character and destination are visible to the channel. Allow 10 seconds. Expect about 9 minutes. Switch layouts with the title bar. Check the same driver and remaining time.','/wuber network Ratchet'],
 ['Both · Compare chat windows','Check the name, then press <strong>Request</strong> once or use <strong>Draft</strong> and Enter. The driver chooses <strong>Accept</strong>, cancels the draft with Escape, then tries again and sends the unchanged reply with Enter. Verify one request and one reply in both chat windows.'],
 ['Warlock · Change the wait','With two riders still ahead, press <strong>One rider done</strong> once. Adjustments apply immediately. The rider chooses <strong>Back to drivers</strong> and repeats the search after the 12-second cooldown. Expect about 6 minutes. Check that Busy pauses new matches, then return to Available.'],
 ['Both · Finish and report','Clear the receipt with <strong>Done</strong> and stop the search. The driver chooses <strong>End shift</strong> and checks the summary. Leave the shared channel separately. Record any blocked actions, duplicate whispers or missing pictures in the report.','/leave WuberRX3PvE']
]}
const commands=[
['/wuber setup','Replay the five-step guide. Use Skip to leave early.',['/wuber welcome']],
['/wuber home','Open Ride directly. The first launch asks you to choose a layout.',['/wuber ride']],
['/wuber network Ratchet','Open live driver search. Join and Find drivers are separate steps.'],
['/wuber duty Ratchet','Open the Warlock readiness and queue controls. Confirm before going online.'],
['/leave WuberRX3PvE','Leave the shared test channel using WoW chat. Closing Wuber alone keeps your membership.'],
['/wuber','Toggle Wuber. A pending shift summary can appear when you reopen it.',['/ride']],
['/wuber drivers Ratchet','See simulated drivers and practice a decline or timeout.',['/wuber discover SM']],
['/wuber practice','Open the six-step solo lesson. All players and fares are simulated.',['/wuber pickup']],
['/wuber flight','Watch or scrub through the Ironforge practice flight.'],
['/wuber drive','Check Warlock readiness, queue and pace. The checklist is separate from your shift.',['/wuber driver']],
['/wuber private SM','Open the separate private whisper test for Scarlet Monastery. Only enable with a willing partner.'],
['/wuber live SM','Preview matching English Services offers. Listening is opt-in. Keep private testing with your own group.'],
['/wuber quiet','Open Quiet tools over the current page. DND pauses requests. Quiet mode stops motion and new-match notices.'],
['/wuber layout','Switch between Phone and Window. Specify a layout to select it directly.',['/wuber layout phone','/wuber layout window']],
['/wuber bags','Check food and water and plan stack quantities for a private handoff.'],
['/wuber items','Browse the supported item catalogue, including items outside your bags.'],
['/join WuberRX3PvE','Join the shared test channel manually if Join fails. Other members can see your name.'],
['/wuber find DM','Resolve an ambiguous destination or browse places.'],
['/wuber map Duskwood','Choose a destination on a supported map. Navigate places the waypoint.'],
['/wuber eats','Build a practice tray or open the separate opt-in player test.'],
['/wuber trips','Enter a personal trip note or amount manually.',['/wuber history']],
['/wuber studio','Change size, motion, colors and the minimap launcher.',['/wuber theme','/wuber settings']],
['/wuber privacy','Copy a journal export or review older saved data.'],
['/wuber help','See quick tips, Set up Wuber, the pickup lesson and Privacy.'],
['/wuber reset','Center the window and open Ride.'],
['/wuber close','Close Wuber and end live activity. An enabled repeat filter stays on.']]
const faq=[
['Where is onboarding?','Type <code>/wuber setup</code> or <code>/wuber welcome</code>. The guide opens at <strong>1 of 5 · Layout</strong>. If your build opens Help instead, ask the host for the updated package. There is no reason to erase your settings. <a href="#videos">Watch the setup walkthrough</a>.'],
['What changed in 4.8.0?','Follow the <a href="#screens/setup">five setup steps</a>, check motion in both layouts, try the pickup with readiness feedback, plan a meeting and record food and water together. The <a href="#updates">change guide</a> lists checks for testers.'],
['Where can I get the private test?','Ask your test host. This wiki provides instructions and offline demonstrations. The current test package is distributed privately.'],
['What can I try alone?','Use <strong>Quick ride</strong> or Window’s <strong>Practice</strong> button for eight seconds with Ember. In Driver list, Mist declines and Cinder times out. For the full invitation, flight, summon and fare sequence, use <code>/wuber practice</code>. For a replay, <code>/wuber flight</code> has a timeline and 6- and 24-second options.'],
['Why does Accept show a short wait?','A 0.65-second guard prevents an extra click from accepting the next decision. Wait for <strong>Ready</strong> and press once. The invite and summon are separate choices. <a href="#videos/tour">Watch the pickup lesson</a>.'],
['How do I pick a town on the map?','Try <code>/wuber map Duskwood</code> and select Darkshire. Use the title bar to move the window. Choose <strong>Navigate</strong> only when you want a waypoint. <strong>Plan meeting</strong> opens a separate private map.'],
['Is the private inbox the same as a driver shift?','The Whispers view can listen locally even on a non-Warlock. “Off duty / Offers” switches back to viewing offers. To answer shared searches, an eligible Warlock must check in on <a href="#screens/driver">Drive</a>. Joining the channel alone does not start a shift.'],
['When does Wuber send a message?','Opening the phone sends nothing. <strong>Join</strong> makes your channel membership visible. <strong>Find drivers</strong> shares your name and destination with members. Ready drivers return queue and pace directly. <strong>Request</strong> attempts one real whisper. <strong>Draft</strong> opens it in WoW chat for you to send or discard.'],
['What does the tick on Your request mean?','Wuber saw your next outgoing whisper match the driver and request text. Delivery, a reply and a booking are still unconfirmed. Read chat before trying again. <strong>Done</strong> clears your local receipt. It cannot recall a message.'],
['Why is Go online unavailable?','Join the channel, check the summon point and make sure your Warlock is alive, out of combat and has a Soul Shard. Confirm your Ritual, location and two willing helpers yourself. The add-on cannot check the helpers for you.'],
['Nobody answered. What should I check?','Use the same version, faction, realm and exact destination. Check <strong>Test channel joined</strong> on both phones. If Join failed, try <code>/join WuberRX3PvE</code> in WoW chat. The driver must stay Available with DND off. WoW may restrict channel traffic. Avoid repeated requests.'],
['How long is a wait estimate valid?','The wait includes your own summon. Two ahead at three minutes each means about nine minutes. Drivers have ten seconds to respond. Search again after 12 seconds for a fresh estimate. Results expire 45 seconds after the search.'],
['Why does the button say Wait?','Request and Draft start a five-second pause across drivers and a 30-second pause for the same driver. Check your chat before retrying. Wuber never retries automatically.'],
['What does Accept do in the driver inbox?','<strong>Accept</strong> opens an editable reply. Enter sends it and Escape discards it. <strong>Replied</strong> needs an exact match on the next outgoing whisper. If you edited the draft, check chat. Invite and summon the rider manually after agreeing.'],
['How do I update or pause my queue?','Use the plus and minus buttons during a shift. Set 0–9 riders ahead and 1–10 minutes each. Changes apply to new searches immediately. After replying, use <strong>Add to line</strong> to count a rider or <strong>One rider done</strong> to reduce the queue. Busy, Away and DND clear the inbox and pause replies while the clock runs. To resume, select Available with DND off.'],
['Why did my shift end?','A shift lasts up to 15 minutes. Combat, leaving the area, losing readiness, closing Wuber or confirming a tab change can end it sooner. A second tap on the same tab after 0.4–4 seconds confirms the change. Help, Theme Studio, Privacy and Quiet tools keep the shift open. Reopen Wuber or return to Drive to see why. Expired or cleared requests count as unanswered unless replied to or dismissed. Check in again keeps your place and wait and asks for a fresh confirmation.'],
['Do I need a party, a code or Discord?','Discovery works without a pre-existing party, booking code or Discord account. Arrange the actual group, Ritual and helpers in WoW. You can also <a href="https://discord.gg/tBtGrssFT2" target="_blank" rel="noopener noreferrer">ask RX3 Labs for help</a>.'],
['Does the wiki contact other players?','The phone guide and practice ride use fictional players. Only checklist progress is saved in this browser. The report form copies text locally. Review it before sharing.'],
['How do I leave the test channel?','Stop discovery or your shift, then type <code>/leave WuberRX3PvE</code>. Membership is separate from the phone. Ignore affects Wuber for the session. Normal WoW chat and the game’s ignore list stay unchanged.'],
['How do I order food and water?','In <a href="#screens/eats">Wuber Eats</a>, pick the practice Mage and change the tray with plus or minus. Order shows a sample receipt. The player test is separate and opt-in. A live request can whisper another player. Agree on a meeting and complete any real trade yourself.'],
['What do bag counts mean?','Open <code>/wuber bags</code>. Your inventory counts individual supported items. Your wanted amounts count stacks. Check food and water separately. Use <code>/wuber items</code> to see which items the catalogue recognizes.'],
['Where do trip notes go?','Trips records manual notes. A trade note can include food and water with a single total. Keep on device is off by default. Turn it on to retain up to 25 notes. For a copy, open Privacy, select Copy trip data and press Ctrl+C.'],
['Why are my animations missing?','Open <code>/wuber studio</code> → Layout. If Quiet mode is on, select <strong>Turn Quiet off and resume animations</strong>. Select Full and Preview motion. The portal should spin. Reduced fades it and Off shows a still. <a href="#videos/wide/9">See the motion check</a>.'],
['How do I change a theme?','Pick one of 11 presets, compare the preview, then choose Try it on, Apply or Cancel. Colours supports six-digit codes. Saved holds 12 looks. Layout controls Phone or Window and size from 80% to 120%. Reset look restores Classic at 100% and centers the interface.'],
['Can I roll back or keep both builds?','Use a single <code>AddOns\\Wuber\\Wuber.toc</code> in the active client. To roll back, exit WoW, move the current folder out of AddOns and restore the previous one from your backup. Preserve your saved variables.']]
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
const copyBtn=v=>'<button class="copy" title="Copy '+esc(v)+'" aria-label="Copy '+esc(v)+'" data-copy="'+esc(v)+'">'+icon('dup')+'</button>'
const key='wuber-rx3-wiki-480-setup-v1'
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
 {place:'Ironforge',driver:'Ember',fare:2,detail:'Inside the city',flight:'flight',portal:'portal'},
 {place:'Kharanos',driver:'Ashveil',fare:1,detail:'Outside the city',flight:'kharanos',portal:'kharanos-portal'}
]
let selected=null,phase='offers',clock=null,unlock=null,expiry=0,untimed=false
function clearLabTimers(){
 clearInterval(clock);clearTimeout(unlock);clock=null;unlock=null;expiry=0
}
function showLesson(step,title,markup,footer,sent=false){
 clearLabTimers()
 $$('.mile li').forEach((node,i)=>{
  node.className=phase==='done'?'finished':i<step?'past':i===step?'here':''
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
// Mirror the short pause guarding a new action in the game. Keep an explanation
// in the same spot after the buttons unlock so the dialog never jumps.
function guardLesson(names,ready){
 const controls=names.map(name=>view.querySelector('[data-action="'+name+'"]'))
 const note=document.createElement('p')
 note.className='hint';note.setAttribute('role','status')
 note.textContent='A brief pause prevents accidental double clicks.'
 view.append(note)
 controls.forEach(b=>b.disabled=true)
 unlock=setTimeout(()=>{
  controls.forEach(b=>b.disabled=false)
  note.textContent=ready
 },650)
}
function showOffers(feedback=''){
 phase='offers';selected=null
 const list=offers.map((o,i)=>'<div class="offer"><div><b>'+o.place+' · '+o.fare+'g</b><small>'+o.driver+' · '+o.detail+'</small></div><button class="action" type="button" data-action="offer'+i+'" aria-label="Summon me, '+o.place+', '+o.fare+' gold">Summon me</button></div>').join('')
 showLesson(0,'Choose a landing',
 (feedback?'<p class="lesson" role="status">'+feedback+'</p>':'')+
 '<p>You’re in Stormwind. Your group is waiting <strong>inside Ironforge</strong>. Which offer gets you closest?</p><div class="offerBox">'+list+'</div><p class="hint">Try the cheaper offer first. You can still cancel during review.</p><label class="hint"><input type="checkbox" id="untimed" '+(untimed?'checked':'')+'> Turn off the 30-second review timer</label>',
 '“Summon me” opens a review. You can check the fare first.')
 $('#untimed').onchange=e=>untimed=e.target.checked
}
function review(index){
 selected=offers[index];phase='review'
 const o=selected
 showLesson(1,'Ready for pickup?',
 facts([['Driver',o.driver],['From','Stormwind'],['Landing',o.place],['Fare',o.fare+'g']])+
 '<p class="lesson">'+(o.place==='Kharanos'?'This lands outside Ironforge. Cancel to choose the city, or save 1g and walk from Kharanos.':'This lands inside Ironforge, close to your group.')+'</p><div class="labTime" id="seconds" role="timer"></div>'+
 buttons(action('cancel','Cancel',false),action('confirm','Confirm pickup')),
 'A real Warlock can spend a Soul Shard on a summon. Check the landing before confirming.')
 guardLesson(['confirm'],'Confirm pickup sends one simulated request.')
 if(untimed){$('#seconds').textContent='Untimed practice';return}
 expiry=Date.now()+30000
 function tick(){
  const left=Math.ceil((expiry-Date.now())/1000)
  if(left<=0){showOffers('The review expired. No request went out. Choose a landing to try again.');return}
  $('#seconds').textContent=left+'s left to review'
 }
 tick();clock=setInterval(tick,200)
}
function invitation(){
 if(expiry&&Date.now()>=expiry){showOffers('The review expired. No request went out.');return}
 phase='invite'
 showLesson(2,'Request sent',
 '<p class="lesson"><strong>'+selected.driver+'</strong> received your practice request and invited you to a group.</p>'+
 facts([['Invited by',selected.driver],['Landing',selected.place],['Fare',selected.fare+'g']])+
 buttons(action('declineInvite','Decline invite',false),action('invite','Accept invite')),
 'In WoW, the driver sends the invitation manually. If you’re already grouped, you can skip the invite.',true)
 guardLesson(['invite'],'Check the sender before you accept the invite.')
}
function flightDetail(asset){
 // Show just the 324 x 211 route map in the 376 x 657 handset.
 return '<div style="max-width:324px;aspect-ratio:324/211;overflow:hidden;border-radius:9px;margin:15px auto 10px"><img src="assets/480/'+asset+'.webp" alt="" style="display:block;width:116.05%;max-width:none;height:100%;margin-left:-8.025%;object-fit:cover;object-position:50% 31.84%"></div>'
}
function startLessonFlight(){
 phase='flight'
 const o=selected
 showLesson(3,'Driver on the way',
 flightDetail(o.flight)+
 '<div class="split"><strong>'+o.driver+' · '+o.place+'</strong><span class="labTime" id="flightTime" role="timer"></span></div>'+
 '<progress id="flightProgress" aria-label="Practice flight" value="0" max="24" style="width:100%;accent-color:var(--lime)"></progress>'+
 buttons(action('pause','Pause flight',false),action('skip','Skip flight')),
 'Your driver is travelling to the landing point. You stay in Stormwind until you accept the summon.',true)
 let remaining=24000,until=Date.now()+remaining,paused=false
 const label=$('#flightTime'),progress=$('#flightProgress'),pause=view.querySelector('[data-action="pause"]')
 function tick(){
  if(!paused)remaining=Math.max(0,until-Date.now())
  if(remaining===0){portalReady();return}
  progress.value=24-Math.ceil(remaining/1000)
  label.textContent=paused?'Paused · '+Math.ceil(remaining/1000)+'s':remaining>4000?Math.ceil(remaining/1000)+'s left':'Helpers gathering'
 }
 pause.onclick=()=>{
  if(!paused){remaining=Math.max(0,until-Date.now());clearInterval(clock)}
  else{until=Date.now()+remaining;clock=setInterval(tick,200)}
  paused=!paused
  pause.textContent=paused?'Resume flight':'Pause flight'
  tick()
 }
 tick();clock=setInterval(tick,200)
}
function portalReady(){
 phase='portal'
 showLesson(3,'Portal open',
 flightDetail(selected.portal)+
 '<div class="split"><strong>'+selected.driver+' · '+selected.place+'</strong><span class="labTime">Helpers ready 2/2</span></div>'+
 buttons(action('replay','Replay',false),action('check','Check the summon')),
 'Replaying the flight keeps the same practice request.',true)
 guardLesson(['check'],'Check the summon to see who is summoning you.')
}
function summon(){
 phase='summon'
 showLesson(4,'Check the summon',
 '<p>Compare the summoner and destination with the pickup you confirmed.</p>'+
 facts([['Summoner',selected.driver],['Destination',selected.place],['Agreed fare',selected.fare+'g']])+
 buttons(action('decline','Decline',false),action('land','Accept summon')),
 'Accepting the summon does not pay the driver.',true)
 guardLesson(['decline','land'],'If either detail looks wrong, decline and ask the driver.')
}
function declineLesson(invite){
 phase='declined'
 showLesson(invite?2:4,invite?'Invite declined':'Summon declined',
 '<p>You stayed in Stormwind. Your original practice request still counts.</p>'+
 buttons(action('again','Try again',false),action('finish','Done')),
 'In WoW, check with the driver before asking again. They may have spent a Soul Shard.',true)
}
function trade(){
 phase='trade'
 showLesson(5,'Enter the fare',
 '<p>You landed in <strong>'+selected.place+'</strong>. Check the recipient and type the agreed gold amount yourself.</p>'+
 facts([['Trade with',selected.driver],['Fare due',selected.fare+'g']])+
 '<form id="mockTrade"><label for="amount">Gold to offer</label><input type="text" inputmode="numeric" autocomplete="off" id="amount" maxlength="6" placeholder="0" aria-describedby="amountError"><p id="amountError" role="alert"></p>'+
 buttons(action('clearFare','Clear amount',false),'<button class="action hot" type="submit">Check practice trade</button>')+'</form>',
 'In WoW, both players must accept the trade. This field only checks your answer.',true)
 const amount=$('#amount')
 amount.oninput=()=>{$('#amountError').textContent='';amount.removeAttribute('aria-invalid')}
 view.querySelector('[data-action="clearFare"]').onclick=()=>{amount.value='';amount.oninput();amount.focus()}
 $('#mockTrade').onsubmit=e=>{
  e.preventDefault()
  const raw=amount.value.trim()
  if(!/^\d+$/.test(raw)||Number(raw)!==selected.fare){
   $('#amountError').textContent='The agreed fare is '+selected.fare+'g. Enter '+selected.fare+' in the gold field to try again.'
   amount.setAttribute('aria-invalid','true');amount.focus();amount.select();return
  }
  phase='done'
  showLesson(5,'Practice complete',
   '<p class="lesson">You checked the driver, accepted the summon and entered the correct fare.</p>'+
   facts([['Landing',selected.place],['Sample fare',selected.fare+'g'],['Real gold spent','0g']])+
   '<p>'+(selected.place==='Kharanos'?'You saved 1g and still need to walk into Ironforge.':'You landed in the city with your group.')+'</p><p class="hint">Type <code>/wuber practice</code> in WoW to try the in-game lesson.</p>'+
   buttons(action('again','Try again',false),action('finish','Done')),
   'Only Confirm pickup sent a simulated request. No players were contacted.',true)
 }
}
function openLab(){untimed=false;lab.showModal();showOffers()}
$('#practiceStep').onclick=openLab;$('#practice').onclick=openLab;$('#practiceFAQ').onclick=openLab
$('#closeLab').onclick=()=>lab.close()
lab.addEventListener('close',()=>{clearLabTimers();phase='closed';selected=null;view.replaceChildren()})
$('#restartLab').onclick=()=>showOffers()
view.addEventListener('click',e=>{
 const control=e.target.closest('[data-action]')
 if(!control||control.disabled||!lab.open)return
 const a=control.dataset.action
 if(a==='finish'){lab.close();return}
 if(a==='again'){showOffers();return}
 if(phase==='offers'&&(a==='offer0'||a==='offer1')){review(a==='offer0'?0:1);return}
 if(phase==='review'){
  if(a==='cancel')showOffers('Cancelled before confirmation. No request went out. Choose another landing.')
  else if(a==='confirm')invitation()
  return
 }
 if(phase==='invite'&&a==='declineInvite'){declineLesson(true);return}
 if(phase==='invite'&&a==='invite'){startLessonFlight();return}
 if(phase==='flight'&&a==='skip'){portalReady();return}
 if(phase==='portal'&&a==='replay'){startLessonFlight();return}
 if(phase==='portal'&&a==='check'){summon();return}
 if(phase==='summon'&&a==='land'){trade();return}
 if(phase==='summon'&&a==='decline')declineLesson(false)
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
 const lines=['Wuber RX3 4.8.0 private test • WoW Forever 1.60.1','US Normal (PvE) • '+data.role+' • '+data.result,'Layout — '+data.layout+' · Quiet mode — '+data.quiet+' · '+(data.look.trim()||'Theme and size unknown'),'Step — '+data.step,'Expected — '+data.expected.trim(),'Actual — '+data.actual.trim()]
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
for(const row of [...screens.results(),...guide.results()]){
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
 screens.open(route)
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
 }else if(active==='screens'&&$('#shot').open){return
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
 $('#found').textContent=matches.length?matches.length+' matching '+(matches.length===1?'entry':'entries'):'No match. Try “Ratchet”, “One rider done”, “Soul Shard” or “/wuber”.'
 matches.forEach(item=>{
 const b=document.createElement('button');b.className='hit';b.innerHTML='<small>'+names[item.section]+'</small><b>'+esc(item.title)+'</b><span>'+esc(item.summary.slice(0,144))+(item.summary.length>144?'…':'')+'</span>'
 b.onclick=()=>navigate(item.path||item.section,item.el);list.appendChild(b)
 })
}
$('#report').oninput=()=>$('#reportStatus').textContent='This form doesn’t send or save your report.'
document.addEventListener('keydown',e=>{
 if(lab.open||$('#manual').open||$('#shot').open)return
 if(e.key==='Escape'&&query.value&&!$('#manual').open){resetSearch();return}
 if(e.key==='Enter'&&e.target===query&&!$('#results').hidden){e.preventDefault();$('.hit')?.click();return}
 if(e.key==='/'&&!e.ctrlKey&&!e.altKey&&!e.metaKey&&!e.target.closest('textarea,select,input,dialog')){e.preventDefault();query.focus();query.select()}
})
let previous=[]
window.addEventListener('beforeprint',()=>{previous=details.map(d=>d.open);details.forEach(d=>d.open=true)})
window.addEventListener('afterprint',()=>details.forEach((d,i)=>d.open=previous[i]))
$('#print').onclick=()=>window.print()

