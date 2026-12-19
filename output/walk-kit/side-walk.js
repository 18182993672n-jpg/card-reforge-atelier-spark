/* Side-view walking from a storyboard or a single standing sprite. */
(function (global) {
  'use strict';

  const HEIGHT = 512;
  const GROUND = 466;
  const ART_HEIGHT = 376;
  const CYCLE = 1.08;
  const STANCE = 0.60;
  const SAMPLES = 24;
  const REFERENCE_POSES = ['站立', '起步', '迈步', '收腿', '换脚迈步', '换脚收腿', '站立'];
  const WALK_POSES = ['站立', '落脚', '承重', '收腿', '换脚落地', '换脚承重', '换脚收腿'];
  const SAMPLES_PER_POSE = SAMPLES / (WALK_POSES.length - 1);
  const clamp = (value, low, high) => Math.min(high, Math.max(low, value));
  const mix = (a, b, t) => a + (b - a) * t;

  function canvas(width, height) {
    const result = document.createElement('canvas');
    result.width = width;
    result.height = height;
    return result;
  }

  function orient(source, facing = 'left') {
    if (facing !== 'right') return source;
    const mirror = canvas(source.width, source.height);
    const ctx = mirror.getContext('2d');
    ctx.translate(mirror.width, 0);
    ctx.scale(-1, 1);
    ctx.drawImage(source, 0, 0);
    return mirror;
  }

  function estimateLandmarks(image) {
    const { width, height } = image;
    const bandTop = Math.floor(height * 0.936);
    const pixels = image.getContext('2d').getImageData(0, bandTop, width, height - bandTop);
    const spans = [];
    for (let x = 0; x < width; x++) {
      let hits = 0;
      for (let y = 0; y < pixels.height; y++) {
        if (pixels.data[(y * width + x) * 4 + 3] > 110) hits++;
      }
      if (hits < pixels.height * 0.33) continue;
      const span = spans.at(-1);
      if (span && x - span.right < Math.max(3, height * 0.009)) {
        span.right = x + 1;
        span.mass += hits;
      } else {
        spans.push({ left: x, right: x + 1, mass: hits });
      }
    }
    const feet = spans.filter(span => span.right - span.left >= height * 0.033)
      .sort((a, b) => b.mass - a.mass).slice(0, 2).sort((a, b) => a.left - b.left);
    const rear = feet.at(-1) ?? { left: width * 0.31, right: width * 0.68 };
    const baseWidth = rear.right - rear.left;
    const nearTreads = [];
    // A farther shoe sometimes ends a few rows higher. Separate it before cutting the near boot.
    for (let y = Math.round(height * 0.975); y < height * 0.996; y++) {
      const row = y - bandTop;
      let right = Math.min(width - 1, Math.round(rear.right + height * 0.008));
      const isShoe = x => pixels.data[(row * width + x) * 4 + 3] > 110;
      while (right >= rear.right - height * 0.017 && !isShoe(right)) right--;
      if (!isShoe(right)) continue;
      let left = right;
      while (left > 0 && isShoe(left - 1)) left--;
      const run = right - left + 1;
      if (run < baseWidth * 0.83 && run > height * 0.078) nearTreads.push(left);
    }
    nearTreads.sort((a, b) => a - b);
    const nearToe = nearTreads[Math.floor(nearTreads.length * 0.55)];
    const shoeWidth = clamp(nearToe === undefined ? baseWidth * (feet.length > 1 ? 0.94 : 0.71) : rear.right - nearToe,
      height * 0.077, height * 0.169);
    const heel = clamp(rear.right / width, 0.18, 0.995);
    const toe = Math.max(0.008, heel - shoeWidth / width);
    const ankle = clamp(heel - shoeWidth * 0.30 / width, 0.10, 0.94);
    const hip = clamp(ankle - height * 0.027 / width, 0.15, 0.83);
    const knee = clamp(ankle - height * 0.028 / width, 0.09, 0.92);
    return {
      hip: { x: hip, y: 0.708 }, knee: { x: knee, y: 0.825 }, ankle: { x: ankle, y: 0.928 },
      toe: { x: toe, y: 0.998 }, heel: { x: heel, y: 0.998 },
      shoulder: { x: clamp(hip + height * 0.026 / width, 0.12, 0.94), y: 0.515 },
      elbow: { x: clamp(hip + height * 0.043 / width, 0.12, 0.94), y: 0.588 },
      palm: { x: clamp(hip - height * 0.018 / width, 0.08, 0.94), y: 0.671 },
      floorLeft: feet[0]?.left / width || Math.min(toe, 0.29),
    };
  }

  function cut(source, outline) {
    const result = canvas(source.width, source.height);
    const ctx = result.getContext('2d');
    ctx.drawImage(source, 0, 0);
    ctx.globalCompositeOperation = 'destination-in';
    outline(ctx);
    return result;
  }

  function tube(ctx, a, b, width) {
    ctx.beginPath();
    ctx.moveTo(...a);
    ctx.lineTo(...b);
    ctx.lineWidth = width;
    ctx.lineCap = 'round';
    ctx.stroke();
  }

  function along(a, b, t) {
    return [mix(a[0], b[0], t), mix(a[1], b[1], t)];
  }

  function patchArm(body, mask, s, e, wrist, size) {
    const ctx = body.getContext('2d', { willReadFrequently: true });
    const width = body.width;
    const left = Math.max(0, Math.floor(Math.min(s[0], e[0], wrist[0]) - size * 0.09));
    const top = Math.max(0, Math.floor(Math.min(s[1], e[1], wrist[1]) - size * 0.075));
    const right = Math.min(width, Math.ceil(Math.max(s[0], e[0], wrist[0]) + size * 0.07));
    const bottom = Math.min(body.height, Math.ceil(Math.max(s[1], e[1], wrist[1]) + size * 0.07));
    const w = right - left, h = bottom - top;
    if (w <= 0 || h <= 0) return;
    const area = ctx.getImageData(left, top, w, h);
    const opacity = mask.getContext('2d').getImageData(left, top, w, h).data;
    const data = area.data;
    for (let y = 0; y < h; y++) {
      let inside = null;
      let end = 0;
      for (let x = 0; x < w; x++) if (opacity[(y * w + x) * 4 + 3] > 10) end = x;
      let outside = null;
      for (let x = end + 1; x < Math.min(w, end + 6); x++) {
        const i = (y * w + x) * 4;
        if (data[i + 3] > 225) {
          outside = [data[i], data[i + 1], data[i + 2]];
          break;
        }
      }
      for (let x = 0; x < w; x++) {
        const i = (y * w + x) * 4;
        const coverage = opacity[i + 3] / 255;
        if (!coverage) {
          if (data[i + 3] > 220) inside = { channels: [data[i], data[i + 1], data[i + 2]], x };
          continue;
        }
        // Where the arm crossed the chest, use adjacent fabric. Leave exposed background transparent.
        if (inside && data[i + 3] > 0 && (outside || left + x < s[0] + size * 0.020)) {
          const fill = outside ? (x - inside.x) / Math.max(1, end + 1 - inside.x) : 0;
          for (let channel = 0; channel < 3; channel++) {
            const color = inside.channels[channel];
            data[i + channel] = mix(data[i + channel], mix(color, outside?.[channel] ?? color, fill), coverage);
          }
        } else {
          data[i + 3] *= 1 - coverage;
        }
      }
    }
    ctx.putImageData(area, left, top);
  }

  function removeLooseParts(ctx, width, cutTop) {
    const top = Math.max(0, Math.floor(cutTop) - 5);
    const h = HEIGHT - top;
    const image = ctx.getImageData(0, top, width, h);
    const data = image.data;
    const queue = new Int32Array(width * h);
    const reached = new Uint8Array(queue.length);
    let end = 0;
    function visit(index) {
      if (reached[index] || data[index * 4 + 3] < 10) return;
      reached[index] = 1;
      queue[end++] = index;
    }
    for (let i = 0; i < width * 5; i++) visit(i);
    for (let i = 0; i < end; i++) {
      const point = queue[i];
      const x = point % width;
      if (x > 0) visit(point - 1);
      if (x + 1 < width) visit(point + 1);
      if (point >= width) visit(point - width);
      if (point < queue.length - width) visit(point + width);
    }
    for (let i = width * 5; i < queue.length; i++) if (!reached[i]) data[i * 4 + 3] = 0;
    ctx.putImageData(image, 0, top);
  }

  function soleShape(shoe, ankle, toe, heel, ground, size) {
    const x0 = Math.max(0, Math.floor(toe[0] - 7));
    const x1 = Math.min(shoe.width, Math.ceil(heel[0] + 7));
    const y0 = Math.max(0, Math.floor(ankle[1] - size * 0.044));
    const y1 = Math.min(shoe.height, Math.ceil(ground + 9));
    const { data, width, height } = shoe.getContext('2d').getImageData(x0, y0, x1 - x0, y1 - y0);
    const profile = [];
    for (let x = 0; x < width; x++) {
      for (let y = height - 1; y >= 0; y--) {
        if (data[(y * width + x) * 4 + 3] <= 115) continue;
        const point = [x0 + x + 0.5 - ankle[0], y0 + y + 0.5 - ankle[1]];
        // Only the lower convex edge can touch a flat floor as the shoe rolls.
        while (profile.length >= 2) {
          const a = profile.at(-2), b = profile.at(-1);
          const turn = (b[0] - a[0]) * (point[1] - b[1]) - (b[1] - a[1]) * (point[0] - b[0]);
          if (turn < 0) break;
          profile.pop();
        }
        profile.push(point);
        break;
      }
    }
    if (profile.length < 2) profile.splice(0, profile.length, ...[toe, heel].map(([x]) => [x - ankle[0], ground - ankle[1]]));
    let flat = 0;
    const distances = [0];
    for (let i = 1; i < profile.length; i++) {
      const [x, y] = profile[i], [prevX, prevY] = profile[i - 1];
      distances.push(distances[i - 1] + Math.hypot(x - prevX, y - prevY));
      if (y > profile[flat][1]) flat = i;
    }
    const soleTravel = distances.map(distance => profile[flat][0] + distance - distances[flat]);
    return { soleProfile: profile, soleTravel, toe, heel };
  }

  function capeLayer(body, hip, top, size) {
    // Overlap both layers along the cut so the cape stays attached as its hem swings.
    const outline = (ctx, overlap) => {
      ctx.beginPath();
      ctx.moveTo(body.width, top + size * 0.48);
      ctx.lineTo(hip[0] + size * 0.116 - overlap, top + size * 0.655);
      ctx.lineTo(hip[0] + size * 0.075 - overlap, HEIGHT);
      ctx.lineTo(body.width, HEIGHT);
      ctx.closePath();
      ctx.fill();
    };
    const cape = cut(body, ctx => outline(ctx, size * 0.024));
    const ctx = body.getContext('2d');
    ctx.globalCompositeOperation = 'destination-out';
    outline(ctx, 0);
    ctx.globalCompositeOperation = 'source-over';
    return cape;
  }

  function buildRig(source, landmarks, { swingArm, legWidth, stride, armOutline, farShoulder }) {
    const aspect = source.width / source.height;
    const size = Math.floor(Math.min(ART_HEIGHT, 620 / aspect));
    const artWidth = Math.round(size * aspect);
    const margin = Math.ceil(size * 0.22 + 20);
    const half = Math.ceil(Math.max(landmarks.hip.x, 1 - landmarks.hip.x) * artWidth + margin);
    const width = half * 2;
    const left = half - landmarks.hip.x * artWidth;
    const top = GROUND - size;
    const art = canvas(width, HEIGHT);
    const artContext = art.getContext('2d');
    artContext.imageSmoothingQuality = 'high';
    artContext.drawImage(source, left, top, artWidth, size);
    const artPoint = (x, y) => [left + x * artWidth, top + y * size];
    const point = key => artPoint(landmarks[key].x, landmarks[key].y);
    const hip = point('hip'), knee = point('knee'), ankle = point('ankle');
    const toe = point('toe'), heel = point('heel');
    const ground = Math.max(toe[1], heel[1]);
    const bootWidth = Math.max(12, heel[0] - toe[0]);
    const legSize = clamp(bootWidth * 0.56 * legWidth, size * 0.074, size * 0.110);
    const shoeTop = ankle[1] - size * 0.029;
    const thigh = cut(art, ctx => {
      tube(ctx, hip, knee, legSize * 1.07);
    });
    const shin = cut(art, ctx => {
      tube(ctx, knee, ankle, legSize * 0.86);
    });
    const shoe = cut(art, ctx => {
      const tip = toe[0] - 1;
      const back = heel[0] + 1;
      ctx.beginPath();
      ctx.moveTo(ankle[0] - legSize * 0.49, shoeTop);
      ctx.quadraticCurveTo(ankle[0] + legSize * 0.23, shoeTop - 5, back - 4, shoeTop + 1);
      ctx.quadraticCurveTo(back + 3, ground - size * 0.043, back, ground + 7);
      ctx.lineTo(tip + bootWidth * 0.20, ground + 7);
      ctx.quadraticCurveTo(tip - 5, ground + 1, tip + 1, ground - size * 0.030);
      ctx.quadraticCurveTo(tip + 4, ground - size * 0.052, ankle[0] - legSize * 0.49, shoeTop);
      ctx.fill();
    });
    const sole = soleShape(shoe, ankle, toe, heel, ground, size);

    const body = canvas(width, HEIGHT);
    const bodyContext = body.getContext('2d', { willReadFrequently: true });
    bodyContext.drawImage(art, 0, 0);
    const cutTop = mix(hip[1], knee[1], 0.44);
    const behindLeg = Math.round(heel[0] + size * 0.060);
    const tailBand = bodyContext.getImageData(behindLeg, Math.round(cutTop), Math.max(1, width - behindLeg), Math.round(size * 0.115));
    let trailingPixels = 0;
    for (let i = 3; i < tailBand.data.length; i += 4) if (tailBand.data[i] > 110) trailingPixels++;
    const trailingCloth = trailingPixels > size * size * 0.0018;
    bodyContext.globalCompositeOperation = 'destination-out';
    bodyContext.beginPath();
    const floorLeft = left + Math.min(landmarks.floorLeft ?? landmarks.toe.x, landmarks.toe.x) * artWidth;
    bodyContext.moveTo(hip[0] - legSize * 0.80, cutTop);
    if (trailingCloth) {
      bodyContext.lineTo(hip[0] + legSize * 0.58, cutTop);
      bodyContext.quadraticCurveTo(knee[0] + legSize * 0.58, knee[1], ankle[0] + legSize * 0.55, ankle[1]);
      bodyContext.lineTo(heel[0] + 5, ground - size * 0.043);
      bodyContext.lineTo(heel[0] + 5, HEIGHT);
    } else {
      bodyContext.lineTo(width, cutTop);
      bodyContext.lineTo(width, HEIGHT);
    }
    bodyContext.lineTo(floorLeft - size * 0.06, HEIGHT);
    bodyContext.quadraticCurveTo(floorLeft - size * 0.05, ground - size * 0.08, knee[0] - legSize * 0.80, knee[1]);
    bodyContext.closePath();
    bodyContext.fill();
    // Remove any original foot pixels at floor height. The movable shoes supply the sole.
    bodyContext.fillRect(0, ground - size * 0.047, width, HEIGHT - ground + size * 0.047);
    bodyContext.globalCompositeOperation = 'source-over';
    removeLooseParts(bodyContext, width, cutTop);

    const atlas = canvas(width * 4, HEIGHT * (swingArm && farShoulder && trailingCloth ? 4 : 3));
    const atlasContext = atlas.getContext('2d');
    const sprites = {};
    function store(name, piece, darkness = 1, offset = [0, 0]) {
      const index = Object.keys(sprites).length;
      const x = index % 4 * width;
      const y = Math.floor(index / 4) * HEIGHT;
      atlasContext.filter = darkness === 1 ? 'none' : `brightness(${darkness})`;
      atlasContext.drawImage(piece, x, y);
      sprites[name] = { rect: [x, y, width, HEIGHT], offset };
      return name;
    }

    const shift = size * 0.010;
    const jointPoints = [hip, knee, ankle];
    const leg = (name, far) => ({
      joints: jointPoints,
      sprites: [store(name + 'Thigh', thigh, far ? 0.76 : 1), store(name + 'Shin', shin, far ? 0.79 : 1), store(name + 'Shoe', shoe, far ? 0.80 : 1)],
      sole: ground, ...sole,
      stepCenter: mix(hip[0], ankle[0], 0.42) - (far ? shift : 0),
    });
    const legs = [leg('far', true), leg('near', false)];
    const arms = [];
    if (swingArm) {
      const shoulder = point('shoulder'), elbow = point('elbow'), palm = point('palm');
      const armMask = canvas(width, HEIGHT);
      const mask = armMask.getContext('2d');
      if (armOutline) {
        mask.beginPath();
        mask.moveTo(...artPoint(...armOutline[0]));
        for (const vertex of armOutline.slice(1)) mask.lineTo(...artPoint(...vertex));
        mask.closePath();
        mask.fill();
      } else {
        tube(mask, along(shoulder, elbow, 0.39), elbow, size * 0.076);
        tube(mask, along(elbow, palm, 0.12), palm, size * 0.079);
      }
      const arm = cut(art, ctx => ctx.drawImage(armMask, 0, 0));
      const axis = Math.atan2(palm[1] - shoulder[1], palm[0] - shoulder[0]);
      const overlap = size * 0.012;
      // Keep a small overlap at the elbow so the sleeve stays joined as the forearm lags.
      const upper = cut(arm, ctx => {
        ctx.translate(...elbow);
        ctx.rotate(axis);
        ctx.fillRect(-size, -size, size + overlap, size * 2);
      });
      const lower = cut(arm, ctx => {
        ctx.translate(...elbow);
        ctx.rotate(axis);
        ctx.fillRect(-overlap, -size, size + overlap, size * 2);
      });
      patchArm(body, armMask, shoulder, elbow, palm, size);
      const joints = [shoulder, elbow, palm];
      if (farShoulder) {
        const offset = artPoint(farShoulder.x, farShoulder.y).map((value, i) => value - shoulder[i]);
        arms.push({
          joints: joints.map(joint => joint.map((value, i) => value + offset[i])), behind: true, phaseOffset: 0,
          sprites: [store('farUpperArm', upper, 0.76, offset), store('farLowerArm', lower, 0.76, offset)],
        });
      }
      arms.push({ joints, phaseOffset: 0.5, sprites: [store('upperArm', upper), store('lowerArm', lower)] });
    }
    const cloth = trailingCloth ? {
      sprite: store('cape', capeLayer(body, hip, top, size)),
      pivot: [hip[0] + size * 0.088, top + size * 0.52], swing: 2.6, behindNearLeg: true,
    } : undefined;
    store('body', body);
    store('idle', art);

    const reach = Math.hypot(knee[0] - hip[0], knee[1] - hip[1]) + Math.hypot(ankle[0] - knee[0], ankle[1] - knee[1]);
    const step = reach * 1.20 * stride;
    const vertical = ankle[1] - hip[1];
    const landingHeight = Math.sqrt(Math.max(1, (reach * 0.994) ** 2 - (step / 2) ** 2));
    // A long boot needs less rotation to achieve the same rise at the heel.
    const toeLever = Math.max(1, ankle[0] - toe[0]);
    const toeRoll = clamp(Math.asin(Math.min(1, reach * 0.21 / toeLever)) * 180 / Math.PI, 11, 26);
    const rig = {
      origin: [half, GROUND], height: size, body: 'body', idle: 'idle', legs, arms, cloth,
      motion: {
        roll: true, grounded: true, footRoll: { heel: 13, toe: toeRoll }, stride: step,
        lift: reach * (0.155 + (stride - 1) * 0.06),
        settle: Math.max(reach * 0.025, (vertical - landingHeight) * 0.57), bob: reach * 0.080,
        sway: reach * 0.021, lean: 1.1, relaxedArms: true, armSwing: 21, armBend: 17,
      },
    };
    const animator = new global.WalkAnimator({ cycle: CYCLE, stance: STANCE, sprites, views: { side: rig } }, atlas);
    return { animator, width, art };
  }

  function fromSheet(sheet, { cycle, cycleDistance = 125, storyboard = true } = {}) {
    const h = sheet.naturalHeight || sheet.height;
    const smooth = h === HEIGHT * 5;
    const columns = smooth ? 5 : 7;
    const width = (sheet.naturalWidth || sheet.width) / columns;
    if (!Number.isInteger(width) || width < 2 || (!smooth && h !== HEIGHT)) {
      throw new Error('侧面图集须为七格横排或 5 × 5 网格，每格高 512 像素。');
    }
    const origin = [width / 2, GROUND];
    const offset = origin.map(value => -value);
    const authored = !smooth && storyboard;
    const poses = authored ? REFERENCE_POSES : WALK_POSES;
    const locate = (slot, index) => ({
      index, name: poses[index], rect: [slot % columns * width, Math.floor(slot / columns) * HEIGHT, width, HEIGHT], offset,
    });
    const frames = poses.map((_, i) => locate(smooth && i > 0 ? 1 + (i - 1) * SAMPLES_PER_POSE : i, i));
    const motion = Array.from({ length: smooth ? SAMPLES : authored ? 5 : WALK_POSES.length - 1 }, (_, i) => {
      const pose = smooth ? 1 + Math.floor(i / SAMPLES_PER_POSE) : i + 1;
      return locate(i + 1, pose);
    });
    const side = { idle: 'idle', origin, height: ART_HEIGHT, legs: [], arms: [], sequence: { height: ART_HEIGHT, cycleDistance, frames: motion } };
    const animator = new global.WalkAnimator({ cycle: cycle ?? (authored ? 0.72 : CYCLE), sprites: { idle: { rect: frames[0].rect, offset: [0, 0] } }, views: { side } }, sheet, { side: sheet });
    return { animator, frames, sheet, width, height: HEIGHT };
  }

  function fromImage(image, { facing = 'left', landmarks, swingArm = true, legWidth = 1, stride = 1, armOutline, farShoulder } = {}) {
    const source = orient(image, facing);
    const rig = buildRig(source, landmarks ?? estimateLandmarks(source), {
      swingArm, legWidth: clamp(legWidth, 0.72, 1.30), stride: clamp(stride, 0.68, 1.18), armOutline, farShoulder,
    });
    const smoothSheet = canvas(rig.width * 5, HEIGHT * 5);
    const ctx = smoothSheet.getContext('2d');
    ctx.drawImage(rig.art, 0, 0);
    for (let i = 0; i < SAMPLES; i++) {
      const slot = i + 1;
      const x = slot % 5 * rig.width, y = Math.floor(slot / 5) * HEIGHT;
      ctx.save();
      ctx.beginPath();
      ctx.rect(x, y, rig.width, HEIGHT);
      ctx.clip();
      rig.animator.draw(ctx, { x: x + rig.width / 2, y: y + GROUND, time: i / SAMPLES * CYCLE, view: 'side' });
      ctx.restore();
    }
    const cycleDistance = Math.abs(rig.animator.displacement(CYCLE, { view: 'side' }).x);
    const walk = fromSheet(smoothSheet, { cycle: CYCLE, cycleDistance });
    const sheet = canvas(rig.width * 7, HEIGHT);
    const contact = sheet.getContext('2d');
    const frames = walk.frames.map(frame => {
      const rect = [frame.index * rig.width, 0, rig.width, HEIGHT];
      contact.drawImage(smoothSheet, ...frame.rect, ...rect);
      return { ...frame, rect };
    });
    return { ...walk, sheet, smoothSheet, frames, rigAnimator: rig.animator };
  }

  global.SideWalk = { orient, estimateLandmarks, fromImage, fromSheet };
})(globalThis);
