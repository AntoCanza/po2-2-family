// Optional design export. Android builds use the versioned background under res/.
const fs = require('node:fs');
const { chromium } = require(process.env.PLAYWRIGHT_CORE || 'playwright-core');
const png = fs.readFileSync('design/assets/emblemi.png').toString('base64');
const svg = fs.readFileSync('design/tattile.svg','utf8')
  .replace('assets/emblemi.png', 'data:image/png;base64,' + png);

(async function exportSurface() {
  const b = await chromium.launch({headless:true, executablePath:process.env.CHROMIUM || undefined});
  try {
    const page = await b.newPage({viewport:{width:1340,height:800},deviceScaleFactor:1});
    await page.setContent('<!doctype html><meta charset="utf-8"><style>body{margin:0;background:#12151d}svg{display:block}</style>'+svg);
    // The tablet draws the status, labels, alternate skill set and live touches.
    await page.addStyleTag({content:
      '#giocatore text,#giocatore path,#comandi-secondari,'+
      '#lato-fire text,#lato-frost text,#attacco text,#movimento text{display:none}'});
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({path:'android/res/drawable-nodpi/arena.png'});
  } finally { await b.close(); }
})().catch(err=>{console.error(err.message); process.exitCode=1;});
