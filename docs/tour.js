'use strict';
const $ = (s) => document.querySelector(s);
const districts = [
  ['mistwood', '雾脊林道', '423', '#deff38'],
  ['skyshore', '断云天路', '515', '#8bf4de'],
  ['frostline', '冰川隘口', '429', '#91d6ff'],
  ['mesa', '落日石门', '446', '#ffac67']
];
const buttons = [...document.querySelectorAll('.regions button')];
const preview = $('.world video');
const replay = $('#replay');
const onboard = $('#replay video');
const pause = $('#pause');
let motion = !matchMedia('(prefers-reduced-motion: reduce)').matches && !navigator.connection?.saveData;
let atTop = true;
let selected;
function displayState(){
  const paused = preview.paused || !motion;
  const state = paused ? '播放赛区预览' : '暂停预览';
  pause.title = state;
  pause.setAttribute('aria-label',state);
  pause.querySelector('path').setAttribute('d',paused ? 'M6 4v16l14-8z' : 'M6 4h4v16H6zM14 4h4v16h-4z');
}
function updateMovie(){
  if(!atTop || !motion || replay.open){preview.pause();displayState();return;}
  if(!preview.hasAttribute('src')) preview.src = `media/${selected}.mp4?v=032`;
  preview.play().catch(displayState);
}
function select(index){
  const [key,title,height,tint]=districts[index];
  if(selected===key)return;
  selected=key;
  buttons.forEach((b,k)=>b.setAttribute('aria-pressed',String(k===index)));
  document.documentElement.style.setProperty('--accent',tint);
  $('#name').textContent=title;
  $('#stats').textContent=`2.40 KM　/　↓ ${height} M`;
  preview.classList.remove('show');
  preview.pause(); preview.removeAttribute('src');
  $('.scene').src=preview.poster=`media/${key}.webp`;
  preview.load();updateMovie();
}
preview.addEventListener('playing',()=>{preview.classList.add('show');displayState()});
preview.addEventListener('pause',displayState);
preview.addEventListener('error',()=>{preview.classList.remove('show');displayState()});
buttons.forEach((b,k)=>{
  b.addEventListener('click',()=>select(k));
  b.addEventListener('keydown',e=>{
    if(!['ArrowLeft','ArrowRight'].includes(e.key))return;
    const next=(k+(e.key==='ArrowRight'?1:3))%4;
    e.preventDefault(); buttons[next].focus();select(next);
  });
});
pause.addEventListener('click',()=>{motion=preview.paused;updateMovie()});
// The decorative hero may crop on narrow screens; this player always shows
// the full 16:9 frame, including all four corners of the in-game display.
$('#watch').addEventListener('click',()=>{
  preview.pause();
  $('#replay-name').textContent=$('#name').textContent+'  /  实机预览';
  replay.showModal();
  onboard.src=`media/${selected}.mp4?v=032`;
  onboard.play().catch(()=>{ /* Native controls are available for manual play. */ });
});
replay.addEventListener('close',()=>{
  onboard.pause();onboard.removeAttribute('src');onboard.load();
  updateMovie();
});
select(1);
if('IntersectionObserver' in window)new IntersectionObserver(entries=>{atTop=entries[0].isIntersecting;updateMovie()}).observe($('.world'));
$('#share').addEventListener('click',async e=>{
  const b=e.currentTarget;
  const dest=new URL('./',location.href).href+'#downloads';
  try{await navigator.clipboard.writeText(dest);b.textContent='已复制下载页链接';setTimeout(()=>{b.textContent='复制下载页链接'},2200)}
  catch{window.prompt('请复制下载地址',dest)}
});
