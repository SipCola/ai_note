from pathlib import Path
from pypdf import PdfReader, PdfWriter

root = Path.cwd()
source = root / "output/宠物电商简历/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-02.pdf"
cover = root / "tmp/pdfs/page1-redesign.pdf"
target = root / "output/宠物电商简历/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-03.pdf"

original = PdfReader(source)
new_cover = PdfReader(cover).pages[0]
writer = PdfWriter()
writer.clone_document_from_reader(original)
writer.pages[0].merge_page(new_cover, over=True)
writer.add_metadata({
    "/Title": "刘伟臣｜宠物电商 AI 应用开发工程师简历",
    "/Subject": "数字媒体版 03",
    "/Producer": "pypdf",
})
with target.open("wb") as stream:
    writer.write(stream)

saved = PdfReader(target)
assert len(saved.pages) == len(original.pages) == 14
assert all((saved.pages[index].extract_text() or "") == (original.pages[index].extract_text() or "") for index in range(1, 14))
cover_text = saved.pages[0].extract_text() or ""
for phrase in ["自我评价", "教育经历", "专业技能", "南京林业大学", "AI 核心能力", "工程基础"]:
    assert phrase in cover_text, phrase
print(f"saved={target}; pages={len(saved.pages)}; page2-14 text preserved")
