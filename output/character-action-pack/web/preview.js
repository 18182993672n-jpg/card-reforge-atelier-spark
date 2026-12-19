const sprite = document.querySelector("#sprite");
const ctx = sprite.getContext("2d");
const player = new SpritePlayer(window.CHARACTER_ACTIONS);
const buttons = document.querySelector("#actions");
const play = document.querySelector("#play");
const timeline = document.querySelector("#timeline");
const time = document.querySelector("#time");
const status = document.querySelector("#status");
const speed = document.querySelector("#speed");
const background = document.querySelector("#background");
const names = { idle: "待机", walk: "行走", run: "奔跑", attack: "攻击", jump: "跳跃", hurt: "受伤" };

for (const [id, label] of Object.entries(names)) {
  const button = document.createElement("button");
  button.className = "action";
  button.type = "button";
  button.dataset.action = id;
  button.setAttribute("aria-pressed", "false");
  const mode = window.CHARACTER_ACTIONS[id].loopPolicy === "cycle" ? "循环" : "单次";
  button.innerHTML = `<strong>${label}</strong><small>${id}</small><span>${mode}</span>`;
  button.addEventListener("click", () => selectAction(id));
  buttons.append(button);
}

let selectionRequest = 0;
let loading = false;
async function selectAction(id) {
  const request = ++selectionRequest;
  loading = true;
  status.textContent = "正在加载动作";
  try {
    if (!await player.play(id)) return;
    for (const button of buttons.children) {
      button.setAttribute("aria-pressed", String(button.dataset.action === id));
    }
    status.textContent = "";
  } catch (error) {
    if (request === selectionRequest) status.textContent = "素材无法加载，请检查压缩包是否已完整解压。";
    console.error(error);
  } finally {
    if (request === selectionRequest) loading = false;
  }
}

play.addEventListener("click", () => {
  if (!player.duration || loading) return;
  if (player.elapsed >= player.duration) player.seek(0);
  player.paused = !player.paused;
});
timeline.addEventListener("input", () => {
  player.paused = true;
  player.seek(Number(timeline.value) * player.duration / 1000);
});
background.addEventListener("click", () => {
  const dark = document.querySelector("#stage").classList.toggle("dark");
  background.setAttribute("aria-pressed", String(dark));
  background.textContent = dark ? "浅色背景" : "深色背景";
});

let previous = performance.now();
function draw(now) {
  if (!loading) player.update(Math.min(100, now - previous) * Number(speed.value));
  previous = now;
  ctx.clearRect(0, 0, sprite.width, sprite.height);
  player.draw(ctx, 192, 416);
  if (player.duration) {
    timeline.value = Math.round(player.elapsed * 1000 / player.duration);
    time.value = `${(player.elapsed / 1000).toFixed(2)} / ${(player.duration / 1000).toFixed(2)} 秒`;
    play.textContent = player.elapsed >= player.duration ? "重播" : (player.paused ? "播放" : "暂停");
  }
  requestAnimationFrame(draw);
}
requestAnimationFrame(draw);
selectAction("idle");
