import {readFileSync,writeFileSync,copyFileSync} from 'node:fs';
const src=new URL('../.godot/source/',import.meta.url);
const out=new URL('../data/',import.meta.url);
const {chapters,catalogs,voices}=JSON.parse(readFileSync(new URL('World.json',src)));
if(chapters.flatMap(c=>c.questions).length!==353) throw Error('题库数量变化，请核对');
writeFileSync(new URL('world.json',out),JSON.stringify({chapters,catalogs,voices}));
for (const file of Object.values(voices)) {
  if (!/^[a-z0-9]+\.mp3$/i.test(file)) throw Error(file);
  copyFileSync(new URL('Voice/'+file,src),new URL(file,out));
}
