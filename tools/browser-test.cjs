// Temporary localhost server and isolated Playwright context for the exported build.
const http=require('node:http'), fs=require('node:fs'), path=require('node:path');
const { chromium }=require(process.env.PLAYWRIGHT || 'playwright-core');
const root=path.resolve('web'), out=path.resolve('work/qa');
const mobile=process.argv.includes('--touch'), software=process.argv.includes('--software');

const profile=process.argv.includes('--profile');
const port=0;
const server=http.createServer((req,res)=>{
  let name=new URL(req.url,'http://127.0.0.1').pathname.slice(1)||'index.html';
  let file=path.resolve(root,name);
  if(!file.startsWith(root+path.sep)||!fs.existsSync(file)||!fs.statSync(file).isFile()){res.writeHead(404);res.end();return}
  let type={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.png':'image/png','.woff2':'font/woff2'}[path.extname(file)] || 'application/octet-stream';
  res.writeHead(200,{'Content-Type':type,'Content-Length':fs.statSync(file).size});
  fs.createReadStream(file).pipe(res);
});
server.listen(port,'127.0.0.1',async()=>{
  let browser,err=0,mode=mobile?'touch':'web';
  const lines=[],start=Date.now();
  function log(s){if(lines.length<1800)lines.push(s);if(/SKERRYVOLT |Renderer|READY|^Test|BROWSER LEVEL/.test(s)||lines.length<8) console.log(Math.round((Date.now()-start)/100)/10,s.slice(0,200))}
  try{
    browser=await chromium.launch({executablePath:process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:software?['--use-angle=swiftshader','--enable-unsafe-swiftshader']:['--enable-gpu','--ignore-gpu-blocklist','--use-angle=d3d11']});
    const page=await browser.newPage({viewport:mobile?{width:844,height:390}:{width:1280,height:720},hasTouch:mobile,isMobile:mobile,deviceScaleFactor:1});
    page.on('console',m=>{log(m.type()+' '+m.text()); if(m.type()==='error')err++});
    page.on('pageerror',m=>{log('error '+m);err++});
    page.on('requestfailed',q=>log('Fail '+q.url()));
    if(profile)await page.addInitScript(()=>{
      const timing=window.graphicsPerf={};
      const proto=WebGL2RenderingContext.prototype;
      const source=proto.shaderSource,attach=proto.attachShader;
      const shaders=new WeakMap(),programs=new WeakMap();
      timing.parts={};
      proto.shaderSource=function(s,t){shaders.set(s,t);return source.call(this,s,t)};
      proto.attachShader=function(u,s){programs.set(u,(programs.get(u)||'')+shaders.get(s));return attach.call(this,u,s)};
      for(const api of ['getProgramParameter','clientWaitSync','readPixels','createProgram','compileShader','getShaderParameter','linkProgram','getUniformLocation','bufferData','getParameter','texImage2D','getError','finish','getUniformBlockIndex','checkFramebufferStatus','getActiveUniform']){
        const method=proto[api];
        if(!method)continue;
        const entry=timing[api]={calls:0,sum:0,peak:0,long:0};
        proto[api]=function(...args){
          const before=performance.now(); const r=method.apply(this,args);const cost=performance.now()-before;
          entry.calls++;entry.sum+=cost;entry.peak=Math.max(entry.peak,cost);if(cost>20)entry.long++;
          if(api==='getProgramParameter'&&cost>8){
            const src=programs.get(args[0])||'';
            const key=['light_wrap','masonry','glint','stratus','pollen','sparkles','coast','shimmer','grass','glow','stipple','pancake','COLOR_TEXTURE','apply_radiance','omni_lights','texture_albedo','skinning','multimesh','canvas_texture','blur','cubemap','sky','texture2D'].find(k=>src.includes(k))||'other';
            const part=key==='pancake'?key+'-'+src.length:key;
            const group=timing.parts[part] ||= {time:0,count:0,chars:src.length};
            group.time+=Math.round(cost);group.count++;
          }
          return r;
        };
      }
    });
    await page.addInitScript(()=>{
      window.bench={t:[],before:performance.now()};
      const connect=AudioNode.prototype.connect;
      const meters=new Map();
      window.peak=0;
      AudioNode.prototype.connect=function(node,...args){
        if(node instanceof AudioDestinationNode) {
          if(!meters.has(this.context))meters.set(this.context,this.context.createAnalyser());
          connect.call(this,meters.get(this.context));
        }
        return connect.call(this,node,...args);
      };
      setInterval(()=>{
        for(const meter of meters.values()){
          const x=new Float32Array(512);
          meter.getFloatTimeDomainData(x);
          window.peak=Math.max(window.peak,...x);
        }
      },75);
      const sample=()=>{
        let t=performance.now();window.bench.t.push(t-window.bench.before);
        window.bench.before=t;requestAnimationFrame(sample)
      };requestAnimationFrame(sample)
    });
    await page.goto(process.argv.includes('--live')?'https://skerryvolt.aiolle.se/':'http://127.0.0.1:'+server.address().port+'/');
    const shot=async n=>{await page.screenshot({path:path.join(out,mode+'-'+n+'.png'),timeout:70000});log('Test captured '+n)};
    const wait=ms=>page.waitForTimeout(ms);
    const intro=page.locator('#intro');
    await intro.waitFor({state:'visible'});
    await wait(140);await shot('intro');
    if(!await intro.evaluate(el=>el.textContent.includes('Astra')&&el.clientHeight>=el.scrollHeight-1))throw Error('Intro layout');
    await page.locator('#lang').click();
    if(await intro.getAttribute('lang')!=='en')throw Error('Intro language');
    await page.locator('#lang').click();
    if(mobile){
      await page.locator('#continue').tap();
      await shot('load');
    }
    for(let i=0;i<210&&!lines.some(m=>m.includes('WORLD READY'));i++)await wait(400);
    if(!mobile){
      if(!await intro.isVisible())throw Error('Intro disappeared while loading');
      await page.locator('#continue').click();
    }
    await intro.waitFor({state:'hidden'});
    await wait(1220);await shot('menu');
    if(!lines.some(m=>m.includes('SKERRYVOLT  /'))) throw Error('Game did not start');
    log('Test warmup frames '+await page.evaluate(()=>JSON.stringify([bench.t.length,bench.t.filter(x=>x>200).map(x=>Math.round(x))])));
    if(profile){log('Test GL '+await page.evaluate(()=>JSON.stringify(window.graphicsPerf)));return}
    log('Test '+JSON.stringify(await page.evaluate(()=>[innerWidth,innerHeight,canvas.width,canvas.height])));
    if(process.argv.includes('--levels')){
      const choose=async(x,y)=>mobile?page.touchscreen.tap(x,y):page.mouse.click(x,y);
      for(const stage of [2,3,4]){
        if(mobile)await choose(168,328);else await choose(172,605);
        await wait(550);await shot('levels'+stage);
        if(mobile)await choose(423,Math.round((386+121*(stage-1))*390/1080));
        else await choose(643,Math.round((386+121*(stage-1))*720/1080));
        await wait(1550);
        if(stage===2){
          await wait(2750);
          await shot('mine-enter');
          await wait(1550);
        }
        await shot('stage'+stage);
        if(!mobile){
          if(!await page.evaluate(()=>!!document.pointerLockElement))throw Error('No pointer capture on S'+stage);
          await page.keyboard.down('w');await wait(495);await page.keyboard.up('w');
          await page.keyboard.down('Tab');await wait(475);await shot('view'+stage);await page.keyboard.up('Tab');
          await page.keyboard.press('Escape');
        }else{
          await choose(770,316);await wait(232);await shot('jump'+stage);await choose(809,68);
        }
        await wait(490);await shot('paused'+stage);
        if(mobile)await choose(422,288);else await choose(640,533);
        await wait(870);
      }
      await shot('home');
      log('Test audio peak '+await page.evaluate(()=>window.peak));
      if(err)throw Error('Browser errors '+err);
      if(await page.evaluate(()=>window.peak)<=0)throw Error('No audio after selecting levels');
      return;
    }
    if(mobile)await page.touchscreen.tap(255,283);else await page.mouse.click(328,525);
    await wait(820);await shot('play');
    if(process.argv.includes('--capsule') && !mobile){
      await page.keyboard.down('w');await wait(830);await page.keyboard.up('w');await wait(260);
      await page.mouse.move(328,400,{steps:5});await wait(220);await shot('core');
      await page.mouse.move(328,525,{steps:5});
      await page.keyboard.down('w');await wait(625);await page.keyboard.up('w');await wait(190);
      await page.keyboard.down('Tab');await wait(155);await shot('before');
      await page.keyboard.down('Space');await wait(255);await shot('pulse');await page.keyboard.up('Space');
      await wait(630);await shot('spent');
      await page.keyboard.up('Tab');
      await page.keyboard.down('s');await wait(512);await page.keyboard.up('s');
      await page.mouse.move(328,380,{steps:6});await wait(175);await shot('housing');
      if(err)throw Error('Browser errors '+err);
      return;
    }
    if(mobile){
      await page.touchscreen.tap(770,316);await wait(216);await shot('jump');
      await page.touchscreen.tap(809,68);await wait(350);await shot('pause');
    }else{
      log('Test pointer lock '+await page.evaluate(()=>!!document.pointerLockElement));
      await page.keyboard.down('w');await wait(773);await page.keyboard.up('w');await shot('run');
      await page.keyboard.down('Tab');await wait(450);await shot('retro');await page.keyboard.up('Tab');
      await page.keyboard.press('Escape');await wait(500);await shot('pause');
      await page.mouse.click(640,271);await wait(500);await shot('resume');
      log('Test resume lock '+await page.evaluate(()=>!!document.pointerLockElement));
      await page.keyboard.down('a');await wait(142);await page.keyboard.down('w');await wait(576);await page.keyboard.up('w');await wait(631);await page.keyboard.up('a');await page.mouse.move(155,266,{steps:10});await wait(184);await shot('island');
      await page.keyboard.down('Tab');await wait(530);await shot('chart');await page.keyboard.up('Tab');
    }
    log('Test last 60 frames '+await page.evaluate(()=>JSON.stringify(bench.t.slice(-60).map(x=>Math.round(x)))));
    log('Test audio peak '+await page.evaluate(()=>window.peak));
    log('Test errors '+err);
    if(err)throw Error('Browser errors '+err);
  }catch(e){console.error(e.message);process.exitCode=1}
  finally{fs.writeFileSync(path.join(out,mode+'.log'),lines.join('\n'));if(browser)await browser.close();server.close()}
});
