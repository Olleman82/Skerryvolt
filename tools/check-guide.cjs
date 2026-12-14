const {chromium}=require(process.env.PLAYWRIGHT || "playwright-core");
const path=require('node:path');
const {pathToFileURL}=require('node:url');
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
  try {
    const page=await browser.newPage();
    const errors=[];
    page.on("pageerror", e=>errors.push(String(e)));
    page.on("requestfailed", req=>errors.push(req.url()));
    await page.goto(pathToFileURL(path.resolve("source/Spelguide.html")).href);
    for(const width of [1280,390]) {
      await page.setViewportSize({width,height:900});
      const buttons=page.getByRole('button');
      if(await buttons.count()!==8)throw Error('Missing gallery options');
      for(const button of await buttons.all()) {
        await button.click();
        await page.locator('#frame').evaluate(im=>im.decode());
        if(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth))throw Error('Scroll width '+width);
      }
      console.log(width,'OK, 8 views');
    }
    if(errors.length)throw Error(errors.join("\n"));
  }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1})
