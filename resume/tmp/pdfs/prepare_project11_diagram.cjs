const fs = require('node:fs/promises');
const path = require('node:path');
const { Marked } = require(path.join(process.env.USERPROFILE,
  '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/marked'));
const vizModule = require(path.join(process.env.USERPROFILE,
  '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/@viz-js/viz'));

const oldIntro = '面向宠物店、猫舍、犬舍、猫咖及狗咖等分销客户及私域零售客户，聚焦进口宠粮成分、批次与防伪咨询、门店拿货沟通、商品素材查找和渠道内容复用。平台承接导购辅助与下单引导，交易通过既有销售后台完成；按客户身份和渠道授权区分价格口径，以 SKU、包装版本和素材版本保持应答依据一致。';
const newIntro = '面向门店分销与私域零售，平台覆盖进口宠粮咨询、商品导购、素材检索与内容复用；订单由既有销售后台完成，商品和价格按 SKU、包装版本、客户身份及渠道授权。项目十一横向补充 Agent 安全与风控，覆盖身份验签、租户隔离、工具权限、人工审批和运行审计。';
const oldBounds = 'bb="0,0,507.28,498"';
const newBounds = 'bb="0,-55,507.28,498"';
const oldNode = '      p03 [label="03 Harness 底座\\nAgent Loop", pos="416,44!", width=2.19444, height=0.83333]\n    }\n  }';
const newNode = '      p03 [label="03 Harness 底座\\nAgent Loop", pos="416,44!", width=2.19444, height=0.83333]\n    }\n    p11 [label="11 Agent 全链路安全与风控\\n身份/租户隔离 · 风险策略 · Tool/MCP + HITL · 沙箱/审计", pos="253.5,-29!", width=6.15, height=0.58, style="filled,dashed", fillcolor="#F2F8F9", color="#7F9AA8", penwidth=1.2]\n  }';
const oldEdge = '  p04 -> p01 [label="L4 质量层联动", pos="e,109,135 109,74 109.00,92.17 109.00,110.33 109.00,128.50", lp="148,104"]';
const newEdge = oldEdge + '\n  p11 -> p04 [style=dashed, color="#7F9AA8", dir=none, constraint=false]\n  p11 -> p03 [style=dashed, color="#7F9AA8", dir=none, constraint=false]';
const oldLegend = '细实线表示数据或能力供给，深蓝粗实线表示架构升级，蓝色虚线表示反馈回流。';
const newLegend = '细实线表示数据或能力供给，深蓝粗实线表示架构升级，蓝色虚线箭头表示反馈；灰蓝虚线安全层连接表示项目十一的横向控制。';

async function main() {
  const files = [
    path.resolve('tmp/pdfs/刘伟臣-宠物电商AI开发简历-十一个项目-概览同步.md'),
    path.resolve('output/宠物电商简历/刘伟臣-宠物电商AI开发简历-十一个项目.md'),
  ];
  let overviewDot;
  for (const file of files) {
    let text = await fs.readFile(file, 'utf8');
    if (text.includes(oldIntro)) text = text.replace(oldIntro, newIntro);
    if (!text.includes(newIntro)) throw new Error(`overview intro missing in ${file}`);
    for (const [before, after] of [[oldBounds, newBounds], [oldNode, newNode], [oldEdge, newEdge], [oldLegend, newLegend]]) {
      if (text.includes(before)) text = text.replace(before, after);
      else if (!text.includes(after)) throw new Error(`source fragment missing in ${file}: ${before.slice(0, 40)}`);
    }
    const tableRow = '| Agent 身份、检索与工具执行链路 | 11 全链路安全与风控方案 | 01 安全回归评测、03 Harness、04 治理网关、05 商品咨询 |';
    if (file.includes('宠物电商简历')) {
      if (!text.includes(tableRow)) text = text.replace('| 02 审核后的训练语料 | 10 专属模型微调 | 05 接入微调模型，知识由 RAG 独立提供 |', '| 02 审核后的训练语料 | 10 专属模型微调 | 05 接入微调模型，知识由 RAG 独立提供 |\n' + tableRow);
    }
    if (file.includes('概览同步')) {
      const block = text.match(/```graphviz\s*\n(digraph overview \{[\s\S]*?\})\s*\n```/);
      if (!block) throw new Error('overview graph not found');
      overviewDot = block[1];
    }
    await fs.writeFile(file, text, 'utf8');
  }
  const viz = await vizModule.instance();
  let svg = viz.renderString(overviewDot, { format: 'svg', engine: 'nop2' }).replace(/^[\s\S]*?(?=<svg\b)/, '');
  const htmlPath = path.resolve('tmp/pdfs/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-十一个项目.html');
  let html = await fs.readFile(htmlPath, 'utf8');
  const figureRe = /(<figure class="diagram overview"[\s\S]*?>)[\s\S]*?(<\/figure>)/;
  if (!figureRe.test(html)) throw new Error('overview SVG figure not found in HTML');
  html = html.replace(figureRe, `$1${svg}$2`);
  await fs.writeFile(htmlPath, html, 'utf8');
  console.log('Updated overview source and inserted project 11 security control layer.');
}
main().catch(error => { console.error(error); process.exit(1); });
