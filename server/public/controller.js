'use strict';
const $=id=>document.getElementById(id);
const COLORS=['#ffbd69','#72d6ba','#8eafff','#ff8ab0']; // P1-P4, same as the game
const HOST_GRACE_S=30; // server keeps the room this long while the laptop reconnects (HOST_RECONNECT_MS)
const CHECK='<svg width="18" height="18" viewBox="0 0 20 20" aria-hidden="true"><path d="M4 10.5 L8.5 15 L16 6" stroke="currentColor" stroke-width="3.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const CLOCK='<svg width="18" height="18" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="7.5" fill="none" stroke="currentColor" stroke-width="2.5"/><path d="M10 6 V10.5 L13 12" stroke="currentColor" stroke-width="2.5" fill="none" stroke-linecap="round"/></svg>';
// Server join errors that get their own full screen instead of a line of text.
const JOIN_ERRORS={
  'Room not found':{art:'artNotFound',title:'Room not found',text:['No café is open with code ','. Check the big screen and try again.']},
  'Room full (4 players)':{art:'artFull',title:'Room is full',text:['All 4 aprons in ',' are taken. Wait for a seat to open, or join another room.']},
  'Round started. Only reconnecting players can join.':{art:'artStarted',title:'Round already started',text:['The baristas in ',' are mid-rush. Join once the host is back in the lobby.']},
};
let socket=null,code=null,number=0,role=null,phase='lobby',ready=false,retryTimer=null,hostAway=false,hostAwaySince=0,roster=[],joinError=null;
let displayName='';
let axes={x:0,y:0},action=false,sabotage=false;
let meeting={state:'idle',canCall:false};
let pendingVote=null;
const emergency=document.createElement('button');
emergency.type='button'; emergency.id='emergencyControl'; emergency.hidden=true;
emergency.innerHTML='<span class="emergencyIcon" aria-hidden="true">!</span><span>EMERGENCY<small>Call meeting</small></span>';
$('buttonZone').append(emergency);
let callPending=false, selectedVote=undefined;
emergency.onclick=()=>{
 if(!meeting.canCall||meeting.state!=='idle'||callPending||hostAway||socket?.readyState!==WebSocket.OPEN)return;
 callPending=true; emergency.disabled=true; send({type:'call_meeting'});
 setTimeout(()=>{callPending=false;renderMeeting();},900);
};
const ballot=document.createElement('section');
ballot.id='meetingBallot';ballot.hidden=true;ballot.setAttribute('aria-label','Emergency meeting');
document.body.append(ballot);
function meetingEl(tag,cls,content){const e=document.createElement(tag);if(cls)e.className=cls;if(content!==undefined)e.textContent=content;return e;}
function submitMeetingVote(target){
 if(meeting.state!=='voting'||!meeting.eligible||meeting.voted||pendingVote===meeting.meetingId||socket?.readyState!==WebSocket.OPEN)return;
 selectedVote=target;const id=meeting.meetingId;pendingVote=id;
 send({type:'vote',target,meetingId:id});renderMeeting();
 setTimeout(()=>{if(meeting.meetingId===id&&!meeting.voted&&pendingVote===id){pendingVote=null;renderMeeting();}},1500);
}
function renderMeeting(){
 const playing=!!code&&!hostAway&&phase==='playing';
 emergency.hidden=!playing||meeting.state!=='idle'||!meeting.canCall||meeting.eliminated||meeting.finished;
 emergency.disabled=callPending;
 ballot.hidden=!playing||(meeting.state==='idle'&&!meeting.eliminated&&!meeting.finished);
 if(ballot.hidden)return;
 const voting=meeting.state==='voting';
 const locked=meeting.voted||pendingVote===meeting.meetingId;
 const canVote=voting&&meeting.eligible&&!locked&&Number(meeting.seconds)>0;
 const title=voting?'Who is the impostor?':meeting.state==='result'?'Meeting results':meeting.finished?'Shift complete':'You were voted out';
 const panel=meetingEl('div','meetingShell');
 const header=meetingEl('header','meetingHeader');
 const heading=meetingEl('div','meetingHeading');
 heading.append(meetingEl('div','meetingEyebrow',voting?'EMERGENCY MEETING':'PandeMOOnium'),meetingEl('h2','',title));header.append(heading);
 if(voting||meeting.state==='result'){
 const time=meetingEl('div','meetingClock');time.append(meetingEl('strong','',`${Math.max(0,Number(meeting.seconds)||0)}s`),meetingEl('small','',voting?'TIME LEFT':'RESULT'));header.append(time);
 }
 panel.append(header);
 if(voting){
 const timer=meetingEl('div','meetingProgress');const fill=meetingEl('span');fill.style.width=`${Math.min(100,Math.max(0,Number(meeting.seconds)/30*100))}%`;timer.append(fill);panel.append(timer);
 panel.append(meetingEl('p','meetingInstruction',!meeting.eligible?'Spectating this meeting':meeting.voted?'Vote recorded. Waiting for the others…':locked?'Sending your vote…':'Discuss with your team, then choose one player.'));
 const grid=meetingEl('div','meetingGrid');
 for(const p of [...(meeting.candidates||[])].sort((a,b)=>a.number-b.number)){
 const card=meetingEl('button','meetingCard');card.type='button';card.disabled=!canVote;card.style.setProperty('--playerTint',COLORS[p.number-1]||COLORS[0]);
 const avatar=meetingEl('div','meetingAvatar');const img=meetingEl('img');img.alt='';img.src='/img/cow_idle.png';setCow(img,COLORS[p.number-1]||COLORS[0]);avatar.append(img);
 const meta=meetingEl('div','meetingMeta');meta.append(meetingEl('strong','',`${p.name||roster.find(r=>r.number===p.number)?.name||`Player ${p.number}`}${p.number===number?' (you)':''}`),meetingEl('small','',selectedVote===p.id&&locked?'Your selection':`P${p.number} · Café crew`));
 card.append(avatar,meta,meetingEl('span','meetingChoice',selectedVote===p.id&&locked?'✓':'›'));card.onclick=()=>submitMeetingVote(p.id);grid.append(card);
 }
 panel.append(grid);
 const footer=meetingEl('footer','meetingFooter');const skip=meetingEl('button','meetingSkip',selectedVote===null&&locked?'✓ Skip selected':'Skip vote');skip.type='button';skip.disabled=!canVote;skip.onclick=()=>submitMeetingVote(null);footer.append(skip,meetingEl('span','',meeting.voted?'Ballot locked': 'One vote per player'));panel.append(footer);
 }else{
 const result=meetingEl('div','meetingOutcome');result.append(meetingEl('div','meetingOutcomeIcon',meeting.state==='result'?'!':'☕'),meetingEl('h3','',meeting.state==='result'?meeting.result:'Watch the shared screen.'),meetingEl('p','',meeting.state==='result'?'Returning to the café shortly…':meeting.finished?'Thanks for playing!':'You are spectating the rest of the shift.'));panel.append(result);
 }
 ballot.replaceChildren(panel);
}

