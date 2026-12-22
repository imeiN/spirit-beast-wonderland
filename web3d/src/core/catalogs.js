// 灵兽奇境 3D · 共享目录（跨章节复用的基础数据）
// 角色 / 灵兽 / 帽子 / 家具等不随章节变化的内容放这里；章节专属剧情、谜题、题库、地图数据在 src/chapters/<id>.js。

export const HERO_CATALOG = {
  fox: {
    id: 'fox', name: '阿墨', species: '机灵小探险家', title: '字源寻宝探险家',
    primary: '#F97316', belly: '#FFF7ED', accent: '#C2410C', starterPet: 'firefly',
    desc: '背着卷轴小包的橙衣小男孩，耳朵尖、眼睛亮，擅长从山花溪水里发现古汉字和故事的秘密！',
  },
  panda: {
    id: 'panda', name: '团团', species: '奇械小工程师', title: '奇械桥梁建造师',
    primary: '#64748B', belly: '#F8FAFC', accent: '#059669', starterPet: 'sprout',
    desc: '爱戴护目镜的蓝衣小男孩，力气大、手很巧，最擅长搭木石桥梁、配平天平与数数！',
  },
  bunny: {
    id: 'bunny', name: '糯糯', species: '星月小诗人', title: '音律古诗小诗人',
    primary: '#F472B6', belly: '#FFF1F2', accent: '#7C3AED', starterPet: 'cloud',
    desc: '扎着双马尾的粉衣小女孩，爱念诗、爱唱歌，能把拼音四声和古诗对韵变成好听的声波！',
  },
};

export const SPIRIT_CATALOG = {
  firefly: { id: 'firefly', name: '流萤星灵', element: '光·启蒙', color: '#FACC15', lore: '会飞的小灯笼精灵，薄薄双翅扇呀扇，答对知识题时最会大口吃光。' },
  sprout: { id: 'sprout', name: '竹笋团子', element: '木·生长', color: '#22C55E', lore: '头顶两片嫩竹叶的团子伙伴，一高兴竹叶就摇啊摇，最爱看你动脑筋。' },
  cloud: { id: 'cloud', name: '云朵绵绵', element: '风·声律', color: '#38BDF8', lore: '软绵绵的小云精灵，胸前挂着彩虹露珠，听到好诗句会下起甜甜的小雨。' },
  sunbird: { id: 'sunbird', name: '日曜小金乌', element: '火·汉字神兽', color: '#F59E0B', lore: '晨曦森友岛的守护神兽！精通《日月水火》与《对韵歌》，被你从迷糊灰雾中净化收服！' },
  mechcoon: { id: 'mechcoon', name: '发条小狸猫', element: '金·数理神兽', color: '#06B6D4', lore: '奇械矿山前哨站的算术小精灵，尾巴像精密齿轮，能一眼算出天平两端的重量！' },
};

export const HAT_CATALOG = {
  none: { id: 'none', name: '清爽原貌', cost: 0, color: 'transparent' },
  straw_hat: { id: 'straw_hat', name: '探险家小草帽', cost: 20, color: '#FBBF24' },
  scholar_cap: { id: 'scholar_cap', name: '小状元书生冠', cost: 35, color: '#DC2626' },
  wizard_hat: { id: 'wizard_hat', name: '星辰大法师帽', cost: 50, color: '#6D28D9' },
};

export const FURNITURE_CATALOG = {
  bookshelf: { id: 'bookshelf', name: '古诗万卷书架', cost: 25, color: '#B4793F' },
  lantern: { id: 'lantern', name: '暖阳纸灯笼', cost: 20, color: '#F59E0B' },
  cushion: { id: 'cushion', name: '绒绒蘑菇坐垫', cost: 15, color: '#EF7E7E' },
  telescope: { id: 'telescope', name: '观星铜望远镜', cost: 40, color: '#B48A3A' },
  bonsai: { id: 'bonsai', name: '迎客小松盆景', cost: 30, color: '#4E8B57' },
  globe: { id: 'globe', name: '奇械齿轮地球仪', cost: 45, color: '#5AA7B8' },
};
