const fs = require('node:fs/promises');
const path = require('node:path');
const vizModule = require(path.join(process.env.USERPROFILE,
  '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/@viz-js/viz'));

async function main() {
  const sourcePath = path.resolve('tmp/pdfs/刘伟臣-宠物电商AI开发简历-十一个项目-概览同步.md');
  const htmlPath = path.resolve('tmp/pdfs/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-十一个项目.html');
  const source = await fs.readFile(sourcePath, 'utf8');
  const dot = source.match(/```graphviz\s*\n(digraph overview \{[\s\S]*?\})\s*\n```/)?.[1];
  if (!dot) throw new Error('overview graph missing');
  const viz = await vizModule.instance();
  const svg = viz.renderString(dot, { format: 'svg', engine: 'nop2' }).replace(/^[\s\S]*?(?=<svg\b)/, '');
  let html = await fs.readFile(htmlPath, 'utf8');
  const figureRe = /(<figure class="diagram overview"[\s\S]*?>)[\s\S]*?(<\/figure>)/;
  if (!figureRe.test(html)) throw new Error('overview figure missing');
  html = html.replace(figureRe, `$1${svg}$2`);
  await fs.writeFile(htmlPath, html, 'utf8');
}
main().catch(error => { console.error(error); process.exit(1); });