// Haptics. In the iOS app (ios/PandeMOOnium) the page talks to native haptics through
// window.webkit.messageHandlers.haptic; kinds: light, medium, heavy, select, success, warning, error,
// click (a firm tap: pickups, put-downs), rumble (mixer running, for `seconds`), rumble_soft (steamer),
// rumble_stop and done (stop + success).
// Android browsers fall back to vibrate; iPhone Safari has nothing.
const nativeHaptic=window.webkit?.messageHandlers?.haptic;
document.documentElement.classList.toggle('inApp',!!nativeHaptic);
function buzz(kind,seconds=0){
  kind=String(kind);seconds=Math.min(30,Math.max(0,Number(seconds)||0));
  if(nativeHaptic){try{nativeHaptic.postMessage({kind,seconds});}catch{}return;}
  if(typeof navigator.vibrate!=='function')return;
  try{
    if(kind==='rumble')navigator.vibrate(Math.round(seconds*1000));
    else if(kind==='rumble_soft'){const p=[];for(let t=0;t<seconds*1000;t+=120)p.push(40,80);navigator.vibrate(p);}
    else if(kind==='click')navigator.vibrate(20);
    else if(kind==='rumble_stop')navigator.vibrate(0);
    else if(kind==='done')navigator.vibrate([0,40,60,40]);
    else navigator.vibrate(kind==='heavy'||kind==='warning'?30:12);
  }catch{}
}
let lastPhase='lobby';
// "Try the controls": the in-round controller with no room, server or game. Presses fake the
// game's replies so the look and haptics can be checked: tap Interact = pickup tap,
// hold Interact = mixer rumble, hold Sabotage = steamer rumble.
let sandbox=false,sandboxHold=null;
function startSandbox(){
  sandbox=true;code='TEST';number=1;role='impostor';phase='playing';ready=true;hostAway=false;joinError=null;
  displayName=$('playerName').value.trim()||'You';
  roster=[{number:1,name:displayName,ready:true,connected:true}];
  meeting={state:'idle',canCall:false};
  ui();
}
const sandboxDown={};
function sandboxPress(kind,down){
  if(!sandbox||sandboxDown[kind]===down)return; // pointerup and lostpointercapture both fire: act once
  sandboxDown[kind]=down;
  // Hold (0.45 s) = start a machine: Interact = mixer, Sabotage = steamer. Tap Interact = pickup.
  if(down){clearTimeout(sandboxHold);sandboxHold=setTimeout(()=>{sandboxHold='machine';buzz(kind==='action'?'rumble':'rumble_soft',3);setTimeout(()=>buzz('done'),3000);},450);return;}
  if(sandboxHold!=='machine'){clearTimeout(sandboxHold);if(kind==='action')buzz('click');}
  sandboxHold=null;
}
let cooldownEnd=0,cooldownTotal=18; // sabotage cooldown, sent privately by the game
let uprightOk=false; // player chose to keep the phone upright for this round
const portrait=window.matchMedia('(orientation: portrait)');
const send=data=>{if(socket?.readyState===WebSocket.OPEN)socket.send(JSON.stringify(data));};
const key=room=>`pandemoonium:${room}`;
// Rejoin tokens live in localStorage: iPhones often wipe sessionStorage when Safari is backgrounded (#5).
// Wrapped in try/catch because private browsing can block storage.
const store={
  get:k=>{try{return localStorage.getItem(k)||'';}catch{return '';}},
  set:(k,v)=>{try{localStorage.setItem(k,v);}catch{}},
  del:k=>{try{localStorage.removeItem(k);}catch{}},
};
// Keep only the current room's token so old ones don't pile up.
function forgetOtherRooms(room){try{for(const k of Object.keys(localStorage))if(k.startsWith('pandemoonium:')&&k!==key(room)&&k!=='pandemoonium:last')localStorage.removeItem(k);}catch{}}
function input(){if(!code||phase!=='playing'||meeting.state!=='idle'||meeting.eliminated||meeting.finished)return;send({type:'input',...axes,action,sabotage});}
function release(){axes={x:0,y:0};action=false;sabotage=false;$('stick').style.transform='translate(-50%,-50%)';resetBase();for(const el of document.querySelectorAll('.pressed'))el.classList.remove('pressed');input();}

