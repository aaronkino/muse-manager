const {contextBridge,ipcRenderer}=require('electron');
contextBridge.exposeInMainWorld('manager',Object.freeze({
modal:visible=>ipcRenderer.invoke('manager:modal',visible),list:()=>ipcRenderer.invoke('manager:list'),add:name=>ipcRenderer.invoke('manager:add',name),
select:id=>ipcRenderer.invoke('manager:select',id),rename:(id,name)=>ipcRenderer.invoke('manager:rename',id,name),
remove:id=>ipcRenderer.invoke('manager:remove',id),navigate:action=>ipcRenderer.invoke('manager:navigate',action)
}));