const {app, BrowserWindow, WebContentsView, ipcMain, session} = require('electron');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {randomUUID} = require('node:crypto');
const HOME='https://muse.ai/';
const TEST=process.argv.includes('--self-test-write')||process.argv.includes('--self-test-read');
if(TEST){const d=process.env.MUSE_TEST_DATA;if(!d||!path.resolve(d).startsWith(path.join(os.tmpdir(),'muse-manager-test-')))throw new Error('Test data folder required');app.setPath('userData',d)}
const idOK=id=>typeof id==='string'&&/^[0-9a-f-]{36}$/.test(id);
const validName=n=>typeof n==='string'&&n.trim().length>0&&n.trim().length<=60;
let main, activeView, accounts=[], selected=null;
const views=new Map();
const accountPath=()=>path.join(app.getPath('userData'),'accounts.json');
function save(){fs.writeFileSync(accountPath(),JSON.stringify({accounts,selected},null,2),'utf8')}
function read(){try{const data=JSON.parse(fs.readFileSync(accountPath(),'utf8'));accounts=data.accounts.filter(a=>idOK(a.id)&&validName(a.name));selected=accounts.some(a=>a.id===data.selected)?data.selected:null}catch{accounts=[];selected=null}}
function state(){return {accounts,selected}}
function layout(){if(!main||!activeView)return;const [w,h]=main.getContentSize();activeView.setBounds({x:252,y:57,width:Math.max(0,w-252),height:Math.max(0,h-57)})}
function secureOptions(partition){return {partition,contextIsolation:true,nodeIntegration:false,sandbox:true,webSecurity:true,webviewTag:false}}
function allowed(url){try{return new URL(url).protocol==='https:'||url==='about:blank'}catch{return false}}
function protect(wc,partition){
 for(const event of ['will-navigate','will-redirect'])wc.on(event,(e,url)=>{if(!allowed(url))e.preventDefault()});
 wc.setWindowOpenHandler(({url})=>allowed(url)?{action:'allow',overrideBrowserWindowOptions:{webPreferences:secureOptions(partition)}}:{action:'deny'});
}
function select(id){
 if(!accounts.some(a=>a.id===id))throw new Error('Account not found');
 if(activeView)main.contentView.removeChildView(activeView);
 selected=id;
 let v=views.get(id);
 if(!v){const p='persist:muse-'+id;v=new WebContentsView({webPreferences:secureOptions(p)});protect(v.webContents,p);views.set(id,v);v.webContents.loadURL(HOME).catch(()=>{})}
 main.contentView.addChildView(v);activeView=v;layout();save();return state()
}
function trusted(e){if(e.sender!==main?.webContents||e.senderFrame!==main.webContents.mainFrame)throw new Error('Invalid sender')}
function create(){
 read();main=new BrowserWindow({width:1280,height:840,minWidth:780,minHeight:520,title:'Muse Manager',webPreferences:{preload:path.join(__dirname,'preload.js'),contextIsolation:true,sandbox:true,nodeIntegration:false}});
 main.webContents.setWindowOpenHandler(()=>({action:'deny'})); main.webContents.on('will-navigate',e=>e.preventDefault());
 main.loadFile('index.html');main.on('resize',layout);
 main.on('closed',()=>{for(const v of views.values())if(!v.webContents.isDestroyed())v.webContents.close();views.clear();activeView=null;main=null});
 if(selected)select(selected);
}
function handle(name,fn){ipcMain.handle('manager:'+name,(e,...args)=>{trusted(e);return fn(...args)})}
handle('modal',visible=>{if(typeof visible!=='boolean')throw new Error('Invalid modal state');activeView?.setVisible(!visible)});handle('list',state);handle('add',name=>{if(!validName(name))throw new Error('Invalid name');const a={id:randomUUID(),name:name.trim()};accounts.push(a);return select(a.id)});
handle('select',select);handle('rename',(id,name)=>{const a=accounts.find(x=>x.id===id);if(!a||!validName(name))throw new Error('Invalid account or name');a.name=name.trim();save();return state()});
handle('remove',id=>{if(!accounts.some(a=>a.id===id))throw new Error('Invalid account');accounts=accounts.filter(a=>a.id!==id);if(selected===id){if(activeView)main.contentView.removeChildView(activeView);activeView=null;selected=null}const v=views.get(id);if(v){v.webContents.close();views.delete(id)}save();return accounts.length&&!selected?select(accounts[0].id):state()});
handle('navigate',action=>{const w=activeView?.webContents;if(!w)return;if(action==='back'&&w.navigationHistory.canGoBack())w.navigationHistory.goBack();if(action==='forward'&&w.navigationHistory.canGoForward())w.navigationHistory.goForward();if(action==='refresh')w.reload();if(action==='home')w.loadURL(HOME).catch(()=>{})});
async function selfTest(){
 const assert=require('node:assert/strict');
 const a=session.fromPartition('persist:synthetic-a'), b=session.fromPartition('persist:synthetic-b');
 const key={url:'https://example.test/',name:'synthetic',value:'a',expirationDate:Math.floor(Date.now()/1000)+3600};
 if(process.argv.includes('--self-test-write')){await a.cookies.set(key);await b.cookies.set({...key,value:'b'});await a.cookies.flushStore();await b.cookies.flushStore()}
 assert.equal((await a.cookies.get({name:'synthetic'}))[0].value,'a');assert.equal((await b.cookies.get({name:'synthetic'}))[0].value,'b');
 assert.notEqual(a.storagePath,b.storagePath);assert.equal(a.isPersistent(),true);assert.equal(b.isPersistent(),true);
 console.log('PASS: isolated persistent account sessions (synthetic cookies only)');app.exit(0);
}
app.whenReady().then(()=>TEST?selfTest().catch(e=>{console.error(e);app.exit(1)}):create());app.on('window-all-closed',()=>app.quit());
