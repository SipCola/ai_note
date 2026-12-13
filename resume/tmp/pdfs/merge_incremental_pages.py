from pathlib import Path
from pypdf import PdfReader, PdfWriter
from pypdf.generic import DecodedStreamObject, DictionaryObject, NameObject

root = Path.cwd()
source = root / "output/宠物电商简历/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-07.pdf"
patch = root / "tmp/pdfs/patch-overview-and-project11.pdf"
target = root / "output/宠物电商简历/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-08.pdf"

original = PdfReader(source)
patch_reader = PdfReader(patch)
assert len(original.pages) == 15
assert len(patch_reader.pages) == 2
writer = PdfWriter()
writer.clone_document_from_reader(original)
page = writer.pages[2]
empty = DecodedStreamObject()
empty.set_data(b"")
page[NameObject("/Contents")] = writer._add_object(empty)
page[NameObject("/Resources")] = DictionaryObject()
page.merge_page(patch_reader.pages[0], over=True)
writer.add_metadata({
    "/Title": "刘伟臣｜宠物电商 AI 应用开发工程师简历",
    "/Subject": "数字媒体版 08 · 总览图比例调整",
    "/Producer": "pypdf",
})
with target.open("wb") as stream:
    writer.write(stream)

result = PdfReader(target)
assert len(result.pages) == 15
assert "双一流" in (result.pages[0].extract_text() or "")
assert "项目十一横向补充 Agent 安全与风控" in (result.pages[2].extract_text() or "")
for index in range(15):
    if index == 2:
        continue
    assert (result.pages[index].extract_text() or "") == (original.pages[index].extract_text() or ""), index + 1
project_text = result.pages[14].extract_text() or ""
assert "11 Agent 全链路安全与风控" in (result.pages[2].extract_text() or "")
assert "RAG 知识" in (result.pages[2].extract_text() or "")
assert "咨询样本" in (result.pages[2].extract_text() or "")
for phrase in ["宠物电商 Agent 全链路安全与风控架构方案", "可信上下文与链路追踪", "统一 Tool/MCP 网关与 HITL 挂起", "隔离沙箱与 Checkpointer 回滚"]:
    assert phrase in project_text, phrase
assert len(result.pages[14].get("/Annots", [])) > 0
assert len(result.pages[14].get("/Annots", [])) == 1
print(f"saved={target}; pages={len(result.pages)}; only page 3 replaced, all other pages preserved")
