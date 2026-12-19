(async function () {
  'use strict';

  const byId = id => document.getElementById(id);
  const rigScript = byId('character-rig');
  const asset = globalThis[rigScript.dataset.asset];
  const width = 552;
  const height = 410;
  const status = byId('status');
  const play = byId('play');
  const progress = byId('phase');
  const position = byId('position');
  let animator;
  try {
    if (!asset) throw new Error('无法加载角色配置');
    animator = await WalkAnimator.load(asset, rigScript.src);
  } catch (error) {
    status.textContent = error.message;
    return;
  }

  const surfaces = {
    front: byId('front').getContext('2d'),
    side: byId('side').getContext('2d'),
  };
  const state = {
    time: 0,
    playing: !matchMedia('(prefers-reduced-motion: reduce)').matches,
    speed: 1,
    moving: true,
    direction: 'left',
    skeleton: false,
  };

  function floor(ctx, view) {
    ctx.setTransform(ctx.canvas.width / width, 0, 0, ctx.canvas.height / height, 0, 0);
    const ambient = ctx.createRadialGradient(width / 2, 132, 24, width / 2, 180, 360);
    ambient.addColorStop(0, '#343747');
    ambient.addColorStop(1, '#202330');
    ctx.fillStyle = ambient;
    ctx.fillRect(0, 0, width, height);

    const horizon = 219;
    const fade = ctx.createLinearGradient(0, horizon, 0, height);
    fade.addColorStop(0, '#171a2569');
    fade.addColorStop(1, '#171a25e6');
    ctx.fillStyle = fade;
    ctx.fillRect(0, horizon, width, height - horizon);
    const grid = ctx.createLinearGradient(0, horizon - 6, 0, height);
    grid.addColorStop(0, '#484e6600');
    grid.addColorStop(0.58, '#62698160');
    grid.addColorStop(1, '#62698188');
    ctx.strokeStyle = grid;
    ctx.lineWidth = 1;
    ctx.beginPath();
    for (const y of [226, 239, 255, 276, 302, 335, 375, 424]) {
      ctx.moveTo(0, y);
      ctx.lineTo(width, y);
    }
    for (let x = -382; x <= width + 382; x += 58) {
      ctx.moveTo(width / 2 + (x - width / 2) * 0.21, horizon);
      ctx.lineTo(x, height);
    }
    ctx.stroke();

    ctx.beginPath();
    ctx.strokeStyle = '#cbab7d54';
    if (view === 'front') {
      ctx.moveTo(width / 2, 245);
      ctx.lineTo(width / 2, 398);
    } else {
      ctx.moveTo(0, 350);
      ctx.lineTo(width, 350);
    }
    ctx.stroke();
  }

  function stagePosition(view) {
    const centered = width / 2;
    const rig = animator.getView(view);
    const spriteWidth = asset.sprites[rig.idle].rect[2];
    const standingScale = Math.min(313 / rig.height, 310 / spriteWidth);
    if (view === 'front') {
      if (!state.moving) return { x: centered, y: 350, scale: standingScale };
      const scale = standingScale * 0.89;
      const speed = animator.displacement(1, { view, scale }).y;
      const duration = Math.min(animator.cycle * 3, 110 / speed);
      const t = state.time % duration;
      const fadeIn = state.time < duration ? 1 : Math.min(t / 0.18, 1);
      const fadeOut = Math.min((duration - t) / 0.20, 1);
      return {
        x: centered,
        y: 285 + animator.displacement(t, { view, scale }).y,
        scale, opacity: fadeIn * fadeOut,
      };
    }
    const scale = standingScale;
    if (!state.moving) return { x: centered, y: 350, scale };
    const direction = state.direction;
    const run = { view, direction, scale };
    const margin = spriteWidth * scale * 0.55 + 18;
    const span = width + 2 * margin;
    const traveled = Math.abs(animator.displacement(state.time, run).x);
    const position = (traveled + margin + width * 0.23) % span - margin;
    return { x: direction === 'left' ? width - position : position, y: 350, scale };
  }

  function paint() {
    for (const [view, ctx] of Object.entries(surfaces)) {
      floor(ctx, view);
      const { x, y, scale, opacity = 1 } = stagePosition(view);
      ctx.save();
      ctx.globalAlpha = opacity;
      const shadow = ctx.createRadialGradient(x, y + 2, 0, x, y + 2, 100 * scale);
      shadow.addColorStop(0, '#090910b5');
      shadow.addColorStop(1, '#09091000');
      ctx.save();
      ctx.translate(x, y + 3);
      ctx.scale(1, 0.22);
      ctx.translate(-x, -y - 2);
      ctx.fillStyle = shadow;
      ctx.fillRect(x - 100 * scale, y + 2 - 100 * scale, 200 * scale, 200 * scale);
      ctx.restore();
      animator.draw(ctx, {
        x, y, scale, view, time: state.time, direction: state.direction, skeleton: state.skeleton,
      });
      ctx.restore();
    }
    const value = Math.round((state.time % animator.cycle) / animator.cycle * 1000);
    const percent = Math.round(value / 10) + '%';
    progress.value = value;
    if (position.textContent !== percent) {
      position.textContent = percent;
      progress.setAttribute('aria-valuetext', percent);
    }
  }

  let frame = null;
  let previous;
  function tick(now) {
    const dt = previous === undefined ? 0 : Math.min((now - previous) / 1000, 0.05);
    previous = now;
    state.time += dt * state.speed;
    paint();
    frame = requestAnimationFrame(tick);
  }

  function setPlaying(playing) {
    state.playing = playing;
    play.classList.toggle('paused', !playing);
    byId('play-label').textContent = playing ? '暂停' : '播放';
    previous = undefined;
    if (frame !== null) cancelAnimationFrame(frame);
    frame = playing ? requestAnimationFrame(tick) : null;
  }

  play.addEventListener('click', () => setPlaying(!state.playing));
  byId('reset').addEventListener('click', () => {
    state.time = 0;
    paint();
  });
  byId('rate').addEventListener('change', event => { state.speed = Number(event.target.value); });
  byId('bones').addEventListener('change', event => {
    state.skeleton = event.target.checked;
    paint();
  });
  for (const input of document.querySelectorAll('[name="travel"]')) {
    input.addEventListener('change', () => {
      state.moving = input.value === 'moving';
      paint();
    });
  }
  for (const input of document.querySelectorAll('[name="direction"]')) {
    input.addEventListener('change', () => {
      state.direction = input.value;
      byId('side-arrow').textContent = state.direction === 'left' ? '←' : '→';
      paint();
    });
  }
  progress.addEventListener('input', () => {
    setPlaying(false);
    const cycleStart = Math.floor(state.time / animator.cycle) * animator.cycle;
    const phase = Math.min(Number(progress.value) / 1000, 0.999999);
    state.time = cycleStart + animator.cycle * phase;
    paint();
  });
  document.addEventListener('keydown', event => {
    if (event.code === 'Space' && !event.repeat && !event.target.closest('button, input, select, a')) {
      event.preventDefault();
      setPlaying(!state.playing);
    }
  });

  byId('title').textContent = asset.name + '走路动画';
  document.title = byId('title').textContent;
  status.hidden = true;
  byId('transport').hidden = false;
  paint();
  setPlaying(state.playing);
})();
