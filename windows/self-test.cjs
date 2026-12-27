const {spawnSync}=require('node:child_process');
const {mkdtempSync}=require('node:fs');
const os=require('node:os'),path=require('node:path');
const dir=mkdtempSync(path.join(os.tmpdir(),'muse-manager-test-'));
const electron=require('electron');
for(const phase of ['write','read']){
 const result=spawnSync(electron,['.', '--self-test-'+phase],{
   env:{...process.env,MUSE_TEST_DATA:dir},stdio:'inherit',cwd:__dirname
 });
 if(result.status!==0)process.exit(result.status??1)
}
console.log('PASS: independent session cookies survived a separate app restart');