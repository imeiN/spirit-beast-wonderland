// 手写轻量角色物理（XZ 平面运动学 + Y 轴跳跃/地面跟随）
// 设计目标：宝宝巴士式"Q 弹"手感 —— 有起步加速与停下缓冲、转向角速度、圆障碍滑动碰撞、
// 台阶被动抬升、重力跳跃与落地冲击；全部纯数据运算，不依赖物理引擎。
import * as THREE from 'three';

const TAU = Math.PI * 2;

export class CharacterController {
  constructor(opts = {}) {
    this.pos = new THREE.Vector3(opts.x || 0, 0, opts.z || 0);
    this.y = opts.y || 0;
    this.vel = new THREE.Vector2(0, 0); // 水平速度（x, z）
    this.vy = 0;
    this.radius = opts.radius ?? 0.4;
    this.maxSpeed = opts.maxSpeed ?? 6.2;
    this.accel = opts.accel ?? 36;      // 起步加速度 m/s²
    this.decel = opts.decel ?? 30;      // 无输入/到点时的减速
    this.turnSpeed = opts.turnSpeed ?? 13; // 最大转向角速度 rad/s
    this.jumpSpeed = opts.jumpSpeed ?? 6.6;
    this.gravity = opts.gravity ?? 21;
    this.heading = opts.heading ?? 0;   // 当前朝向（rotation.y，0 = 面向 +z）
    this.grounded = true;

    this.obstacles = [];   // { x, z, r } 圆形障碍（世界静态）
    this.groundFn = () => 0; // (x, z) => 地面高度
    this.constrain = null;   // (pos, ctrl, prevX, prevZ) => void 边界/河流等硬约束
    this.onStep = null;

    this.goal = null;      // 当前寻路目标（XZ）
    this.goalDist = Infinity;
    this.stuckTime = 0;
    this.input = { x: 0, z: 0 };
    this.manual = false;

    this.landedHard = 0;   // 落地冲击速度（由消费方读取后清零）
    this.justJumped = false;
    this._wasGrounded = true;
    this._slowT = 0;
  }

  // 设置目标点；若目标落在障碍物里，把它推到障碍外最近的可站位置
  setGoal(x, z) {
    let gx = x, gz = z;
    for (let it = 0; it < 3; it++) {
      for (const o of this.obstacles) {
        const dx = gx - o.x, dz = gz - o.z;
        const d = Math.hypot(dx, dz);
        const min = o.r + this.radius + 0.16;
        if (d < min - 1e-4) {
          if (d < 1e-4) gx += min;
          else { gx = o.x + (dx / d) * min; gz = o.z + (dz / d) * min; }
        }
      }
    }
    this.goal = new THREE.Vector3(gx, 0, gz);
    this.stuckTime = 0;
    this._slowT = 0;
    this.goalDist = Math.hypot(gx - this.pos.x, gz - this.pos.z);
  }

  clearGoal() { this.goal = null; this.goalDist = Infinity; this.stuckTime = 0; this._slowT = 0; }

  setInput(x, z) {
    this.manual = !!(x || z);
    this.input.x = x; this.input.z = z;
    if (this.manual) this.clearGoal();
  }

  jump() {
    if (!this.grounded) return false;
    this.vy = this.jumpSpeed;
    this.grounded = false;
    this.justJumped = true;
    return true;
  }

  // 朝目标点施加冲量（用于外部小位移，如被弹开/推挤）
  impulse(ix, iz) { this.vel.x += ix; this.vel.y += iz; }

