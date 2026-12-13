const fs = require('node:fs');
const path = require('node:path');
const root = process.cwd();
const mods = 'C:/Users/20112/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules';
const { Marked } = require(path.join(mods,'marked'));
const { chromium } = require(path.join(mods,'playwright'));
const source = path.join(root,'tmp/pdfs/刘伟臣-宠物电商AI开发简历-十一个项目-概览同步.md');
const outdir = path.join(root,'output/宠物电商简历');
const stem = '刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-十一个项目';
const esc = s => s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
(async()=>{
 const md=fs.readFileSync(source,'utf8').replace(/^\uFEFF/,'');
 const viz=await require(path.join(mods,'@viz-js/viz')).instance();
 let graphCount=0;
 const parser=new Marked({renderer:{code({lang,text}){
  if(lang!=='graphviz')return false;
  const name=/digraph\s+(\w+)/.exec(text)[1];
  const svg=viz.renderString(text,{format:'svg',engine:name==='overview'?'nop2':'dot'}).replace(/^[\s\S]*?(?=<svg)/,'');
  graphCount++;
  return `<figure class="diagram ${name}" data-diagram="${name}">${svg}</figure>`;
 }}});
 const parse=s=>parser.parse(s);
 const sheets=[];
 function sheet(label,body,cls=''){
  const n=sheets.length+1;
  sheets.push(`<section class="sheet ${cls}"><header><b>刘伟臣</b><span>${esc(label)}</span></header><div class="inner">${body}</div><footer><span>${n>3?'返回项目关系总览':'AI 应用开发工程师'}</span><span>${String(n).padStart(2,'0')}</span></footer></section>`);
 }
 const advantages=/## 自我评价\s*\n([\s\S]*?)(?=\n## )/.exec(md)[1].trim().split('\n').map(s=>s.trim()).filter(Boolean);
 const contact=/刘伟臣　｜　([^\n]+)/.exec(md)[1].split('　｜　');
 const education=/## 教育经历\s*\n([^\n]+)/.exec(md)[1].split('　｜　');
 sheet('个人介绍',`<div class="hero"><div><h1>刘伟臣</h1><div class="role">AI 应用开发工程师</div></div><div class="contact">${contact.map(esc).join('<br>')}</div></div><div class="profile"><h2>自我评价</h2><div><div class="strengths">${advantages.slice(0,3).map(s=>`<p>${esc(s)}</p>`).join('')}</div><div class="voice">${advantages.slice(3).map(s=>`<p>${esc(s)}</p>`).join('')}</div></div></div><div class="education"><h2>教育经历</h2><div><h3>${esc(education[0])}</h3><p>${education.slice(1).map(esc).join('　｜　')}</p></div></div>`,'cover');
 const company=/## 公司经历\s*\n([\s\S]*?)(?=\n## )/.exec(md)[1].trim();
 const companyTitle=/^### (.+)/.exec(company)[1];
 const job=/^\*\*(.+)\*\*$/m.exec(company)[1];
 const companyBefore=company.slice(company.indexOf('**'+job+'**')+job.length+4,company.indexOf('\n1. **')).trim();
 const rows=[...company.matchAll(/^\d\. \*\*(.*?)\*\*　([^\n]+)/gm)];
 const rowLabels=['AI 应用架构<br>与技术选型','商品知识治理<br>与 RAG 检索','导购 Agent<br>与多模态应用','Agent 自动化评测<br>与监控中台','模型优化<br>与工程化交付'];
 const ai=company.split('#### AI 体系建设')[1].trim();
 sheet('公司经历',`<h2 class="section-heading">公司经历</h2><h3 class="company-name">${esc(companyTitle)}</h3><div class="job">${esc(job)}</div><div class="company-intro">${parse(companyBefore)}</div><div class="responsibilities">${rows.map(([_,title,body],i)=>`<div class="responsibility"><div class="responsibility-title"><span>${String(i+1).padStart(2,'0')}</span><b>${rowLabels[i]}</b></div><div>${esc(body)}</div></div>`).join('')}</div><div class="ai-build"><h4>AI 体系建设</h4>${parse(ai)}</div>`,'career');
 const overview=md.slice(md.indexOf('## 宠物电商 AI 导购与内容运营平台｜项目关系总览')+'## 宠物电商 AI 导购与内容运营平台｜项目关系总览'.length,md.indexOf('### 项目一')).trim();
 sheet('项目关系总览',`<h2 class="section-heading">项目关系总览</h2><div class="platform-name">宠物电商 AI 导购与内容运营平台</div>${parse(overview)}`,'overview-page');
 const projects=md.split(/(?=^### 项目[一二三四五六七八九十]+[\s　])/m).slice(1);
 const projectNames=[];
 function projectPage(i,title,body,continued=false){
  const ch=['一','二','三','四','五','六','七','八','九','十','十一'][i];
  const titleHtml=`<div class="project-kicker"><b>${String(i+1).padStart(2,'0')}</b><span>项目${ch}${continued?'　续页':''}</span></div><h2 class="project-title">${esc(title)}</h2>`;
  let html=parse(body);
  if(!continued)html=html.replace('<figure','<div class="diagram-caption">项目流程图</div><figure');
  sheet(`项目${ch}${continued?' · 续':''}`,titleHtml+html,`project-page project-${i+1}${continued?' continued':''}`);
 }
 projects.forEach((block,i)=>{
  const [head,...lines]=block.trim().split('\n');
  const title=head.replace(/^### 项目[一二三四五六七八九十]+[\s　]+/,'');
  projectNames.push(title);
  const body=lines.join('\n').trim();
  if(i===2){
   const split=body.indexOf('#### 三、 AI 自进化');
   projectPage(i,title,body.slice(0,split));
   projectPage(i,title,body.slice(split),true);
  }else projectPage(i,title,body);
 });
 if(sheets.length!==15||graphCount!==16||rows.length!==5)throw Error('结构检查失败: '+JSON.stringify({pages:sheets.length,graphCount,rows:rows.length,projects:projects.length}));
 const css=`
 @page{size:A4;margin:0}*{box-sizing:border-box}html,body{margin:0;padding:0;color:#2d3e4c;background:white;font-family:"Microsoft YaHei",sans-serif;font-size:9.35pt;line-height:1.50}
 .sheet{width:210mm;height:297mm;position:relative;break-after:page;overflow:hidden;border-top:6pt solid #3a6580;background:#fff}
 .sheet:last-child{break-after:auto}header{position:absolute;top:17pt;left:44pt;right:44pt;height:20pt;border-bottom:.5pt solid #bfd8e2;display:flex;justify-content:space-between;color:#34546a;font-size:8.8pt}
 footer{position:absolute;bottom:17pt;left:44pt;right:44pt;height:28pt;border-top:.5pt solid #bfd8e2;padding-top:8pt;display:flex;justify-content:space-between;font-size:8pt;color:#34546a}
 .inner{position:absolute;left:52pt;right:52pt;top:54pt;bottom:59pt;--scale:1;}
 .inner>.fit-content{transform:scale(var(--scale));transform-origin:top left;width:calc(100% / var(--scale));}
 h1,h2,h3,h4,p,ul,ol,figure{margin:0}p{margin:0 0 8pt;orphans:2;widows:2}h2{font-size:21pt;line-height:1.35;color:#2d3e4c}h3{font-size:14pt;line-height:1.45}h4{font-size:11pt;color:#34546a;margin:10pt 0 6pt;line-height:1.45;border-top:.55pt solid #bfd8e2;padding-top:6pt}strong,b{font-weight:700}code{font-family:inherit;font-size:inherit}ul{padding-left:12pt;margin-top:7pt}li{margin:0 0 7pt;padding-left:0}li::marker{color:#4885a4;font-size:7pt}li p{margin:0}a{color:inherit;text-decoration:none}
 .section-heading{margin:0 0 14pt;font-size:22pt}.company-name{font-size:16pt;margin-bottom:6pt}.job{font-weight:700;color:#34546a;margin-bottom:14pt}.company-intro p{margin-bottom:8pt}
 .responsibilities{margin:12pt 0 12pt}.responsibility{display:grid;grid-template-columns:112pt 1fr;border-top:.5pt solid #dce9ef;padding:10pt 0;gap:16pt}.responsibility-title{color:#34546a}.responsibility-title span{display:block;font-size:10pt;line-height:1.2;margin-bottom:4pt;color:#4885a4}.responsibility-title b{display:block;font-size:10.1pt}.ai-build h4{margin-top:5pt}.ai-build p{margin-bottom:0}
 .project-kicker{display:flex;align-items:center;gap:9pt;font-size:10.5pt;font-weight:bold;color:#34546a;margin:0 0 6pt}.project-kicker b{background:#34546a;color:#fff;border-radius:3pt;padding:4pt 8pt;font-size:10pt}.project-title{font-size:19pt;margin:0 0 13pt;line-height:1.35}.diagram-caption{display:flex;align-items:center;color:#34546a;font-weight:700;font-size:9pt;gap:10pt;margin-bottom:7pt}.diagram-caption:after{content:"";height:.5pt;background:#bfd8e2;flex:1}
 .diagram{border:.55pt solid #bfd8e2;border-radius:6pt;padding:9pt 10pt;margin:0 0 13pt;text-align:center;overflow:hidden}.diagram svg{display:block;width:100%;height:auto;max-height:145pt;margin:0 auto}.diagram svg text{font-family:"Microsoft YaHei",sans-serif}
 .diagram.overview{border:none;padding:0;margin:8pt 0 10pt}.diagram.overview svg{max-height:385pt}.diagram.evaluation svg{max-height:145pt}.diagram.data_platform svg{max-height:140pt}.diagram.harness svg{max-height:90pt}.diagram.expert_feedback svg{max-height:95pt}.diagram.consultation svg{max-height:165pt}.diagram.governance svg{max-height:105pt}.diagram.online_failure_regression svg,.diagram.live_clip_pipeline svg,.diagram.rtc_customer_service svg{max-height:43pt}.diagram.assets svg{max-height:145pt}
 .platform-name{font-size:13pt;color:#34546a;font-weight:700;margin-bottom:9pt}.overview-page .section-heading{margin-bottom:5pt}.overview-page p{font-size:8.8pt;line-height:1.5}.overview-page table{border-collapse:collapse;width:100%;table-layout:fixed;font-size:8pt;line-height:1.45}.overview-page th{background:#edf5f7;color:#34546a;font-weight:700}.overview-page th,.overview-page td{text-align:left;padding:6pt 5pt;border-bottom:.5pt solid #bfd8e2;vertical-align:top}.overview-page th:first-child{width:26%}.overview-page th:nth-child(2){width:37%}.overview-page th:nth-child(3){width:37%}
 .cover .inner{left:44pt;right:44pt;top:86pt}.hero{display:flex;justify-content:space-between;align-items:center;height:111pt;border-bottom:.5pt solid #bfd8e2;padding-bottom:29pt;position:relative}.hero:after,.education:before{content:"";position:absolute;width:30pt;height:1.3pt;left:0;bottom:-.5pt;background:#4885a4}.hero h1{font-size:38pt;line-height:1.2;margin-bottom:5pt}.role{font-size:16pt;color:#3a6580}.contact{text-align:right;font-size:11.5pt;line-height:2.4;color:#34546a;align-self:flex-start;margin-top:10pt}
 .profile{display:grid;grid-template-columns:122pt 1fr;gap:22pt;margin-top:19pt}.profile h2,.education h2{font-size:18pt;color:#34546a}.profile h2{padding-top:3pt}.strengths{border-left:2.5pt solid #4885a4;margin-left:-22pt;padding-left:19pt;padding-right:16pt}.strengths p{font-size:13.2pt;font-weight:700;line-height:1.6;margin:0;padding:15pt 0 13pt;border-bottom:.5pt solid #d7e7ed}.strengths p:last-child{border-bottom:none}.voice{margin-top:24pt;font-size:11.5pt;line-height:1.7}.voice p{margin-bottom:13pt}.education{position:relative;display:grid;grid-template-columns:122pt 1fr;gap:22pt;border-top:.5pt solid #bfd8e2;border-bottom:.5pt solid #d7e7ed;padding:24pt 0 29pt;margin-top:37pt}.education:before{top:-.5pt;bottom:auto}.education h3{font-size:20pt;margin-bottom:10pt}.education p{font-size:11pt;color:#34546a;margin:0}
 @media print{body{print-color-adjust:exact;-webkit-print-color-adjust:exact}}
 `;
 const html=`<!doctype html><html lang="zh-CN"><meta charset="utf-8"><title>刘伟臣｜宠物电商 AI 应用开发工程师</title><style>${css}</style><body>${sheets.join('\n')}</body></html>`;
 const browser=await chromium.launch({channel:'msedge',headless:true});
 try{
  const page=await browser.newPage({viewport:{width:1000,height:1200}});
  await page.setContent(html,{waitUntil:'load'});await page.evaluate(()=>document.fonts.ready);
  const fit=await page.evaluate(()=>{
   // Viz 的字体估算与浏览器中文字体宽度不同，按实际字形将节点标签约束在边框内。
   for(const node of document.querySelectorAll('svg .node')){
    const shape=node.querySelector('polygon,path,rect,ellipse');if(!shape)continue;
    const box=shape.getBBox();
    for(const text of node.querySelectorAll('text')){
     const width=text.getBBox().width;
     if(width>box.width-8){const size=parseFloat(text.getAttribute('font-size')||'11');text.setAttribute('font-size',String(size*(box.width-8)/width));}
    }
   }
   return [...document.querySelectorAll('.inner')].map((inner,i)=>{
    const wrap=document.createElement('div');wrap.className='fit-content';while(inner.firstChild)wrap.appendChild(inner.firstChild);inner.appendChild(wrap);
    const available=inner.clientHeight;let scale=1;
    // Scale uniformly only if the full page's natural content needs more room.
    for(let j=0;j<6;j++){
     inner.style.setProperty('--scale',scale);const height=wrap.scrollHeight*scale;
     if(height<=available-.5)break;
     scale*=Math.min(.995,(available-2)/height);
    }
    inner.style.setProperty('--scale',scale);
    return {page:i+1,scale,used:Math.round(wrap.scrollHeight*scale),available};
   });
  });
  if(fit.some(p=>p.scale<.79||p.used>p.available+1))throw Error('页面过密或内容溢出：'+JSON.stringify(fit));
  await page.pdf({path:path.join(root,'tmp/pdfs/宠物电商排版内容.pdf'),preferCSSPageSize:true,printBackground:true});
  const finalHtml=await page.content();
  fs.writeFileSync(path.join(root,'tmp/pdfs',stem+'.html'),finalHtml,'utf8');
  fs.writeFileSync(path.join(root,'tmp/pdfs/宠物电商排版检查.json'),JSON.stringify({fit,graphCount,projectNames},null,2));
  console.log(JSON.stringify({pages:sheets.length,graphs:graphCount,fit},null,2));
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});


