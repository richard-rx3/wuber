'use strict'
// Interactive guide to the filmed test. Everything here stays in the browser.
const guide=(()=>{
 const byId=id=>document.getElementById(id)
 const all=q=>Array.from(document.querySelectorAll(q))
 const roles=all('[data-role]'), handset=byId('handset'), target=byId('guide-target')
 const movie=byId('movie'), player=byId('player'), cues=byId('cues'), chapters=byId('chapters')
 const assets='assets/videos/Wuber-RX3-4.8.0-'
 const version='?v=480setup1'
 const roleNames={setup:'Setup',rider:'Rider',driver:'Driver',eats:'Eats'}
 const cuts=walkthrough.cuts
 let role='setup',step=0,cut=null,pendingTime=null,chapter=-1,captionUrl=null
 function showStep(nextRole,index){
  role=Object.hasOwn(roleNames,nextRole)?nextRole:'setup'
  const steps=walkthrough.steps[role]
  step=Number.isInteger(index)&&index>=0&&index<steps.length?index:0
  const [image,title,body,[x,y,w,h]]=steps[step]
  const last=step===steps.length-1
  roles.forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.role===role)))
  const watch=byId('watch-guide')
  watch.href='#screens/'+role
  watch.textContent='Compare Phone and Window'
  byId('guide-step').textContent=title
  byId('guide-caption').textContent=body
  byId('guide-back').disabled=step===0
  byId('guide-next').textContent=last?'Restart':'Next'
  byId('guide-count').textContent=(step+1)+' / '+steps.length
  handset.alt=roleNames[role]+' screen. '+title+'.'
  handset.src='assets/480/'+image+'.webp'+version
  Object.assign(target.style,{
   left:100*x/376+'%',top:100*y/657+'%',width:100*w/376+'%',height:100*h/657+'%',
   borderRadius:(h<62?40:14)+'px'
  })
  target.setAttribute('aria-label',title+'. '+(last?'Restart the demo':'Continue the demo'))
  if(!last){
   const upcoming=new Image()
   upcoming.src='assets/480/'+steps[step+1][0]+'.webp'+version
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
 showStep('setup',0)

 const time=s=>Math.floor(s/60)+':'+String(Math.floor(s)%60).padStart(2,'0')+(s%1?'.5':'')
 const routeFor=id=>id==='wide'?'videos':'videos/'+id
 function highlight(){
  if(!cut)return
  const spec=cuts[cut], at=movie.currentTime+.001
  let index=0
  while(index+1<spec.lines.length&&spec.lines[index+1][0]<=at)index++
  if(index===chapter)return
  chapter=index
  for(const parent of [cues,chapters]){
   parent.querySelectorAll('button').forEach((b,i)=>b.setAttribute('aria-current',String(i===index)))
  }
  byId('prev-cue').disabled=index===0
  byId('next-cue').disabled=index===spec.lines.length-1
  byId('cue-title').textContent=(index+1)+' / '+spec.lines.length+'   ·   '+spec.chapters[index][1]
  byId('cue-text').textContent=spec.lines[index][1]
 }
 function advanceChapter(delta){
  const line=cut&&cuts[cut].lines[chapter+delta]
  if(line)jump(line[0])
 }
 byId('prev-cue').onclick=()=>advanceChapter(-1)
 byId('next-cue').onclick=()=>advanceChapter(1)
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
  chapter=-1
  pendingTime=null
  movie.pause()
  movie.replaceChildren()
  if(captionUrl){URL.revokeObjectURL(captionUrl);captionUrl=null}
  byId('player-feedback').textContent=''
  const practice=byId('try-controls')
  practice.href=spec.role==='practice'?'#screens/practice':id==='window'?'#screens/rider/window':'#quick-setup/'+spec.role+'/1'
  practice.querySelector('span').textContent=spec.role==='practice'?'Explore practice rides':id==='window'?'View Window screens':'Try the '+roleNames[spec.role].toLowerCase()+' controls'
  byId('movie-title').textContent=spec.title
  byId('movie-detail').textContent=spec.detail
  movie.setAttribute('aria-label',spec.title)
  player.classList.toggle('portrait',spec.portrait)
  movie.poster=stem+'.webp'+version
  movie.preload='metadata'
  movie.src=stem+'.mp4'+version
  byId('get-movie').href=movie.src
  const cc=document.createElement('track')
  // Browsers restrict caption files when the guide opens directly from disk.
  // Serve that same verified English track in memory for offline copies.
  if(location.protocol==='file:')captionUrl=URL.createObjectURL(new Blob([spec.localTrack],{type:'text/vtt'}))
  Object.assign(cc,{kind:'captions',label:'English',srclang:'en',src:captionUrl||stem+'.vtt'+version,default:showCaptions})
  movie.append(cc)
  if(showCaptions)cc.track.mode='showing'
  movie.load()
  byId('get-text').href=stem+'.vtt'+version
  all('[data-cut]').forEach(el=>el.setAttribute('aria-current',String(el.dataset.cut===id)))
  cues.replaceChildren(...spec.lines.map(pair=>{
   const li=document.createElement('li')
   li.append(timedButton(pair))
   return li
  }))
  chapters.replaceChildren(...spec.chapters.map(timedButton))
  chapter=-1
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
   rows.push({section:'videos',path:routeFor(id),title:info.title+' · 4.8.0',summary:info.detail,keywords:info.file+' '+info.role+' video clip'})
   info.lines.forEach(([at,summary],i)=>{
    const label=info.chapters[i][1]
    rows.push({section:'videos',path:'videos/'+id+'/'+at,title:info.title+' · '+time(at)+' · '+label,summary,keywords:'video transcript '+label+' '+info.role})
   })
  }
  for(const [name,steps] of Object.entries(walkthrough.steps)){
   steps.forEach(([,title,summary],i)=>rows.push({section:'quick-setup',path:'quick-setup/'+name+'/'+(i+1),title:roleNames[name]+' · '+title,summary,keywords:'phone live screens walkthrough'}))
  }
  return rows.sort((a,b)=>Number(a.section==="videos")-Number(b.section==="videos"))
 }
 return {open,results,pause:()=>movie.pause()}
})()