// --- Screens ---------------------------------------------------------------
function ui(){
  const inRoom=!!code;
  $('joinPanel').hidden=inRoom||!!joinError;
  $('errorPanel').hidden=inRoom||!joinError;
  $('controller').hidden=!inRoom;
  // The round is played sideways; everything before it stays upright.
  const playing=inRoom&&!hostAway&&phase==='playing';
  document.body.classList.toggle('playing',playing);
  if(phase!==lastPhase){if(phase==='playing'&&inRoom)buzz('success');lastPhase=phase;}
  $('controller').classList.toggle('playing',playing);
  $('rotateHint').hidden=!(playing&&portrait.matches&&!uprightOk);
  renderMeeting();
  if(!inRoom)return;
  document.documentElement.style.setProperty('--me',COLORS[number-1]||COLORS[0]);
  $('playerLabel').textContent=displayName||`Player ${number}`;
  $('roomLabel').textContent=code;
  for(const id of ['cow','miniCow'])setCow($(id),COLORS[number-1]||COLORS[0]);
  $('miniLabel').textContent=displayName||`P${number}`;
  $('controller').classList.toggle('dimmed',hostAway);
  $('hostPanel').hidden=!hostAway;
  $('readyPanel').hidden=hostAway||phase!=='lobby';
  $('playPanel').hidden=hostAway||phase!=='playing';
  $('sabotageBtn').hidden=role!=='impostor';
  $('buttonZone').classList.toggle('noSabotage',role!=='impostor');
  $('readyBtn').classList.toggle('on',ready);
  $('readyBtn').setAttribute('aria-pressed',String(ready));
  $('readyTitle').textContent=ready?'Ready!':"I'm Ready";
  $('readySub').textContent=ready?'Tap to undo':"Tap when you're set";
  // No role text on screen: anyone glancing at your phone would see it. (The Sabotage button is the only hint.)
  $('roleLabel').textContent=sandbox?'TEST · Hold to run a machine':'';
  $('roleLabel').classList.remove('impostor');
  renderRoster();
  tickHost();
}
function renderRoster(){
  const byNumber=new Map(roster.map(p=>[p.number,p]));
  $('roster').replaceChildren(...[1,2,3,4].map(n=>{
    const p=byNumber.get(n);
    const st=!p?'empty':!p.connected?'disc':p.ready?'ready':'joined';
    const el=document.createElement('div');
    el.className=`chip ${st}${n===number?' you':''}`;
    el.style.setProperty('--c',COLORS[n-1]);
    el.setAttribute('role','listitem');
    el.setAttribute('aria-label',`Player ${n}${n===number?' (you)':''}, ${{ready:'ready',joined:'not ready',empty:'open seat',disc:'reconnecting'}[st]}`);
    el.innerHTML=`<span></span>${st==='ready'?CHECK:st==='joined'?CLOCK:''}`;
    el.querySelector('span').textContent=p?.name||`P${n}`;
    if(p)el.setAttribute('aria-label',`${p.name}, Player ${n}, ${st}`);
    return el;
  }));
}
// Countdown ring while the laptop is reconnecting.
function tickHost(){
  if(!hostAway)return;
  const left=Math.max(0,HOST_GRACE_S-(Date.now()-hostAwaySince)/1000);
  $('hostSecs').textContent=Math.ceil(left);
  $('hostRing').setAttribute('stroke-dasharray',`${(289*left/HOST_GRACE_S).toFixed(1)} 289`);
}
function setHostAway(away){if(away&&!hostAway)hostAwaySince=Date.now();hostAway=away;}
function showJoinError(message,room){
  const e=JOIN_ERRORS[message];
  joinError=message;
  for(const id of ['artNotFound','artFull','artStarted'])$(id).hidden=id!==e.art;
  $('errorTitle').textContent=e.title;
  const c=document.createElement('span');c.className='mono';c.textContent=room;
  $('errorText').replaceChildren(e.text[0],c,e.text[1]);
  ui();
}
// Cows: the game's cow sprite recoloured to each player's colour with its mask, using the same
// maths as game/shaders/player_recolor.gdshader (the phone can't run Godot shaders).
// Until it's ready, the plain cream cow shows.
const COW_KEY=[1,0.953,0.890],COW_INK=[0.165,0.141,0.125],LUM=[0.2126,0.7152,0.0722];
const lum=c=>c[0]*LUM[0]+c[1]*LUM[1]+c[2]*LUM[2];
let cowPixels=null;const cowTints={}; // player colour -> image data URL
function recolorCow(hex){
  if(cowTints[hex])return cowTints[hex];
  const {w,h,src,mask}=cowPixels,out=new ImageData(w,h),d=out.data;
  const tint=[1,3,5].map(i=>parseInt(hex.slice(i,i+2),16)/255),lKey=lum(COW_KEY),lInk=lum(COW_INK);
  for(let p=0;p<d.length;p+=4){
    let px=[src[p]/255,src[p+1]/255,src[p+2]/255];const m=mask[p]/255;
    if(m>0){
      // Keep each pixel's brightness but move it onto the tint: darker fades to the outline, lighter to white.
      const l=lum(px);let rc;
      if(l<=lKey){const t=Math.min(1,Math.max(0,(l-lInk)/(lKey-lInk)));rc=COW_INK.map((v,k)=>v+(tint[k]-v)*t);}
      else{const u=Math.min(1,Math.max(0,(l-lKey)/(1-lKey)));rc=tint.map(v=>v+(1-v)*u);}
      px=px.map((v,k)=>v+(rc[k]-v)*m);
    }
    d[p]=px[0]*255;d[p+1]=px[1]*255;d[p+2]=px[2]*255;d[p+3]=src[p+3];
  }
  const c=document.createElement('canvas');c.width=w;c.height=h;c.getContext('2d').putImageData(out,0,0);
  return cowTints[hex]=c.toDataURL();
}
function setCow(img,hex){if(cowPixels&&img.dataset.tint!==hex){img.src=recolorCow(hex);img.dataset.tint=hex;}}
function loadImage(url){return new Promise((ok,fail)=>{const i=new Image();i.onload=()=>ok(i);i.onerror=fail;i.src=url;});}
function readPixels(img){const c=document.createElement('canvas');c.width=img.naturalWidth;c.height=img.naturalHeight;const g=c.getContext('2d');g.drawImage(img,0,0);return g.getImageData(0,0,c.width,c.height).data;}
Promise.all([loadImage('/img/cow_idle.png'),loadImage('/img/cow_idle_mask.png')]).then(([cow,mask])=>{
  cowPixels={w:cow.naturalWidth,h:cow.naturalHeight,src:readPixels(cow),mask:readPixels(mask)};
  document.querySelectorAll('.cows img').forEach((img,i)=>setCow(img,COLORS[i]));
  ui();
}).catch(()=>{}); // keep the cream cow if anything fails

