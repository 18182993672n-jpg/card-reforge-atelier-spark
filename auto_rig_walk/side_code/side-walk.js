/*
 * Procedural side-view walk for Canvas 2D. No framework or video frames.
 * Layers keep their painted detail while two-bone IK places the feet.
 */
(function (global) {
  'use strict';

  const TAU = Math.PI * 2;
  const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
  const angle = (a, b) => Math.atan2(b[1] - a[1], b[0] - a[0]);
  const distance = (a, b) => Math.hypot(b[0] - a[0], b[1] - a[1]);
  const degrees = value => value * Math.PI / 180;

  class SideWalker {
    constructor(canvas, assets, options = {}) {
      if (!canvas || !assets) throw new Error('Canvas and sprite assets are required.');
      this.canvas = canvas;
      this.ctx = canvas.getContext('2d');
      this.assets = assets;
      this.options = {
        scale: 0.72,
        cycle: 1.2,
        stride: 80,
        stepHeight: 30,
        stance: 0.6,
        direction: 'left',
        travel: true,
        playbackRate: 1,
        skeleton: false,
        ground: true,
        ...options
      };
      this.time = 0;
      this.x = canvas.width - 155;
      this.paused = false;
      this.images = {};
      this._request = null;
      this._previous = null;
      this.lastPose = null;
      this.ready = Promise.all(Object.entries(assets.parts).map(([name, part]) => new Promise((resolve, reject) => {
        const image = new Image();
        image.onload = () => { this.images[name] = image; resolve(); };
        image.onerror = () => reject(new Error('Cannot load sprite layer: ' + name));
        image.src = part.src;
      }))).then(() => { this.loaded = true; this.render(); return this; });
    }

    get velocity() {
      return this.options.stride / (this.options.cycle * this.options.stance) * this.options.scale;
    }

    setOptions(values) {
      Object.assign(this.options, values);
      if (!this.options.travel) this.x = this.canvas.width / 2;
      this.render();
      return this;
    }

    start() {
      this.paused = false;
      if (this._request !== null) return this;
      const tick = milliseconds => {
        if (this._previous !== null && !this.paused && this.loaded) {
          const dt = Math.min(0.06, (milliseconds - this._previous) / 1000) * this.options.playbackRate;
          this.update(dt);
        }
        this._previous = milliseconds;
        this.render();
        this._request = requestAnimationFrame(tick);
      };
      this._request = requestAnimationFrame(tick);
      return this;
    }

    pause() { this.paused = true; return this; }
    resume() { this.paused = false; return this.start(); }
    stop() {
      if (this._request !== null) cancelAnimationFrame(this._request);
      this._request = null;
      this._previous = null;
      return this;
    }

    update(dt) {
      this.time += dt;
      if (this.options.travel) {
        const sign = this.options.direction === 'left' ? -1 : 1;
        this.x += sign * this.velocity * dt;
        const margin = 180 * this.options.scale;
        if (this.x < -margin) this.x = this.canvas.width + margin;
        if (this.x > this.canvas.width + margin) this.x = -margin;
      }
    }

    seek(seconds) { this.time = seconds; this.render(); return this; }
    reset() {
      this.time = 0;
      this.x = this.options.travel ? (this.options.direction === 'left' ? this.canvas.width - 155 : 155) : this.canvas.width / 2;
      this.render();
      return this;
    }

    footPath(phase) {
      const { stride, stance, cycle, stepHeight } = this.options;
      const half = stride / 2;
      if (phase < stance) {
        // Local backward motion cancels body travel, so this foot is planted.
        return { x: -half + stride * phase / stance, lift: 0, pitch: 0, planted: true };
      }
      const q = (phase - stance) / (1 - stance);
      const q2 = q * q, q3 = q2 * q;
      const tangent = stride * (1 - stance) / stance;
      // Hermite tangents join the swing to the stance without an abrupt stop.
      const x = (2*q3-3*q2+1)*half + (q3-2*q2+q)*tangent + (-2*q3+3*q2)*(-half) + (q3-q2)*tangent;
      return { x, lift: stepHeight * Math.sin(Math.PI*q) ** 2, pitch: degrees(15) * Math.sin(Math.PI*q), planted: false };
    }

    solveLeg(bind, hip, target) {
      const upperLength = distance(bind.hip, bind.knee);
      const lowerLength = distance(bind.knee, bind.ankle);
      const dx = target[0] - hip[0], dy = target[1] - hip[1];
      const desiredDistance = Math.hypot(dx, dy);
      const reach = clamp(desiredDistance, Math.abs(upperLength-lowerLength)+0.001, upperLength+lowerLength-0.001);
      // Both knees bend toward the front of the left-facing source sprite.
      const bend = -Math.acos(clamp((reach*reach-upperLength*upperLength-lowerLength*lowerLength)/(2*upperLength*lowerLength), -1, 1));
      const upper = Math.atan2(dy, dx) - Math.atan2(lowerLength*Math.sin(bend), upperLength+lowerLength*Math.cos(bend));
      const lower = upper + bend;
      const knee = [hip[0] + Math.cos(upper)*upperLength, hip[1] + Math.sin(upper)*upperLength];
      const ankle = [knee[0] + Math.cos(lower)*lowerLength, knee[1] + Math.sin(lower)*lowerLength];
      return { hip, knee, ankle, upper, lower, reachError: Math.abs(reach - desiredDistance) };
    }

    samplePose(seconds = this.time) {
      const phase = ((seconds / this.options.cycle) % 1 + 1) % 1;
      const root = this.assets.root;
      const bob = 16 + 3 * (1 - Math.cos(TAU * phase * 2)) / 2;
      const groundLocal = this.assets.sourceGround - root[1] - bob;
      const legs = {};
      for (const [side, shift] of [['near', 0], ['far', 0.5]]) {
        const bind = this.assets.legs[side];
        const foot = this.footPath((phase + shift) % 1);
        const hip = [bind.hip[0]-root[0], bind.hip[1]-root[1]];
        const target = [hip[0]+foot.x, groundLocal-(bind.sole-bind.ankle[1])-foot.lift];
        legs[side] = { ...this.solveLeg(bind, hip, target), ...foot };
      }
      const arms = {};
      const bind = this.assets.arm;
      const upperLength = distance(bind.shoulder, bind.elbow);
      const lowerLength = distance(bind.elbow, bind.wrist);
      for (const [side, shift] of [['near', 0], ['far', 0.5]]) {
        const swing = Math.cos(TAU * (phase + shift));
        const upper = degrees(90 - 23 * swing);
        const lower = upper + degrees(28 + 6 * Math.max(0, -swing));
        const shoulder = [bind.shoulder[0]-root[0] - (side === 'far' ? 50 : 0), bind.shoulder[1]-root[1] + (side === 'far' ? 4 : 0)];
        const elbow = [shoulder[0]+Math.cos(upper)*upperLength, shoulder[1]+Math.sin(upper)*upperLength];
        const wrist = [elbow[0]+Math.cos(lower)*lowerLength, elbow[1]+Math.sin(lower)*lowerLength];
        arms[side] = { shoulder, elbow, wrist, upper, lower };
      }
      return { phase, bob, groundLocal, legs, arms };
    }

    drawPart(name, bindPivot, joint, rotation = 0, opacity = 1) {
      const ctx = this.ctx, part = this.assets.parts[name];
      ctx.save();
      ctx.translate(joint[0], joint[1]);
      ctx.rotate(rotation);
      ctx.globalAlpha *= opacity;
      ctx.drawImage(this.images[name], part.x-bindPivot[0], part.y-bindPivot[1]);
      ctx.restore();
    }

    drawLeg(side, pose) {
      const ctx = this.ctx, bind = this.assets.legs[side];
      const prefix = side === 'near' ? 'near' : 'far';
      ctx.fillStyle = side === 'near' ? '#2c2728' : '#211f25';
      // Underlapping joint caps keep the cut sprite layers connected.
      for (const [point, radius] of [[pose.hip, 19], [pose.knee, 14], [pose.ankle, 11]]) {
        ctx.beginPath(); ctx.arc(point[0], point[1], radius, 0, TAU); ctx.fill();
      }
      this.drawPart(prefix+'Thigh', bind.hip, pose.hip, pose.upper-angle(bind.hip, bind.knee));
      this.drawPart(prefix+'Shin', bind.knee, pose.knee, pose.lower-angle(bind.knee, bind.ankle));
      this.drawPart(prefix+'Boot', bind.ankle, pose.ankle, pose.pitch);
    }

    drawArm(side, pose) {
      const bind = this.assets.arm;
      const opacity = side === 'far' ? 0.82 : 1;
      this.drawPart('upperArm', bind.shoulder, pose.shoulder, pose.upper-angle(bind.shoulder, bind.elbow), opacity);
      this.drawPart('forearm', bind.elbow, pose.elbow, pose.lower-angle(bind.elbow, bind.wrist), opacity);
    }

    drawSkeleton(pose) {
      const ctx = this.ctx;
      ctx.lineWidth = 2 / this.options.scale;
      const chain = (points, color) => {
        ctx.strokeStyle = color; ctx.fillStyle = color;
        ctx.beginPath(); ctx.moveTo(...points[0]); points.slice(1).forEach(p => ctx.lineTo(...p)); ctx.stroke();
        for (const p of points) { ctx.beginPath(); ctx.arc(...p, 3/this.options.scale, 0, TAU); ctx.fill(); }
      };
      for (const [side, leg] of Object.entries(pose.legs)) chain([leg.hip, leg.knee, leg.ankle], side === 'near' ? '#f8c46b' : '#71c5ff');
      for (const [side, arm] of Object.entries(pose.arms)) chain([arm.shoulder, arm.elbow, arm.wrist], side === 'near' ? '#b7ee97' : '#c2a5ff');
    }

    render() {
      if (!this.loaded) return;
      const ctx = this.ctx, { width, height } = this.canvas;
      const groundY = height - 80;
      const pose = this.samplePose();
      ctx.clearRect(0, 0, width, height);
      const bg = ctx.createLinearGradient(0, 0, 0, height);
      bg.addColorStop(0, '#202c40'); bg.addColorStop(1, '#172332');
      ctx.fillStyle = bg; ctx.fillRect(0, 0, width, height);
      if (this.options.ground) {
        ctx.fillStyle = '#111b2a'; ctx.fillRect(0, groundY+1, width, height-groundY);
        ctx.strokeStyle = '#435269'; ctx.lineWidth = 1; ctx.beginPath(); ctx.moveTo(0, groundY+1); ctx.lineTo(width, groundY+1); ctx.stroke();
        ctx.strokeStyle = '#253247';
        for (let x = 30; x < width; x += 70) { ctx.beginPath(); ctx.moveTo(x, groundY+17); ctx.lineTo(x+25, groundY+17); ctx.stroke(); }
      }
      const scale = this.options.scale;
      ctx.fillStyle = '#0c1422'; ctx.beginPath(); ctx.ellipse(this.x, groundY+2, 82*scale, 8*scale, 0, 0, TAU); ctx.fill();
      const bodyY = groundY - (this.assets.sourceGround-this.assets.root[1])*scale + pose.bob*scale;
      ctx.save();
      ctx.translate(this.x, bodyY);
      ctx.scale(this.options.direction === 'left' ? scale : -scale, scale);
      this.drawArm('far', pose.arms.far);
      this.drawLeg('far', pose.legs.far);
      this.drawLeg('near', pose.legs.near);
      this.drawPart('body', this.assets.root, [0, 0]);
      this.drawArm('near', pose.arms.near);
      if (this.options.skeleton) this.drawSkeleton(pose);
      ctx.restore();
      this.lastPose = { ...pose, worldX: this.x, bodyY, groundY, scale };
    }
  }

  global.SideWalker = SideWalker;
})(typeof window !== 'undefined' ? window : globalThis);
