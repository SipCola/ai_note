window.SwordSplash=(()=>{
  const host=document.createElement('div')
  host.id='ss-opening'
  host.innerHTML=`<canvas aria-hidden="true"></canvas>
    <section id="ss-start" aria-label="星火镇 · 开炉">
          <div class="ss-brand"><div class="ss-title">铸剑大师</div><div class="ss-gem"><i></i>◆<i></i></div></div>
          <div class="ss-loading">
            <div class="ss-blade" aria-label="资源加载" role="progressbar" aria-valuenow="0" aria-valuemin="0" aria-valuemax="100"><span class="ss-metal"><span class="ss-fill"><b></b></span></span><i></i><em></em></div>
            <div class="ss-status"><span>正在点燃炉火</span><strong>0%</strong></div>
          </div>
        </section>`
  document.body.append(host)
  const art=host.querySelector('canvas'), draw=forgeArt(art.getContext('2d'))
  const blade=host.querySelector('.ss-blade'), note=host.querySelector('.ss-status span')
  const pct=host.querySelector('.ss-status strong')
  let frame, tick=-1, percent=0
  function paint(ms){
    const next=Math.floor(ms/110)
    if(next!==tick){
      tick=next
      draw(art.width,art.height,ms/1000)
    }
    frame=requestAnimationFrame(paint)
  }
  function resize(){
    const h=innerWidth>innerHeight?182:268
    art.height=h
    art.width=Math.max(1,Math.round(h*innerWidth/Math.max(innerHeight,1)))
    draw(art.width,h,performance.now()/1000)
  }
  function progress(loaded,total){
    if(total<=0)return
    percent=Math.max(percent,Math.min(100,Math.floor(100*loaded/total)))
    host.style.setProperty('--ember',percent+'%')
    host.classList.toggle('ss-loaded',percent===100)
    blade.setAttribute('aria-valuenow',percent)
    pct.textContent=percent+'%'
    if(percent===100)note.textContent='正在读取进度'
  }
  function finish(){
    cancelAnimationFrame(frame)
    window.removeEventListener('resize',resize)
    host.remove()
    window.SwordSplash=null
  }
  window.addEventListener('resize',resize)
  resize()
  if(!matchMedia('(prefers-reduced-motion: reduce)').matches)paint(0)
  return {progress,finish}
})()
