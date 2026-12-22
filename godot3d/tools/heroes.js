// 角色造型以米为单位，面向 +Z。每条发束、耳朵、衣摆都使用独立的截面曲线。
import {Group, Mesh, MeshBasicMaterial, Vector3, SphereGeometry, CatmullRomCurve3,
  TubeGeometry, BufferGeometry, Float32BufferAttribute} from '../../web3d/node_modules/three/build/three.module.js';
import {RoundedBoxGeometry} from '../../web3d/node_modules/three/examples/jsm/geometries/RoundedBoxGeometry.js';

export function buildKid(id,hat) {
  const root=new Group(), rig={arms:[],legs:[],knees:[],ankles:[],elbows:[],wrists:[]};
  let parent=root;
  const fox=id==='fox', bunny=id==='bunny', panda=id==='panda';
  const [hair,light,coat,trim,gem,iris]=fox?
    [0x602731,0x863332,0xcd4826,0x11626b,0x52efcf,0x169882]:bunny?
    [0x482954,0x663270,0xcc486c,0x63357b,0xffbc69,0xa761b4]:
    [0x192541,0x293a59,0x237799,0x203859,0xffb82c,0x2976a1];
  const skin=0xffd6b3, cream=0xffedc8, gold=0xffbd45, dark=0x351e30, boot=0x512c32;
  function mesh(geo,c,p=[0,0,0],rz=0){
    const o=new Mesh(geo,new MeshBasicMaterial({color:c}));
    o.position.set(...p); o.rotation.z=rz; parent.add(o); return o;
  }
  function oval(c,p,r,rz=0,n=16){
    const o=mesh(new SphereGeometry(1,n,Math.max(8,n/2)),c,p,rz);
    o.scale.set(...r); return o;
  }
  function pack(c,p,size,r=.04){
    return mesh(new RoundedBoxGeometry(...size,2,r),c,p);
  }
  function line(c,r,...pts){
    const path=new CatmullRomCurve3(pts.map(p=>new Vector3(...p)));
    return mesh(new TubeGeometry(path,12,r,7,false),c);
  }
  // 顺序为从下向上的 [x,y,z,横半径,纵深半径]，截面间用样条插值。
  function loft(c,rows,n=20){
    const v=[],idx=[],steps=(rows.length-1)*4;
    const centers=new CatmullRomCurve3(rows.map(p=>new Vector3(...p)));
    const sizes=new CatmullRomCurve3(rows.map(p=>new Vector3(p[3],p[4],0)),false,'catmullrom',.34);
    for(let j=0;j<=steps;j++){
      const a=centers.getPoint(j/steps),r=sizes.getPoint(j/steps);
      for(let i=0;i<n;i++){
        const t=2*Math.PI*i/n;
        v.push(a.x+Math.max(.0001,r.x)*Math.sin(t),a.y,a.z+Math.max(.0001,r.y)*Math.cos(t));
        const k=j*n+i,b=j*n+(i+1)%n;
        if(j<steps)idx.push(k,b,k+n,b,b+n,k+n);
      }
    }
    const g=new BufferGeometry();
    g.setAttribute('position',new Float32BufferAttribute(v,3));g.setIndex(idx);g.computeVertexNormals();
    return mesh(g,c);
  }
  function star(p,r,c){
    for(const angle of [0,Math.PI/2])oval(c,p,[r*.32,r,.016],angle,12);
  }
  function limb(group,x,y){
    const piv=new Group();piv.position.set(x,y,0);root.add(piv);
    group.push({piv});parent=piv;
  }
  // 骨架以脚底为基准，靴跟和脚掌共享脚踝支点。
  const ink=fox?0x164954:bunny?0x44295f:0x182d49;
  const lining=fox?0x36b7a0:bunny?0xe68bae:0x48b4c6;
  for(const s of [-1,1]){
    limb(rig.legs,s*.136,.94);
    loft(ink,[[0,-.45,0,.081,.082],[0,-.321,0,.098,.105],[0,-.148,0,.122,.134],[0,0,0,.12,.132],[0,.07,0,0,0]],16);
    oval(ink,[0,-.39,0],[.096,.098,.098]);
    limb(rig.knees,s*.136,.545);
    loft(boot,[[0,-.408,0,.084,.094],[0,-.294,0,.087,.105],[0,-.15,0,.113,.118],[0,-.083,0,.104,.109],[0,-.044,0,.088,.094]],16);
    oval(cream,[0,-.069,0],[.119,.042,.127]);
    loft(0x96442b,[[0,-.166,0,.114,.123],[0,-.111,0,.124,.131],[0,-.098,0,.116,.118]],16);
    pack(gold,[s*.065,-.13,.109],[.061,.046,.021],.008);
    limb(rig.ankles,s*.136,.16);
    pack(0x291c2b,[0,-.13,.046],[.221,.058,.36],.028);
    loft(boot,[[0,-.115,.046,.11,.177],[0,-.06,.047,.115,.18],[0,.008,-.009,.096,.119],[0,.066,-.022,.083,.082]],18);
    oval(0x934732,[0,-.066,.116],[.111,.061,.115]);
    for(let j=0;j<2;j++) line(0xe4a565,.008,[-.067,-.031+j*.03,.145-j*.036],[0,-.009+j*.026,.147-j*.037],[.067,-.031+j*.03,.145-j*.036]);
    limb(rig.arms,s*.287,1.55);
    loft(coat,[[0,-.36,0,.075,.079],[0,-.265,0,.093,.101],[0,-.109,0,.112,.115],[0,0,0,.113,.113],[0,.077,0,.072,.072],[0,.097,0,0,0]],16);
    oval(trim,[0,-.032,0],[.126,.082,.131]);
    oval(gold,[0,-.083,0],[.122,.023,.128]);
    limb(rig.elbows,s*.287,1.205);
    oval(coat,[0,-.035,0],[.095,.134,.101]);
    loft(trim,[[0,-.268,0,.082,.088],[0,-.218,0,.093,.098],[0,-.105,0,.103,.108],[0,-.091,0,.091,.095]],16);
    for(const y of [-.118,-.232])oval(gold,[0,y,0],[.106+(y+.118)*.081,.016,.111+(y+.118)*.081]);
    oval(cream,[0,-.267,0],[.084,.037,.091]);
    limb(rig.wrists,s*.287,.91);
    oval(boot,[0,-.074,.017],[.075,.105,.088]);
    oval(0x9a5034,[-s*.058,-.066,.076],[.035,.068,.041]);
    parent=root;
  }
  oval(skin,[0,1.731,.005],[.139,.174,.131]);
  loft(coat,[[0,.882,0,0,0],[0,.913,0,.247,.19],[0,1.112,0,.231,.161],[0,1.414,0,.258,.182],[0,1.55,0,.275,.156],[0,1.693,0,.113,.094]]);
  // 下摆的波褶、缩腰和边饰沿同一组截面生成。
  function pleats(c,rows,folds){
    const cloth=loft(c,rows,64),pos=cloth.geometry.attributes.position;
    for(let i=0;i<pos.count;i++){
      const a=2*Math.PI*(i%64)/64;
      const flare=Math.max(0,Math.min(1,(1.113-pos.getY(i))*2.7));
      const f=1+.04*flare*Math.cos(folds*a);
      pos.setXYZ(i,pos.getX(i)*f,pos.getY(i)-flare*(.017*Math.cos(folds*a)+.061*(1-Math.cos(a))),pos.getZ(i)*f);
    }
    cloth.geometry.computeVertexNormals();
  }
  const edge=bunny?.735:.834, w=bunny?.419:.327;
  pleats(bunny?trim:coat,[[0,edge,0,w,w*.83],[0,.927,0,.296,.237],[0,1.115,0,.235,.174]],12);
  pleats(bunny?cream:ink,[[0,edge-.002,0,w+.005,w*.83+.005],[0,edge+.045,0,w-(bunny?.021:.004),w*.83-(bunny?.018:.004)]],12);
  pleats(gold,[[0,edge+.044,0,w-(bunny?.019:.003),w*.83-(bunny?.016:.003)],[0,edge+.059,0,w-(bunny?.028:.007),w*.83-(bunny?.024:.007)]],12);
  loft(boot,[[0,1.068,0,.261,.202],[0,1.163,0,.251,.191]]);
  pack(gold,[0,1.116,.202],[.127,.092,.028],.014);
  pack(ink,[0,1.116,.218],[.074,.044,.012],.004);
  for(const s of [-1,1]){
    line(boot,.024,[s*.207,1.603,-.12],[s*.226,1.502,.118],[s*.155,1.173,.151]);
    line(cream,.01,[s*.093,1.578,.171],[s*.032,1.326,.192],[s*.036,1.173,.179]);
    line(gold,.009,[s*.034,1.062,.198],[s*.066,.949,.241],[s*.137,edge+.068,w*.754]);
  }
  for(const y of [1.25,1.348,1.446])oval(gold,[0,y,.187],[.022,.023,.015],0,10);
  pack(boot,[.244,1.042,.121],[.122,.169,.096],.029);
  pack(0xbd6939,[.248,1.077,.162],[.133,.086,.04],.021);
  oval(gold,[.249,1.058,.19],[.019,.02,.014]);
  // 短披肩与绶带，背面依靠剪影和图案区分职业。
  loft(trim,[[0,1.449,-.087,.394,.166],[0,1.561,-.057,.376,.211],[0,1.678,-.037,.217,.183]]);
  oval(trim,[0,1.637,0],[.313,.093,.253],.085);
  oval(lining,[0,1.703,0],[.289,.061,.22],-.12);
  for(const s of [-1,1])loft(trim,[[s*.168,1.326,.185,0,0],[s*.087,1.451,.221,.057,.032],[0,1.616,.218,.037,.031]],12);
  oval(gold,[0,1.58,.251],[.087,.093,.029]);
  oval(gem,[0,1.58,.276],[.061,.065,.021]);
  star([-.01,1.596,.297],.028,cream);
  pack(boot,[0,1.321,-.264],[.481,.442,.216],.071);
  pack(panda?0x27526a:bunny?0xac4968:0xb35732,[0,1.323,-.315],[.448,.403,.167],.069);
  pack(panda?trim:bunny?coat:0xe4863b,[0,1.4,-.399],[.451,.193,.06],.03);
  for(const s of [-1,1]){
    pack(boot,[s*.151,1.303,-.425],[.044,.267,.032],.013);
    pack(gold,[s*.151,1.29,-.446],[.062,.05,.022],.008);
  }
  if(panda){
    pack(boot,[0,1.54,-.344],[.57,.112,.141],.043);
    for(const x of [-.223,.223])pack(gold,[x,1.54,-.346],[.033,.121,.149],.016);
  }else if(fox){
    oval(cream,[0,1.118,-.361],[.063,.305,.071],Math.PI/2);
    for(const x of [-.168,.168])oval(boot,[x,1.118,-.361],[.071,.036,.079],Math.PI/2);
  }
  oval(gold,[0,1.384,-.44],[.098,.098,.02]);
  oval(ink,[0,1.384,-.457],[.08,.08,.017]);
  if(bunny){
    for(const s of [-1,1])oval(cream,[s*.022,1.414,-.476],[.012,.031,.012],-s*.19);
    oval(cream,[0,1.366,-.475],[.039,.032,.013]);
  }else if(panda){
    pack(gold,[0,1.384,-.476],[.077,.077,.018],.011).rotation.z=.785;
    oval(ink,[0,1.384,-.489],[.021,.021,.008]);
  }else star([0,1.384,-.479],.068,cream);
  const mantle=new Group();
  root.add(mantle);rig.mantle=mantle;parent=mantle;
  mantle.position.set(0,1.568,-.16);
  const tail=fox?.84:bunny?.69:.56;
  for(const s of [-1,1]){
    const x=s*(fox?.398:.314);
    loft(trim,[[x,-tail,-.26,0,0],[x*.82,-tail+.16,-.231,.164,.046],[s*.239,-.31,-.143,.117,.037],[s*.174,0,0,.114,.053]],16);
    line(lining,.012,[x,-tail+.032,-.272],[s*.412,-tail+.18,-.25],[s*.334,-.31,-.158],[s*.253,-.011,-.011]);
    star([x*.85,-tail+.145,-.281],.043,gold);
  }

  // 面部贴合头部曲面，避免凸出的眼球和腮红。
  const head=new Group(),eyes=new Group();
  root.add(head);root.add(eyes);rig.head=head;rig.eyes=eyes;parent=head;
  const taper=y=>1-.18*Math.max(0,(1.99-y)/.578)**1.45;
  const face=oval(skin,[0,1.99,.046],[.636,.578,.576],0,48).geometry;
  const points=face.attributes.position;
  for(let i=0;i<points.count;i++)points.setX(i,points.getX(i)*taper(1.99+.578*points.getY(i)));
  face.computeVertexNormals();
  oval(hair,[0,2.143,-.112],[.713,.667,.636],0,40);
  const faceZ=(x,y)=>.046+.576*Math.sqrt(Math.max(0,1-(x/(.636*taper(y)))**2-((y-1.99)/.578)**2));
  function paint(c,x,y,w,h,layer,rot=0){
    const geo=new SphereGeometry(1,24,12),pos=geo.attributes.position;
    for(let i=0;i<pos.count;i++){
      const eye=parent===eyes;
      const a=pos.getX(i)*w*(eye?.91:1),b=pos.getY(i)*h*(eye?(panda?.77:.86):1);
      const u=x+a*Math.cos(rot)-b*Math.sin(rot),v=y+a*Math.sin(rot)+b*Math.cos(rot);
      pos.setXYZ(i,u,v,faceZ(u,v)+layer+.002*pos.getZ(i));
    }
    geo.computeVertexNormals();mesh(geo,c);
  }
  for(const s of [-1,1]){
    oval(skin,[s*.599,1.878,.026],[.111,.144,.1]);
    oval(0xeb936f,[s*.645,1.87,.093],[.056,.081,.041]);
    oval(gold,[s*.65,1.747,.091],[.04,.052,.041]);
    const x=s*(panda?.221:.237);
    paint(0xffb499,s*.36,1.813,.097,.04,.003);
    for(const dx of [-.038,.012,.055])paint(0xe8816a,s*(.36+dx),1.814,.009,.01,.007,-.42);
    parent=eyes;
    paint(dark,x,1.968,.125,.152,.005,-s*.09);
    paint(0xfffcf3,x,1.95,.122,.143,.009);
    paint(dark,x,1.969,.101,.139,.012);
    paint(iris,x,1.943,.084,.108,.016);
    paint(0x241a30,x,1.995,.073,.105,.019);
    paint(gem,x,1.867,.047,.014,.021);
    paint(0xffffff,x-.033,2.039,.037,.036,.025);
    paint(0xffffff,x+.044,1.925,.014,.014,.027);

    paint(dark,s*.334,2.051,bunny?.048:.031,.014,.018,s*.43);
    parent=head;
    paint(hair,s*.25,2.175,.09,panda?.022:.016,.009,-s*(panda?.045:fox?.08:.13));
  }
  oval(0xffbc94,[0,1.865,faceZ(0,1.865)-.01],[.029,.025,.033]);
  const smile=new Group();
  root.add(smile);rig.smile=smile;parent=smile;
  // 唇形服帖在面部曲面，笑时只拉开下唇。
  function lipBand(c,start,end,breadth,layer){
    const vertices=[],triangles=[];
    for(let i=0;i<=20;i++){
      const t=i/10-1,x=t*breadth;
      for(const depth of [end,start]){
        const y=1.774-depth*(1-t*t);
        vertices.push(x,y,faceZ(x,y)+layer);
      }
      const k=2*i;
      if(i<20)triangles.push(k,k+2,k+1,k+1,k+2,k+3);
    }
    const geometry=new BufferGeometry();
    geometry.setAttribute('position',new Float32BufferAttribute(vertices,3));
    geometry.setIndex(triangles);geometry.computeVertexNormals();mesh(geometry,c);
  }
  lipBand(0x722537,.012,.087,panda?.092:.109,.014);
  lipBand(0xff8586,.045,.077,panda?.056:.064,.018);
  parent=head;

  // 叠瓦状发束、侧鬓和后脑发尾
  for(const s of [-1,1]){
    loft(hair,[[s*.558,1.855,.289,0,0],[s*.578,2.15,.276,.117,.175],[s*.443,2.474,.19,.182,.229],[s*.236,2.69,.055,.16,.15]],18);
    // 顺着颅顶向后收束，在颈后留出披肩活动空间。
    for(let j=0;j<6;j++){
      const a=.125+j*.267,u=s*Math.sin(a),v=-Math.cos(a);
      const y=(fox?1.536:panda?1.671:1.614)+.079*Math.sin(4*j)+.068*j;
      const z=v*.629-.123;
      loft(j%3===1?light:hair,[[u*.677+s*(fox?.152:.034),y-(fox?.045:0),z,0,0],
        [u*.682+s*.049,y+.167,z-.006,.121,.099],[u*.593-s*.083,2.271,v*.591-.138,.183,.14],
        [u*.426,2.574,v*.444-.146,.144,.124],[u*.052,2.797,-.134,.046,.042]],14);
    }
  }
  if(fox && hat==='none'){
    loft(light,[[-.15,2.54,-.27,.16,.089],[-.047,2.779,-.16,.132,.107],[.17,2.902,-.156,.048,.039],[.32,2.901,-.19,0,0]]);
  }
  const fringe=fox?
    [[-.52,2.081,-.17],[-.373,2.211,-.26],[-.137,2.116,-.295],[.072,2.221,-.184],[.419,2.165,.23],[.555,2.002,.158]]:
    bunny?[[-.52,2.031,-.087],[-.36,2.18,-.104],[-.166,2.178,-.057],[.053,2.15,.007],[.251,2.192,.057],[.446,2.103,.092]]:
    [[-.52,2.044,-.116],[-.372,2.205,-.049],[-.194,2.225,.113],[.041,2.168,.145],[.281,2.22,.174],[.491,2.097,.173]];
  for(const [i,[x,y,b]] of fringe.entries()){
    const z=faceZ(x,y),w=bunny?.132:.155;
    loft(i%2?hair:light,[[x,y,z+.024,0,0],[x-b*.34,y+.126,z+.014,w*.77,.086],[x-b*.7,2.447,.423-Math.abs(x)*.205,w,.162],[x-b,2.628,.291-Math.abs(x)*.248,.185,.139],[.059,2.773,.013,.048,.037]],20);
  }
  if(bunny)for(const s of [-1,1]){
    loft(hair,[[s*.793,1.058,-.31,0,0],[s*.951,1.284,-.3,.118,.107],[s*.824,1.707,-.25,.162,.167],[s*.704,2.192,-.107,.07,.084]]);
    oval(coat,[s*.682,2.075,-.077],[.157,.099,.18],s*.24);
    star([s*.72,2.08,.107],.119,gold);
    for(const dir of [-1,1])oval(coat,[s*.71+dir*.089,2.026,-.37],[.089,.129,.052],-dir*.59);
    oval(gold,[s*.705,2.01,-.403],[.053,.054,.044]);
  }
  if(hat==='none'){
    if(fox) {
      // 缎带绕过耳根，在后脑束成短结。
      for(const s of [-1,1]){
        line(trim,.033,[s*.53,2.426,.441],[s*.682,2.349,.221],[s*.733,2.293,-.187],[s*.576,2.235,-.612],[s*.324,2.19,-.798],[0,2.175,-.863]);
        loft(trim,[[s*.192,1.824,-.826,0,0],[s*.134,1.98,-.868,.068,.032],[0,2.18,-.852,.047,.043]],12);
      }
      oval(gold,[0,2.169,-.884],[.084,.081,.041]);
      star([0,2.169,-.924],.065,cream);
      for(const s of [-1,1]){
        loft(0xb34320,[[s*.393,2.385,0,.26,.157],[s*.48,2.691,0,.202,.15],[s*.627,3.098,-.086,.026,.029],[s*.63,3.111,-.086,0,0]]);
        loft(cream,[[s*.439,2.55,.117,.151,.057],[s*.506,2.734,.111,.094,.053],[s*.603,2.989,.003,0,0]]);
      }
      line(trim,.035,[-.53,2.426,.441],[.02,2.56,.588],[.541,2.392,.457]);
      star([.329,2.502,.561],.127,gold);
    }else if(panda){
      for(const s of [-1,1]){
        line(boot,.051,[s*.37,2.588,.512],[s*.617,2.435,.28],[s*.718,2.33,-.207],[s*.526,2.336,-.623],[0,2.337,-.822]);
        pack(gold,[s*.321,2.339,-.764],[.095,.134,.043],.02).rotation.y=-s*.46;
      }
      for(const s of [-1,1]){
        oval(hair,[s*.534,2.636,-.115],[.248,.24,.197]);
        oval(light,[s*.566,2.65,.003],[.162,.153,.106]);
        oval(boot,[s*.236,2.598,.49],[.231,.18,.083]);
        oval(gold,[s*.236,2.598,.515],[.208,.166,.074]);
        oval(trim,[s*.236,2.598,.549],[.172,.137,.062]);
        oval(0x70dbeb,[s*.236,2.616,.575],[.142,.108,.051]);
        oval(cream,[s*.236-.055,2.648,.625],[.024,.044,.009],-.54);
      }
      pack(boot,[0,2.586,.511],[.135,.057,.065]);
    }else{
      for(const s of [-1,1]){
        oval(cream,[s*.339,2.893,-.104],[.162,.483,.122],-s*.28,24);
        oval(0xff938d,[s*.353,2.923,-.02],[.093,.36,.059],-s*.28,24);
      }
      star([-.34,2.437,.554],.13,gold);
      star([-.469,2.383,.482],.059,cream);
    }
  }else if(hat==='wizard_hat'){
    oval(0x432769,[0,2.512,0],[.932,.086,.836],.054,40);
    loft(0x64419b,[[0,2.512,0,.649,.606],[0,2.76,0,.505,.471],[-.119,3.066,0,.28,.261],[-.411,3.245,0,.095,.108],[-.613,3.215,.03,0,0]]);
    loft(trim,[[0,2.567,0,.648,.604],[0,2.71,0,.56,.523]]);
    star([.106,2.64,.608],.151,gold);
    oval(gold,[-.611,3.159,.031],[.077,.077,.077]);
  }else if(hat==='straw_hat'){
    oval(0xf3b34c,[0,2.525,0],[.942,.082,.905],0,40);
    loft(0xffcd6a,[[0,2.551,0,.678,.632],[0,2.77,0,.589,.549],[0,2.9,0,.426,.41],[0,2.915,0,0,0]],36);
    loft(coat,[[0,2.56,0,.7,.65],[0,2.692,0,.649,.607]],36);
    for(let i=0;i<6;i++)oval(cream,[.35+.092*Math.sin(i*1.047),2.646+.092*Math.cos(i*1.047),.579],[.058,.058,.036]);
    oval(gold,[.35,2.646,.611],[.069,.069,.047]);
  }else{
    pack(0x812234,[0,2.594,0],[1.346,.19,1.194],.079);
    pack(0xc43337,[0,2.786,0],[.89,.342,.83],.095);
    pack(gold,[0,2.983,0],[1.191,.062,1.106],.025);
    star([0,2.608,.6],.128,gold);
    for(const s of [-1,1])oval(0xd23439,[s*.819,2.612,.13],[.299,.035,.112],s*.157);
  }
  // 重设局部支点以便在引擎中独立点头和眨眼。
  const scale=panda?.69:fox?.67:.675;
  head.position.y=1.43;
  eyes.position.y=1.966;
  smile.position.y=1.774;
  for(const group of [head,eyes,smile]){
    for(const child of group.children)child.position.y-=group.position.y;
    group.scale.set(scale*.965,scale,scale*.977);
    group.position.y=1.755+(group.position.y-1.43)*scale;
  }
  return {root,rig};
}
