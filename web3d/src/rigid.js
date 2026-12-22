// cannon-es 刚体世界封装：只服务谜题物件（真抛掷 / 弹跳 / 落定吸附）
// 不接管角色（角色由 physics.js 手写控制器负责），避免物理引擎影响手感。
import * as THREE from 'three';
import * as CANNON from 'cannon-es';

export const sphereShape = (r) => new CANNON.Sphere(r);
export const boxShape = (hx, hy, hz) => new CANNON.Box(new CANNON.Vec3(hx, hy, hz));

export class RigidWorld {
  constructor() {
    this.world = new CANNON.World({ gravity: new CANNON.Vec3(0, -19.0, 0) });
    this.world.allowSleep = true;
    this.world.broadphase = new CANNON.SAPBroadphase(this.world);
    this.world.solver.iterations = 10;
    this.world.defaultContactMaterial.friction = 0.52;
    this.world.defaultContactMaterial.restitution = 0.26;
    this.world.defaultContactMaterial.contactEquationStiffness = 1e8;
    this.records = [];
    this.byRoot = new Map();
  }

  // 静态盒（地面、碗底/碗壁、桥面物理支撑用，纯碰撞不可见）
  addStaticBox(x, y, z, hx, hy, hz, rotY = 0) {
    const body = new CANNON.Body({
      mass: 0, type: CANNON.Body.STATIC,
      shape: boxShape(hx, hy, hz),
      position: new CANNON.Vec3(x, y, z),
    });
    if (rotY) body.quaternion.setFromAxisAngle(new CANNON.Vec3(0, 1, 0), rotY);
    this.world.addBody(body);
    return body;
  }

  // 与 three 根节点绑定的刚体。offset：body 中心 → root 原点（未缩放）的局部偏移
  addBody(root, { shape, center, offset = [0, 0, 0], mass = 1, dynamic = true, fixedRotation = true, linearDamping = 0.16, angularDamping = 0.9 }) {
    const body = new CANNON.Body({
      mass: dynamic ? mass : 0,
      type: dynamic ? CANNON.Body.DYNAMIC : CANNON.Body.STATIC,
      shape,
      position: new CANNON.Vec3(center[0], center[1], center[2]),
      fixedRotation,
      linearDamping,
      angularDamping,
    });
    this.world.addBody(body);
    const rec = {
      body, root, mass: dynamic ? mass : 1,
      offset: new THREE.Vector3(offset[0], offset[1], offset[2]),
      scale: 1, lift: 0, shakeT: 0, phase: 'idle',
    };
    this.records.push(rec);
    this.byRoot.set(root, rec);
    this.sync(rec);
    return rec;
  }

  // 同步刚体 → three 根节点（root = body中心 - offset*scale + 视觉抬升/抖动）
  sync(rec) {
    const b = rec.body, s = rec.scale;
    rec.root.position.set(
      b.position.x - rec.offset.x * s + (rec.shakeT > 0 ? Math.sin(rec.shakeT * 55) * 0.09 * Math.min(1, rec.shakeT / 0.12) : 0),
      b.position.y - rec.offset.y * s + rec.lift,
      b.position.z - rec.offset.z * s,
    );
    rec.root.quaternion.set(b.quaternion.x, b.quaternion.y, b.quaternion.z, b.quaternion.w);
    rec.root.scale.setScalar(s);
  }

  setKinematic(rec) {
    const b = rec.body;
    b.type = CANNON.Body.KINEMATIC;
    b.mass = 0;
    b.updateMassProperties();
    b.velocity.setZero();
    b.angularVelocity.setZero();
    b.aabbNeedsUpdate = true;
    b.wakeUp();
  }

  makeDynamic(rec, vx = 0, vy = 0, vz = 0) {
    const b = rec.body;
    b.type = CANNON.Body.DYNAMIC;
    b.mass = rec.mass;
    b.updateMassProperties();
    b.velocity.set(vx, vy, vz);
    b.angularVelocity.setZero();
    b.aabbNeedsUpdate = true;
    b.wakeUp();
  }

  freeze(rec, x, y, z) {
    const b = rec.body;
    b.position.set(x, y, z);
    b.type = CANNON.Body.STATIC;
    b.mass = 0;
    b.updateMassProperties();
    b.velocity.setZero();
    b.angularVelocity.setZero();
    b.aabbNeedsUpdate = true;
    b.sleep();
    this.sync(rec);
  }

  shake(rec) { rec.shakeT = 0.36; }

  step(dt) {
    this.world.step(1 / 60, dt, 4);
    for (const r of this.records) {
      if (r.shakeT > 0) r.shakeT = Math.max(0, r.shakeT - dt);
      if (r.phase !== 'fly' && r.phase !== 'settle') this.sync(r);
    }
  }

  dispose() {
    this.records.length = 0;
    this.byRoot.clear();
    this.world = null;
  }
}
