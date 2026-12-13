from pathlib import Path
from io import BytesIO
from xml.sax.saxutils import escape
import re,os
import pdfplumber
from pypdf import PdfReader,PdfWriter
from pypdf._text_extraction import mult
from reportlab.pdfgen.canvas import Canvas
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph
from reportlab.lib.colors import HexColor
from PIL import Image,ImageDraw
src=next(Path('output/pdf').glob('*首页分栏版-数字媒体.pdf'))
folder=Path('output/宠物电商简历')
target=next(folder.glob('*首页分栏版-数字媒体.pdf'))
md=next(folder.glob('*十个项目.md')).read_text(encoding='utf-8-sig')
temp=Path('tmp/pdfs/pet-template-filled.pdf')
g=pdfplumber.open(src)
writer=PdfWriter(clone_from=src)
H=float(g.pages[0].height)
for face,file in [('Y','msyh.ttc'),('YB','msyhbd.ttc')]:
 pdfmetrics.registerFont(TTFont(face,'C:/Windows/Fonts/'+file,subfontIndex=0))
pdfmetrics.registerFontFamily('Y',normal='Y',bold='YB')
fields={i:[] for i in range(1,15)}
def add(i,x,y,right,bottom,body,size=10.31,bold=False,color='#2d3e4c',align=0,erase=True,one=False):
 fields[i].append((x,y,right,bottom,body,size,bold,color,align,erase,one))
adv=md.split('## 自我评价')[1].strip().splitlines()[0].strip()
add(1,187,243.4,536,264,adv,13.2,True,one=True)
co=md.split('## 公司经历')[1].split('\n## ')[0]
add(2,58,123,539,148,re.search(r'### (.+)',co)[1],16.5,True,one=True)
intro=co.split('至今**')[1].split('\n1. ')[0].strip()
add(2,44,201,551,285,intro,10.85)
for m,(y,b) in zip(re.finditer(r'^\d+\. \*\*.+?\*\*　(.+)',co,re.M),[(300,361),(370,431),(440,501),(510,586),(595,659)]):add(2,169,y,551,b,m[1],10.25)
add(2,58,694,538,746,co.split('#### AI 体系建设')[1].strip(),10)
ov=md.split('｜项目关系总览')[1].split('```')[0].strip()
add(3,44,68,550,105,'宠物电商 AI 导购与内容运营平台｜项目关系总览',29,True,one=True)
add(3,53,117,544,163,ov,9.2,erase=False)
add(3,421,338,534,354,'门店分销与私域咨询',8,color='#3a6580',align=1,one=True)
add(3,51,775,548,791,next(s for s in md.splitlines() if s.startswith('细实线表示')),8,color='#34546a',erase=False)
rows=[s.strip('|').split('|') for s in md.splitlines() if s.startswith('| ')][1:]
for i,j in [(0,0),(1,0),(1,2)]:
 x,x1=[(50,142),(150,345),(352,548)][j];yt,yb=[(668,686.5),(689,717)][i]
 add(3,x,yt,x1,yb,rows[i][j].strip(),8.6)
blocks=re.split(r'^### 项目[一二三四五六七八九十]+[ 　]+',md,flags=re.M)[1:]
paras={};bullets={}
for j,s in enumerate(blocks,1):
 pg=j+3+(j>=4)
 title=s.splitlines()[0].strip()
 for n in ([6,7] if j==3 else [pg]):add(n,52.11,86,544,119,title,22,True,one=True)
 plain=re.sub(r'```graphviz.*?```','',s,flags=re.S)
 paras[j]=next(t for t in plain.splitlines()[1:] if t.strip() and not t.startswith(('#','-')))
 bullets[j]={m[1]:m[0][2:].replace('`','') for m in re.finditer(r'^- \*\*(.*?)\*\*.*',plain,re.M)}
for j,(y,b) in enumerate([(314.7,352),(308.8,346),(290.8,350),(286.5,332),(379.5,418),(280,318),(286.5,325),(284.5,323),(408,470),(263.5,301.8)],1):
 n=j+3+(j>=4);add(n,52.11,y,543.2,b,paras[j],erase=j!=9)
for j,key,y,b in [(1,'线上失败样本回流',559,607),(2,'过滤与脱敏',402.5,453.5),(3,'提示词优先级',462.5,515),(5,'混合检索',420.5,456.5),(5,'图文视频应答',458.4,494),(7,'人工入库',380.5,416.8),(9,'分级出题',228.4,294),(10,'训练与检索数据分流',304.5,370)]:
 pg=j+3+(j>=4)+(j==3)
 add(pg,62.76,y,543.2,b,bullets[j][key],10.12)
