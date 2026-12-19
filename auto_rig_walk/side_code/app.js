/* Controls for the side-walk demo. The animation itself is in side-walk.js. */
(async function () {
  'use strict';
  const canvas = document.getElementById('scene');
  const walker = new SideWalker(canvas, window.SIDE_WALK_ASSETS, { direction: 'left', travel: true });
  window.walker = walker;
  try {
    await walker.ready;
  } catch (error) {
    document.getElementById('status').textContent = error.message;
    throw error;
  }
  walker.start();
  const play = document.getElementById('play');
  play.onclick = () => {
    walker.paused ? walker.resume() : walker.pause();
    play.textContent = walker.paused ? '播放' : '暂停';
  };
  document.getElementById('reset').onclick = () => walker.reset();
  document.getElementById('direction').onchange = event => walker.setOptions({ direction: event.target.value });
  document.getElementById('mode').onchange = event => {
    walker.setOptions({ travel: event.target.value === 'travel' });
    walker.reset();
  };
  document.getElementById('bones').onchange = event => walker.setOptions({ skeleton: event.target.checked });
  for (const [id, key, format] of [
    ['speed', 'playbackRate', v => v.toFixed(2)+'×'],
    ['stride', 'stride', v => Math.round(v)+' px'],
    ['lift', 'stepHeight', v => Math.round(v)+' px']
  ]) {
    document.getElementById(id).oninput = event => {
      const value = Number(event.target.value);
      walker.setOptions({ [key]: value });
      document.getElementById(id+'Value').textContent = format(value);
    };
  }
  document.getElementById('phase').oninput = event => {
    walker.pause();
    play.textContent = '播放';
    walker.seek(Number(event.target.value)*walker.options.cycle);
  };
  const showTime = () => {
    if (walker.lastPose) {
      document.getElementById('phase').value = walker.lastPose.phase;
      document.getElementById('status').textContent = walker.paused ? '已暂停 · 可查看关节位置' : '实时运行';
    }
    requestAnimationFrame(showTime);
  };
  showTime();
  window.sideWalkReady = true;
})();
