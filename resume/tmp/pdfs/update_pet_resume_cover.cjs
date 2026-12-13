const fs = require('node:fs/promises');
const path = require('node:path');
const { chromium } = require(path.join(process.env.USERPROFILE,
  '.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright-core'));

async function main() {
  const htmlPath = path.resolve('output/宠物电商简历/刘伟臣-宠物电商AI应用开发简历-首页分栏版-数字媒体-03.html');
  const pdfPath = path.resolve('tmp/pdfs/page1-redesign.pdf');
  const browser = await chromium.launch({
    headless: true,
    executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  });
  try {
    const page = await browser.newPage({ viewport: { width: 794, height: 1123 }, deviceScaleFactor: 1 });
    await page.goto(`file:///${htmlPath.replace(/\\/g, '/')}`, { waitUntil: 'networkidle' });
    await page.evaluate(() => document.fonts.ready);
    await page.pdf({ path: pdfPath, preferCSSPageSize: true, printBackground: true });
  } finally {
    await browser.close();
  }
  console.log(pdfPath);
}
main().catch(error => { console.error(error); process.exit(1); });
