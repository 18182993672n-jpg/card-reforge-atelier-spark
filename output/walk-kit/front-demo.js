(function () {
  'use strict';

  const element = id => document.getElementById(id);
  const stage = element('stage');
  const context = stage.getContext('2d');
  const frameTag = element('frame-tag');
  const rigView = element('rig-view');
  const rigContext = rigView.getContext('2d');
  const markers = [...document.querySelectorAll('.marker')];
  const swing = [element('swing-left'), element('swing-right')];
  const frames = [];
  const stageWidth = stage.width;
  const stageHeight = stage.height;
  const motionPreference = matchMedia('(prefers-reduced-motion: reduce)');
  const state = {
    mode: 'reference', time: 0, selected: null, playing: !motionPreference.matches,
    advancing: false, speed: 1, reference: null, portrait: null, walk: null,
  };

  let lastTime;
  let request;
  let generation = 0;
  let displayedFrame = -1;
  let rigRect;
  let drag;

  function setStatus(message = '', error = false) {
    const status = element('status');
    status.textContent = message;
    status.classList.toggle('error', error);
  }

  function background() {
    const canvas = document.createElement('canvas');
    canvas.width = stageWidth;
    canvas.height = stageHeight;
    const ctx = canvas.getContext('2d');
    const center = stageWidth / 2;
    const light = ctx.createRadialGradient(center, 158, 0, center, 220, 415);
    light.addColorStop(0, '#524159');
    light.addColorStop(0.58, '#352b44');
    light.addColorStop(1, '#211b30');
    ctx.fillStyle = light;
    ctx.fillRect(0, 0, stageWidth, stageHeight);
    ctx.fillStyle = '#ead3bb18';
    for (let x = 18; x < stageWidth; x += 25) {
      for (let y = 16; y < 284; y += 24) ctx.fillRect(x, y, 1, 1);
    }
    const horizon = 263;
    const gradient = ctx.createLinearGradient(0, horizon, 0, stageHeight);
    gradient.addColorStop(0, '#b594a000');
    gradient.addColorStop(1, '#cfafb942');
    ctx.strokeStyle = gradient;
    ctx.beginPath();
    for (const y of [273, 280, 290, 305, 324, 352, 385]) {
      ctx.moveTo(0, y);
      ctx.lineTo(stageWidth, y);
    }
    for (let x = -stageWidth; x <= stageWidth * 2; x += 68) {
      ctx.moveTo(center + (x - center) * 0.13, horizon);
      ctx.lineTo(x, stageHeight);
    }
    ctx.stroke();
    ctx.strokeStyle = '#f8c89152';
    ctx.beginPath();
    ctx.ellipse(center, 330, 152, 35, 0, 0, Math.PI * 2);
    ctx.ellipse(center, 330, 114, 25, 0, 0, Math.PI * 2);
    ctx.stroke();
    return canvas;
  }

  const floor = background();

  function drawFrame(ctx, walk, index, x, y, scale) {
    const { rect, offset } = walk.frames[index];
    ctx.drawImage(walk.sheet, ...rect, x + offset[0] * scale, y + offset[1] * scale, rect[2] * scale, rect[3] * scale);
  }

  function findFrame() {
    return state.selected ?? state.walk.animator.sample(state.time).frame.index;
  }

  function selectFrame(index) {
    if (!state.walk) return;
    state.time = Math.max(0, index - 1) * state.walk.animator.cycle / 6 + (index > 0 ? 0.001 : 0);
    state.selected = index;
    setPlaying(false);
  }

  function render() {
    context.drawImage(floor, 0, 0);
    if (!state.walk) return;
    const walk = state.walk;
    const index = findFrame();
    if (displayedFrame !== index) {
      frameTag.value = `F0${index + 1} / 07`;
      frames.forEach((button, i) => button.setAttribute('aria-pressed', String(i === index)));
      displayedFrame = index;
    }

    const x = stageWidth / 2;
    const size = Math.min(0.66, stageWidth * 0.83 / walk.width);
    const moving = state.advancing && index !== 0;
    const speed = walk.animator.displacement(1, { scale: size }).y;
    const travel = Math.min(3 * walk.animator.cycle, 92 / speed);
    const elapsed = moving ? state.time % travel : 0;
    const progress = elapsed / travel;
    const scale = moving ? size * (0.77 + progress * 0.24) : size;
    const y = moving ? 350 - (travel - elapsed) * speed : 331;
    const opacity = moving ? Math.min(1, (1 - progress) * 14) : 1;
    context.save();
    context.globalAlpha = opacity;
    const shadowWidth = Math.min(130, walk.width * 0.27) * scale;
    context.translate(x, y + 2);
    context.scale(1, 0.19);
    const shadow = context.createRadialGradient(0, 0, 0, 0, 0, shadowWidth);
    shadow.addColorStop(0, '#17101d7d');
    shadow.addColorStop(1, '#17101d00');
    context.fillStyle = shadow;
    context.fillRect(-shadowWidth, -shadowWidth, shadowWidth * 2, shadowWidth * 2);
    context.restore();

    context.save();
    context.globalAlpha = opacity;
    if (state.selected === null) {
      walk.animator.draw(context, { x, y, scale, time: state.time });
    } else {
      drawFrame(context, walk, index, x, y, scale);
    }
    context.restore();
  }

  function tick(now) {
    request = undefined;
    if (!state.playing) return;
    if (lastTime !== undefined) state.time += Math.min((now - lastTime) / 1000, 0.05) * state.speed;
    lastTime = now;
    render();
    request = requestAnimationFrame(tick);
  }

  function setPlaying(playing) {
    if (request !== undefined) cancelAnimationFrame(request);
    request = undefined;
    lastTime = undefined;
    state.playing = playing;
    if (playing) state.selected = null;
    element('play-icon').textContent = playing ? 'Ⅱ' : '▶';
    element('play-label').textContent = playing ? '暂停' : '播放';
    render();
    if (playing) request = requestAnimationFrame(tick);
  }

  function drawThumbnail(ctx, walk, index) {
    const { width, height } = ctx.canvas;
    ctx.clearRect(0, 0, width, height);
    const scale = Math.min((height - 10) / 442, (width - 4) / (walk.width - 24));
    drawFrame(ctx, walk, index, width / 2, height - 5, scale);
  }

  function populateFrames(walk) {
    const container = element('frames');
    container.replaceChildren(...walk.frames.map(({ index, name, description }) => {
      const button = document.createElement('button');
      button.type = 'button';
      button.className = 'frame';
      button.title = description;
      button.setAttribute('aria-label', `第 ${index + 1} 帧 ${name}`);
      const canvas = document.createElement('canvas');
      canvas.width = 192;
      canvas.height = 158;
      canvas.setAttribute('aria-hidden', 'true');
      drawThumbnail(canvas.getContext('2d'), walk, index);
      const number = document.createElement('span');
      number.className = 'frame-num';
      number.textContent = `F0${index + 1}`;
      const label = document.createElement('span');
      label.className = 'frame-name';
      label.textContent = name;
      button.append(canvas, number, label);
      button.addEventListener('click', () => selectFrame(index));
      frames[index] = button;
      return button;
    }));
    displayedFrame = -1;
  }

  function landmark(key) {
    const { waist, feet, hands } = state.portrait.landmarks;
    if (key === 'waist') return waist;
    return (key.startsWith('foot') ? feet : hands)[Number(key.at(-1))];
  }

  function showRig() {
    const portrait = state.portrait;
    const { source, landmarks } = portrait;
    const margin = 14;
    const fit = Math.min((rigView.width - margin * 2) / source.width, (rigView.height - margin * 2) / source.height);
    const width = source.width * fit;
    const height = source.height * fit;
    const x = (rigView.width - width) / 2;
    const y = (rigView.height - height) / 2;
    rigRect = { x, y, width, height };
    rigContext.clearRect(0, 0, rigView.width, rigView.height);
    rigContext.drawImage(source, x, y, width, height);
    rigContext.strokeStyle = '#ffffff68';
    rigContext.setLineDash([3, 3]);
    rigContext.beginPath();
    for (const foot of landmarks.feet) {
      rigContext.moveTo(x + landmarks.waist.x * width, y + landmarks.waist.y * height);
      rigContext.lineTo(x + foot.x * width, y + foot.y * height);
    }
    rigContext.stroke();
    for (const marker of markers) {
      const point = landmark(marker.dataset.point);
      marker.style.left = `${100 * (x + point.x * width) / rigView.width}%`;
      marker.style.top = `${100 * (y + point.y * height) / rigView.height}%`;
    }
    element('portrait-name').textContent = portrait.name;
    swing.forEach((checkbox, i) => { checkbox.checked = portrait.swinging[i]; });
  }

  function activate(mode, restart) {
    const reference = mode === 'reference';
    state.mode = mode;
    state.walk = reference ? state.reference : state.portrait.walk;
    element('reference-panel').hidden = !reference;
    element('portrait-panel').hidden = reference;
    element('stage-source').textContent = reference ? '原始分镜' : '单图生成';
    element('use-reference').setAttribute('aria-pressed', String(reference));
    element('use-portrait').setAttribute('aria-pressed', String(!reference));
    element('export-smooth').hidden = !state.walk.smoothSheet;
    if (!reference) showRig();
    for (const id of ['play', 'reset', 'export']) element(id).disabled = false;
    if (restart) {
      state.time = 0;
      state.selected = motionPreference.matches ? 0 : null;
    }
    populateFrames(state.walk);
    setPlaying(restart ? !motionPreference.matches : state.playing);
  }

  function draft(source, name) {
    const landmarks = FrontWalk.estimateLandmarks(source);
    return { source, name, landmarks, swinging: [...landmarks.swinging] };
  }

  async function generate(portrait, restart, token = ++generation) {
    setStatus('正在生成正面步态…');
    // Give the browser a chance to show the status before building the sheet.
    await new Promise(resolve => setTimeout(resolve, 24));
    if (token !== generation) return;
    try {
      portrait.walk = FrontWalk.fromImage(portrait.source, portrait);
      state.portrait = portrait;
      activate('portrait', restart);
      setStatus();
    } catch (error) {
      setStatus(error.message, true);
    }
  }

  element('use-reference').addEventListener('click', () => {
    generation++;
    setStatus();
    if (state.mode !== 'reference') activate('reference', true);
  });

  element('use-portrait').addEventListener('click', () => {
    if (state.mode === 'portrait') return;
    if (state.portrait) {
      generation++;
      setStatus();
      activate('portrait', true);
      return;
    }
    try {
      const walk = state.reference;
      const idle = document.createElement('canvas');
      idle.width = walk.width;
      idle.height = walk.height;
      idle.getContext('2d').drawImage(walk.sheet, ...walk.frames[0].rect, 0, 0, walk.width, walk.height);
      const source = FrontWalk.prepareImage(idle, { removeBackground: false });
      generate(draft(source, '冒险家 · 站立图试用'), true);
    } catch (error) {
      setStatus(error.message, true);
    }
  });

  const fileInput = element('image-file');
  element('choose').addEventListener('click', () => fileInput.click());
  fileInput.addEventListener('change', async () => {
    const file = fileInput.files[0];
    fileInput.value = '';
    if (!file) return;
    if (file.size > 25 * 1024 * 1024) {
      setStatus('请选择小于 25 MB 的正面角色图片。', true);
      return;
    }
    const token = ++generation;
    const url = URL.createObjectURL(file);
    setStatus('正在读取正视图…');
    try {
      const image = await FrontWalk.loadImage(url);
      if (token !== generation) return;
      const source = FrontWalk.prepareImage(image);
      await generate(draft(source, file.name.replace(/\.[^.]+$/, '')), true, token);
    } catch (error) {
      if (token === generation) setStatus(error.message, true);
    } finally {
      URL.revokeObjectURL(url);
    }
  });

  function moveLandmark(key, x, y) {
    const point = landmark(key);
    const clamp = (value, low, high) => Math.min(high, Math.max(low, value));
    const { feet } = state.portrait.landmarks;
    if (key === 'waist') {
      point.x = clamp(x, 0.16, 0.84);
      point.y = clamp(y, 0.38, 0.83);
    } else if (key.startsWith('foot')) {
      const left = key === 'foot0';
      point.x = clamp(x, left ? 0.015 : feet[0].x + 0.045, left ? feet[1].x - 0.045 : 0.985);
      point.y = clamp(y, 0.76, 1);
    } else {
      point.x = clamp(x, 0, 1);
      point.y = clamp(y, 0.37, 0.88);
    }
    showRig();
  }

  for (const marker of markers) {
    const key = marker.dataset.point;
    marker.addEventListener('pointerdown', event => {
      if (event.button !== 0 || drag) return;
      const point = landmark(key);
      const bounds = rigView.getBoundingClientRect();
      drag = { pointer: event.pointerId, startX: event.clientX, startY: event.clientY, x: point.x, y: point.y, bounds };
      marker.setPointerCapture(event.pointerId);
    });
    marker.addEventListener('pointermove', event => {
      if (event.pointerId !== drag?.pointer) return;
      const dx = (event.clientX - drag.startX) * rigView.width / drag.bounds.width;
      const dy = (event.clientY - drag.startY) * rigView.height / drag.bounds.height;
      moveLandmark(key, drag.x + dx / rigRect.width, drag.y + dy / rigRect.height);
      drag.moved = true;
    });
    marker.addEventListener('lostpointercapture', event => {
      if (event.pointerId !== drag?.pointer) return;
      if (drag.moved) generate(state.portrait, false);
      drag = undefined;
    });
    marker.addEventListener('keydown', event => {
      const delta = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[event.key];
      if (!delta) return;
      event.preventDefault();
      const point = landmark(key);
      moveLandmark(key, point.x + delta[0] * 0.009, point.y + delta[1] * 0.009);
      generate(state.portrait, false);
    });
  }

  element('reset-rig').addEventListener('click', () => {
    state.portrait.landmarks = FrontWalk.estimateLandmarks(state.portrait.source);
    showRig();
    generate(state.portrait, false);
  });
  swing.forEach((checkbox, i) => checkbox.addEventListener('change', () => {
    state.portrait.swinging[i] = checkbox.checked;
    generate(state.portrait, false);
  }));

  element('play').addEventListener('click', () => setPlaying(!state.playing));
  element('reset').addEventListener('click', () => selectFrame(0));
  element('speed').addEventListener('change', event => { state.speed = Number(event.target.value); });
  for (const [id, advancing] of [['in-place', false], ['advance', true]]) {
    element(id).addEventListener('click', () => {
      state.advancing = advancing;
      element('in-place').setAttribute('aria-pressed', String(!advancing));
      element('advance').setAttribute('aria-pressed', String(advancing));
      render();
    });
  }
  document.addEventListener('keydown', event => {
    if (event.code !== 'Space' || event.repeat || !state.walk || event.target.closest('button, input, select, a')) return;
    event.preventDefault();
    setPlaying(!state.playing);
  });

  function exportSheet(smooth) {
    const walk = state.walk;
    const sheet = smooth ? walk.smoothSheet : walk.sheet;
    const name = state.mode === 'reference' ? '冒险家' : state.portrait.name;
    const canvas = sheet instanceof HTMLCanvasElement ? sheet : document.createElement('canvas');
    if (canvas !== sheet) {
      canvas.width = walk.width * walk.frames.length;
      canvas.height = walk.height;
      canvas.getContext('2d').drawImage(sheet, 0, 0);
    }
    canvas.toBlob(blob => {
      if (!blob) {
        setStatus('无法导出帧图，请换用尺寸较小的图片。', true);
        return;
      }
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `${name.replace(/[\\/:*?"<>|]/g, '-')}-正面走路${smooth ? '-平滑25格' : ''}.png`;
      link.click();
      setTimeout(() => URL.revokeObjectURL(url), 1500);
    }, 'image/png');
  }
  element('export').addEventListener('click', () => exportSheet(false));
  element('export-smooth').addEventListener('click', () => exportSheet(true));

  render();
  element('choose').disabled = false;
  FrontWalk.loadImage(globalThis.adventurerFrontStoryboard).then(image => {
    state.reference = FrontWalk.fromSheet(image);
    drawThumbnail(element('thumbnail').getContext('2d'), state.reference, 0);
    element('use-reference').disabled = false;
    element('use-portrait').disabled = false;
    if (generation === 0) setStatus();
    if (!state.walk) activate('reference', true);
  }).catch(error => setStatus(error.message, true));
})();
