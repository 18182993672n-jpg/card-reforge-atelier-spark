/* Generate a front walk from standing art and play it with WalkAnimator. */
(function (global) {
  'use strict';

  const FRAME_HEIGHT = 512;
  const BASELINE = 466;
  const CHARACTER_HEIGHT = 442;
  const CYCLE = 0.78;
  const CYCLE_DISTANCE = 58;
  const INBETWEENS = 4;
  const SMOOTH_COLUMNS = 5;
  const FRAMES = [
    { name: '站立', description: '双脚并列，原图待机姿势' },
    { name: '左脚前迈', description: '画面左脚迈出，画面右手前摆' },
    { name: '左脚抬起', description: '画面左脚抬起并露出鞋底' },
    { name: '左脚落地', description: '画面左脚落地，重心换到前脚' },
    { name: '右脚前迈', description: '换画面右脚迈出，画面左手前摆' },
    { name: '右脚抬起', description: '画面右脚前伸并露出鞋底' },
    { name: '右脚落地', description: '画面右脚落地，准备下一轮' },
  ];
  // Receding sole position and pitch for each foot, followed by the opposite arm swing and weight shift.
  const GAIT = [
    { lift: [0.04, 0.40], toe: [0.28, -0.15], arms: [-0.48, 0.70], bob: 0, sway: 0.15 },
    { lift: [0.25, 0.68], toe: [1, -0.25], arms: [-0.64, 1], bob: -2.7, sway: 0.40 },
    { lift: [0, 0.96], toe: [0.06, -0.53], arms: [-0.32, 0.48], bob: 2, sway: -1 },
    { lift: [0.32, 0.13], toe: [-0.12, 0.43], arms: [0.73, -0.50], bob: 0, sway: -0.20 },
    { lift: [0.65, 0.23], toe: [-0.25, 1], arms: [1, -0.65], bob: -2.6, sway: -0.36 },
    { lift: [0.96, 0], toe: [-0.53, 0.06], arms: [0.46, -0.31], bob: 2, sway: 1 },
  ];

  const clamp = (value, min, max) => Math.min(max, Math.max(min, value));
  function smooth(from, to, value) {
    const t = clamp((value - from) / (to - from), 0, 1);
    return t * t * (3 - 2 * t);
  }

  function interpolate(previous, start, end, following, t) {
    // A monotone cubic maintains forward travel during support and avoids overshooting a contact pose.
    const slope = end - start;
    const before = start - previous;
    const after = following - end;
    const startTangent = before * slope > 0 ? 2 * before * slope / (before + slope) : 0;
    const endTangent = after * slope > 0 ? 2 * after * slope / (after + slope) : 0;
    return start + t * (startTangent + t * (3 * slope - 2 * startTangent - endTangent + t * (startTangent + endTangent - 2 * slope)));
  }

  function gaitAt(frame) {
    const key = Math.floor(frame / INBETWEENS);
    const t = (frame % INBETWEENS) / INBETWEENS;
    const samples = [-1, 0, 1, 2].map(offset => GAIT[(key + offset + GAIT.length) % GAIT.length]);
    const pair = field => [0, 1].map(i => interpolate(...samples.map(pose => pose[field][i]), t));
    return {
      lift: pair('lift'), toe: pair('toe'), arms: pair('arms'),
      bob: interpolate(...samples.map(pose => pose.bob), t),
      sway: interpolate(...samples.map(pose => pose.sway), t),
    };
  }

  function canvas(width, height) {
    const element = document.createElement('canvas');
    element.width = width;
    element.height = height;
    return element;
  }

  function loadImage(url) {
    return new Promise((resolve, reject) => {
      const image = new Image();
      image.onload = () => resolve(image);
      image.onerror = () => reject(new Error('图片读取失败，请选择可打开的 PNG、JPG 或 WebP。'));
      image.src = url;
    });
  }

  function removeSolidBackground({ data, width, height }) {
    const corners = [0, width - 1, width * (height - 1), width * height - 1];
    if (corners.some(index => data[index * 4 + 3] < 120)) return;

    const [red, green, blue] = [0, 1, 2].map(channel => {
      const values = corners.map(index => data[index * 4 + channel]).sort((a, b) => a - b);
      return (values[1] + values[2]) / 2;
    });
    const distance = index => {
      const offset = index * 4;
      return Math.max(Math.abs(red - data[offset]), Math.abs(green - data[offset + 1]), Math.abs(blue - data[offset + 2]));
    };
    if (corners.filter(index => distance(index) < 26).length < 3) {
      // An image with transparency elsewhere can have character pixels in its corners.
      for (let i = 3; i < data.length; i += 4) if (data[i] < 24) return;
      throw new Error('背景颜色较复杂，请上传抠好背景的透明全身图。');
    }

    // Only remove matching pixels connected to an edge, preserving interior colors.
    const queue = new Int32Array(width * height);
    const seen = new Uint8Array(queue.length);
    let end = 0;
    function visit(index) {
      if (seen[index]) return;
      seen[index] = 1;
      const delta = distance(index);
      if (delta <= 23 || data[index * 4 + 3] < 24) {
        queue[end++] = index;
        data[index * 4 + 3] = 0;
      } else if (delta < 51) {
        data[index * 4 + 3] = Math.round(data[index * 4 + 3] * (delta - 23) / 28);
      }
    }
    for (let x = 0; x < width; x++) {
      visit(x);
      visit((height - 1) * width + x);
    }
    for (let y = 0; y < height; y++) {
      visit(y * width);
      visit(y * width + width - 1);
    }
    for (let start = 0; start < end; start++) {
      const index = queue[start];
      const x = index % width;
      if (x > 0) visit(index - 1);
      if (x < width - 1) visit(index + 1);
      if (index >= width) visit(index - width);
      if (index < queue.length - width) visit(index + width);
    }
  }

  function prepareImage(image, { removeBackground = true } = {}) {
    const width = image.naturalWidth || image.width;
    const height = image.naturalHeight || image.height;
    const ratio = Math.min(1, 850 / Math.max(width, height));
    const source = canvas(Math.max(1, Math.round(width * ratio)), Math.max(1, Math.round(height * ratio)));
    const ctx = source.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(image, 0, 0, source.width, source.height);
    const pixels = ctx.getImageData(0, 0, source.width, source.height);
    if (removeBackground) removeSolidBackground(pixels);
    const { data } = pixels;
    let left = source.width;
    let top = source.height;
    let right = -1;
    let bottom = -1;
    for (let y = 0; y < source.height; y++) {
      for (let x = 0; x < source.width; x++) {
        const alpha = (y * source.width + x) * 4 + 3;
        if (data[alpha] < 12) {
          data[alpha] = 0;
          continue;
        }
        left = Math.min(left, x);
        right = Math.max(right, x);
        top = Math.min(top, y);
        bottom = Math.max(bottom, y);
      }
    }
    const croppedWidth = right - left + 1;
    const croppedHeight = bottom - top + 1;
    if (croppedWidth < 12 || croppedHeight < 24) throw new Error('没有识别到完整角色，请换一张清晰的正面全身图。');
    if (croppedWidth > croppedHeight * 2.7) throw new Error('请上传单个角色的站立正视图。');
    const cropped = canvas(croppedWidth, croppedHeight);
    cropped.getContext('2d').putImageData(pixels, -left, -top);
    return cropped;
  }

  function estimateFeet({ width, height, data }) {
    const opaque = (x, y) => data[(y * width + x) * 4 + 3] > 105;
    const minShoe = Math.max(3, height * 0.025);
    let pair;
    let broadest;
    let best = -Infinity;
    for (let y = Math.floor(height * 0.994); y >= Math.floor(height * 0.88); y -= Math.max(1, Math.floor(height / 170))) {
      const spans = [];
      for (let x = 0; x < width;) {
        const left = x;
        if (!opaque(x++, y)) continue;
        while (x < width && opaque(x, y)) x++;
        const size = x - left;
        if (size >= minShoe) spans.push({ x: (left + x) / 2, width: size, y });
      }
      if (!broadest && spans.length) broadest = spans.reduce((a, b) => a.width > b.width ? a : b);
      for (let i = 0; i < spans.length; i++) {
        for (const right of spans.slice(i + 1)) {
          const left = spans[i];
          const gap = (right.x - left.x) / height;
          const ratio = Math.min(left.width, right.width) / Math.max(left.width, right.width);
          if (gap < 0.046 || gap > 0.38 || ratio < 0.43 || Math.max(left.width, right.width) > height * 0.235) continue;
          const size = (left.width + right.width) / height;
          const balance = Math.abs((left.x + right.x) / (2 * width) - 0.5);
          const score = 4.8 * y / height + 1.45 * size + 0.13 * ratio - 1.15 * Math.abs(gap - 0.105) - 0.26 * balance;
          if (score > best) {
            pair = [left, right];
            best = score;
          }
        }
      }
    }
    if (!pair) {
      const center = clamp(broadest?.x ?? width / 2, width * 0.21, width * 0.79);
      const half = clamp((broadest?.width ?? height * 0.20) / 4, width * 0.07, width * 0.19);
      pair = [-1, 1].map(side => ({ x: center + side * half, width: half * 1.8, y: broadest?.y ?? height - 2 }));
    }
    return pair.map(foot => {
      const from = Math.max(0, Math.floor(foot.x - foot.width * 0.28));
      const to = Math.min(width, Math.ceil(foot.x + foot.width * 0.28));
      let y = height - 1;
      for (; y > foot.y; y--) {
        let solid = 0;
        for (let x = from; x < to; x++) solid += Number(opaque(x, y));
        if (solid >= (to - from) * 0.55) break;
      }
      return { x: foot.x / width, y: (y + 1) / height, width: foot.width / width };
    });
  }

  function estimateWaist({ width, height, data }, feet) {
    const center = (feet[0].x + feet[1].x) / 2;
    const between = Math.floor(center * width);
    const footLines = feet.map(foot => Math.floor(foot.x * width));
    const alpha = (x, y) => data[(y * width + x) * 4 + 3];
    const interval = Math.max(1, Math.round(height * 0.009));
    let consecutive = 0;
    for (let y = Math.round(height * 0.66); y < height * 0.91; y += interval) {
      const gap = alpha(between, y) < 105 && footLines.every(x => alpha(x, y) > 105);
      consecutive = gap ? consecutive + 1 : 0;
      if (consecutive === 3) {
        const opening = (y - 2 * interval) / height;
        const spread = (footLines[1] - footLines[0]) / height;
        const coverage = (1 - smooth(0.10, 0.15, spread)) * smooth(0.78, 0.84, opening);
        return { x: center, y: clamp(opening - 0.235 - 0.078 * coverage, 0.47, 0.66) };
      }
    }
    return { x: center, y: 0.56 };
  }

  function estimateHands({ width, height, data }, waist) {
    const center = waist.x * width;
    const candidates = [null, null];
    const skin = i => {
      const r = data[i], g = data[i + 1], b = data[i + 2];
      return data[i + 3] > 145 && r > 115 && r - g >= 7 && r - g < 79 && g - b >= -8 && g - b < 57 && b > r * 0.45;
    };

    // A small palette from the face is used only when compact hand-sized matches exist.
    const colors = new Map();
    for (let y = Math.floor(height * 0.285); y < height * 0.47; y++) {
      for (let x = Math.max(0, Math.ceil(center - height * 0.077)); x < Math.min(width, center + height * 0.077); x++) {
        const i = (y * width + x) * 4;
        if (!skin(i)) continue;
        const key = ((data[i] >> 4) << 8) | ((data[i + 1] >> 4) << 4) | (data[i + 2] >> 4);
        colors.set(key, (colors.get(key) ?? 0) + 1);
      }
    }
    const palette = [...colors].sort((a, b) => b[1] - a[1]).slice(0, 2).filter(([, count]) => count > height * height * 0.00045)
      .map(([key]) => [((key >> 8) * 16) + 8, (((key >> 4) & 15) * 16) + 8, ((key & 15) * 16) + 8]);
    if (palette.length) {
      const mask = new Uint8Array(width * height);
      const queue = new Int32Array(mask.length);
      for (let y = Math.floor(height * Math.max(0.395, waist.y - 0.17)); y < height * (waist.y + 0.22); y++) {
        for (let x = 0; x < width; x++) {
          const distance = Math.abs(x - center) / height;
          if (distance < 0.089 || distance > 0.255) continue;
          const i = (y * width + x) * 4;
          if (skin(i) && palette.some(([r, g, b]) => Math.abs(r - data[i]) + Math.abs(g - data[i + 1]) + Math.abs(b - data[i + 2]) < 56)) {
            mask[i / 4] = 1;
          }
        }
      }
      for (let start = 0; start < mask.length; start++) {
        if (!mask[start]) continue;
        let count = 1, sumX = 0, sumY = 0;
        let left = width, right = 0, top = height, bottom = 0;
        mask[start] = 0;
        queue[0] = start;
        for (let cursor = 0; cursor < count; cursor++) {
          const index = queue[cursor];
          const x = index % width, y = Math.floor(index / width);
          left = Math.min(left, x);
          right = Math.max(right, x);
          top = Math.min(top, y);
          bottom = Math.max(bottom, y);
          sumX += x;
          sumY += y;
          for (const neighbor of [x > 0 ? index - 1 : -1, x + 1 < width ? index + 1 : -1, index - width, index + width]) {
            if (mask[neighbor]) {
              mask[neighbor] = 0;
              queue[count++] = neighbor;
            }
          }
        }
        const w = right - left + 1, h = bottom - top + 1;
        const density = count / (w * h);
        if (density < 0.48 || count < height * height * 0.0004 || Math.max(w, h) > height * 0.084) continue;
        const x = sumX / count / width, y = sumY / count / height;
        const side = x < waist.x ? 0 : 1;
        const score = count * density ** 2 / (1 + 4 * Math.abs(y - waist.y - 0.13));
        if (score > (candidates[side]?.score ?? 0)) candidates[side] = { x, y, score };
      }
    }

    const swinging = candidates.map((hand, side) => {
      const other = candidates[1 - side];
      return !(hand && other && hand.y < waist.y - 0.045 && other.y - hand.y > 0.13 && other.y > waist.y - 0.01);
    });
    const hands = candidates.map((hand, side) => {
      if (hand && (swinging.includes(false) || hand.y > waist.y + 0.034)) return { x: hand.x, y: hand.y };
      const reach = Math.min(width * 0.34, height * 0.17) / width;
      return { x: clamp(waist.x + (side === 0 ? -reach : reach), 0.03, 0.97), y: Math.min(0.81, waist.y + 0.11) };
    });
    return { hands, swinging };
  }

  function estimateLandmarks(source) {
    const { width, height } = source;
    const pixels = source.getContext('2d').getImageData(0, 0, width, height);
    const feet = estimateFeet(pixels);
    const waist = estimateWaist(pixels, feet);
    return { waist, feet, ...estimateHands(pixels, waist) };
  }

  function sampleOutsole({ width, height, data }, foot) {
    const left = Math.max(0, Math.floor(foot.x - foot.half * 0.63));
    const right = Math.min(width - 1, Math.ceil(foot.x + foot.half * 0.63));
    const bottom = Math.min(height, Math.ceil(foot.y + 1));
    const top = Math.max(0, Math.floor(foot.y - Math.max(5, foot.half * 0.32)));
    const samples = [];
    for (let y = top; y < bottom; y++) {
      for (let x = left; x <= right; x++) {
        const i = (y * width + x) * 4;
        if (data[i + 3] < 180) continue;
        const rgb = [data[i], data[i + 1], data[i + 2]];
        samples.push({ rgb, light: 0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2] });
      }
    }
    samples.sort((a, b) => a.light - b.light);
    const color = samples[Math.floor(samples.length * 0.48)]?.rgb ?? [49, 41, 37];
    return color.map(channel => channel * 0.84 + 4);
  }

  function bindVertex(x, y, rig, seam) {
    const { waist, feet, hands, swinging, artHeight } = rig;
    const mid = (feet[0].x + feet[1].x) / 2;
    const split = smooth(waist.y + artHeight * 0.12, waist.y + artHeight * 0.31, y);
    const blend = 1.05 + (1 - split) * 7;
    const right = smooth(seam - blend, seam + blend, x);
    const horizontal = 1 - split * (1 - smooth(1.5, 10, Math.abs(x - seam)));
    const legs = feet.map((foot, i) => {
      const share = i === 0 ? 1 - right : right;
      const distance = x - foot.x;
      const t = clamp((y - waist.y) / foot.leg, 0, 1);
      const radius = foot.half + 0.035 * artHeight * (1 - t);
      const limbX = foot.x + (mid - foot.x) * (1 - t) * 0.30;
      const close = 1 - smooth(radius, radius * 1.95, Math.abs(x - limbX));
      const limb = (0.07 + close * 0.93) * share;
      const weight = smooth(0, 0.98, t) * limb;
      const shoe = clamp(foot.leg * 0.19, 14, 36);
      const local = (1 - smooth(foot.half * 1.04, foot.half * 1.70, Math.abs(distance))) * share;
      const boot = smooth(foot.y - shoe * 1.55, foot.y - shoe * 0.48, y) * local;
      const front = smooth(foot.y - shoe * 1.75, foot.y - shoe * 0.54, y);
      const roll = smooth(foot.y - shoe * 0.57, foot.y + 3, y);
      return {
        weight,
        recede: weight * foot.travel,
        knee: horizontal * Math.sin(Math.PI * t) ** 2 * limb * Math.min(7, foot.leg * 0.039),
        width: horizontal * distance * boot * (0.13 - 0.30 * roll),
        pitch: (front - roll) * shoe * local * 0.34,
        outsole: local * smooth(foot.y - shoe * 0.57, foot.y - shoe * 0.35, y),
        outsoleShade: 0.28 * roll + 0.15 * smooth(foot.half * 0.39, foot.half * 1.10, Math.abs(distance)),
      };
    });
    const arms = hands.map((hand, i) => {
      if (!swinging[i]) return 0;
      const reach = Math.max(10, Math.min(Math.abs(hand.x - waist.x) * 0.47, artHeight * 0.072));
      const near = Math.exp(-0.5 * (((x - hand.x) / reach) ** 2 + ((y - hand.y) / (artHeight * 0.072)) ** 2));
      const forearm = smooth(hand.y - artHeight * 0.14, hand.y - artHeight * 0.055, y);
      const offTorso = smooth(artHeight * 0.055, artHeight * 0.128, Math.abs(x - waist.x));
      return near * forearm * offTorso;
    });
    const seamShift = (mid - seam) * split * (1 - smooth(1.05, artHeight * 0.062, Math.abs(x - seam)));
    return { x, y, legs, arms, seamShift, horizontal, body: 1 - legs[0].weight - legs[1].weight };
  }

  function poseVertex(binding, pose, artHeight, exposed) {
    const { x, y, body, legs, arms, seamShift, horizontal } = binding;
    let dx = seamShift + pose.sway * 2.9 * body * horizontal;
    let dy = pose.bob * body;
    for (let i = 0; i < 2; i++) {
      const side = i === 0 ? -1 : 1;
      const toe = pose.toe[i];
      const raised = Math.max(0, toe);
      const { recede, knee, width, pitch } = legs[i];
      dx += toe * width + side * (knee * (pose.lift[i] + raised * 0.36) - arms[i] * pose.arms[i] * artHeight * 0.034);
      dy -= recede * pose.lift[i] + pitch * raised + arms[i] * pose.arms[i] * artHeight * 0.057;
    }
    const leftSole = legs[0].outsole * exposed[0];
    const rightSole = legs[1].outsole * exposed[1];
    return {
      x: x + dx, y: y + dy, u: x, v: y,
      leftSole, rightSole,
      outsoleShade: leftSole * legs[0].outsoleShade + rightSole * legs[1].outsoleShade,
    };
  }

  // Inverse-map each triangle into the standing art. Pixel sampling avoids gaps at mesh edges.
  function paintTriangle(source, target, a, b, c, outsoles) {
    const { width, height, data } = source;
    const abX = b.x - a.x;
    const abY = b.y - a.y;
    const acX = c.x - a.x;
    const acY = c.y - a.y;
    const determinant = abX * acY - abY * acX;
    if (determinant <= 0.001) return;
    const left = Math.max(0, Math.floor(Math.min(a.x, b.x, c.x)));
    const right = Math.min(width - 1, Math.ceil(Math.max(a.x, b.x, c.x)));
    const top = Math.max(0, Math.floor(Math.min(a.y, b.y, c.y)));
    const bottom = Math.min(height - 1, Math.ceil(Math.max(a.y, b.y, c.y)));
    const hasOutsole = a.leftSole + b.leftSole + c.leftSole + a.rightSole + b.rightSole + c.rightSole > 0;
    for (let y = top; y <= bottom; y++) {
      for (let x = left; x <= right; x++) {
        const dx = x + 0.5 - a.x;
        const dy = y + 0.5 - a.y;
        const w1 = (dx * acY - dy * acX) / determinant;
        const w2 = (dy * abX - dx * abY) / determinant;
        const w0 = 1 - w1 - w2;
        if (Math.min(w0, w1, w2) < -0.00001) continue;
        const u = clamp(a.u * w0 + b.u * w1 + c.u * w2 - 0.5, 0, width - 1.001);
        const v = clamp(a.v * w0 + b.v * w1 + c.v * w2 - 0.5, 0, height - 1.001);
        const col = Math.floor(u);
        const row = Math.floor(v);
        const fx = u - col;
        const fy = v - row;
        const p = (row * width + col) * 4;
        const q = p + width * 4;
        const ap = (1 - fx) * (1 - fy) * data[p + 3];
        const bp = fx * (1 - fy) * data[p + 7];
        const cp = (1 - fx) * fy * data[q + 3];
        const dp = fx * fy * data[q + 7];
        const alpha = ap + bp + cp + dp;
        if (alpha < 0.5) continue;
        const leftSole = hasOutsole ? clamp(a.leftSole * w0 + b.leftSole * w1 + c.leftSole * w2, 0, 1) : 0;
        const rightSole = hasOutsole ? clamp(a.rightSole * w0 + b.rightSole * w1 + c.rightSole * w2, 0, 1 - leftSole) : 0;
        const lighting = hasOutsole ? 1 - (a.outsoleShade * w0 + b.outsoleShade * w1 + c.outsoleShade * w2) : 1;
        const visibleTexture = (1 - leftSole - rightSole) / alpha;
        const destination = (y * width + x) * 4;
        for (let channel = 0; channel < 3; channel++) {
          target[destination + channel] = visibleTexture * (
            data[p + channel] * ap + data[p + 4 + channel] * bp + data[q + channel] * cp + data[q + 4 + channel] * dp
          ) + lighting * (leftSole * outsoles[0][channel] + rightSole * outsoles[1][channel]);
        }
        target[destination + 3] = alpha;
      }
    }
  }

  function makeMesh(source, rig) {
    const step = 8;
    const mid = (rig.feet[0].x + rig.feet[1].x) / 2;
    const search = Math.min(12, (rig.feet[1].x - rig.feet[0].x) * 0.205);
    const leftColumns = Math.ceil(mid / step);
    const rightColumns = Math.ceil((source.width - mid) / step);
    const columns = leftColumns + 1 + rightColumns;
    const rows = Math.ceil(source.height / step);
    const stride = columns + 1;
    const vertices = [];
    let previous = mid;
    for (let row = 0; row <= rows; row++) {
      const y = Math.min(row * step, source.height);
      let seam = mid;
      if (y >= rig.waist.y + rig.artHeight * 0.18 && y < source.height) {
        // Put the narrowest part of the mesh in the gap between the shoes when their silhouettes nearly touch.
        let best = Infinity;
        for (let x = Math.ceil(mid - search); x <= mid + search; x++) {
          const alpha = source.data[(y * source.width + x) * 4 + 3] / 255;
          const score = alpha + Math.abs(x + 0.5 - mid) * 0.042 + Math.abs(x + 0.5 - previous) * 0.045;
          if (score < best) {
            seam = x + 0.5;
            best = score;
          }
        }
      }
      previous = seam;
      for (let col = 0; col <= columns; col++) {
        const x = col <= leftColumns
          ? col / leftColumns * (seam - 1.05)
          : seam + 1.05 + (col - leftColumns - 1) / rightColumns * (source.width - seam - 1.05);
        vertices.push(bindVertex(x, y, rig, seam));
      }
    }
    const quads = [];
    function hasArt(i) {
      const left = Math.min(vertices[i].x, vertices[i + stride].x);
      const right = Math.min(source.width, Math.ceil(Math.max(vertices[i + 1].x, vertices[i + stride + 1].x)) + 1);
      const bottom = Math.min(source.height, vertices[i + stride].y + 1);
      for (let y = Math.max(0, vertices[i].y - 1); y < bottom; y++) {
        for (let x = Math.max(0, Math.floor(left) - 1); x < right; x++) {
          if (source.data[(y * source.width + x) * 4 + 3]) return true;
        }
      }
      return false;
    }
    for (let row = 0; row < rows; row++) {
      for (let col = 0; col < columns; col++) {
        const i = row * stride + col;
        if (hasArt(i)) quads.push(i);
      }
    }
    return { stride, vertices, quads };
  }

  function warp(source, target, mesh, pose, artHeight, outsoles) {
    const { stride, quads, vertices } = mesh;
    // A turned sole has its own surface color. Reusing stretched shoe trim creates a second-looking rim.
    const exposed = pose.toe.map(toe => smooth(0.23, 0.90, toe));
    const grid = vertices.map(binding => poseVertex(binding, pose, artHeight, exposed));
    for (const i of quads) {
      const a = grid[i], b = grid[i + 1], c = grid[i + stride], d = grid[i + stride + 1];
      paintTriangle(source, target, a, b, c, outsoles);
      paintTriangle(source, target, b, d, c, outsoles);
    }
  }

  function fromSheet(sheet, { cycle = CYCLE, cycleDistance = CYCLE_DISTANCE } = {}) {
    const imageHeight = sheet.naturalHeight || sheet.height;
    const smoothSheet = imageHeight === FRAME_HEIGHT * SMOOTH_COLUMNS;
    const columns = smoothSheet ? SMOOTH_COLUMNS : FRAMES.length;
    const width = (sheet.naturalWidth || sheet.width) / columns;
    if (!Number.isInteger(width) || width < 2 || (!smoothSheet && imageHeight !== FRAME_HEIGHT)) {
      throw new Error('走路图集需为 7 格横排或 5 × 5 网格，每格高 512 像素。');
    }
    const origin = [width / 2, BASELINE];
    const offset = origin.map(value => -value);
    const steps = smoothSheet ? INBETWEENS : 1;
    const cell = (slot, index) => ({
      ...FRAMES[index],
      index,
      rect: [(slot % columns) * width, Math.floor(slot / columns) * FRAME_HEIGHT, width, FRAME_HEIGHT],
      offset,
    });
    const idle = cell(0, 0);
    const sequence = Array.from({ length: GAIT.length * steps }, (_, i) => cell(i + 1, Math.floor(i / steps) + 1));
    const frames = [idle, ...sequence.filter((_, index) => index % steps === 0)];
    const asset = {
      cycle,
      sprites: { idle: { rect: idle.rect, offset: [0, 0] } },
      views: {
        front: {
          idle: 'idle', origin, height: CHARACTER_HEIGHT, arms: [], legs: [],
          sequence: { height: CHARACTER_HEIGHT, cycleDistance, frames: sequence },
        },
      },
    };
    const animator = new global.WalkAnimator(asset, sheet, { front: sheet });
    return { animator, sheet, width, height: FRAME_HEIGHT, origin, frames };
  }

  function fromImage(source, { landmarks = estimateLandmarks(source), swinging = landmarks.swinging ?? [true, true] } = {}) {
    const { waist, feet, hands } = landmarks;
    const ground = clamp(Math.max(feet[0].y, feet[1].y), 0.76, 1);
    const aspect = source.width / source.height;
    const artHeight = Math.floor(Math.min(CHARACTER_HEIGHT, 640 / aspect, (FRAME_HEIGHT - BASELINE - 9) / (1 - ground)));
    const artWidth = Math.round(artHeight * aspect);
    const width = 2 * Math.ceil(Math.max(waist.x, 1 - waist.x) * artWidth + 28);
    const x = width / 2 - waist.x * artWidth;
    const y = BASELINE - ground * artHeight;
    const project = point => ({ x: x + point.x * artWidth, y: y + point.y * artHeight });
    const hip = project(waist);
    const footSpread = (feet[1].x - feet[0].x) * artWidth;
    const rigFeet = feet.map(foot => {
      const point = project(foot);
      const leg = Math.max(24, point.y - hip.y);
      const half = clamp((foot.width ?? 0.09 * artHeight / artWidth) * artWidth / 2, 3, Math.max(5, footSpread * 0.64));
      return { ...point, leg, half, travel: clamp(leg * 0.228, 9, 46) };
    });
    const rig = { waist: hip, feet: rigFeet, hands: hands.map(project), swinging, artHeight };
    const base = canvas(width, FRAME_HEIGHT);
    const baseContext = base.getContext('2d', { willReadFrequently: true });
    baseContext.imageSmoothingQuality = 'high';
    baseContext.drawImage(source, x, y, artWidth, artHeight);
    const pixels = baseContext.getImageData(0, 0, width, FRAME_HEIGHT);
    const outsoles = rigFeet.map(foot => sampleOutsole(pixels, foot));
    const smoothSheet = canvas(width * SMOOTH_COLUMNS, FRAME_HEIGHT * SMOOTH_COLUMNS);
    const smoothContext = smoothSheet.getContext('2d');
    const mesh = makeMesh(pixels, rig);
    smoothContext.putImageData(pixels, 0, 0);
    const posed = smoothContext.createImageData(width, FRAME_HEIGHT);
    for (let frame = 0; frame < GAIT.length * INBETWEENS; frame++) {
      const slot = frame + 1;
      posed.data.fill(0);
      warp(pixels, posed.data, mesh, gaitAt(frame), artHeight, outsoles);
      smoothContext.putImageData(posed, (slot % SMOOTH_COLUMNS) * width, Math.floor(slot / SMOOTH_COLUMNS) * FRAME_HEIGHT);
    }
    const cycleDistance = Math.round((rigFeet[0].travel + rigFeet[1].travel) * 0.96);
    const walk = fromSheet(smoothSheet, { cycleDistance });
    const sheet = canvas(width * FRAMES.length, FRAME_HEIGHT);
    const ctx = sheet.getContext('2d');
    const frames = walk.frames.map(frame => {
      const { rect, index } = frame;
      ctx.drawImage(smoothSheet, ...rect, index * width, 0, width, FRAME_HEIGHT);
      return { ...frame, rect: [index * width, 0, width, FRAME_HEIGHT] };
    });
    return { ...walk, sheet, frames, smoothSheet };
  }

  global.FrontWalk = { loadImage, prepareImage, estimateLandmarks, fromImage, fromSheet };
})(globalThis);
