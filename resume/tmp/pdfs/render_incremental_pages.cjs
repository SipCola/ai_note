const fs = require('node:fs/promises');
const path = require('node:path');
const { chromium } = require(path.join(process.env.USERPROFILE,
  '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright-core'));

async function main() {
  const sourcePath = path.resolve('tmp/pdfs/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-十一个项目.html');
  const htmlPath = path.resolve('tmp/pdfs/patch-overview-and-project11.html');
  const pdfPath = path.resolve('tmp/pdfs/patch-overview-and-project11.pdf');
  let source = await fs.readFile(sourcePath, 'utf8');
  const oldIntro = '面向宠物店、猫舍、犬舍、猫咖及狗咖等分销客户及私域零售客户，聚焦进口宠粮成分、批次与防伪咨询、门店拿货沟通、商品素材查找和渠道内容复用。平台承接导购辅助与下单引导，交易通过既有销售后台完成；按客户身份和渠道授权区分价格口径，以 SKU、包装版本和素材版本保持应答依据一致。';
  const newIntro = '面向门店分销与私域零售，平台覆盖进口宠粮咨询、商品导购、素材检索与内容复用；订单由既有销售后台完成，商品和价格按 SKU、包装版本、客户身份及渠道授权。项目十一横向补充 Agent 安全与风控，覆盖身份验签、租户隔离、工具权限、人工审批和运行审计。';
  const oldLegend = '细实线表示数据或能力供给，深蓝粗实线表示架构升级，蓝色虚线表示反馈回流。';
  const newLegend = '实线/粗线表示能力流/架构升级，蓝虚线箭头表示反馈，浅蓝横条表示项目十一的横向安全控制。';
  if (source.includes(oldIntro)) source = source.replace(oldIntro, newIntro);
  if (!source.includes(newIntro)) throw new Error('overview text not found');
  if (source.includes(oldLegend)) source = source.replace(oldLegend, newLegend);
  if (!source.includes(newLegend)) throw new Error('overview legend not found');
  await fs.writeFile(sourcePath, source, 'utf8');

  const style = source.match(/<style>([\s\S]*?)<\/style>/i)?.[1];
  const overview = source.match(/<section class="sheet overview-page">[\s\S]*?<\/section>/)?.[0];
  const project11 = source.match(/<section class="sheet project-page project-11">[\s\S]*?<\/section>/)?.[0];
  if (!style || !overview || !project11) throw new Error('could not extract requested source pages');
  const html = `<!doctype html><html lang="zh-CN"><meta charset="utf-8"><style>${style}</style><body>${overview}${project11}</body></html>`;
  await fs.writeFile(htmlPath, html, 'utf8');

  const browser = await chromium.launch({
    headless: true,
    executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  });
  try {
    const page = await browser.newPage({ viewport: { width: 794, height: 1123 }, deviceScaleFactor: 1 });
    await page.goto(`file:///${htmlPath.replace(/\\/g, '/')}`, { waitUntil: 'networkidle' });
    await page.evaluate(() => document.fonts.ready);
    await page.evaluate(() => {
      for (const node of document.querySelectorAll('svg .node')) {
        const shape = node.querySelector('polygon,path,rect,ellipse');
        if (!shape) continue;
        const box = shape.getBBox();
        for (const text of node.querySelectorAll('text')) {
          const width = text.getBBox().width;
          if (width > box.width - 8) {
            const size = parseFloat(text.getAttribute('font-size') || '11');
            text.setAttribute('font-size', String(size * (box.width - 8) / width));
          }
        }
      }
    });
    await page.pdf({ path: pdfPath, preferCSSPageSize: true, printBackground: true });
  } finally {
    await browser.close();
  }
  console.log(pdfPath);
}

main().catch(error => { console.error(error); process.exit(1); });
