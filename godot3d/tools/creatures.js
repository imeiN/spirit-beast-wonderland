// 每只灵兽或岛民共享身体、双眼、左右附肢、尾饰五个基础支点，步行岛民另有两只脚。面朝 +Z。
import {Group, Mesh, MeshBasicMaterial, Vector3, SphereGeometry, CatmullRomCurve3,
  TubeGeometry, TorusGeometry, BoxGeometry, BufferGeometry, Float32BufferAttribute} from '../../web3d/node_modules/three/build/three.module.js';

const palette={
  firefly:[0xffb321,0xfb6b25,0x58e1eb],sprout:[0x86d75c,0x178763,0xe3fa72],
  cloud:[0xb5eafa,0x5788da,0xff93ad],sunbird:[0xffb02c,0xc83429,0xffed70],
  mechcoon:[0x5297a7,0x224760,0xf7993a],owl:[0xad603e,0x613541,0x3ca998],
  beaver:[0xbd7043,0x663c33,0x168995],deer:[0xe99b54,0x86452c,0x44be91],
  frog:[0x62c85a,0x168b64,0xffbb42],sheep:[0xffecd9,0x965875,0xe5666a],
  lark:[0xffcc58,0xc26035,0x3d9bb1],boss:[0xc4acf5,0x694aab,0x8bf3ff],
  whale:[0x418ce0,0x164786,0x64eae1],dolphin:[0x50c4df,0x246da5,0xffb43a],
  seahorse:[0xffb74c,0xe16d38,0x36c9ba],octopus:[0xd585d5,0x7e3896,0x3cb6ad],
  crab:[0xfa7940,0xa2373c,0xffc567],lanternfish:[0x6c7be6,0x313682,0xffde4e],
  starfish:[0xff9576,0xd54b49,0xffdd60],coral:[0xff8796,0xd94565,0x39c7b1]
};
const ink=0x282038,cream=0xffefcf,gold=0xffbd43,white=0xfffdf2;
export function creature(id){
  const [fur,shade,accent]=palette[id], root=new Group(), pivots=[];
  let parent=root;
  function pivot(x,y,z){
    const p=new Group();p.position.set(x,y,z);root.add(p);pivots.push(p);return p;
  }
  function add(g,c,x,y,z,r=0){
    const o=new Mesh(g,new MeshBasicMaterial({color:c}));
    o.position.set(x,y,z);o.rotation.z=r;parent.add(o);return o;
  }
  function ball(c,x,y,z,w,h=w,d=w,r=0,n=12){
    const o=add(new SphereGeometry(1,n,Math.max(6,n/2)),c,x,y,z,r);
    o.scale.set(w,h,d);return o;
  }
  const box=(c,x,y,z,w,h,d,r=0)=>add(new BoxGeometry(w,h,d),c,x,y,z,r);
  const ring=(c,x,y,z,r,t)=>add(new TorusGeometry(r,t,6,24),c,x,y,z);
  function stem(c,width,...rows){
    const path=new CatmullRomCurve3(rows.map(p=>new Vector3(...p)));
    return add(new TubeGeometry(path,14,width,7,false),c,0,0,0);
  }
  // 翎羽、耳尖、花瓣等使用沿弯曲中心线逐渐收尖的截面。
  function plume(c,x,y,z,w,h,d,a=0,bend=0){
    const v=[],idx=[];
    for(let j=0;j<=9;j++){
      const t=j/9,f=.001+Math.sin(Math.PI*t)**.72*(1.28-.63*t);
      for(let k=0;k<12;k++){
        const u=k*Math.PI/6;
        v.push(w*f*Math.sin(u)+bend*t*t,h*t,d*f*Math.cos(u));
        const i=j*12+k,m=j*12+(k+1)%12;
        if(j<9)idx.push(i,m,i+12,m,m+12,i+12);
      }
    }
    const g=new BufferGeometry();g.setAttribute('position',new Float32BufferAttribute(v,3));
    g.setIndex(idx);g.computeVertexNormals();return add(g,c,x,y,z,a);
  }
  function star(x,y,z,r,c=gold){
    for(const a of [0,Math.PI/2])ball(c,x,y,z,.31*r,r,.031,a,10);
  }
  const bird=['owl','sunbird','lark'].includes(id);
  const sea=['whale','dolphin','lanternfish'].includes(id);
  const pet=['firefly','cloud','sprout'].includes(id);
  const tiny=sea||pet||['crab','starfish','octopus','coral'].includes(id);
  const cy=tiny?0:.29;
  const eyes=pivot(0,cy+.02+(id==='frog'?.355:id==='crab'?.53:0),.52);
  const wings=[-1,1].map(s=>pivot(s*.53,tiny?-.09:-.23,0));
  const ornament=pivot(0,.58+cy,0);
  const sides=[-1,1];
  if(!tiny){
    ball(fur,0,-.41,0,.611,.55,.485,0,22);
    ball(cream,0,-.463,.24,.469,.455,.303,0,20);
    for(const s of sides){
      if(['beaver','mechcoon','deer','sheep'].includes(id)){
        parent=pivot(s*.294,-.914,.103);
        ball(shade,0,0,0,.199,.122,.236);
        parent=root;
      }else ball(bird?gold:shade,s*.294,-.914,.103,.199,.122,.236);
      if(bird)for(let j=-1;j<=1;j++)ball(gold,s*.29+j*.105,-.946,.26,.065,.063,.159);
    }
    ball(shade,0,-.201,.018,.644,.136,.516,.073);
    ball(accent,0,-.16,.025,.637,.101,.508,-.052);
    ball(gold,0,-.269,.57,.12,.124,.055);
    star(0,-.27,.63,.076,cream);
  }
  if(sea){
    ball(fur,0,0,0,.847,.658,.83,0,28);
    ball(cream,0,-.265,.143,.789,.45,.712,0,22);
    ornament.position.set(0,.04,-.58);
    parent=ornament;
    stem(fur,.211,[0,0,0],[.43,.033,-.24],[.94,.424,-.416]);
    for(const s of sides)plume(fur,.94,.38,-.42,.175,.61,.114,-s*1.02);
    parent=root;
    if(id==='lanternfish'){
      stem(shade,.046,[0,.6,0],[0,1.04,.263],[0,.918,.72]);
      ball(accent,0,.826,.72,.146);star(0,.826,.865,.105,white);
    }else if(id==='whale'){
      for(const s of sides){
        stem(accent,.044,[0,.58,0],[s*.112,.903,0],[s*.331,.937,0]);
        ball(0xb2f7ff,s*.361,.893,0,.084,.117,.087,s*.32);
        ball(accent,s*.511,.751,0,.047);
      }
    }else{
      plume(shade,0,.488,-.224,.101,.557,.262,0,-.094);
      ball(fur,0,-.103,.754,.298,.13,.407);
    }
  }else if(id==='starfish'){
    for(let i=0;i<5;i++){
      const a=i*Math.PI*.4;
      plume(fur,0,0,0,.372,1.14,.237,a,.062);
      ball(cream,-.758*Math.sin(a),.758*Math.cos(a),.167,.058);
    }
    ball(fur,0,0,0,.61,.61,.37);
  }else{
    ball(fur,0,cy,0,id==='crab'?.822:.726,id==='crab'?.47:.606,.57,0,26);
    if(id!=='octopus' && id!=='crab'){
      ball(cream,0,cy-.093,.176,.603,.474,.436,0,22);
    }
  }
  // 每种角色独有的头冠、工具与轮廓。
  for(const s of sides){
    if(id==='owl'){
      plume(shade,s*.401,.55,-.023,.183,.615,.153,-s*.54);
      ball(cream,s*.323,.368,.391,.378,.397,.204);
      ring(0x683428,s*.322,.336,.604,.304,.043);
      ring(gold,s*.322,.336,.634,.302,.021);
      for(let j=0;j<2;j++)plume(shade,s*(.27+j*.12),.578,.55,.073,.345,.048,-s*1.02);
      for(let i=0;i<2;i++)ball(0xbf7953,s*.163,-.52-i*.156,.519-i*.046,.052,.081,.023,s*.6);
    }else if(id==='deer'){
      stem(shade,.062,[s*.35,.658,0],[s*.563,1.067,0],[s*.561,1.431,0]);
      stem(shade,.052,[s*.522,1.,0],[s*.833,1.215,0],[s*.865,1.366,0]);
      stem(shade,.043,[s*.545,1.174,0],[s*.373,1.366,0]);
      for(const [x,y] of [[.561,1.431],[.865,1.366],[.373,1.366]])ball(gold,x*s,y,0,.067);
      plume(fur,s*.497,.522,0,.167,.637,.127,-s*1.117);
      plume(0xffb895,s*.567,.555,.081,.094,.423,.072,-s*1.117);
      for(let j=0;j<3;j++)ball(cream,s*(.398+.058*j),.565+.049*(j%2),.445-.054*j,.042);
    }else if(id==='sheep'||id==='boss'||id==='cloud'){
      for(let j=0;j<4;j++){
        const a=j*.546;
        ball(id==='sheep'?white:fur,s*.596*Math.sin(a),cy+.494*Math.cos(a),-.036,.254+.055*Math.cos(a),.277,.345);
      }
      if(id==='sheep'){
        ring(shade,s*.72,.386,.205,.202,.081);
        ball(0xf3b483,s*.72,.386,.205,.14,.143,.076);
      }
      if(id==='boss')plume(shade,s*.461,.672,0,.166,.712,.129,-s*.21,-s*.148);
      if(id==='cloud'){
        ball(white,s*.433,-.314,.025,.349,.27,.386);
        plume(0x57cdec,s*.401,-.875,0,.099,.31,.09);
      }
    }else if(id==='mechcoon'){
      plume(shade,s*.428,.564,0,.236,.691,.172,-s*.262);
      plume(accent,s*.464,.68,.107,.124,.407,.094,-s*.262);
      ball(shade,s*.319,.326,.465,.346,.243,.145,s*.281);
      ball(gold,s*.735,.225,0,.127,.206,.21);
      ball(shade,s*.759,.221,.102,.083,.098,.122);
      for(let j=0;j<2;j++)plume(cream,s*.456,.18-j*.09,.236,.071,.422,.079,-s*1.74);
    }else if(id==='beaver'){
      ball(shade,s*.557,.689,0,.183,.19,.135);
      ball(0xfdac78,s*.557,.689,.087,.106,.116,.083);
      box(white,s*.061,-.017,.638,.105,.166,.059);
    }else if(id==='frog'){
      ball(fur,s*.356,.655,.08,.317,.317,.356);
      ball(cream,s*.356,.674,.324,.239,.231,.134);
    }else if(id==='firefly'){
      stem(shade,.027,[s*.152,.508,0],[s*.235,.81,0],[s*.462,.895,.053]);
      ball(gold,s*.471,.88,.05,.093);
      star(s*.471,.88,.138,.071,white);
    }else if(id==='coral'){
      stem(shade,.088,[s*.32,.377,0],[s*.553,.765,0],[s*.52,1.187,0]);
      stem(fur,.072,[s*.493,.725,0],[s*.836,.783,0],[s*.929,1.044,0]);
      stem(fur,.071,[s*.555,.894,0],[s*.299,1.095,0]);
      for(const [x,y] of [[.52,1.19],[.93,1.04],[.299,1.095]])ball(cream,x*s,y,0,.093);
    }else if(id==='crab'){
      stem(shade,.069,[s*.349,.206,0],[s*.367,.571,.19]);
      ball(cream,s*.366,.548,.19,.2);
      for(let i=0;i<3;i++)stem(shade,.063,[s*.468,-.152,.05],[s*(.873+i*.093),-.215,.31-i*.31],[s*(1.04+i*.085),-.467,.31-i*.31]);
    }
    if(id==='octopus'||id==='coral'){
      for(let j=0;j<(id==='octopus'?4:3);j++){
        const a=(j+.5)*Math.PI/(id==='octopus'?4:3);
        const x=s*Math.sin(a),z=Math.cos(a);
        stem(fur,.123,[x*.284,-.354,z*.28],[x*.494,-.591,z*.451],[x*.812,-.542,z*.815],[x*.83,-.373,z*.831]);
        ball(cream,x*.825,-.362,z*.826,.086);
      }
    }
  }
  if(id==='firefly'||id==='cloud'||id==='sprout'){
    ball(shade,0,-.473,0,.515,.158,.45);
    ball(gold,0,-.472,.436,.154,.155,.073);
    star(0,-.468,.514,.116,white);
    if(id==='firefly'){
      ball(0xffdc48,0,-.427,-.312,.426,.423,.495);
      for(let j=-1;j<=1;j++)ball(gold,0,-.46+j*.15,-.29,.407,.044,.552);
    }
  }
  if(id==='mechcoon'){
    parent=ornament;ornament.position.set(.391,-.518,-.26);
    stem(shade,.141,[0,0,0],[.522,.108,-.352],[.602,.64,-.433]);
    ring(gold,.602,.716,-.417,.23,.079);
    for(let j=0;j<8;j++){
      const a=j*Math.PI/4;
      box(accent,.602+.302*Math.sin(a),.716+.302*Math.cos(a),-.412,.12,.125,.115,-a);
    }
  }else if(id==='beaver'){
    parent=ornament;ornament.position.set(0,-.686,-.298);
    ball(shade,.492,.277,-.314,.303,.731,.143,-.933);
  }else if(!sea){
    parent=ornament;
    if(id==='octopus'){
      ball(0x20467c,0,.026,0,.547,.153,.442,.13);
      ball(gold,-.074,.195,0,.066);
    }else if(id==='seahorse'){
      for(let j=-1;j<=1;j++)plume(accent,j*.139,-.102,0,.109,.472,.125,-j*.391);
    }else if(id==='crab'){
      ball(0xffd09c,0,-.338,-.315,.741,.66,.413);
      ring(0xc46d4e,0,-.186,-.697,.352,.058);
    }else if(id==='sprout'){
      stem(shade,.039,[0,-.156,0],[0,.297,0]);
      plume(accent,0,.021,.025,.114,.495,.093,-.251);
    }else if(id==='cloud'){
      for(let j=0;j<3;j++)ring([0xff7979,gold,0x53c4d3][j],0,.062,-.187,.538-j*.077,.047);
    }else if(['lark','sunbird'].includes(id)){
      for(let j=-1;j<=1;j++)plume(j?shade:accent,j*.119,-.181,0,.131,.672-.143*Math.abs(j),.12,-j*.372);
      if(id==='sunbird')ring(gold,0,-.494,-.28,.935,.043);
    }else{
      star(0,.037,.191,.178);ball(cream,0,.036,.222,.05);
    }
  }
  parent=root;
  if(id==='seahorse'){
    stem(shade,.099,[0,-.619,0],[.202,-.968,0],[.691,-.929,0],[.747,-.63,0],[.503,-.54,0],[.457,-.686,0]);
    ball(fur,0,.198,.599,.177,.131,.337);ring(shade,0,.184,.899,.127,.036);
    box(cream,.273,-.479,.517,.369,.247,.064,.25);
    stem(shade,.014,[.104,-.378,.564],[.269,-.518,.564],[.432,-.312,.564]);
  }else if(bird){
    plume(gold,0,cy+.008,.627,.131,.227,.125,Math.PI);
  }else if(['mechcoon','beaver','sheep','deer'].includes(id)){
    ball(ink,0,cy-.097,.61,.108,.074,.063);
    if(id!=='beaver')stem(shade,.017,[-.089,cy-.174,.592],[0,cy-.203,.593],[.089,cy-.174,.592]);
  }else if(id==='octopus'){
    ring(shade,0,-.153,.558,.105,.051);
  }else{
    const z=sea?(id==='dolphin'?1.149:.85):id==='starfish'?.375:id==='crab'?.559:.606;
    stem(ink,.021,[-.111,cy-.129,z-.012],[0,cy-.18,z],[.111,cy-.129,z-.012]);
  }
  for(const s of sides){
    parent=eyes;
    const y=0;
    const x=s*(id==='owl'?.322:(id==='frog'||id==='crab')?.36:sea?.401:.268);
    const z=(id==='frog'?.44:id==='crab'?.37:sea?.702:id==='starfish'?.326:id==='mechcoon'?.59:id==='owl'?.559:.529)-eyes.position.z;
    ball(white,x,y,z,.155,.186,.082);
    ball(ink,x,y,z+.044,.128,.164,.073);
    ball(shade,x,y-.037,z+.084,.102,.115,.043);
    ball(ink,x,y+.02,z+.103,.082,.101,.033);
    ball(white,x-.036,y+.074,z+.131,.039);
    ball(white,x+.044,y-.065,z+.127,.019);
    parent=wings[s<0?0:1];
    if(id==='sprout'){
      parent.position.set(0,.731,0);
      plume(shade,0,0,0,.198,.849,.089,-s*1.182);
      stem(accent,.019,[0,0,.042],[s*.351,.146,.095],[s*.708,.281,.044]);
    }else if(id==='firefly'||bird){
      parent.position.z=-.11;
      for(let j=0;j<3;j++){
        const a=-s*((id==='firefly'? .789:1.314)+j*.375);
        plume([accent,fur,shade][j],0,0,0,.188,.968-.114*j,.099,a);
        plume(cream,0,0,.077,.049,.787-.116*j,.045,a);
      }
    }else if(id==='crab'){
      stem(shade,.079,[0,0,0],[s*.417,.132,0],[s*.65,.466,0]);
      ball(fur,s*.669,.496,0,.246,.221,.136);
      for(const k of sides)plume(fur,s*.669,.53,0,.113,.428,.123,k*.49);
    }else if(sea){
      plume(shade,0,0,0,.182,.711,.14,-s*2.183);
    }else{
      ball(fur,s*.184,-.079,0,.163,.329,.173,s*.662);
      ball(cream,s*.313,-.273,.014,.132,.127,.142);
      if(id==='octopus'&&s===1){
        box(0x653332,.426,.069,.18,.052,.82,.068,-.256);
        plume(gold,.523,.414,.182,.087,.273,.071,-.26);
      }
    }
  }
  return {root,pivots};
}
