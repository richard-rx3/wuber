'use strict'
// The new examples come from the 4.8.0 add-on in the offline simulator.
// The recording category contains cropped, interface-only in-game frames.
const screens=(()=>{
const groups=[
['setup','Setup','Set up Wuber in five steps','Out of combat, type /wuber setup or /wuber welcome. Both open the same guide as Help → Set up Wuber. You can leave with Skip. Any settings you choose stay in place.',[
 ['setup','1 · Pick your layout','Choose Phone for the animated clock or Window for a table. The active choice says In use. Tap Next to continue.'],
 ['appearance','2 · Size and motion','Adjust size between 80% and 120%. Full plays the animations. Reduced uses gentler fades. Off applies changes immediately. Change colours later in Theme Studio.'],
 ['setup-quiet','If the portal stays still','Select Turn Quiet off and resume animations to restore motion. Do not disturb is separate. Leave Quiet on if you prefer still screens.'],
 ['spin','Check the preview','With Full selected, press Preview motion. The portal spins once and comes to rest. No channel or live search is involved.'],
 ['sample-ride','3 · Compare wait times','Choose 3 min or 9 min. Phone points to the time on a clock. Window shows one block per summon, with yours in gold.'],
 ['sample-drive','4 · Try a queue','Two riders ahead plus your summon means three summons. At three minutes each the total is nine minutes. This example is separate from any real shift.'],
 ['sample-queue','Change the example','Tap minus to leave one rider ahead. The estimate drops to six minutes. Back returns to the previous step.'],
 ['sample-practice','5 · Choose a lesson','Pickup lesson opens a six-step practice ride when you are off duty. Done returns to your page. Reopen setup whenever you like.']
]],
['start','Getting started','Pick a layout and a place','If you have used Wuber before, the next normal open offers the guide with your saved layout. Use /wuber home to go directly to Ride. The first layout chooser is shared by both views.',[
 ['first','First use','Choose Phone or Window to go straight to Ride, or tap Show me around to start the five steps. The layout chooser appears only until a layout is set.'],
 ['home','Ride · Before joining','Use /wuber home outside combat. Set the destination first. Join makes your name visible to members of the shared channel. You can still practice offline.'],
 ['places','All places','Search the 139 places by name, zone or nickname. Pick an exact entry. Choosing a place sends nothing.'],
 ['favourites','Favourites','Use Star to save a place. Open Favourites to filter the list and select Unstar to remove it. This example shows Ratchet in the Barrens.'],
 ['duskwood','Find a town','Type /wuber find Duskwood. Select a destination or choose Map to look around.'],
 ['canvas','Plan a meeting','The personal map can show a fallback when map art is unavailable. Choose a supported town or place a private meeting pin. Navigate sets a WoW waypoint only when you press it.'],
 ['help','Help','Open the question mark or type /wuber help. Replay Set up Wuber, open the pickup lesson or review Privacy. Help can open over an active shift.'],
 ['layout','Layout and size','Use Theme Studio → Layout to switch views, set size, choose motion, or toggle Familiar and Minimap. Reset look restores Classic at 100%.']
]],
['rider','Rider','Find a Warlock','Try /wuber network Ratchet with a willing driver. Joining, searching and whispering are separate actions. Phone uses a wait clock. Window shows a bar and a Request button for each row.',[
 ['home','Join the shared channel','Agree on the same realm, faction and location. Tap Join or Join test channel. If the seal says Join first, use the channel button below it.'],
 ['ready','Find drivers','Check the destination, then use Find drivers. The shared channel can see your character and destination. Available drivers at that spot can return an estimate.'],
 ['search','Asking drivers','Allow 10 seconds for replies. Searches are spaced 12 seconds apart, so the retry timer runs two seconds longer. Stop ends the search.'],
 ['drivers','Compare the waits','The gold marker on Phone shows your pick. Each number is a wait in minutes. Window shows a row per driver. Two riders ahead at three minutes each gives about nine minutes including you.'],
 ['draft-mode','Switch to Draft','Use One click to change modes. A normal Request attempts one real whisper. Draft lets you review it first. Double-check the name, especially when using a button on a Window row.'],
 ['draft','Your request · Draft','In WoW chat, press Enter to send or Escape to discard the draft. Opening a draft starts the cooldown, even if you cancel.'],
 ['asked','Your request · Chat tick','Wuber watches for the matching outgoing whisper for up to 60 seconds. The tick confirms it appeared on your side. Wait for a reply in chat. Done clears the local receipt.'],
 ['updated','Compare a new estimate','A later search can show a new wait. Here the second driver has one rider ahead at three minutes each, giving six minutes including your summon.'],
 ['empty','No one answered','Check the channel, exact destination, faction and realm. Your partner should have a shift open and be Available with DND off. Avoid repeated whispers.'],
 ['expired','Expired results','After 45 seconds the old results cannot be used to send a request. Search again for current estimates. The next search can return different drivers.']
]],
['driver','Driver','Run a Warlock shift','Open /wuber duty Ratchet. The Warlock confirms the location, Ritual and two helpers. New searches see your queue changes. Invites, casts, trades and payments stay manual.',[
 ['duty','Drive · Readiness','Check Warlock class, Soul Shards and combat state. Join the shared test channel to continue. Joining alone does not make you available for searches.'],
 ['shard','Missing Soul Shard','A Warlock with no Soul Shard cannot go online. Restore your supplies and check again. The wait dial on this screen is an estimate for setup.'],
 ['joined','Ready to set the wait','Choose 0–9 riders ahead and 1–10 minutes per summon. The estimate includes the next rider. Here the queue starts at zero.'],
 ['queue-two','Set riders ahead','Enter two ahead. With a two-minute pace, the next rider sees about six minutes. Keep the count accurate as people join or leave.'],
 ['pace','Adjust minutes each','Set three minutes per summon. Two ahead plus the new rider makes three summons, about nine minutes.'],
 ['confirmed','Confirm and go online','Check the Ritual, the pickup spot and two helpers yourself. Confirm readiness, then choose Go online. This starts a shift of up to 15 minutes.'],
 ['waiting','Your shift · Available','Keep the inbox open. Matching searches can receive your queue and pace. The timer is time left in the shift. Help, Theme Studio, Quiet tools and Privacy open over it.'],
 ['incoming','A rider asks','A matching request appears for up to 90 seconds. Check the character. Accept drafts a reply. Dismiss clears the request. Neither action automatically invites the rider.'],
 ['reply','Review the reply','Accept opens an editable draft in WoW chat. Press Enter to send it or Escape to discard it. The chat window is outside this example.'],
 ['replied','You answered in chat','Wuber recognized your unchanged outgoing reply. If you edited the draft, verify it in chat. Choose Add to line once to count the rider.'],
 ['added','Add to line','The count goes from two to three. New riders now see about 12 minutes at a three-minute pace. Done clears the row without changing the count.'],
 ['reduced','One rider done','Press One rider done once per completed pickup. Going from three to two ahead changes the estimate from 12 to nine minutes.'],
 ['saved','One rider left','After a second pickup, one rider remains. New searches see about six minutes. The plus and minus controls apply immediately.'],
 ['paused','Pause matching','Busy, Away and DND clear pending requests and pause matching while the shift clock runs. To resume, choose Available and make sure DND is off.'],
 ['summary','Shift ended','Use End shift to see the reason and totals. Check in again keeps your place and pace but asks you to confirm readiness again. Leave the channel separately with /leave WuberRX3PvE.']
]],
['whispers','Whispers','Read offers and direct requests','These optional views listen for new messages while open. They are separate from shared driver discovery. Use them only with consenting testers. Closing the live view ends listening.',[
 ['private-sm','Private offers · Setup','Use /wuber private SM with a partner. Confirm Scarlet Monastery and choose Enable live for this view. This mode looks for new direct offers.'],
 ['offers','Waiting for an offer','The example illustrates a supported whisper. Ask your partner to send it manually. Only new matching offers appear. Previous chat is not imported.'],
 ['whisper','Review a matching offer','Check the sender. One click attempts a whisper. Draft opens the message for review. Ignore hides the sender in Wuber until you undo it or reload.'],
 ['inbox','Private inbox','The inbox switch starts a listener for incoming requests. Switch back to see offers. To answer shared searches, use Drive and Go online.'],
 ['live-sm','Services · Setup','Use /wuber live SM to opt in to new matching English summon offers from the built-in Services channel. Switch to private whispers for a partner test.'],
 ['services','Services','Check your Services channel in WoW. Only matching new English offers can appear. Use Stop live to end listening.']
]],
['practice','Practice','Try a pickup on your own','Quick ride on Phone and the Practice button on Window run the eight-second ride. Lesson opens the full six-step pickup. The in-game section shows the flight, the portal and the fare check.',[
 ['simulation','Simulated drivers','Type /wuber drivers Ironforge. Book Ember for a pickup, Mist for a decline or Cinder for a timeout. Ash is busy. The fold control previews the route.'],
 ['arrived','Ember · Arrival','Ember accepts at two seconds, reaches the arrival stage at five and finishes at eight. Use Select recap and Ctrl+C to copy the result. Nothing goes into Trips.'],
 ['declined','Mist · Declined','Mist declines after two seconds. Return to the driver list and select a different practice driver. No real player receives a request.'],
 ['timeout','Cinder · Timeout','Cinder gives no answer for 12 seconds. Check the recap, then choose Done or Ride again. This timer belongs to the simulation.'],
 ['together','Test together','Pick a fictional driver and choose Select plan. Copy with Ctrl+C and share it yourself. Each tester runs a separate simulation. Wuber does not post to Discord.']
]],
['eats','Eats & Trips','Practice an order or record a handoff','The practice tray simulates an order. The player test is a separate opt-in service. Keep any real handoff, trade or payment in your own hands.',[
 ['eats','Wuber Eats','Open /wuber eats. Tap Miarosalind’s row on Phone or Order on Window. The practice Mage offers stacks at 15 simulated silver each.'],
 ['eats-order','Your order','The tray starts with one water and no food. Use the plus and minus buttons for each item independently, up to six stacks each. These sample items are labeled level 55+.'],
 ['eats-both','Food and water together','One Conjured Crystal Water stack and one Conjured Cinnamon Roll stack total 30 simulated silver. Clear tray removes both. Order opens the recap.'],
 ['eats-receipt','Practice done','Check each quantity and the total. Edit order returns to the tray. Done resets it. No whispers, gold, trades or trip notes are created.'],
 ['market','Test with a player','On the player screen pick a meeting place and choose your role. Joining the test channel shows your name. Searching shares the meeting place and requested quantities. A live order can send a real whisper.'],
 ['bags','Bag checklist','Open /wuber bags to see supported food and water. Count your inventory in items and plan your order in stacks. The food and water controls work independently.'],
 ['items','Check a supported item','Open /wuber items. Compare the item ID, name, level and stack size with WoW. The catalogue is separate from your bag counts.'],
 ['trips','Trips · Empty','Open /wuber trips. Practice activity never appears here. Keep on device is off by default. Turn it on if you want up to 25 notes saved across sessions.'],
 ['record','Add a trip','Choose the destination, task and role for a real handoff. Enter the amount actually exchanged. Wuber never completes a payment.'],
 ['trade','Record both items','For a food and water trade, enter both stack quantities and the total paid. Review the role and place before saving.'],
 ['journal','Review your note','A manual trade appears as one entry. Open the note to check quantities. Keep on device is optional. Practice orders never appear here.']
]],
['studio','Settings','Theme Studio, Quiet tools and Privacy','Select the gear on Phone or Studio on Window. A colour change keeps your layout and motion settings. Quiet mode overrides every theme.',[
 ['studio','Themes','Compare 11 presets against your current look. The sample Request buttons are previews. They never send messages.'],
 ['preview-rx3','Preview RX3','Select a preset to compare contrast and controls. Try it on previews the look across Wuber. Apply makes it current and Cancel discards the preview.'],
 ['colours','Colours','Choose swatches or enter six hexadecimal digits for Accent and Base. Preview the result, then apply it. Import and Export let you share a theme code.'],
 ['slots','Saved looks','Save a copy of the applied theme in one of 12 device slots. Preview a stored look before applying it. Confirm before replacing an occupied slot.'],
 ['layout','Layout and motion','Choose Phone or Window and check the scale, Full, Reduced or Off. The portal preview uses the same artwork as a search.'],
 ['quiet-motion','Quiet overrides motion','Look for Animations disabled by Quiet Mode. Press the purple button only if you want to resume movement. DND stays as you set it.'],
 ['quiet','Quiet tools','Use /wuber quiet. Do not disturb pauses requests. Quiet mode stops animations. Familiar controls the imp. Ignored names can be restored here.'],
 ['quiet-on','Hide repeat ads','Optional filtering hides repeated matching English summon ads locally for 45 seconds. It stays on when Wuber closes and resets on reload. Whispers are unaffected.'],
 ['privacy','Privacy and export','Copy trip data selects your local CSV. Press Ctrl+C to copy it. The export lists dates, roles, tasks, places and copper amounts. Back up Wuber.lua before removing any older saved data.']
]]
]
const footage=[
 ['home','Ride · Phone','The large seal says Join first. The smaller Join button is in the channel row.'],
 ['window','Ride · Window','The bars illustrate the queue before a search. They are examples until replies come in.'],
 ['help','Help','The question mark opens the four-part guide, with Pickup lesson and Privacy below.'],
 ['landing','Choose a landing','Ember lands inside Ironforge for 2g. Ashveil lands outside in Kharanos for 1g. Both fares are fictional.'],
 ['review','Ready for pickup?','Review the name, landing and sample fare. The optional 30-second timer can be turned off on the previous screen.'],
 ['invite','Request sent','Check who sent the invitation. Practice briefly locks Accept to protect against a repeated click.'],
 ['flight','Driver on the way','Watch Ember approach Ironforge. Pause or skip the flight. The separate /wuber flight replay has a draggable timeline.'],
 ['helpers','Gathering helpers','The smaller line tracks the helpers. The main heading can still say Driver on the way after they arrive.'],
 ['portal','Portal open','Use Check the summon to move to the confirmation screen. Replay repeats the flight.'],
 ['summon','Check the summon','Compare the name and destination with the booking before accepting.'],
 ['warp','Summoning','The portal transition follows Accept summon. The dimmed buttons are inactive during travel.'],
 ['fare','Enter the fare','Enter the agreed sample fare. In this training run the correct answer is 2g for Ironforge.'],
 ['complete','Practice complete','The exercise ends without moving gold or contacting another player.'],
 ['decline-invite','Invite declined','Choose Try again to start another practice attempt.'],
 ['kharanos','Kharanos flight','The alternate route shows Ashveil flying to Kharanos, outside Ironforge.'],
 ['kharanos-portal','Kharanos portal','The route ends at the village. Check the landing before accepting the simulated summon.'],
 ['decline','Summon declined','The player remains in Stormwind. In a real ride, check with the driver before asking for another summon.'],
 ['booked','Quick ride · Booked','The short exercise starts at the first marker. It skips the longer lesson’s confirmation screens.'],
 ['flying','Quick ride · In flight','The route animation begins after Ember accepts. Cancel stops the simulation.'],
 ['arriving','Quick ride · Arriving','Watch the portal open as the progress indicator reaches Arriving.'],
 ['arrived','Quick ride · Complete','The recorded recap shows only the end of the text. Check readability when retesting the latest build.'],
 ['drivers','Driver list','Ember, Mist, Cinder and Ash are the four practice scenarios.'],
 ['cancelled','Ride cancelled','Stopping the simulation clears the active ride. Choose another driver or start again.'],
 ['whispers','Private offers setup','Enable listening only when the destination and test partner are correct.'],
 ['offers','Private offers','The sample offer explains which incoming messages match.'],
 ['inbox','Private inbox · Available','The LIVE label is for the listener. It does not establish that the character can summon or has a shift open.'],
 ['away','Private inbox · Away','The inbox is paused even with LIVE in the header. Normal WoW whispers still work.'],
 ['places','All places','Search or page through the destination list. Select a specific town for a closer point.'],
 ['map','Duskwood map','This pin is the approximate center of Duskwood. Dragging moves the entire preview. Close it and select Darkshire for a town marker.'],
 ['quiet','Quiet tools enabled','Quiet mode suppresses effects across themes. Do not disturb separately affects incoming requests.'],
 ['themes','Theme Studio','The top examples compare the current look and preview. The gear opens this sheet without ending a shift.'],
 ['preview','Classic preview','Check the sample Request button and contrast before applying Classic.'],
 ['molten','Molten · Ride','The selected look changes the accents around the same channel and practice controls.'],
 ['fel','Fel Fire · Ride','Use the same ride or replay when comparing motion across colors.'],
 ['search','Live drivers · Searching','The ring counts down the reply window. Search again includes the longer retry cooldown.'],
 ['saved','Saved · Replace a slot','Review the destination slot before saving the applied theme over an existing look.'],
 ['drive','Drive · Wrong class','The displayed estimate is for setup. Warlock required blocks this character from starting a summon shift.'],
 ['joined','Joined · Find drivers','Channel membership is active. The large seal starts the search.'],
 ['eats','Wuber Eats · Practice','The Mage is fictional. Open the row for a sample order or select the separate bag checklist.'],
 ['order','Your order · Quantities','Each item has its own controls. Both sample items show Level 55+ regardless of the tester’s level.'],
 ['receipt','Practice order recap','This example contains one stack of water for 15 simulated silver. Edit or finish without a real trade.'],
 ['bags','Bag checklist · Water','Choose a category and the number of stacks wanted. A practice order does not populate this page.'],
 ['checklist','Bag checklist · Food','Switching categories reuses one counter. These counts are separate from the individual items shown above.'],
 ['record','Add trip · Drive','The checklist preselects Drive. Verify the direction and payment before saving a personal note.'],
 ['refresh','After refreshing','Refresh counts the same supported conjured items. Ordinary food may be in your bags while this screen reports zero.'],
 ['trips','Stormwind trip notes','Food and water appear as separate entries without stack quantities. This is a limitation of 4.7.0.']
]
groups.push(['recording','4.7.0 archive','From the 4.7.0 game recording','These cropped in-game captures show the previous private test. The 4.8.0 examples in the other sections use fictional players in an offline simulator.',footage])
const findings=[
 ['Five steps you can replay','Type /wuber setup. Pick a layout, check the effective motion setting, try both sample waits and practise changing the queue. Your real shift is unchanged.','setup','Start setup','setup'],
 ['Motion and Quiet mode','Step 2 and Theme Studio both explain when Quiet mode is overriding animation. Try the portal preview at Full, Reduced and Off.','setup-quiet','Check Quiet mode','setup'],
 ['Pickup decisions','A short guard keeps a double click from accepting the next invitation. Look for Ready. The practice ride follows both helpers and the portal.','tour','Watch the lesson','videos'],
 ['Maps and destinations','Use the title bar to move the map window. Compare town selection and the meeting pin with your own client.','canvas','Explore the map','start'],
 ['Food and water','Check supported regular and conjured items, plan separate stack counts and record one total after a real trade.','trade','Review a trade note','eats'],
 ['Test a request with a partner','Verify the selected rider or driver in WoW chat. Accept drafts a reply. The player sends it and invites by hand.','reply','Read the draft instructions','driver']

]
const $id=id=>document.getElementById(id)
const modal=$id('shot'),grid=$id('screen-grid')
const get=(key)=>groups.find(g=>g[0]===key)||groups[0]
let chosen,mode='phone',position=0,origin,focused
const path=(id,layout,slug)=>['screens',id,layout,slug].filter(Boolean).join('/')
const file=(id,layout)=>layout==='game'?'assets/470/'+id+'.webp':'assets/480/'+(layout==='window'&&id!=='first'?'w-':'')+id+'.webp'
const label=v=>v==='game'?'In game':v==='window'?'Window':'Phone'
const caption=(id,layout)=>id==='first'?'First launch':layout==='game'?(id==='map'?'Map preview':id==='window'?'Window':'Phone'):label(layout)
const el=(tag,cls,txt)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(txt)n.textContent=txt;return n}
function link(target,cls,txt){const a=el('a',cls,txt);a.href='#'+target;return a}
for(const [title,desc,id,caption,section] of findings){
 const block=el('article','finding')
 block.dataset.keywords='4.8.0 setup changes update testing'
 block.append(el('h3','',title),el('p','',desc),link(section==='videos'?'videos/'+id:path(section,'phone',id),'',caption+' →'))
 $id('findings').append(block)
}
function results(){
 return groups.flatMap(([id,name,,,rows])=>rows.map(([slug,title,summary])=>({
  section:'screens',path:path(id,id==='recording'?'game':'phone',slug),title:name+' · '+title,summary,keywords:slug+' '+id+' '+(id==='recording'?'recording in game': 'phone window')+(id==='recording'?' 4.7.0':' 4.8.0')
 })))
}
function fill(){
 const [id,name,title,desc,rows]=chosen
 $id('s-title').textContent=title
 $id('s-description').textContent=desc
 $id('s-groups').replaceChildren(...groups.map(([key,category])=>{
  const a=link(path(key,key==='recording'?'game':mode==='game'?'phone':mode),'',category)
  if(key===id)a.setAttribute('aria-current','true')
  return a
 }))
 $id('s-modes').hidden=mode==='game'
 $id('s-modes').replaceChildren(...['phone','window'].map(k=>{
  const a=link(path(id,k),'',label(k))
  if(k===mode)a.setAttribute('aria-current','true')
  return a
 }))
 grid.dataset.mode=mode
 grid.replaceChildren(...rows.map(([slug,title,summary],i)=>{
  const a=link(path(id,mode,slug),'screen-entry')
  const frame=el('div','s-canvas'),img=el('img')
  img.alt='';img.loading=i<4?'eager':'lazy';img.decoding='async'
  img.src=file(slug,mode);frame.append(img)
  a.append(frame,el('small','',(i+1).toString().padStart(2,'0')+'   /   '+caption(slug,mode)),el('h3','',title),el('p','',summary))
  a.setAttribute('aria-haspopup','dialog')
  a.addEventListener('click',()=>{focused=a})
  return a
 }))
}
function detail(i){
 const [id,name,,,rows]=chosen
 position=(i+rows.length)%rows.length
 const [slug,title,desc]=rows[position]
 const img=$id('shot-img')
 img.alt=title+' · '+caption(slug,mode)
 img.src=file(slug,mode)
 $id('shot-label').textContent=(mode==='game'?'In-game capture':'Offline example')+' · '+caption(slug,mode)+(mode==='game'?' · 4.7.0':' · 4.8.0')
 $id('shot-heading').textContent=title
 $id('shot-description').textContent=desc
 $id('position').textContent=(position+1)+' / '+rows.length
 $id('shot-toggle').hidden=mode==='game'||slug==='first'
 $id('shot-toggle').textContent='View '+(mode==='phone'?'Window':'Phone')
 $id('link-feedback').textContent=''
 if(!modal.open)modal.showModal()
 modal.scrollTop=0
}
function open(route){
 const [section,group,layout,slug]=route.split('/')
 if(section!=='screens'){
  if(modal.open)modal.close()
  return
 }
 const current=get(group),nextMode=current[0]==='recording'?'game':layout==='window'?'window':'phone'
 if(chosen!==current||mode!==nextMode||grid.dataset.mode!==nextMode){chosen=current;mode=nextMode;fill()}
 const i=chosen[4].findIndex(row=>row[0]===slug)
 if(i>=0){
  if(!modal.open)origin=window.scrollY
  detail(i)
 }else if(modal.open) modal.close()
}
function setDetail(i){
 detail(i)
 try{history.replaceState(null,'','#'+path(chosen[0],mode,chosen[4][position][0]))}catch{}
}
function close(){
 if(!modal.open)return
 modal.close()
 try{history.replaceState(null,'','#'+path(chosen[0],mode))}catch{}
 if(grid.dataset.mode!==mode)fill()
 if(focused?.isConnected){window.scrollTo(0,origin);focused.focus({preventScroll:true})}
 else{const card=grid.children[position];card.focus({preventScroll:true});card.scrollIntoView({block:'center'})}
 focused=null
}
$id('shot-close').onclick=close
modal.oncancel=e=>{e.preventDefault();close()}
modal.onkeydown=e=>{
 if(e.key==='ArrowRight'||e.key==='ArrowLeft'){e.preventDefault();setDetail(position+(e.key==='ArrowRight'?1:-1))}
}
$id('prev-screen').onclick=()=>setDetail(position-1)
$id('next-screen').onclick=()=>setDetail(position+1)
$id('shot-toggle').onclick=()=>{mode=mode==='phone'?'window':'phone';setDetail(position)}
$id('shot-share').onclick=async()=>{
 try{await navigator.clipboard.writeText(location.href);$id('link-feedback').textContent='Screen link copied.'}
 catch{const t=el('input');t.value=location.href;t.readOnly=true;t.setAttribute('aria-label','Copy screen URL');$id('link-feedback').replaceChildren(t);t.focus();t.select()}
}
return {open,results}
})()
