// Renders frames of film.html with headless Chrome. Called by film.py.
// node shoot.js still 9.5,18.5   |   W=1 N=6 node shoot.js frames 0 4260
const puppeteer = require('puppeteer-core'), path = require('path');
const [, , mode, a, b] = process.argv;
(async () => {
  const worker = +(process.env.W || 1), workers = +(process.env.N || 1);
  const browser = await puppeteer.launch({
    executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true,
    args: ['--allow-file-access-from-files', '--hide-scrollbars', '--force-color-profile=srgb'],
    userDataDir: path.join(__dirname, 'profile' + worker),
  });
  const page = await browser.newPage();
  await page.setViewport({ width: 1920, height: 1080, deviceScaleFactor: mode === 'still' ? 1 : 1.5 });
  page.on('pageerror', e => console.log('ERROR', e.message));
  await page.goto('file://' + __dirname + '/film.html' + (process.env.CUT ? '?' + process.env.CUT : ''));
  await page.waitForFunction('window.ok');
  const jobs = [];
  if (mode === 'still') a.split(',').forEach((t, i) => jobs.push([+t, `stills/${String(i).padStart(3, '0')}.jpg`]));
  else for (let i = +a; i < +b; i++) if (i % workers === worker - 1) jobs.push([i / 60, `${process.env.CUT || 'out'}/${String(i).padStart(5, '0')}.jpg`]);
  for (const [t, file] of jobs) {
    await page.evaluate(t => render(t), t);
    await page.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
    await page.screenshot({ path: file, type: 'jpeg', quality: 94 });
  }
  // Chrome sometimes hangs while closing; the frames are written by now.
  setTimeout(() => process.exit(0), 3000);
  await browser.close();
  process.exit(0);
})();
