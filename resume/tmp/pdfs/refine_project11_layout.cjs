const fs = require('node:fs/promises');
const path = require('node:path');
const { Marked } = require(path.join(process.env.USERPROFILE,
  '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/marked'));
const vizModule = require(path.join(process.env.USERPROFILE,
  '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/@viz-js/viz'));

const newLegend = '实线/粗线表示能力流/架构升级，蓝虚线箭头表示反馈，浅蓝横条表示项目十一的横向安全控制。';
const legendVariants = [
  '细实线表示数据或能力供给，深蓝粗实线表示架构升级，蓝色虚线表示反馈回流。',
  '细实线表示数据或能力供给，深蓝粗实线表示架构升级，蓝色虚线箭头表示反馈；灰蓝虚线框与连线表示项目十一安全层。',
  '细实线表示数据或能力供给，深蓝粗实线表示架构升级，蓝色虚线箭头表示反馈回流；灰蓝虚线框与连线表示项目十一安全覆盖。',
  '细实线表示数据或能力供给，深蓝粗实线表示架构升级，蓝色虚线箭头表示反馈；灰蓝虚线安全层连接表示项目十一的横向控制。',
  '实线/粗线表示能力流/架构升级，蓝虚线箭头表示反馈，灰蓝虚线框与连线表示项目十一安全层。',
];

function updateDot(dot) {
  const replacements = [
    ['bb="0,-55,507.28,498"', 'bb="0,-34,507.28,400"'],
    ['bb="0,380,507.28,498"', 'bb="0,332,507.28,400"'],
    ['bb="0,0,507.28,109"', 'bb="0,28,507.28,110"'],
    ['pos="74,419!"', 'pos="74,360!"'],
    ['pos="253.5,419!"', 'pos="253.5,360!"'],
    ['pos="433.5,419!"', 'pos="433.5,360!"'],
    ['pos="74,274!"', 'pos="74,250!"'],
    ['pos="253.5,274!"', 'pos="253.5,250!"'],
    ['pos="433.5,274!"', 'pos="433.5,250!"'],
    ['pos="74,156.5!"', 'pos="74,160!"'],
    ['pos="253.5,159.5!"', 'pos="253.5,160!"'],
    ['pos="146,44!"', 'pos="146,68!"'],
    ['pos="416,44!"', 'pos="416,68!"'],
    ['label="11 Agent 全链路安全与风控\\n身份/租户隔离 · 风险策略 · Tool/MCP + HITL · 沙箱/审计", pos="253.5,-29!", width=6.15, height=0.58, style="filled,dashed", fillcolor="#F2F8F9", color="#7F9AA8", penwidth=1.2',
      'label="11 Agent 全链路安全与风控｜横向控制层\\n身份/租户隔离 · 风险策略 · Tool/MCP + HITL · 沙箱/审计", pos="253.5,-4!", width=6.6, height=0.58, style=filled, fillcolor="#F2F8F9", color="#BFD8E2"'],
  ];
  for (const [before, after] of replacements) {
    if (!dot.includes(before)) throw new Error(`missing graph fragment: ${before.slice(0, 48)}`);
    dot = dot.replace(before, after);
  }
  dot = dot.replace(/^\s*p11 -> p0[34].*\n/gm, '');
  dot = dot.split('\n').map(line => line.includes(' -> ')
    ? line.replace(/, pos="[^"]*"/g, '').replace(/, lp="[^"]*"/g, '')
    : line).join('\n');
  return dot;
}

async function main() {
  const sourceFiles = [
    path.resolve('tmp/pdfs/刘伟臣-宠物电商AI开发简历-十一个项目-概览同步.md'),
    path.resolve('output/宠物电商简历/刘伟臣-宠物电商AI开发简历-十一个项目.md'),
  ];
  let overviewDot;
  for (const file of sourceFiles) {
    let text = await fs.readFile(file, 'utf8');
    const block = text.match(/```graphviz\s*\n(digraph overview \{[\s\S]*?\})\s*\n```/);
    if (!block) throw new Error(`overview graph missing: ${file}`);
    const nextDot = updateDot(block[1]);
    text = text.replace(block[1], nextDot);
    for (const oldLegend of legendVariants) if (text.includes(oldLegend)) text = text.replace(oldLegend, newLegend);
    if (!text.includes(newLegend)) throw new Error(`overview legend missing: ${file}`);
    overviewDot = nextDot;
    await fs.writeFile(file, text, 'utf8');
  }

  const viz = await vizModule.instance();
  const svg = viz.renderString(overviewDot, { format: 'svg', engine: 'nop2' }).replace(/^[\s\S]*?(?=<svg\b)/, '');
  const htmlPath = path.resolve('tmp/pdfs/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-十一个项目.html');
  let html = await fs.readFile(htmlPath, 'utf8');
  const figureRe = /(<figure class="diagram overview"[\s\S]*?>)[\s\S]*?(<\/figure>)/;
  if (!figureRe.test(html)) throw new Error('overview figure missing in HTML');
  html = html.replace(figureRe, `$1${svg}$2`);
  for (const oldLegend of legendVariants) if (html.includes(oldLegend)) html = html.replace(oldLegend, newLegend);
  if (!html.includes(newLegend)) throw new Error('overview legend missing in HTML');
  await fs.writeFile(htmlPath, html, 'utf8');
  console.log('Compressed overview layout; security control is a full-width standalone band.');
}

main().catch(error => { console.error(error); process.exit(1); });
