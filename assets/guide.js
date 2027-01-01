'use strict'
// Interactive guide to the filmed test. Everything here stays in the browser.
const guide=(()=>{
 const byId=id=>document.getElementById(id)
 const all=q=>Array.from(document.querySelectorAll(q))
 const roles=all('[data-role]'), handset=byId('handset'), target=byId('guide-target')
 const movie=byId('movie'), player=byId('player'), cues=byId('cues'), chapters=byId('chapters')
 const assets='assets/videos/Wuber-RX3-4.6.0-'
 const version='?v=460ls3'
 const roleNames={rider:'Rider',driver:'Driver',eats:'Eats'}
 const cuts={
  eats:{file:'Eats',title:'Wuber Eats practice',detail:'24 seconds · Vertical · Silent with captions',lines:walkthrough.eats},
  wide:{file:'YouTube',title:'Which tap sends it?',detail:'24 seconds · Landscape · Music and captions',lines:walkthrough.brief},
  short:{file:'Short',title:'Request and reply',detail:'24 seconds · Vertical · Music and captions',lines:walkthrough.brief},
  tour:{file:'Preview',title:'Two phones, one ride',detail:'79 seconds · Vertical · Silent with captions',lines:walkthrough.tour}
 }
 const chapterList={
  eats:[[0,'Try the tabs'],[3.5,'Open Eats'],[7,'Choose a Mage'],[10,'Add food'],[13,'Review the total'],[16.5,'Clear the order'],[19.5,'Open Bag checklist']],
  brief:[[0,'The Ratchet request'],[3,'Join the channel'],[6,'Find drivers'],[9,'Read a wait estimate'],[12.5,'Send one request'],[16.5,'Accept and reply'],[20.5,'Check WoW chat']],
  tour:[[0,'Meet the players'],[3,'Check in as a driver'],[9.5,'Set a nine-minute wait'],[17,'Go online'],[20.5,'Open rider search'],[27,'Find drivers'],[34,'Choose Draft mode'],[40.5,'Send and check the tick'],[47.5,'Reply as the driver'],[57,'Change the wait'],[66,'Pause or stop'],[72,'Check in again'],[75,'Leave the channel']]
 }
 let role='rider',step=0,cut=null,pendingTime=null
 function showStep(nextRole,index){
  role=Object.hasOwn(roleNames,nextRole)?nextRole:'rider'
  const steps=walkthrough.steps[role]
  step=Number.isInteger(index)&&index>=0&&index<steps.length?index:0
  const [image,title,body,[x,y,w,h]]=steps[step]
  const last=step===steps.length-1
  roles.forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.role===role)))
  const watch=byId('watch-guide')
  watch.href=role==='eats'?'#videos/eats':role==='driver'?'#videos/tour/3':'#videos'
  watch.textContent=role==='eats'?'Watch the Eats guide':role==='driver'?'Watch the driver guide':'Watch the rider guide'
  byId('guide-step').textContent=title
  byId('guide-caption').textContent=body
  byId('guide-back').disabled=step===0
  byId('guide-next').textContent=last?'Restart':'Next'
  byId('guide-count').textContent=(step+1)+' / '+steps.length
  handset.alt=roleNames[role]+' screen. '+title+'.'
  handset.src='assets/guide/'+image+'.webp'+version
  Object.assign(target.style,{
   left:100*x/376+'%',top:100*y/657+'%',width:100*w/376+'%',height:100*h/657+'%',
   borderRadius:(h<62?40:14)+'px'
  })
  target.setAttribute('aria-label',title+'. '+(last?'Restart the demo':'Continue the demo'))
  if(!last){
   const upcoming=new Image()
   upcoming.src='assets/guide/'+steps[step+1][0]+'.webp'+version
  }
 }
 function move(nextRole,index){
  showStep(nextRole,index)
  try{history.replaceState(null,'','#quick-setup/'+role+'/'+(step+1))}catch{}
  const box=byId('phone-guide').getBoundingClientRect()
  if(box.top<65||box.top>window.innerHeight/2)byId('phone-guide').scrollIntoView({block:'start'})
 }
 roles.forEach(button=>button.onclick=()=>move(button.dataset.role,0))
 byId('guide-back').onclick=()=>move(role,step-1)
 byId('guide-next').onclick=target.onclick=()=>move(role,step+1)
 showStep('rider',0)

 const time=s=>Math.floor(s/60)+':'+String(Math.floor(s)%60).padStart(2,'0')+(s%1?'.5':'')
 const routeFor=id=>id==='wide'?'videos':'videos/'+id
 function highlight(){
  for(const parent of [cues,chapters]){
   const buttons=Array.from(parent.querySelectorAll('button'))
   const active=buttons.filter(b=>Number(b.dataset.time)<=movie.currentTime+.01).pop()
   for(const el of buttons)el.setAttribute('aria-current',active===el?'true':'false')
  }
 }
 function seek(seconds,play){
  if(!Number.isFinite(seconds)||seconds<0||!cut)return
  const rows=cuts[cut].lines
  if(!rows.some(row=>row[0]===seconds))return
  if(movie.readyState>=1){
   movie.currentTime=seconds
   pendingTime=null
  }else pendingTime=seconds
  if(play)movie.play().catch(error=>{
   if(error.name!=='AbortError')byId('player-feedback').textContent='Press Play in the video or open the MP4 below.'
  })
 }
 function jump(seconds){
  seek(seconds,true)
  try{history.replaceState(null,'','#videos/'+cut+'/'+seconds)}catch{}
  player.scrollIntoView({block:'center'})
  movie.focus({preventScroll:true})
 }
 function timedButton([seconds,label]){
  const b=document.createElement('button'),stamp=document.createElement('span')
  b.type='button'
  b.dataset.time=seconds
  stamp.textContent=time(seconds)
  b.append(stamp,document.createTextNode(label))
  b.onclick=()=>jump(seconds)
  return b
 }
 function selectCut(id){
  if(!Object.hasOwn(cuts,id))id='wide'
  if(id===cut)return
  const spec=cuts[id],stem=assets+spec.file
  const showCaptions=movie.textTracks[0]?.mode==='showing'
  cut=id
  pendingTime=null
  movie.pause()
  movie.replaceChildren()
  byId('player-feedback').textContent=''
  const practice=byId('try-controls')
  practice.href=id==='eats'?'#quick-setup/eats/1':'#quick-setup/driver/1'
  practice.querySelector('span').textContent=id==='eats'?'Try a practice order':'Try the driver controls'
  byId('movie-title').textContent=spec.title
  byId('movie-detail').textContent=spec.detail
  movie.setAttribute('aria-label',spec.title)
  player.classList.toggle('portrait',id!=='wide')
  movie.poster=stem+'.webp'+version
  movie.preload='metadata'
  movie.src=stem+'.mp4'+version
  byId('get-movie').href=movie.src
  const cc=document.createElement('track')
  Object.assign(cc,{kind:'captions',label:'English',srclang:'en',src:stem+'.vtt'+version,default:showCaptions})
  movie.append(cc)
  if(showCaptions)cc.track.mode='showing'
  movie.load()
  byId('get-text').href=cc.src
  all('[data-cut]').forEach(el=>el.setAttribute('aria-current',String(el.dataset.cut===id)))
  cues.replaceChildren(...spec.lines.map(pair=>{
   const li=document.createElement('li')
   li.append(timedButton(pair))
   return li
  }))
  chapters.replaceChildren(...(chapterList[id]||chapterList.brief).map(timedButton))
  highlight()
 }
 movie.addEventListener('loadedmetadata',()=>{if(pendingTime!==null)seek(pendingTime,false)})
 movie.addEventListener('timeupdate',highlight)
 movie.addEventListener('error',()=>{byId('player-feedback').textContent='Playback is unavailable here. Download the MP4 or read the timed transcript.'})
 function open(path){
  const [section,detail,at]=path.split('/')
  if(section!=='videos')movie.pause()
  if(section==='videos'){
   selectCut(detail||'wide')
   if(at!==undefined)seek(Number(at),false)
  }
  if(section==='quick-setup'&&detail)showStep(detail,Number(at||1)-1)
 }
 function results(){
  const rows=[]
  for(const [id,info] of Object.entries(cuts)){
   rows.push({section:'videos',path:routeFor(id),title:info.title,summary:info.detail,keywords:id+' '+info.file+' video clip '+(id==='eats'?'animated tabs mage food water bag checklist':id==='tour'?'full walkthrough driver rider':'request whisper accept')})
  }
  for(const [at,summary] of walkthrough.eats){
   const label=chapterList.eats.find(pair=>pair[0]===at)?.[1]||''
   rows.push({section:'videos',path:'videos/eats/'+at,title:'Wuber Eats practice · '+time(at),summary,keywords:'video transcript '+label})
  }
  for(const [at,summary] of walkthrough.tour){
   const label=chapterList.tour.find(pair=>pair[0]===at)?.[1]||''
   const related=at===44?'matching outgoing line receipt tick':at===57?'edit wait update queue':''
   rows.push({section:'videos',path:'videos/tour/'+at,title:'Two phones, one ride · '+time(at),summary,keywords:'video transcript '+label+' '+related})
  }
  for(const [at,summary] of walkthrough.brief){
   const label=chapterList.brief.find(pair=>pair[0]===at)?.[1]||''
   rows.push({section:'videos',path:'videos/wide/'+at,title:'Which tap sends it? · '+time(at),summary,keywords:'video transcript short '+label})
  }
  for(const [name,steps] of Object.entries(walkthrough.steps)){
   steps.forEach(([,title,summary],i)=>rows.push({section:'quick-setup',path:'quick-setup/'+name+'/'+(i+1),title:roleNames[name]+' · '+title,summary,keywords:'phone live screens walkthrough'}))
  }
  return rows
 }
 return {open,results,pause:()=>movie.pause()}
})()