// --- Connection --------------------------------------------------------------
function openRoom(room){
  if(socket){socket.onclose=null;socket.close();}
  $('joinStatus').textContent='Connecting…';
  socket=new WebSocket(`${location.protocol==='https:'?'wss':'ws'}://${location.host}/ws`);
  socket.onopen=()=>send({type:'join_room',code:room,token:store.get(key(room)),name:$('playerName').value.trim()});
  socket.onmessage=event=>{
    const m=JSON.parse(event.data);
    if(m.type==='joined') {setHostAway(m.hostConnected===false);joinError=null;code=m.code;number=m.number;displayName=m.name||`Player ${number}`;store.set('pm:playerName',$('playerName').value.trim());role=m.role||null;phase=m.phase||'lobby';store.set(key(code),m.token);store.set('pandemoonium:last',code);forgetOtherRooms(code);$('roomCode').value=code;$('joinStatus').textContent='';$('status').textContent='';ui();input();}
    else if(m.type==='players') {phase=m.phase||phase;roster=m.players||[];const me=roster.find(p=>p.number===number);if(me){ready=me.ready;displayName=me.name||displayName;}ui();}
    else if(m.type==='meeting_state'){if(m.meetingId!==meeting.meetingId){pendingVote=null;selectedVote=undefined;if(m.state==='voting')buzz('warning');}callPending=false;meeting=m;if(m.state!=='idle'||m.eliminated||m.finished)release();renderMeeting();}
    else if(m.type==='role'){role=m.role;cooldownEnd=0;ui();}
    else if(m.type==='game_event'){if(phase!=='playing')$('status').textContent=m.event;} // no text hints during a round
    else if(m.type==='sabotage_cooldown'){cooldownTotal=Math.max(1,Number(m.total)||18);cooldownEnd=Date.now()+Math.max(0,Number(m.seconds)||0)*1000;sabotage=false;$('sabotageBtn').classList.remove('pressed');tickCooldown();}
    else if(m.type==='haptic'){buzz(m.kind,m.seconds);} // from the game, via to_player
    else if(m.type==='room_closed'){forget(code);disconnect('Host closed the room.');}
    else if(m.type==='host_disconnected'){buzz('rumble_stop');setHostAway(true);release();ui();}
    else if(m.type==='host_reconnected'){setHostAway(false);ui();}
    else if(m.type==='error'){
      if(m.message==='Room not found'){forget(code||room);if(code){disconnect('That room has closed. Enter a new code.');return;}}
      if(!code&&JOIN_ERRORS[m.message]){const old=socket;socket=null;if(old){old.onclose=null;old.close();}$('joinStatus').textContent='';showJoinError(m.message,room);return;}
      $('joinStatus').textContent=m.message;$('status').textContent=m.message;
    }
  };
  socket.onclose=()=>{if(code){release();$('status').textContent='Connection lost. Reconnecting…';clearTimeout(retryTimer);retryTimer=setTimeout(()=>openRoom(code),1300);}else $('joinStatus').textContent='Server disconnected.';};
  socket.onerror=()=>{$('joinStatus').textContent='Could not reach the server.';};
}
function forget(room){if(!room)return;store.del(key(room));if(store.get('pandemoonium:last')===room)store.del('pandemoonium:last');}
function disconnect(message){buzz('rumble_stop');sandbox=false;clearTimeout(sandboxHold);sandboxHold=null;meeting={state:'idle',canCall:false};pendingVote=null;selectedVote=undefined;callPending=false;hostAway=false;uprightOk=false;cooldownEnd=0;const old=socket;socket=null;clearTimeout(retryTimer);release();code=null;role=null;phase='lobby';ready=false;roster=[];ui();$('joinStatus').textContent=message;if(old){old.onclose=null;old.close();}}

