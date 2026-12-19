#!/usr/bin/env node
// 从 tools/external/pixelfx 导出 10 套核心像素特效图集，执行反预乘还原 straight alpha 以修复 Godot 光晕变暗问题

import { mkdirSync, writeFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { loadEffect, renderFrames } from "./external/pixelfx/tools/lib/fxlib.mjs";
import { encodePNG } from "./external/pixelfx/tools/lib/png.mjs";

const __dirname = dirname(fileURLToPath(import.meta.url));
const OUT_DIR = join(__dirname, "..", "game", "assets", "vfx");

const EXPORT_LIST = [
  { key: "burn", id: "status/burning", fps: 14, additive: true },
  { key: "poison", id: "nature/poison-cloud", fps: 14, additive: false },
  { key: "freeze", id: "ice/frost-nova", fps: 16, additive: true },
  { key: "shock", id: "lightning/lightning-strike", fps: 18, additive: true },
  { key: "explosion", id: "explosions/big-explosion", fps: 16, additive: true },
  { key: "hit", id: "impacts/hit-spark", fps: 20, additive: true },
  { key: "crit", id: "impacts/crit-hit", fps: 20, additive: true },
  { key: "chest", id: "pickups/chest-open", fps: 16, additive: false },
  { key: "coin", id: "pickups/collect-burst", fps: 18, additive: true },
  { key: "forge_glow", id: "arcane/magic-circle-cast", fps: 16, additive: true },
];

function unpremultiplyAndCopy(src, dst, sw, sh, sheetW, ox, oy) {
  for (let y = 0; y < sh; y++) {
    for (let x = 0; x < sw; x++) {
      const si = (y * sw + x) * 4;
      const di = ((oy + y) * sheetW + (ox + x)) * 4;
      const a = src[si + 3];
      if (a === 0) {
        dst[di] = 0;
        dst[di + 1] = 0;
        dst[di + 2] = 0;
        dst[di + 3] = 0;
      } else if (a === 255) {
        dst[di] = src[si];
        dst[di + 1] = src[si + 1];
        dst[di + 2] = src[si + 2];
        dst[di + 3] = 255;
      } else {
        // 还原 straight alpha，彻底避免 Godot 非预乘贴图通道变黑发灰
        const inv = 255 / a;
        dst[di] = Math.min(255, Math.round(src[si] * inv));
        dst[di + 1] = Math.min(255, Math.round(src[si + 1] * inv));
        dst[di + 2] = Math.min(255, Math.round(src[si + 2] * inv));
        dst[di + 3] = a;
      }
    }
  }
}

const MAX_FRAMES = 24;

function sampleFrames(frames, maxFrames) {
  if (frames.length <= maxFrames) return frames;
  const out = [];
  for (let i = 0; i < maxFrames; i++) {
    const idx = Math.round((i * (frames.length - 1)) / (maxFrames - 1));
    out.push(frames[idx]);
  }
  return out;
}

async function main() {
  mkdirSync(OUT_DIR, { recursive: true });
  const manifest = { generated_by: "tools/export_pixelfx.mjs", effects: {} };

  for (const item of EXPORT_LIST) {
    const fx = await loadEffect(item.id);
    const rendered = renderFrames(fx, { fps: item.fps, bg: "none", actor: false, seed: 2026 });
    const frames = sampleFrames(rendered.frames, MAX_FRAMES);
    const fw = rendered.w;
    const fh = rendered.h;
    const count = frames.length;
    const cols = Math.min(8, count);
    const rows = Math.ceil(count / cols);
    const sheetW = cols * fw;
    const sheetH = rows * fh;
    const sheetRgba = new Uint8ClampedArray(sheetW * sheetH * 4);

    for (let i = 0; i < count; i++) {
      const col = i % cols;
      const row = Math.floor(i / cols);
      unpremultiplyAndCopy(frames[i].clear, sheetRgba, fw, fh, sheetW, col * fw, row * fh);
    }

    const pngBuf = encodePNG(sheetW, sheetH, sheetRgba);
    const pngPath = join(OUT_DIR, `${item.key}.png`);
    writeFileSync(pngPath, pngBuf);

    manifest.effects[item.key] = {
      source_id: item.id,
      sheet: `res://assets/vfx/${item.key}.png`,
      frame_w: fw,
      frame_h: fh,
      cols,
      rows,
      frames: count,
      fps: Math.max(16, item.fps),
      additive: item.additive,
    };
    console.log(`[OK] ${item.key.padEnd(11)} (${item.id}) -> ${fw}x${fh} x${count} (${cols}x${rows}) ${pngBuf.length} bytes`);
  }

  writeFileSync(join(OUT_DIR, "vfx_manifest.json"), JSON.stringify(manifest, null, 2), "utf8");
  console.log(`Manifest written: ${join(OUT_DIR, "vfx_manifest.json")}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
