'use strict'
// The first seven categories use the add-on's offline 4.7.0 test scenes.
// The recording category contains cropped, interface-only in-game frames.
const screens=(()=>{
const groups=[
['start','Getting started','Pick a layout and a place','Phone and Window share the same search, queue and settings. The welcome screen appears once. Open the title-bar layout switch or use /wuber layout to change views.',[
 ['first','Welcome to Wuber','Pick Phone for the animated handset or Window for a wider view with individual Request buttons. This chooser appears before the first layout is set.'],
 ['home','Ride · Before joining','Use /wuber home outside combat. Set the destination first. Join makes your name visible to members of the shared channel. You can still practice offline.'],
 ['places','All places','Search by name, zone or nickname. Select an exact entry from 139 places. My location uses your current zone. Map previews the selected entry. Choosing a place sends nothing.'],
 ['favourites','Favourites','Use Star to save a place. Open Favourites to filter the list and select Unstar to remove it. This example shows Ratchet in the Barrens.'],
 ['help','Help','Select the question mark or type /wuber help. Open the pickup lesson from here or check Privacy. Opening Help keeps your live session running.'],
 ['layout','Layout and size','Use Theme Studio → Layout to switch views, set the size from 80% to 120%, or toggle Motion, Familiar and Minimap. Reset look restores Classic at 100%.']
]],
['rider','Rider','Find a Warlock','Try /wuber network Ratchet with a willing driver. Joining, searching and whispering are separate actions. Phone uses a wait clock. Window shows a bar and a Request button for each row.',[
 ['home','Join the shared channel','Agree on the same realm, faction and location. Tap Join or Join test channel. If the seal says Join first, use the channel button below it.'],
 ['ready','Find drivers','Check the destination, then use Find drivers. The shared channel can see your character and destination. Available drivers at that spot can return an estimate.'],
 ['search','Asking drivers','Allow 10 seconds for replies. Searches are spaced 12 seconds apart, so the retry timer runs two seconds longer. Stop ends the search.'],
 ['drivers','Compare the waits','The gold marker on Phone shows your pick. Each number is a wait in minutes. Window shows a row per driver. Two riders ahead at three minutes each gives about nine minutes including you.'],
 ['draft-mode','Switch to Draft','Use One click to change modes. A normal Request attempts one real whisper. Draft lets you review it first. Double-check the name, especially when using a button on a Window row.'],
 ['draft','Your request · Draft','In WoW chat, press Enter to send or Escape to discard the draft. Opening a draft starts the cooldown, even if you cancel.'],
 ['asked','Your request · Chat tick','Wuber watches for the matching outgoing whisper for up to 60 seconds. The tick confirms it appeared on your side. Wait for a reply in chat. Done clears the local receipt.'],
 ['updated','Check a shorter wait','Choose Back to drivers. After the cooldown, run a new search to see the updated estimate. With one person ahead at three minutes each, the new wait is about six minutes.'],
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
 ['reply','Review the reply','Press Enter in WoW chat to send your reply, or Escape to leave the request open. Check the actual conversation before inviting anyone.'],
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
 ['inbox','Driver inbox · Private','On duty / Inbox opens a local listener. Off duty / Offers returns to offers. The displayed request format is an example. To appear in shared searches, use Drive and Go online.'],
 ['live-sm','Services · Setup','Use /wuber live SM to opt in to new matching English summon offers from the built-in Services channel. Switch to private whispers for a partner test.'],
 ['services','Services offers','Check that you joined Services in WoW. An offer ages out after 90 seconds without a new one. Confirm availability manually. Use Stop live to clear the view.']
]],
['practice','Practice','Try a pickup on your own','Quick ride on Phone and the Practice button on Window run the eight-second ride. Lesson opens the full six-step pickup. The in-game section shows the flight, the portal and the fare check.',[
 ['simulation','Simulated drivers','Type /wuber drivers Ironforge. Book Ember for a pickup, Mist for a decline or Cinder for a timeout. Ash is busy. The fold control previews the route.'],
 ['arrived','Ember · Arrival','Ember accepts at two seconds, reaches the arrival stage at five and finishes at eight. Use Select recap and Ctrl+C to copy the result. Nothing goes into Trips.'],
 ['declined','Mist · Declined','Mist declines after two seconds. Return to the driver list and select a different practice driver. No real player receives a request.'],
 ['timeout','Cinder · Timeout','Cinder gives no answer for 12 seconds. Check the recap, then choose Done or Ride again. This timer belongs to the simulation.'],
 ['together','Test together','Pick a fictional driver and choose Select plan. Copy with Ctrl+C and share it yourself. Each tester runs a separate simulation. Wuber does not post to Discord.']
]],
['eats','Eats & Trips','Practice an order or record a handoff','The Mage and payment in the tray are simulated. Bag checklist reads supported conjured items in your own inventory. Only Add trip creates a manual note.',[
 ['eats','Wuber Eats','Open /wuber eats. Tap Miarosalind’s row on Phone or Order on Window. The practice Mage offers stacks at 15 simulated silver each.'],
 ['eats-order','Your order','The tray starts with one water and no food. Use the plus and minus buttons for each item independently, up to six stacks each. These sample items are labeled level 55+.'],
 ['eats-both','Food and water together','One Conjured Crystal Water stack and one Conjured Cinnamon Roll stack total 30 simulated silver. Clear tray removes both. Order opens the recap.'],
 ['eats-receipt','Practice done','Check each quantity and the total. Edit order returns to the tray. Done resets it. No whispers, gold, trades or trip notes are created.'],
 ['bags','Bag checklist','Open /wuber bags. Refresh counts individual items from a fixed list of conjured food and water. Ordinary bread does not appear. Select one category, the desired stacks and a meeting place.'],
 ['trips','Trips · Empty','Open /wuber trips. Practice activity never appears here. Keep on device is off by default. Turn it on if you want up to 25 notes saved across sessions.'],
 ['record','Add trip','Choose a place, one task and Ride or Drive. From the checklist, Drive is preselected. Enter gold already exchanged or zero for free. The 4.7.0 journal does not retain stack counts.'],
 ['journal','Read a saved note','Check the role, task, place, time and fare. Totals come from your entries. Clear asks for a second confirmation. Use Privacy to copy your entries before clearing them.']
]],
['studio','Settings','Theme Studio, Quiet tools and Privacy','Open the gear on Phone or Studio on Window. Changing the look keeps your layout. If motion appears to be missing, check both the Motion switch and Quiet mode.',[
 ['studio','Themes','Compare 11 presets against your current look. The sample Request buttons are previews. They never send messages.'],
 ['preview-rx3','Preview RX3','Select a preset to compare contrast and controls. Try it on previews the look across Wuber. Apply makes it current and Cancel discards the preview.'],
 ['colours','Colours','Choose swatches or enter six hexadecimal digits for Accent and Base. Preview the result, then apply it. Import and Export let you share a theme code.'],
 ['slots','Saved looks','Save a copy of the applied theme in one of 12 device slots. Preview a stored look before applying it. Confirm before replacing an occupied slot.'],
 ['layout','Layout and motion','Select Phone or Window. Choose the size, then adjust Motion, Familiar and Minimap independently. If Quiet mode is active, motion stays suppressed.'],
 ['quiet','Quiet tools','Use /wuber quiet. Do not disturb pauses requests. Quiet mode reduces motion and notices. Familiar controls the imp. Ignored names can be restored here.'],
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
groups.push(['recording','In game','From the 4.7.0 test recording','These are cropped in-game captures. Some frames show practice or earlier behavior from the test build. The other sections use offline renders from the add-on’s test suite with fictional players.',footage])
const findings=[
 ['Accept and pickup progress','A 0.65-second guard makes Accept look unresponsive. The heading can lag behind the helpers and portal. Keep the protection, show when a button is ready and match the heading to each stage.','invite','Practice invite'],
 ['Driver status and search','A private listener can show LIVE while paused. A character with the wrong class still sees an estimate. Separate listening from readiness, make the empty inbox obvious and show one countdown at a time. Keep the existing search limits.','inbox','Private inbox'],
 ['Maps and destinations','Dragging Duskwood moves the preview. The plan is to restrict window dragging to the header and make the supported destinations easier to select on the map.','map','Duskwood map'],
 ['Themes and motion','Quiet mode was on before the theme comparison. It overrides Motion across themes. Show the effective setting in Theme Studio and compare the same replay with Quiet mode off.','quiet','Quiet tools'],
 ['Eats and trip history','The practice tray supports both items. The checklist and log took separate entries and lost the quantities. Carry independent food and water counts through one note with one total.','trips','Stormwind notes'],
 ['Inventory and levels','The tester had eight pieces of ordinary bread while the conjured counter read zero. Distinguish regular from conjured supplies, refresh as bags change and offer usable items to lower-level characters.','refresh','Bag counts'],
 ['Interface checks','The 4.7.0 branch records fixes for dark tab artwork, a briefly missing drake and a clipped recap. Recheck them in the game at 80%, 100% and 120% in both layouts.','arrived','Recorded recap']
]
const $id=id=>document.getElementById(id)
const modal=$id('shot'),grid=$id('screen-grid')
const get=(key)=>groups.find(g=>g[0]===key)||groups[0]
let chosen,mode='phone',position=0,origin,focused
const path=(id,layout,slug)=>['screens',id,layout,slug].filter(Boolean).join('/')
const file=(id,layout)=>'assets/470/'+(layout==='game'?'':'offline/')+(layout==='window'&&id!=='first'?'w-':'')+id+'.webp'
const label=v=>v==='game'?'In game':v==='window'?'Window':'Phone'
const caption=(id,layout)=>id==='first'?'First launch':layout==='game'?(id==='map'?'Map preview':id==='window'?'Window':'Phone'):label(layout)
const el=(tag,cls,txt)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(txt)n.textContent=txt;return n}
function link(target,cls,txt){const a=el('a',cls,txt);a.href='#'+target;return a}
for(const [title,desc,id,caption] of findings){
 const block=el('article','finding')
 block.dataset.keywords='4.8.0 4.7.0 update plans testing issues'
 block.append(el('h3','',title),el('p','',desc),link(path('recording','game',id),'',caption+' →'))
 $id('findings').append(block)
}
function results(){
 return groups.flatMap(([id,name,,,rows])=>rows.map(([slug,title,summary])=>({
  section:'screens',path:path(id,id==='recording'?'game':'phone',slug),title:name+' · '+title,summary,keywords:slug+' '+id+' '+(id==='recording'?'recording in game': 'phone window')+' 4.7.0'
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
 $id('shot-label').textContent=(mode==='game'?'In-game capture':'Offline example')+' · '+caption(slug,mode)+' · 4.7.0'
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
