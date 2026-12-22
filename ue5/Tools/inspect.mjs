// 仅检查导出后的 SBM 网格，未调用 UE 渲染器。
import {createRequire} from 'node:module';
import {readFileSync,readdirSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const requireWeb=createRequire(new URL('../../web3d/package.json',import.meta.url));
const web=fileURLToPath(new URL('../../web3d/',import.meta.url));
const data=fileURLToPath(new URL('../Content/SpiritData/',import.meta.url));
const bundle=await requireWeb('esbuild').build({entryPoints:[web+'node_modules/three/build/three.module.js'],bundle:true,write:false,globalName:'T'});
const browser=await requireWeb('puppeteer-core').launch({executablePath:process.env.CHROME_BIN||'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
try {
  const p=await browser.newPage();
  await p.setViewport({width:1056,height:846});
  await p.setContent(`<style>body{background:#eff0e5;margin:0;font-family:system-ui;color:#184941}h1{font-size:22px;margin:20px 30px}section{display:grid;grid-template-columns:repeat(3,1fr);gap:10px;margin:0 25px}article{background:#fffdf6;border-radius:20px;text-align:center;padding-bottom:10px;font-weight:700}img{display:block;margin:auto;height:212px}</style><h1>灵兽奇境　·　迁移网格核对　 /　浏览器离线渲染</h1><section></section>`);
  // setContent 会重建文档，脚本在新文档内注册。
  await p.addScriptTag({content:bundle.outputFiles[0].text});
  const {catalogs}=JSON.parse(readFileSync(data+'World.json'));
  const files=readdirSync(data).filter(f=>f.endsWith('.sbm'));
  for(const file of files) {
    const id=file.split('_')[1].split('.')[0];
    const name=catalogs.HERO_CATALOG[id]?.name||catalogs.SPIRIT_CATALOG[id]?.name||'猫头鹰爷爷';
    await p.evaluate(({raw,name})=>{
      const bytes=Uint8Array.from(atob(raw),c=>c.charCodeAt(0));
      const b=new DataView(bytes.buffer);
      let k=0;
      const u=()=>{k+=4;return b.getUint32(k-4,true);};
      const f=()=>{k+=4;return b.getFloat32(k-4,true);};
      if(u()!==0x314d4253)throw Error('文件头错误');
      const scene=new T.Scene(), group=new T.Group();
      for(let parts=u();parts--;){
        const px=f(),py=f(),pz=f();
        for(let sections=u();sections--;){
          const color=u(),n=u(),m=u(),pts=[],norm=[],indices=[];
          for(let i=0;i<n;i++) {
            const x=f()+px,y=f()+py,z=f()+pz,a=f(),d=f(),c=f();
            pts.push(y,z,x);norm.push(d,c,a);
          }
          for(let i=0;i<m;i+=3){const a=u(),d=u(),c=u();indices.push(a,c,d);}
          const geo=new T.BufferGeometry();
          geo.setAttribute('position',new T.Float32BufferAttribute(pts,3));
          geo.setAttribute('normal',new T.Float32BufferAttribute(norm,3));
          geo.setIndex(indices);
          group.add(new T.Mesh(geo,new T.MeshStandardMaterial({color})));
        }
      }
      const bounds=new T.Box3().setFromObject(group);
      const size=bounds.getSize(new T.Vector3());
      group.position.copy(bounds.getCenter(new T.Vector3())).negate();
      const r=Math.max(size.y,size.x*.72)*.57;
      const camera=new T.OrthographicCamera(-1.4*r,1.4*r,r,-r,1,3000);
      camera.position.set(140,80,1000);camera.lookAt(0,0,0);
      const light=new T.DirectionalLight(0xfff4dd,2.1);
      light.position.set(2,4,4);
      scene.add(group,new T.HemisphereLight(0xffffff,0xecddcf,1.8),light);
      const renderer=new T.WebGLRenderer({alpha:true,antialias:true});
      renderer.setSize(560,400);renderer.render(scene,camera);
      const item=document.createElement('article'),img=new Image();
      img.src=renderer.domElement.toDataURL();
      item.append(img,name);
      document.querySelector('section').append(item);
      renderer.dispose();renderer.forceContextLoss();
    },{raw:readFileSync(data+file,'base64'),name});
  }
  await p.evaluate(()=>Promise.all([...document.images].map(i=>i.decode())));
  await p.screenshot({path:process.argv[2]||'Meshes.png',fullPage:true});
} finally {await browser.close();}
