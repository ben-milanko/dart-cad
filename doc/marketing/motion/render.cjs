const { chromium } = require('playwright');
const { pathToFileURL } = require('node:url');
const { spawn } = require('node:child_process');
const { once } = require('node:events');
const fs = require('node:fs');
process.chdir(__dirname);
fs.mkdirSync('build', {recursive: true});
(async () => {
  const browser = await chromium.launch(process.env.CHROME ? {executablePath:process.env.CHROME} : {});
  try {
    const page = await browser.newPage();
    const svg=fs.readFileSync('../../logo.svg').toString('base64');
    await page.addInitScript(data=>window.markUrl='data:image/svg+xml;base64,'+data,svg);
    for (const cut of ['app','sdk']) {
      await page.goto(pathToFileURL('film.html') + '?render' + (cut==='sdk'?'&sdk':''));
      await page.waitForFunction(()=>window.ready);
      const capture = t => page.evaluate(time=>{
        frame(time);
        return c.canvas.toDataURL('image/png').split(',')[1];
      },t).then(data=>Buffer.from(data,'base64'));
      if (process.argv.includes('--stills')) {
        for (const t of [2.45,4.94,8.2,10.4,11.6,12.4,15.5,20]) {
          fs.writeFileSync('build/'+cut+t+'.png',await capture(t));
        }
        continue;
      }
      const fps = Number(process.env.FPS || 30);
      const dest = '../../../site/assets/promo-'+cut;
      const ff = spawn('ffmpeg',['-loglevel','error','-y','-f','image2pipe','-framerate',String(fps),
        '-i','-','-i','build/score.wav','-c:v','libx264','-crf','19','-preset','fast','-pix_fmt','yuv420p',
        '-movflags','+faststart','-c:a','aac','-b:a','160k',dest+'.mp4'],{stdio:['pipe','inherit','inherit']});
      const result=once(ff,'close');
      for(let i=0;i<fps*21;i++){
        const png=await capture(i/fps);
        if(i===12*fps)fs.writeFileSync('build/'+cut+'-poster.png',png);
        if(!ff.stdin.write(png))await once(ff.stdin,'drain');
        if(i%150===0)console.log(cut,i);
      }
      ff.stdin.end();
      if((await result)[0])throw Error('Encoding failed');
    }
  } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
