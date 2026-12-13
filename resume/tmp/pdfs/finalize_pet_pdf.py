from pathlib import Path
import re, shutil, json
import pdfplumber
from pypdf import PdfReader, PdfWriter
from pypdf.annotations import Link
from pypdf.generic import NameObject, DictionaryObject, DecodedStreamObject

root=Path.cwd()
template=root/'output/pdf/刘伟臣-江苏健汲网络科技-AI应用开发简历-首页分栏版-数字媒体.pdf'
generated=root/'tmp/pdfs/宠物电商排版内容.pdf'
out=root/'output/宠物电商简历/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体.pdf'
md=(root/'output/宠物电商简历/刘伟臣-宠物电商AI开发简历-十个项目.md').read_text(encoding='utf-8-sig')
original=PdfReader(template)
content=PdfReader(generated)
assert len(original.pages)==len(content.pages)==14
# 复制原模板，保留页面尺寸与页序，再替换各页内容和资源，避免旧公司文本残留。
shutil.copy2(template,out)
writer=PdfWriter()
writer.clone_document_from_reader(original)
for dst,src in zip(writer.pages,content.pages):
    empty=DecodedStreamObject();empty.set_data(b'')
    dst[NameObject('/Contents')]=writer._add_object(empty)
    dst[NameObject('/Resources')]=DictionaryObject()
    dst.pop('/Annots',None)
    dst.merge_page(src)
writer._root_object.pop('/Outlines',None)
for i in range(3,14):
    writer.add_annotation(page_number=i,annotation=Link(rect=(44,17,170,44),target_page_index=2))
writer.add_metadata({'/Title':'刘伟臣｜宠物电商 AI 应用开发工程师简历','/Author':'刘伟臣','/Subject':'杭州聚宠科技发展有限公司 · 十个项目 · 首页分栏版','/Keywords':'宠物电商,AI,Agent,RAG,Harness'})
with out.open('wb') as f:writer.write(f)

def norm(s):return re.sub(r'\s+','',s)
with pdfplumber.open(out) as pdf:
    text='\n'.join(p.extract_text(use_text_flow=True) or '' for p in pdf.pages)
    ntext=norm(text)
    assert not re.search('健汲|保健品|滋补品',text)
    clean=re.sub(r'```graphviz.*?```','',md,flags=re.S)
    required=[]
    for line in clean.splitlines():
        line=line.strip()
        if not line or line.startswith('#') or line.startswith('|') or line.startswith('刘伟臣　') or line.startswith('南京林业大学　'):continue
        line=re.sub(r'^- |^\d+\. ','',line).replace('**','').replace('`','')
        required.append(line)
    missing=[line for line in required if norm(line) not in ntext]
    titles=re.findall(r'^### 项目[一二三四五六七八九十]+[\s　]+([^\n]+)',md,re.M)
    missing += [s for s in titles if norm(s) not in ntext]
    # 表格逐个单元格核验，避开 PDF 多列阅读顺序的差异。
    for line in clean.splitlines():
        if line.startswith('|') and not re.fullmatch(r'[|\s:-]+',line):
            for cell in line.strip('|').split('|'):
                if norm(cell) not in ntext:missing.append(cell)
    assert not missing, json.dumps(missing,ensure_ascii=False)
    assert all(x in text for x in ['杭州聚宠科技发展有限公司','爱肯拿','K9','17681172386@163.com'])
    renderdir=root/'tmp/pdfs/宠物电商最终预览'
    renderdir.mkdir(exist_ok=True)
    for i,page in enumerate(pdf.pages,1):
        page.to_image(resolution=95).save(str(renderdir/f'page-{i:02}.png'))
    report={'pages':len(pdf.pages),'project_count':len(titles),'paragraphs_checked':len(required),'missing':missing,'pdf':str(out),'size':out.stat().st_size}
    (root/'tmp/pdfs/宠物电商内容核验.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps(report,ensure_ascii=False,indent=2))