add(5,69,205.8,190,217.8,'分销与私域咨询对话',9.15,True,align=1,one=True)
add(9,257,271,345,286,'门店分销与私域',7.79,color='#f2f8f9',align=1,one=True)
def striptext(pg,rects):
 c=pg.get_contents();ops=[];ct=(1,0,0,1,0,0); stack=[];tm=(1,0,0,1,0,0);leading=0
 for a,k in c.operations:
  if k==b'q':stack.append(ct)
  if k==b'Q':ct=stack.pop()
  if k==b'cm':ct=mult(tuple(map(float,a)),ct)
  if k==b'Tm':tm=tuple(map(float,a))
  if k==b'TL':leading=float(a[0])
  if k==b'T*':tm=mult((1,0,0,1,0,-leading),tm)
  if k in (b'Tj',b'TJ'):
   mx=mult(tm,ct);x,y=mx[4],H-mx[5]
   if any(x>=x0-.5 and x<x1 and y0<=y<y1 for x0,y0,x1,y1 in rects):continue
  ops.append((a,k))
 c.operations=ops;pg.replace_contents(c)
for i,items in fields.items():
 pg=writer.pages[i-1];striptext(pg,[v[:4] for v in items if v[9]])
 stream=BytesIO();can=Canvas(stream,pagesize=(float(pg.mediabox.width),H))
 for x,y,r,b,body,sz,bold,color,align,erase,one in items:
  face='YB' if bold else 'Y'
  if one:
   sz=min(sz,(r-x)*sz/pdfmetrics.stringWidth(body,face,sz));can.setFont(face,sz);can.setFillColor(HexColor(color))
   (can.drawString if not align else can.drawCentredString)(x if not align else (x+r)/2,H-y-.81*sz,body);continue
  raw=re.sub(r'\*\*(.*?)\*\*',r'<b>\1</b>',escape(body)).replace('\n\n','<br/>')
  while True:
   lead=sz*1.35
   p=Paragraph(raw,ParagraphStyle('text',fontName=face,fontSize=sz,leading=lead,wordWrap='CJK',textColor=HexColor(color),splitLongWords=True))
   w,h=p.wrap(r-x,b-y)
   if h<=b-y:break
   sz-=.12
   assert sz>6.5,(i,body[:20],sz)
  p.drawOn(can,x,H-y-h+1.4)
 can.showPage();can.save();stream.seek(0);pg.merge_page(PdfReader(stream).pages[0])
writer.add_metadata({'/Title':'刘伟臣｜宠物电商 AI 应用开发简历','/Subject':'杭州聚宠科技发展有限公司 · 十个项目'})
names=[b.splitlines()[0] for b in blocks]
def rename_outlines(node):
 while node:
  obj=node.get_object();label=str(obj.get('/Title',''))
  m=re.search(r'项目([一二三四五六七八九十])',label)
  if m: obj.update({}) ;obj['/Title' if False else NameObject('/Title')]=TextStringObject('项目'+m[1]+'　'+names['一二三四五六七八九十'.index(m[1])])
  if obj.get('/First'):rename_outlines(obj['/First'])
  node=obj.get('/Next')
from pypdf.generic import NameObject,TextStringObject
outline=writer.root_object.get('/Outlines')
if outline:rename_outlines(outline.get_object().get('/First'))
with temp.open('wb') as f:writer.write(f)
norm=lambda s:re.sub(r'\s+','',s)
with pdfplumber.open(temp) as d:
 txt=norm(''.join(p.extract_text(use_text_flow=True) for p in d.pages));print('old company:', '健汲' in txt, '保健品' in txt)
 misses=[]
 for line in re.sub(r'```graphviz.*?```','',md,flags=re.S).splitlines():
  s=line.strip()
  if not s or s.startswith(('#','|')) or '　｜　' in s:continue
  s=re.sub(r'^- |^\d+\. ','',s).replace('**','').replace('`','')
  if '　' in s and s.split('　')[0] in ['AI 应用架构与技术选型','商品知识治理与 RAG 检索','导购 Agent 与多模态应用','Agent 自动化评测与监控中台','模型优化与工程化交付']:s=s.split('　',1)[1]
  if norm(s) not in txt:misses.append(s[:65])
 print('misses',misses)
 print('geom',[len(p.lines)+len(p.curves)+len(p.rects) for p in d.pages]==[len(p.lines)+len(p.curves)+len(p.rects) for p in g.pages])
 sheet=Image.new('RGB',(4*265,4*380),'#dae3eb')
 for j,p in enumerate(d.pages):
  im=p.to_image(resolution=90,antialias=True).original
  if j in (1,2,3,8,12):im.save(f'tmp/pdfs/fill-check-{j+1}.png')
  im.thumbnail((257,363));sheet.paste(im,((j%4)*265, (j//4)*380))
 sheet.save('tmp/pdfs/fill-check-all.png')