// --- Join form -----------------------------------------------------------------
$('playerName').value=store.get('pm:playerName');
const validCode=v=>/^[A-F0-9]{6}$/.test(v);
$('roomCode').addEventListener('input',()=>{const v=$('roomCode').value.toUpperCase().replace(/[^A-F0-9]/g,'').slice(0,6);if(v!==$('roomCode').value)$('roomCode').value=v;$('joinBtn').disabled=!validCode(v);});
$('joinForm').addEventListener('submit',e=>{e.preventDefault();const room=$('roomCode').value.trim().toUpperCase();if(!validCode(room)){$('joinStatus').textContent='Enter the six-character room code.';return;}openRoom(room);});
$('retryBtn').onclick=()=>{joinError=null;$('roomCode').value='';$('joinBtn').disabled=true;ui();$('roomCode').focus();};
$('uprightBtn').onclick=()=>{uprightOk=true;ui();};
portrait.addEventListener('change',()=>{release();ui();});
$('readyBtn').onclick=()=>{buzz('select');send({type:'ready',ready:!ready});};
$('leaveBtn').onclick=()=>{if(sandbox){disconnect('');return;}if(phase==='playing'&&!window.confirm('Leave the round? You can rejoin with the same room code.'))return;send({type:'leave_room'});forget(code);disconnect('Left room.');};

