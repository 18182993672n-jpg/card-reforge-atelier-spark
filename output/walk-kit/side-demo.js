(function () {
  'use strict';

  const byId = id => document.getElementById(id);
  const stage = byId('side-stage');
  const ctx = stage.getContext('2d');
  const editor = byId('rig-view');
  const edit = editor.getContext('2d');
  const markers = [...document.querySelectorAll('[data-point]')];
  const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)');
  const state = { time: 0, travel: 0, playing: false, selected: 0, moving: true, speed: 1, direction: 'left' };
  const samples = {
    scarf: {
      name: '红围巾冒险家',
      joints: {
        hip: { x: 0.506, y: 0.741 }, knee: { x: 0.490, y: 0.841 }, ankle: { x: 0.531, y: 0.934 },
        toe: { x: 0.244, y: 0.998 }, heel: { x: 0.597, y: 0.998 },
        shoulder: { x: 0.498, y: 0.521 }, elbow: { x: 0.474, y: 0.595 }, palm: { x: 0.430, y: 0.678 },
      },
      farShoulder: { x: 0.364, y: 0.523 },
      armOutline: [
        [0.444, 0.504], [0.511, 0.492], [0.565, 0.502], [0.589, 0.531], [0.575, 0.565],
        [0.562, 0.590], [0.531, 0.613], [0.507, 0.633], [0.506, 0.670], [0.481, 0.700],
        [0.440, 0.718], [0.397, 0.712], [0.365, 0.690], [0.362, 0.662], [0.383, 0.631],
        [0.400, 0.606], [0.407, 0.573], [0.424, 0.539],
      ],
    },
    knight: { name: '白帽骑士', joints: { elbow: { x: 0.602, y: 0.612 }, palm: { x: 0.562, y: 0.679 } } },
  };
  const chosenSample = () => samples[byId('sample-character').value];
  let reference, draft, walk, rigRect, drag, request, previous, activeFrame, buttons = [];
  let revision = 0;

  function setStatus(message = '', error = false) {
    byId('status').textContent = message;
    byId('status').classList.toggle('error', error);
  }

  function background() {
    const surface = document.createElement('canvas');
    surface.width = stage.width;
    surface.height = stage.height;
    const paint = surface.getContext('2d');
    const light = paint.createRadialGradient(380, 150, 12, 380, 230, 456);
    light.addColorStop(0, '#435363');
    light.addColorStop(1, '#212837');
    paint.fillStyle = light;
    paint.fillRect(0, 0, surface.width, surface.height);
    paint.fillStyle = '#f8d4a019';
    for (let y = 22; y < 270; y += 23) {
      for (let x = 17; x < surface.width; x += 24) paint.fillRect(x, y, 1, 1);
    }
    const track = paint.createLinearGradient(0, 285, 0, 396);
    track.addColorStop(0, '#151b2500');
    track.addColorStop(1, '#151b25af');
    paint.fillStyle = track;
    paint.fillRect(0, 285, surface.width, 111);
    paint.strokeStyle = '#d9b58564';
    paint.beginPath();
    paint.moveTo(0, 330.5);
    paint.lineTo(surface.width, 330.5);
    for (let x = 0; x < surface.width; x += 34) {
      paint.moveTo(x + 0.5, 334);
      paint.lineTo(x + 0.5, x % 136 === 0 ? 343 : 338);
    }
    paint.stroke();
    paint.strokeStyle = '#b8c7de1f';
    for (const y of [310, 358, 384]) {
      paint.beginPath();
      paint.moveTo(0, y + 0.5);
      paint.lineTo(surface.width, y + 0.5);
      paint.stroke();
    }
    return surface;
  }

  const floor = background();

  function drawFrame(context, actor, index, x, y, scale, direction = 'left') {
    const { rect, offset } = actor.frames[index];
    context.save();
    context.translate(x, y);
    context.scale(direction === 'right' ? -scale : scale, scale);
    context.drawImage(actor.sheet, ...rect, ...offset, rect[2], rect[3]);
    context.restore();
  }

  const stageScale = actor => Math.min(0.76, 590 / actor.width);

  function draw() {
    ctx.drawImage(floor, 0, 0);
    if (!walk) return;
    const { selected, direction, time } = state;
    const options = { view: 'side', time, direction };
    const current = selected ?? walk.animator.sample(time, options).frame.index;
    if (current !== activeFrame) {
      byId('frame-tag').textContent = walk === reference ? `F0${current + 1} / 07` : walk.frames[current].name;
      buttons.forEach((button, i) => button.setAttribute('aria-pressed', String(i === current)));
      activeFrame = current;
    }
    const scale = stageScale(walk);
    let x = stage.width / 2;
    const y = 330;
    if (state.moving && walk.rigAnimator) {
      const margin = walk.width * scale * 0.55;
      const span = stage.width + 2 * margin;
      const position = state.travel + stage.width / 2 + margin;
      x = ((position % span) + span) % span - margin;
    }
    ctx.save();
    ctx.translate(x, y + 2);
    ctx.scale(1, 0.16);
    const radius = Math.min(walk.width * scale * 0.22, 108);
    const shadow = ctx.createRadialGradient(0, 0, 0, 0, 0, radius);
    shadow.addColorStop(0, '#10151c7a');
    shadow.addColorStop(1, '#10151c00');
    ctx.fillStyle = shadow;
    ctx.fillRect(-radius, -radius, 2 * radius, 2 * radius);
    ctx.restore();
    if (selected === null) walk.rigAnimator.draw(ctx, { ...options, x, y, scale });
    else drawFrame(ctx, walk, selected, x, y, scale, direction);
  }

  function tick(now) {
    request = undefined;
    if (!state.playing) return;
    if (previous !== undefined) {
      const dt = Math.min((now - previous) / 1000, 0.05) * state.speed;
      state.time += dt;
      if (state.moving) {
        state.travel += walk.rigAnimator.displacement(dt, { scale: stageScale(walk), view: 'side', direction: state.direction }).x;
      }
    }
    previous = now;
    draw();
    request = requestAnimationFrame(tick);
  }

  function play(value) {
    if (request !== undefined) cancelAnimationFrame(request);
    request = undefined;
    previous = undefined;
    const running = Boolean(value && walk?.rigAnimator);
    state.playing = running;
    if (running) state.selected = null;
    byId('play-label').textContent = running ? '暂停' : '播放';
    byId('play-icon').textContent = running ? 'Ⅱ' : '▶';
    draw();
    if (running) request = requestAnimationFrame(tick);
  }

  function selectFrame(index, center = false) {
    state.selected = index;
    if (center) state.travel = 0;
    const { sequence } = walk.animator.getView('side');
    const i = Math.max(0, sequence.frames.findIndex(frame => frame.index === index));
    state.time = i / sequence.frames.length * walk.animator.cycle;
    play(false);
  }

  function thumb(surface, actor, index) {
    const scale = Math.min((surface.height - 11) / 376, (surface.width - 6) / Math.max(50, actor.width - 78));
    const context = surface.getContext('2d');
    context.clearRect(0, 0, surface.width, surface.height);
    drawFrame(context, actor, index, surface.width / 2, surface.height - 5, scale);
  }

  function filmstrip() {
    const original = walk === reference;
    buttons = walk.frames.map(({ index, name }) => {
      const button = document.createElement('button');
      button.type = 'button';
      button.className = original ? 'frame' : 'frame cycle-frame';
      button.setAttribute('aria-label', original ? `第 ${index + 1} 帧 ${name}` : name);
      const preview = document.createElement('canvas');
      preview.width = 184;
      preview.height = 158;
      preview.setAttribute('aria-hidden', 'true');
      thumb(preview, walk, index);
      const number = document.createElement('span');
      number.className = 'frame-num';
      number.textContent = `F0${index + 1}`;
      const title = document.createElement('span');
      title.className = 'frame-name';
      title.textContent = name;
      button.append(preview);
      if (original) button.append(number);
      button.append(title);
      button.addEventListener('click', () => selectFrame(index, true));
      return button;
    });
    byId('frames').replaceChildren(...buttons);
    activeFrame = null;
  }

  function showRig() {
    const { source, landmarks } = draft;
    const scale = Math.min((editor.width - 24) / source.width, (editor.height - 24) / source.height);
    const width = scale * source.width, height = scale * source.height;
    const x = (editor.width - width) / 2, y = (editor.height - height) / 2;
    rigRect = { width, height };
    edit.clearRect(0, 0, editor.width, editor.height);
    edit.drawImage(source, x, y, width, height);
    for (const chain of [['hip', 'knee', 'ankle', 'toe', 'heel'], ['shoulder', 'elbow', 'palm']]) {
      edit.strokeStyle = chain[0] === 'hip' ? '#ffd18bab' : '#e3a6e799';
      edit.beginPath();
      chain.forEach((key, i) => {
        const point = landmarks[key];
        const px = x + point.x * width, py = y + point.y * height;
        if (i === 0) edit.moveTo(px, py);
        else edit.lineTo(px, py);
      });
      edit.stroke();
    }
    for (const marker of markers) {
      const point = landmarks[marker.dataset.point];
      marker.style.left = `${(x + point.x * width) / editor.width * 100}%`;
      marker.style.top = `${(y + point.y * height) / editor.height * 100}%`;
    }
  }

  function activate(actor, restart) {
    walk = actor;
    const original = actor === reference;
    const sample = Object.values(samples).find(item => item.actor === actor);
    const uploaded = !original && !sample;
    byId('reference-panel').hidden = uploaded;
    byId('portrait-panel').hidden = !uploaded;
    byId('stage-source').textContent = original ? '原始分镜' : sample ? '连续走路' : '单图生成';
    byId('knight').setAttribute('aria-pressed', String(Boolean(sample)));
    byId('reference').setAttribute('aria-pressed', String(original));
    byId('generate').setAttribute('aria-pressed', String(uploaded));
    byId('export-smooth').hidden = original;
    byId('export-label').textContent = original ? '原分镜帧图' : '关键姿势图';
    byId('knight-description').textContent = original ? '原始侧面 · 7 帧' : '实时侧面步态';
    byId('built-in-name').textContent = original ? samples.knight.name : sample?.name ?? '';
    byId('sample-character').closest('label').hidden = !sample;
    if (!uploaded) thumb(byId('thumbnail'), actor, 0);
    byId('reference-hint').textContent = original ? '点击下方姿势查看骑士的原图。' : '切换「原地」可在同一位置观察步态。';
    byId('frames-title').textContent = original ? '原分镜逐帧查看' : '步态姿势';
    const { cycleDistance } = actor.animator.getView('side').sequence;
    byId('frames-hint').textContent = original ? '点选姿势可暂停查看' : `点选姿势可暂停查看 · 每轮位移 ${cycleDistance.toFixed(2)} px`;
    for (const id of ['play', 'travel', 'stationary', 'speed']) byId(id).disabled = original;
    if (uploaded) {
      byId('portrait-name').textContent = draft.name;
      showRig();
    }
    for (const id of ['stop', 'export']) byId(id).disabled = false;
    if (restart) {
      state.time = 0;
      state.travel = 0;
      state.selected = original || reduceMotion.matches ? 0 : null;
    }
    filmstrip();
    play(restart ? !reduceMotion.matches : state.playing);
  }

  function prepare(raw, name, facing) {
    const source = SideWalk.orient(raw, facing);
    return { raw, source, name, facing, landmarks: SideWalk.estimateLandmarks(source) };
  }

  async function generate(candidate, restart, token = ++revision) {
    setStatus('正在生成侧面步态…');
    await new Promise(resolve => setTimeout(resolve, 24));
    if (token !== revision) return;
    try {
      candidate.actor = SideWalk.fromImage(candidate.source, {
        landmarks: candidate.landmarks, swingArm: byId('arm').checked,
        legWidth: Number(byId('leg-width').value), stride: Number(byId('stride').value),
      });
      draft = candidate;
      activate(candidate.actor, restart);
      setStatus();
    } catch (error) {
      setStatus(error.message, true);
    }
  }

  byId('reference').addEventListener('click', () => {
    revision++;
    setStatus();
    if (reference && walk !== reference) activate(reference, true);
  });
  function sampleActor(selected) {
    selected.actor ??= SideWalk.fromImage(selected.source, {
      landmarks: { ...SideWalk.estimateLandmarks(selected.source), ...selected.joints },
      armOutline: selected.armOutline, farShoulder: selected.farShoulder,
    });
    return selected.actor;
  }
  function showSample() {
    revision++;
    setStatus();
    const actor = sampleActor(chosenSample());
    if (walk !== actor) activate(actor, true);
  }
  byId('knight').addEventListener('click', showSample);
  byId('sample-character').addEventListener('change', showSample);
  byId('generate').addEventListener('click', () => {
    if (walk === draft?.actor) return;
    if (draft?.actor) {
      revision++;
      byId('facing').value = draft.facing;
      setStatus();
      activate(draft.actor, true);
      return;
    }
    byId('facing').value = 'left';
    const selected = chosenSample();
    generate(prepare(selected.source, `${selected.name} · 站立图试用`, 'left'), true);
  });

  const input = byId('image-file');
  byId('choose').addEventListener('click', () => input.click());
  input.addEventListener('change', async () => {
    const file = input.files[0];
    input.value = '';
    if (!file) return;
    const token = ++revision;
    if (file.size > 25 * 1024 * 1024) {
      setStatus('请选择小于 25 MB 的侧面角色图片。', true);
      return;
    }
    const url = URL.createObjectURL(file);
    setStatus('正在读取侧视图…');
    try {
      const image = await FrontWalk.loadImage(url);
      if (token !== revision) return;
      const raw = FrontWalk.prepareImage(image);
      const name = file.name.replace(/\.[^.]+$/, '');
      await generate(prepare(raw, name, byId('facing').value), true, token);
    } catch (error) {
      if (token === revision) setStatus(error.message, true);
    } finally {
      URL.revokeObjectURL(url);
    }
  });
  byId('facing').addEventListener('change', event => {
    if (draft && walk === draft.actor) generate(prepare(draft.raw, draft.name, event.target.value), true);
  });

  function movePoint(key, x, y) {
    const { landmarks } = draft;
    const point = landmarks[key];
    const limit = (n, min, max) => Math.max(min, Math.min(max, n));
    x = limit(x, 0.015, 0.985);
    const bounds = {
      hip: [0.47, landmarks.knee.y - 0.06], knee: [landmarks.hip.y + 0.06, landmarks.ankle.y - 0.04],
      ankle: [landmarks.knee.y + 0.04, landmarks.toe.y - 0.018],
      shoulder: [0.30, 0.78], elbow: [0.34, 0.86], palm: [0.34, 0.91],
    };
    if (key === 'toe' || key === 'heel') {
      point.x = key === 'toe' ? Math.min(x, landmarks.heel.x - 0.035) : Math.max(x, landmarks.toe.x + 0.035);
      landmarks.toe.y = landmarks.heel.y = limit(y, landmarks.ankle.y + 0.018, 1);
    } else {
      const [min, max] = bounds[key];
      y = limit(y, min, max);
      if (['shoulder', 'elbow', 'palm'].includes(key)) {
        const neighbors = key === 'elbow' ? [landmarks.shoulder, landmarks.palm] : [landmarks.elbow];
        if (neighbors.some(other => Math.hypot(x - other.x, y - other.y) < 0.035)) return;
      }
      point.x = x;
      point.y = y;
    }
    showRig();
  }

  for (const marker of markers) {
    const key = marker.dataset.point;
    marker.addEventListener('pointerdown', event => {
      if (event.button !== 0 || drag) return;
      const { x, y } = draft.landmarks[key];
      const box = editor.getBoundingClientRect();
      drag = { id: event.pointerId, x, y, clientX: event.clientX, clientY: event.clientY, box };
      marker.setPointerCapture(event.pointerId);
    });
    marker.addEventListener('pointermove', event => {
      if (drag?.id !== event.pointerId) return;
      const x = drag.x + (event.clientX - drag.clientX) * editor.width / (drag.box.width * rigRect.width);
      const y = drag.y + (event.clientY - drag.clientY) * editor.height / (drag.box.height * rigRect.height);
      movePoint(key, x, y);
      drag.moved = true;
    });
    marker.addEventListener('lostpointercapture', event => {
      if (drag?.id !== event.pointerId) return;
      if (drag.moved) generate(draft, false);
      drag = null;
    });
    marker.addEventListener('keydown', event => {
      const delta = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[event.key];
      if (!delta) return;
      event.preventDefault();
      const point = draft.landmarks[key];
      movePoint(key, point.x + delta[0] * 0.008, point.y + delta[1] * 0.008);
      generate(draft, false);
    });
  }

  byId('reset-rig').addEventListener('click', () => {
    draft.landmarks = SideWalk.estimateLandmarks(draft.source);
    showRig();
    generate(draft, false);
  });
  for (const id of ['arm', 'stride', 'leg-width']) byId(id).addEventListener('change', () => generate(draft, false));
  byId('play').addEventListener('click', () => play(!state.playing));
  byId('stop').addEventListener('click', () => selectFrame(0));
  byId('speed').addEventListener('change', event => { state.speed = Number(event.target.value); });
  byId('direction').addEventListener('change', event => { state.direction = event.target.value; draw(); });
  for (const id of ['stationary', 'travel']) {
    byId(id).addEventListener('click', () => {
      state.moving = id === 'travel';
      if (!state.moving) state.travel = 0;
      byId('travel').setAttribute('aria-pressed', String(state.moving));
      byId('stationary').setAttribute('aria-pressed', String(!state.moving));
      draw();
    });
  }
  document.addEventListener('keydown', event => {
    if (event.code !== 'Space' || event.repeat || !walk?.rigAnimator || event.target.closest('button, input, select, a, summary')) return;
    event.preventDefault();
    play(!state.playing);
  });

  function download(smooth) {
    const data = smooth ? walk.smoothSheet : walk.sheet;
    const sample = Object.values(samples).find(item => item.actor === walk);
    const name = walk === reference ? samples.knight.name : sample?.name ?? draft.name;
    const format = smooth ? '平滑25格' : walk === reference ? '原分镜' : '关键姿势7格';
    const image = data instanceof HTMLCanvasElement ? data : document.createElement('canvas');
    if (image !== data) {
      image.width = data.naturalWidth;
      image.height = data.naturalHeight;
      image.getContext('2d').drawImage(data, 0, 0);
    }
    image.toBlob(blob => {
      if (!blob) {
        setStatus('导出失败，请换用尺寸较小的图片。', true);
        return;
      }
      const link = document.createElement('a');
      const url = URL.createObjectURL(blob);
      link.href = url;
      link.download = `${name.replace(/[\\/:*?"<>|]/g, '-')}-侧面走路-${format}.png`;
      link.click();
      setTimeout(() => URL.revokeObjectURL(url), 1500);
    }, 'image/png');
  }
  byId('export').addEventListener('click', () => download(false));
  byId('export-smooth').addEventListener('click', () => download(true));

  draw();
  Promise.all([FrontWalk.loadImage(globalThis.knightSideStoryboard), FrontWalk.loadImage(globalThis.scarfSideIdle)]).then(([image, scarfImage]) => {
    reference = SideWalk.fromSheet(image);
    const rest = document.createElement('canvas');
    rest.width = reference.width;
    rest.height = reference.height;
    rest.getContext('2d').drawImage(image, ...reference.frames[0].rect, 0, 0, rest.width, rest.height);
    samples.knight.source = FrontWalk.prepareImage(rest, { removeBackground: false });
    samples.scarf.source = FrontWalk.prepareImage(scarfImage, { removeBackground: false });
    byId('knight').disabled = false;
    byId('reference').disabled = false;
    byId('generate').disabled = false;
    byId('sample-character').disabled = false;
    if (!walk) activate(sampleActor(chosenSample()), true);
    if (!revision) setStatus();
  }).catch(error => setStatus(error.message, true));
})();
