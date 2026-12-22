// 直接运行原版内容模块和造型工厂，避免维护两套题库和角色定义。
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { readFile, writeFile, mkdir, copyFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
import { CHAPTERS } from '../../web3d/src/chapters/index.js';
import * as catalogs from '../../web3d/src/core/catalogs.js';
const web = fileURLToPath(new URL('../../web3d/', import.meta.url));
const out = fileURLToPath(new URL('../.godot/source/', import.meta.url));
const requireWeb = createRequire(web+'package.json');
const {build} = requireWeb('esbuild');
const puppeteer = requireWeb('puppeteer-core');
const bundle = await build({
  absWorkingDir:web, bundle:true, write:false, globalName:'SourceGame', define:{'import.meta.env.BASE_URL':'"/"'},
  stdin:{resolveDir:web,contents:`
    export { ALL_KNOWLEDGE } from './src/knowledge.js';
    export { buildKid } from '../godot3d/tools/heroes.js';
    export { creature } from '../godot3d/tools/creatures.js';
    export { buildFurniture } from './src/toon.js';
    export { Vector3, Matrix3 } from 'three';
  `},
});
await mkdir(out+'Voice',{recursive:true});
const browser = await puppeteer.launch({executablePath:process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
try {
  const page = await browser.newPage();
  await page.addScriptTag({content:bundle.outputFiles[0].text});
  const bank = await page.evaluate(()=>SourceGame.ALL_KNOWLEDGE);
  assert.equal(new Set(bank.map(q=>q.id)).size,bank.length);
  for (const item of bank) assert.ok(item.quiz.opts[item.quiz.a]);
  const chapters = CHAPTERS.map(c=>{
    const {streamX,...world} = c.world;
    const all = Object.fromEntries(Object.keys(c.flags).map(k=>[k,true]));
    const dialogs = Object.fromEntries(Object.entries(c.dialogs).map(([key,make])=>{
      const variant = done => c.id==='ch1' ? make(done,'{hero}') : make(done?all:c.flags,'{hero}');
      return [key,{initial:variant(false),complete:variant(true)}];
    }));
    const river = Array.from({length:321},(_,i)=>[i-160,streamX(i-160)]);
    const questions = bank.filter(q=>q.chapter===c.id);
    assert.ok(questions.length && questions.every(q=>c.topics[q.topicId]));
    console.log(c.id,c.mainline.length,'关',questions.length,'题');
    return {...c,dialogs,world:{...world,river},questions};
  });
  const voices=JSON.parse(await readFile(web+'src/voice-manifest.json','utf8'));
  for(const name of new Set(Object.values(voices))) {
    assert.match(name,/^[a-z0-9]+\.mp3$/i);
    await copyFile(web+'public/voice/'+name,out+'Voice/'+name);
  }
  const pack = JSON.stringify({version:1,chapters,catalogs,voices},(key,value)=>{
    if(typeof value==='function'||(typeof value==='number'&&!Number.isFinite(value))) throw Error(key);
    return value;
  });
  await writeFile(out+'World.json',pack+'\n');
  // 每个部件以支点为局部原点。web 角色面向 +Z，UE 面向 +X，长度单位从米转为厘米。
  for(const [kind,ids] of [['item',Object.keys(catalogs.FURNITURE_CATALOG)],['hero',Object.keys(catalogs.HERO_CATALOG)],['pet',Object.keys(catalogs.SPIRIT_CATALOG)],['npc',['owl','lark','beaver','deer','boss','mechcoon','frog','sheep','whale','dolphin','coral','lanternfish','seahorse','octopus','crab','starfish']]]) {
    if(process.env.CREATURE_ONLY && !['npc','pet'].includes(kind)) continue;
    if(process.env.HERO_ONLY && kind!=='hero') continue;
    for(const base of ids) for(const hat of kind==='hero'?Object.keys(catalogs.HAT_CATALOG):['none']) {
      const id=hat==='none'?base:base+'_'+hat;
      const encoded=await page.evaluate(({kind,id,hat})=>{
        const {buildKid,creature,buildFurniture,Vector3,Matrix3}=SourceGame;
        const actor=kind==='item'?{root:buildFurniture(id)}:kind==='hero'?buildKid(id,hat):creature(id);
        actor.root.updateMatrixWorld(true);
        const roots=[actor.root];
        if(kind==='hero') roots.push(...[...actor.rig.arms,...actor.rig.legs,...actor.rig.elbows,...actor.rig.wrists,...actor.rig.knees,...actor.rig.ankles].map(j=>j.piv),actor.rig.head,actor.rig.eyes,actor.rig.smile,actor.rig.mantle);
        if(actor.pivots) roots.push(...actor.pivots);
        const parts=roots.map(root=>({pivot:root.getWorldPosition(new Vector3()), batches:new Map()}));
        actor.root.traverseVisible(mesh=>{
          if(!mesh.isMesh || !mesh.material.color || mesh.material.opacity<0.2 || !mesh.material.visible) return;
          let parent=mesh;
          while(!roots.includes(parent)) parent=parent.parent;
          const {pivot,batches}=parts[roots.indexOf(parent)];
          const key=mesh.material.color.getHex();
          if(!batches.has(key)) batches.set(key,{vertices:[],indices:[]});
          const {vertices,indices}=batches.get(key);
          const base=vertices.length/6, geo=mesh.geometry;
          const normalMatrix=new Matrix3().getNormalMatrix(mesh.matrixWorld);
          const {position,normal}=geo.attributes;
          for(let i=0;i<position.count;i++) {
            const v=new Vector3().fromBufferAttribute(position,i).applyMatrix4(mesh.matrixWorld).sub(pivot);
            const n=new Vector3().fromBufferAttribute(normal,i).applyNormalMatrix(normalMatrix);
            vertices.push(v.z*100,v.x*100,v.y*100,n.z,n.x,n.y);
          }
          const index=i=>base+(geo.index?geo.index.getX(i):i);
          const flip=mesh.matrixWorld.determinant()>0;
          for(let i=0;i<(geo.index?.count??position.count);i+=3)
            indices.push(index(i),index(i+(flip?2:1)),index(i+(flip?1:2)));
        });
        // 小端，SBM1，部件个数；每部件支点、分段数；每段 sRGB、顶点数、索引数、数据。
        const bytes=[];
        const u32=(...nums)=>bytes.push(new Uint32Array(nums));
        u32(0x314d4253,parts.length);
        for(const {pivot,batches} of parts) {
          bytes.push(new Float32Array([pivot.z*100,pivot.x*100,pivot.y*100]));
          u32(batches.size);
          for(const [color,{vertices,indices}] of batches) {
            u32(color,vertices.length/6,indices.length);
            bytes.push(new Float32Array(vertices),new Uint32Array(indices));
          }
        }
        const blob=new Blob(bytes);
        return new Promise(resolve=>{
          const reader=new FileReader();
          reader.onload=()=>resolve(reader.result.split(',')[1]);
          reader.readAsDataURL(blob);
        });
      },{kind,id:base,hat});
      const data=Buffer.from(encoded,'base64');
      await writeFile(out+kind+'_'+id+'.sbm',data);
      console.log(kind,id,data.length);
    }
  }
} finally { await browser.close(); }