// --- Controls --------------------------------------------------------------------
// Floating joystick: touch anywhere in the left zone and the stick appears under the thumb.
// It stays put while dragging; past its edge the knob just holds at full tilt.
const zone=$('stickZone'),joystick=$('joystick'),stick=$('stick');let activePointer=null,base=null;
function resetBase(){base=null;joystick.style.left='';joystick.style.top='';joystick.classList.remove('active');}
function movePointer(e){
  if(!base)return;
  const z=zone.getBoundingClientRect(),reach=(joystick.offsetWidth-stick.offsetWidth)/2;
  const dx=e.clientX-z.left-base.x,dy=e.clientY-z.top-base.y,dist=Math.max(1,Math.hypot(dx,dy)),scale=Math.min(1,dist/reach);
  axes={x:dx/dist*scale,y:dy/dist*scale};
  stick.style.transform=`translate(calc(-50% + ${axes.x*reach}px),calc(-50% + ${axes.y*reach}px))`;
  input();
}
zone.onpointerdown=e=>{
  if(meeting.state!=='idle'||meeting.eliminated||meeting.finished)return;
  if(activePointer!==null)return;
  e.preventDefault();activePointer=e.pointerId;zone.setPointerCapture(e.pointerId);
  buzz('light');joystick.classList.add('active');zone.classList.add('used'); // 'active' first: no slide-in animation
  const z=zone.getBoundingClientRect(),r=joystick.offsetWidth/2;
  base={x:Math.min(Math.max(e.clientX-z.left,r),z.width-r),y:Math.min(Math.max(e.clientY-z.top,r),z.height-r)};
  joystick.style.left=`${base.x}px`;joystick.style.top=`${base.y}px`;
  movePointer(e);
};
zone.onpointermove=e=>{if(e.pointerId===activePointer)movePointer(e);};
function stopPad(e){if(e.pointerId!==activePointer)return;activePointer=null;resetBase();axes={x:0,y:0};stick.style.transform='translate(-50%,-50%)';input();}
zone.onpointerup=stopPad;zone.onpointercancel=stopPad;zone.onlostpointercapture=stopPad;
function bindPress(id,set){const b=$(id);b.onpointerdown=e=>{if(meeting.state!=='idle'||meeting.eliminated||meeting.finished)return;e.preventDefault();b.setPointerCapture(e.pointerId);set(true);b.classList.add('pressed');if(b.dataset.haptic!=='none')buzz(b.dataset.haptic||'medium');input();};const up=()=>{set(false);b.classList.remove('pressed');input();};b.onpointerup=up;b.onpointercancel=up;b.onlostpointercapture=up;}
bindPress('actionBtn',v=>{action=v;sandboxPress('action',v);});bindPress('sabotageBtn',v=>{sabotage=v;sandboxPress('sabotage',v);});
if(location.hash==='#try')startSandbox(); // open /#try to test the controls without a room
window.addEventListener('blur',release);document.addEventListener('visibilitychange',()=>{if(document.hidden)release();});document.addEventListener('contextmenu',e=>e.preventDefault());
// Sabotage button: faded with a shrinking clock sweep until it is available again.
function tickCooldown(){const left=Math.max(0,cooldownEnd-Date.now());const b=$('sabotageBtn');b.classList.toggle('cooling',left>0);b.style.setProperty('--cool',(left/(cooldownTotal*1000)).toFixed(3));}
setInterval(input,100);setInterval(tickHost,250);setInterval(tickCooldown,100);ui();
// Stop double-tap and pinch zoom. CSS touch-action covers most browsers; older iOS Safari
// still zooms on a quick second tap or a pinch, so cancel those here (inputs still work).
let lastTouchEnd=0;
document.addEventListener('touchend',e=>{const now=Date.now();if(now-lastTouchEnd<350&&!e.target.closest('input'))e.preventDefault();lastTouchEnd=now;},{passive:false});
for(const g of ['gesturestart','gesturechange'])document.addEventListener(g,e=>e.preventDefault());
// After Safari reloads the tab, pre-fill the last room so the player just taps Join to get their slot back.
if(store.get('pandemoonium:last')){$('roomCode').value=store.get('pandemoonium:last');$('joinBtn').disabled=!validCode($('roomCode').value);}