  update(dt) {
    dt = Math.min(dt, 0.05);
    // ---------- 1. 期望速度（arrive 到达减速） ----------
    let desX = 0, desZ = 0;
    let braking = true;
    if (this.manual) {
      const m = Math.hypot(this.input.x, this.input.z);
      if (m > 1e-3) {
        desX = (this.input.x / m) * this.maxSpeed;
        desZ = (this.input.z / m) * this.maxSpeed;
        braking = false;
      }
    } else if (this.goal) {
      const dx = this.goal.x - this.pos.x, dz = this.goal.z - this.pos.z;
      const dist = Math.hypot(dx, dz);
      this.goalDist = dist;
      if (dist > 1e-3) {
        const slowR = 1.0;
        const sp = this.maxSpeed * Math.min(1, dist / slowR);
        desX = (dx / dist) * sp;
        desZ = (dz / dist) * sp;
        braking = false;
      }
    }
    // ---------- 2. 加速度限制（起步用 accel，减速用 decel） ----------
    const dvx = desX - this.vel.x, dvz = desZ - this.vel.y;
    const dvl = Math.hypot(dvx, dvz);
    if (dvl > 1e-5) {
      const rate = (braking ? this.decel : this.accel) * dt;
      const stepL = Math.min(dvl, rate);
      this.vel.x += (dvx / dvl) * stepL;
      this.vel.y += (dvz / dvl) * stepL;
    }

    // ---------- 3. 积分位置 ----------
    const prevX = this.pos.x, prevZ = this.pos.z;
    this.pos.x += this.vel.x * dt;
    this.pos.z += this.vel.y * dt;

    // ---------- 4. 圆形障碍碰撞推挤（滑动） ----------
    for (let it = 0; it < 3; it++) {
      let hit = false;
      for (const o of this.obstacles) {
        const dx = this.pos.x - o.x, dz = this.pos.z - o.z;
        const d = Math.hypot(dx, dz);
        const min = o.r + this.radius;
        if (d < min) {
          hit = true;
          const nx = d > 1e-4 ? dx / d : 1, nz = d > 1e-4 ? dz / d : 0;
          // 位置推出
          this.pos.x = o.x + nx * min;
          this.pos.z = o.z + nz * min;
          // 去除朝障碍内部的法向速度（保留切向 → 沿边滑走）
          const vn = this.vel.x * nx + this.vel.y * nz;
          if (vn < 0) { this.vel.x -= vn * nx; this.vel.y -= vn * nz; }
        }
      }
      if (!hit) break;
    }

    // ---------- 5. 硬约束（岛缘、河流） ----------
    if (this.constrain) this.constrain(this.pos, this, prevX, prevZ);

    // ---------- 6. 地面高度 / 台阶 / 重力跳跃 ----------
    const gy = this.groundFn(this.pos.x, this.pos.z);
    if (this.grounded) {
      if (gy > this.y + 0.005) {
        // 台阶/桥面：向上快速贴合（不被挡住，有平滑爬升感）
        const rise = Math.min(gy - this.y, dt * 9.0);
        this.y += rise;
        if (gy - this.y < 0.004) this.y = gy;
      } else if (gy < this.y - 0.14) {
        // 走出高台边缘 → 受重力下落
        this.grounded = false;
        this.vy = 0;
      } else {
        this.y += (gy - this.y) * Math.min(1, dt * 16);
      }
    } else {
      this.vy -= this.gravity * dt;
      this.y += this.vy * dt;
      if (this.y <= gy) {
        const impact = -this.vy;
        this.y = gy;
        this.vy = 0;
        this.grounded = true;
        if (impact > 1.2) this.landedHard = Math.max(this.landedHard, impact);
      }
    }

    // ---------- 7. 朝向（角速度平滑转向运动方向） ----------
    const sp = Math.hypot(this.vel.x, this.vel.y);
    if (sp > 0.3) {
      const want = Math.atan2(this.vel.x, this.vel.y);
      let diff = want - this.heading;
      diff = Math.atan2(Math.sin(diff), Math.cos(diff)); // 取最短角差
      const maxTurn = this.turnSpeed * dt * (0.45 + 0.55 * Math.min(1, sp / this.maxSpeed));
      this.heading += THREE.MathUtils.clamp(diff, -maxTurn, maxTurn);
      if (this.heading > TAU) this.heading -= TAU;
      if (this.heading < -TAU) this.heading += TAU;
    }

    // ---------- 8. 卡死检测（目标被挡死/在河对岸） ----------
    if (this.goal) {
      const d = Math.hypot(this.goal.x - this.pos.x, this.goal.z - this.pos.z);
      if (d > 0.55 && sp < 0.55) {
        this._slowT += dt;
        if (this._slowT > 0.35) this.stuckTime = this._slowT;
      } else {
        this._slowT = 0;
        this.stuckTime = 0;
      }
    }
    this._wasGrounded = this.grounded;
  }
}

// ---------- 常用工具 ----------
// 点到线段的最近距离（用于点击线段/河带检测）
export function distPointSegment(px, pz, ax, az, bx, bz) {
  const abx = bx - ax, abz = bz - az;
  const l2 = abx * abx + abz * abz;
  let t = l2 > 1e-8 ? ((px - ax) * abx + (pz - az) * abz) / l2 : 0;
  t = Math.max(0, Math.min(1, t));
  return Math.hypot(px - (ax + abx * t), pz - (az + abz * t));
}
