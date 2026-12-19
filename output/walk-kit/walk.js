/* Real-time two-view walk cycle for Canvas 2D. Positions are relative to the ground anchor. */
(function (global) {
  'use strict';

  const TAU = Math.PI * 2;
  const radians = degrees => degrees * Math.PI / 180;
  const phaseOf = cycles => ((cycles % 1) + 1) % 1;
  const angle = (a, b) => Math.atan2(b[1] - a[1], b[0] - a[0]);
  const length = (a, b) => Math.hypot(b[0] - a[0], b[1] - a[1]);
  const clamp = (value, min, max) => Math.min(max, Math.max(min, value));
  const ease = value => {
    const t = clamp(value, 0, 1);
    return t * t * (3 - 2 * t);
  };
  const easeMotion = value => {
    const t = clamp(value, 0, 1);
    return t ** 3 * (10 + t * (-15 + 6 * t));
  };

  function rotate(x, y, rotation) {
    const c = Math.cos(rotation);
    const s = Math.sin(rotation);
    return [x * c - y * s, x * s + y * c];
  }

  function placeJoint(from, bindA, bindB, rotation, scale = 1) {
    const [x, y] = rotate((bindB[0] - bindA[0]) * scale, (bindB[1] - bindA[1]) * scale, rotation);
    return [from[0] + x, from[1] + y];
  }

  function footPath(phase, stance, { stride, lift }) {
    const half = stride / 2;
    if (phase < stance) {
      // Equal and opposite to the actor's default movement during ground contact.
      return { forward: half - stride * phase / stance, lift: 0, planted: true };
    }
    const t = (phase - stance) / (1 - stance);
    const travel = t * t * (3 - 2 * t);
    const tangent = -stride * (1 - stance) / stance;
    const forward = -half + stride * travel + tangent * t * (1 - t) * (1 - 2 * t);
    return { forward, lift: lift * Math.sin(Math.PI * t) ** 2, planted: false };
  }

  function rolledStep(phase, stance, motion) {
    const step = footPath(phase, stance, motion);
    const { heel = 17, toe = 37 } = motion.footRoll ?? {};
    if (step.planted) {
      const landing = heel * (1 - ease(phase / 0.115));
      const push = toe * ease((phase - stance + 0.20) / 0.20);
      return { ...step, pitch: radians(landing - push) };
    }
    const t = (phase - stance) / (1 - stance);
    // Peak lift comes early. The leg then reaches forward and lowers onto the heel.
    const recovery = t < 0.40 ? ease(t / 0.40) : 1 - ease((t - 0.40) / 0.60);
    const pitch = -toe + (heel + toe) * ease((t - 0.16) / 0.78);
    return { ...step, lift: motion.lift * recovery, pitch: radians(pitch), swing: t };
  }

  function groundStep(phase, stance, motion) {
    const { heel, toe } = motion.footRoll;
    const distance = motion.stride / stance;
    const planted = phase < stance;
    const swing = planted ? 0 : (phase - stance) / (1 - stance);
    // In world space the shoe stays at its footprint until push-off, then advances to the next one.
    const advance = ease(swing + 0.06 * swing * (1 - swing));
    const forward = motion.stride / 2 + distance * (advance - phase);
    const lift = motion.lift * Math.sin(Math.PI * swing) ** 2;
    const pitch = planted
      ? heel * (1 - easeMotion(phase / 0.08)) - toe * easeMotion((phase - stance + 0.18) / 0.18)
      : -toe + (heel + toe) * easeMotion((swing - 0.12) / 0.80);
    return { forward, lift, planted, pitch: radians(pitch), swing, advance };
  }

  function loadingCurve(progress) {
    // Settle after the leading foot takes weight. Rise over the stance leg before the next landing.
    if (progress < 0.19) return 0.30 + 0.70 * easeMotion(progress / 0.19);
    if (progress < 0.61) return 1 - 1.68 * easeMotion((progress - 0.19) / 0.42);
    return -0.68 + 0.98 * easeMotion((progress - 0.61) / 0.39);
  }

  function ankleFromContact(ankle, restAnkle, marker, pitch) {
    const x = marker[0] - restAnkle[0];
    const y = marker[1] - restAnkle[1];
    const [u, v] = rotate(x, y, pitch);
    return [ankle[0] + x - u, ankle[1] + y - v];
  }

  function soleContact(leg, pitch) {
    const c = Math.cos(pitch), s = Math.sin(pitch);
    let support = 0, contactX = 0, bottom = -Infinity;
    for (const [i, [x, y]] of leg.soleProfile.entries()) {
      const below = x * s + y * c;
      if (below > bottom) {
        support = i;
        bottom = below;
        contactX = x * c - y * s;
      }
    }
    return { contactX, bottom, shift: (leg.soleTravel?.[support] ?? 0) - contactX };
  }

  function groundAnkle(ankle, leg, step, floorY, roll) {
    const sole = soleContact(leg, step.pitch);
    let lift = step.lift;
    let x = ankle[0] + sole.shift;
    if (leg.soleTravel) {
      // On the ground, roll the sole along its footprint. In the air, animate the ankle
      // between the two support poses and rotate the shoe independently about that joint.
      if (!step.planted) {
        const release = soleContact(leg, -radians(roll.toe));
        const landing = soleContact(leg, radians(roll.heel));
        x = ankle[0] + release.shift + (landing.shift - release.shift) * step.advance;
        const bottom = release.bottom + (landing.bottom - release.bottom) * step.advance;
        lift = Math.max(step.lift * 0.18, bottom + step.lift - sole.bottom);
      }
    } else {
      const amount = step.planted ? Number(step.pitch >= 0) : easeMotion((step.swing - 0.34) / 0.54);
      const pivot = leg.toe.map((value, i) => value + (leg.heel[i] - value) * amount);
      x = ankleFromContact(ankle, leg.joints[2], pivot, step.pitch)[0];
    }
    const position = [x, floorY - lift - sole.bottom];
    const contact = step.planted ? [x + sole.contactX, floorY] : undefined;
    return { position, contact, lift };
  }

  function smoothMax(a, b, width) {
    const edge = Math.max(0, width - Math.abs(a - b));
    return Math.max(a, b) + edge ** 2 / (4 * width);
  }

  function readImage(url) {
    const image = new Image();
    return new Promise((resolve, reject) => {
      image.onload = () => resolve(image);
      image.onerror = () => reject(new Error('无法加载角色图集'));
      image.src = url.href;
    });
  }

  function sideKnee(rig, hip, target) {
    const upper = length(rig.joints[0], rig.joints[1]);
    const lower = length(rig.joints[1], rig.joints[2]);
    const dx = target[0] - hip[0];
    const dy = target[1] - hip[1];
    const reach = clamp(Math.hypot(dx, dy), Math.abs(upper - lower) + 0.001, upper + lower - 0.001);
    const bend = (rig.bend ?? -1) * Math.acos(clamp(
      (reach ** 2 - upper ** 2 - lower ** 2) / (2 * upper * lower), -1, 1
    ));
    const upperAngle = Math.atan2(dy, dx) - Math.atan2(lower * Math.sin(bend), upper + lower * Math.cos(bend));
    const knee = [hip[0] + Math.cos(upperAngle) * upper, hip[1] + Math.sin(upperAngle) * upper];
    const lowerAngle = upperAngle + bend;
    const ankle = [knee[0] + Math.cos(lowerAngle) * lower, knee[1] + Math.sin(lowerAngle) * lower];
    return [hip, knee, ankle];
  }

  function frontKnee(rig, hip, ankle, lift, outward) {
    // In the front view, depth travel projects onto Y and foreshortens the leg.
    const upper = length(rig.joints[0], rig.joints[1]);
    const lower = length(rig.joints[1], rig.joints[2]);
    const ratio = upper / (upper + lower);
    const knee = [
      hip[0] + (ankle[0] - hip[0]) * ratio + outward * lift * 0.15,
      hip[1] + (ankle[1] - hip[1]) * ratio,
    ];
    return [hip, knee, ankle];
  }

  class WalkAnimator {
    static async load(asset, baseURL = document.baseURI) {
      const atlas = readImage(new URL(asset.atlas, baseURL));
      const sources = Object.entries(asset.views).filter(([, rig]) => rig.sequence);
      const sequences = Promise.all(sources.map(async ([view, rig]) => [
        view, await readImage(new URL(rig.sequence.atlas, baseURL)),
      ]));
      const [image, sheets] = await Promise.all([atlas, sequences]);
      return new WalkAnimator(asset, image, Object.fromEntries(sheets));
    }

    constructor(asset, atlas, sheets = {}) {
      this.asset = asset;
      this.atlas = atlas;
      this.sheets = sheets;
      this.cycle = asset.cycle ?? 1.2;
      this.stance = asset.stance ?? 0.6;
    }

    getView(view) {
      const rig = this.asset.views[view];
      if (!rig) throw new Error('未知的走路视角 ' + view);
      return rig;
    }

    displacement(dt, { view = 'front', direction = 'left', scale = 1 } = {}) {
      const { motion, sequence } = this.getView(view);
      const distancePerCycle = sequence?.cycleDistance ?? motion.stride / this.stance;
      const distance = distancePerCycle * scale * dt / this.cycle;
      return view === 'front'
        ? { x: 0, y: distance }
        : { x: direction === 'right' ? distance : -distance, y: 0 };
    }

    sample(time = 0, { view = 'front', walking = true } = {}) {
      const rig = this.getView(view);
      const phase = phaseOf(time / this.cycle);
      if (walking && rig.sequence && this.sheets[view]) {
        const frames = rig.sequence.frames;
        return { phase, rig, walking, frame: frames[Math.floor(phase * frames.length)] };
      }
      if (!walking) {
        return {
          phase, rig, walking,
          legs: rig.legs.map(limb => ({ joints: limb.joints })),
          arms: rig.arms.map(limb => ({ joints: limb.joints })),
        };
      }

      const { origin, motion, legs: legRigs, arms: armRigs } = rig;
      const sideView = view === 'side';
      const wave = phase * TAU;
      const pivot = [origin[0], (legRigs[0].joints[0][1] + legRigs[1].joints[0][1]) / 2];
      const rolledGait = sideView && motion.roll;
      const grounded = rolledGait && motion.grounded;
      const halfPhase = phaseOf(2 * phase);
      const weight = (1 - Math.cos(2 * wave)) / 2;
      const dip = Math.sin(TAU * (halfPhase + 0.08));
      const lean = sideView ? (rolledGait ? -1 : 1) * (1 + 0.30 * dip) : Math.sin(wave);
      const body = {
        pivot,
        x: rolledGait ? -2.8 * Math.sin(TAU * halfPhase) : Math.sin(wave) * (motion.sway ?? 0),
        y: (motion.settle ?? 0) + (motion.bob ?? 0) * (rolledGait ? dip : -weight),
        rotation: radians((motion.lean ?? 0) * lean),
      };
      if (grounded) {
        const loading = loadingCurve(halfPhase);
        body.x = -motion.sway * Math.sin(TAU * (halfPhase - 0.12));
        body.y = motion.settle + motion.bob * loading;
        body.rotation = radians(-motion.lean * (1 + 0.24 * loading));
      }
      const bodyJoint = point => {
        const [x, y] = rotate(point[0] - pivot[0], point[1] - pivot[1], body.rotation);
        return [pivot[0] + body.x + x, pivot[1] + body.y + y];
      };

      const targets = legRigs.map((leg, index) => {
        const legPhase = phaseOf(phase + index / 2);
        const step = grounded ? groundStep(legPhase, this.stance, motion)
          : rolledGait ? rolledStep(legPhase, this.stance, motion) : footPath(legPhase, this.stance, motion);
        const restAnkle = leg.joints[2];
        const soleOffset = leg.sole - restAnkle[1];
        const outward = index === 0 ? -1 : 1;
        const size = sideView ? 1 : 1 + step.forward / rig.height * 1.15;
        let ankle = sideView
          ? [(leg.stepCenter ?? restAnkle[0]) - step.forward, origin[1] - soleOffset - step.lift]
          : [restAnkle[0], origin[1] + step.forward - soleOffset * size - step.lift];
        const pitch = step.pitch ?? (sideView && motion.lift > 0 ? radians(11 * step.lift / motion.lift) : 0);
        let contact;
        if (grounded) {
          ({ position: ankle, contact, lift: step.lift } = groundAnkle(ankle, leg, step, origin[1], motion.footRoll));
        } else if (rolledGait) {
          let marker = (pitch < 0 ? leg.toe : leg.heel) ?? [restAnkle[0], leg.sole];
          if (motion.footRoll && !step.planted && leg.toe && leg.heel) {
            // Keep the ankle's trajectory continuous as the airborne foot rolls from toe to heel.
            const amount = ease((step.swing - 0.38) / 0.48);
            marker = leg.toe.map((value, i) => value + (leg.heel[i] - value) * amount);
          }
          ankle = ankleFromContact(ankle, restAnkle, marker, pitch);
          const [u, v] = rotate(marker[0] - restAnkle[0], marker[1] - restAnkle[1], pitch);
          if (step.planted) contact = [ankle[0] + u, ankle[1] + v];
        }
        return { leg, step, ankle, size, pitch, contact, outward };
      });

      if (grounded) {
        let lowerPelvis = 0;
        for (const { leg, ankle } of targets) {
          const [restHip, knee, restAnkle] = leg.joints;
          const hip = bodyJoint(restHip);
          const reach = (length(restHip, knee) + length(knee, restAnkle)) * 0.992;
          const allowedHeight = Math.sqrt(Math.max(1, reach ** 2 - (ankle[0] - hip[0]) ** 2));
          lowerPelvis = smoothMax(lowerPelvis, ankle[1] - hip[1] - allowedHeight, rig.height * 0.004);
        }
        body.y += lowerPelvis;
      }

      const legs = targets.map(({ leg, step, ankle, size, pitch, contact, outward }) => {
        const hip = bodyJoint(leg.joints[0]);
        const joints = sideView ? sideKnee(leg, hip, ankle) : frontKnee(leg, hip, ankle, step.lift, outward);
        return { ...step, joints, size, pitch, contact, target: grounded ? ankle : undefined };
      });
      const arms = armRigs.map((arm, index) => {
        const armPhase = phase + (arm.phaseOffset ?? index / 2);
        const pulse = Math.cos(TAU * (armPhase - 0.03));
        const outward = index === 0 ? -1 : 1;
        const swing = motion.armSwing ?? 0;
        const bend = motion.armBend ?? 0;
        const rotation = body.rotation + radians(sideView ? -swing * pulse : outward * swing * pulse);
        const elbowRotation = rotation + radians(sideView ? (grounded ? -bend : bend) * pulse : -outward * bend * pulse);
        const [restShoulder, restElbow, restWrist] = arm.joints;
        const shoulder = bodyJoint(restShoulder);
        if (grounded && motion.relaxedArms) {
          const follow = Math.cos(TAU * (armPhase - 0.09));
          shoulder[0] += rig.height * 0.007 * pulse;
          const upper = body.rotation + radians(89 - swing * pulse);
          const forearm = body.rotation + radians(89 - swing * follow + 8 + bend * (1 - follow) / 2);
          const elbow = placeJoint(shoulder, restShoulder, restElbow, upper - angle(restShoulder, restElbow));
          const palm = placeJoint(elbow, restElbow, restWrist, forearm - angle(restElbow, restWrist));
          return { joints: [shoulder, elbow, palm] };
        }
        if (sideView && motion.relaxedArms) {
          const upper = body.rotation + radians(91 - swing * pulse);
          const lower = upper + radians(9 + bend * (1 - pulse) / 2);
          const elbow = placeJoint(shoulder, restShoulder, restElbow, upper - angle(restShoulder, restElbow));
          const wrist = placeJoint(elbow, restElbow, restWrist, lower - angle(restElbow, restWrist));
          return { joints: [shoulder, elbow, wrist] };
        }
        const shortening = 1 - (motion.armLift ?? 0) / length(restShoulder, restElbow) * (1 + pulse) / 2;
        const elbow = placeJoint(shoulder, restShoulder, restElbow, rotation, shortening);
        const wrist = placeJoint(elbow, restElbow, restWrist, elbowRotation);
        return { joints: [shoulder, elbow, wrist] };
      });
      return { phase, rig, walking, body, legs, arms };
    }

    draw(ctx, {
      x, y, time = 0, view = 'front', direction = 'left',
      scale = 1, walking = true, skeleton = false,
    }) {
      const pose = this.sample(time, { view, walking });
      const { rig } = pose;
      ctx.save();
      ctx.translate(x, y);
      ctx.scale(view === 'side' && direction === 'right' ? -scale : scale, scale);
      if (pose.frame) {
        const { rect, offset } = pose.frame;
        const ratio = rig.height / rig.sequence.height;
        ctx.scale(ratio, ratio);
        ctx.drawImage(this.sheets[view], ...rect, ...offset, rect[2], rect[3]);
        if (skeleton && pose.frame.contacts) {
          ctx.strokeStyle = '#f5d69e';
          ctx.lineWidth = 1.5 / (ratio * scale);
          for (const [px, py] of pose.frame.contacts) {
            ctx.beginPath();
            ctx.ellipse(px, py, 5 / (ratio * scale), 2.5 / (ratio * scale), 0, 0, TAU);
            ctx.stroke();
          }
        }
        ctx.restore();
        return pose;
      }
      ctx.translate(-rig.origin[0], -rig.origin[1]);

      if (walking) {
        rig.arms.forEach((arm, i) => {
          if (arm.behind) this.drawChain(ctx, arm, pose.arms[i]);
        });
        // In the front view the nearer foot goes in front. Side art uses the rig's depth order.
        const legOrder = view === 'front' && pose.legs[0].forward > pose.legs[1].forward ? [1, 0] : [0, 1];
        const foreleg = view === 'side' && rig.cloth?.behindNearLeg ? legOrder.pop() : undefined;
        for (const i of legOrder) this.drawChain(ctx, rig.legs[i], pose.legs[i], true);
        const { pivot, rotation } = pose.body;
        if (rig.cloth) {
          const clothPivot = rig.cloth.pivot;
          const [dx, dy] = rotate(clothPivot[0] - pivot[0], clothPivot[1] - pivot[1], rotation);
          const attachment = [pivot[0] + pose.body.x + dx, pivot[1] + pose.body.y + dy];
          const flutter = radians(rig.cloth.swing) * (rig.motion.grounded
            ? Math.sin(TAU * (2 * pose.phase - 0.24))
            : 0.7 + 0.45 * Math.sin(TAU * (2 * pose.phase - 0.2)));
          this.drawSprite(ctx, rig.cloth.sprite, clothPivot, attachment, rotation + flutter);
        }
        if (foreleg !== undefined) this.drawChain(ctx, rig.legs[foreleg], pose.legs[foreleg], true);
        this.drawSprite(ctx, rig.body, pivot, [pivot[0] + pose.body.x, pivot[1] + pose.body.y], rotation);
        rig.arms.forEach((arm, i) => {
          if (!arm.behind) this.drawChain(ctx, arm, pose.arms[i]);
        });
      } else {
        this.drawSprite(ctx, rig.idle, rig.origin, rig.origin);
      }

      if (skeleton) this.drawSkeleton(ctx, pose, scale);
      ctx.restore();
      return pose;
    }

    drawChain(ctx, rig, pose, foot = false) {
      const bind = rig.joints;
      const moved = pose.joints;
      for (let i = 0; i < 2; i += 1) {
        const before = angle(bind[i], bind[i + 1]);
        const after = angle(moved[i], moved[i + 1]);
        const stretch = length(moved[i], moved[i + 1]) / length(bind[i], bind[i + 1]);
        this.drawSprite(ctx, rig.sprites[i], bind[i], moved[i], after - before, 1, stretch, before);
      }
      if (foot) this.drawSprite(ctx, rig.sprites[2], bind[2], moved[2], pose.pitch, pose.size);
    }

    drawSprite(ctx, name, pivot, destination, rotation = 0, size = 1, stretch = 1, axis = 0) {
      const { rect, offset } = this.asset.sprites[name];
      ctx.save();
      ctx.translate(...destination);
      ctx.rotate(rotation);
      ctx.scale(size, size);
      if (stretch !== 1) {
        ctx.rotate(axis);
        ctx.scale(stretch, 1);
        ctx.rotate(-axis);
      }
      ctx.drawImage(this.atlas, ...rect, offset[0] - pivot[0], offset[1] - pivot[1], rect[2], rect[3]);
      ctx.restore();
    }

    drawSkeleton(ctx, pose, scale) {
      ctx.lineWidth = 1.5 / scale;
      ctx.lineJoin = 'round';
      ctx.lineCap = 'round';
      const chains = [...pose.legs, ...pose.arms];
      const colors = ['#f1c480', '#94d7e2', '#f1c480', '#94d7e2'];
      chains.forEach(({ joints }, i) => {
        ctx.strokeStyle = colors[i];
        ctx.fillStyle = colors[i];
        ctx.beginPath();
        ctx.moveTo(...joints[0]);
        for (const joint of joints.slice(1)) ctx.lineTo(...joint);
        ctx.stroke();
        for (const joint of joints) {
          ctx.beginPath();
          ctx.arc(...joint, 2.55 / scale, 0, TAU);
          ctx.fill();
        }
      });
      for (const leg of pose.legs) {
        if (!leg.contact) continue;
        ctx.strokeStyle = '#f5d69e';
        ctx.beginPath();
        ctx.ellipse(...leg.contact, 5 / scale, 2.5 / scale, 0, 0, TAU);
        ctx.stroke();
      }
    }
  }

  global.WalkAnimator = WalkAnimator;
})(globalThis);
