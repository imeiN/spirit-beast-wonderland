// 谜题母题注册表：一个关卡 = 母题模板（代码）+ 数据包（章节配置里的 puzzles 项）
// 新增题型只需新增一个母题模板文件并在这里登记一行；章节数据用 `template` 字段选择母题。
import * as classify from './classify.js';
import * as complete from './complete.js';
import * as tune from './tune.js';

export const PUZZLE_TEMPLATES = { classify, complete, tune };

export function getTemplate(kind) {
  return PUZZLE_TEMPLATES[kind] || null;
}

export function resolveTemplate(spec) {
  return getTemplate(spec && spec.template) || classify;
}

export function templateKinds() {
  return Object.keys(PUZZLE_TEMPLATES);
}
