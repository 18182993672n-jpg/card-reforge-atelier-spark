/* Draw Agent Sprite Forge 3.0 PNG atlases with world-space anchor alignment. */
(() => {
  class SpritePlayer {
    constructor(clips, base = "clips/") {
      this.clips = clips;
      this.base = new URL(base, document.baseURI);
      this.pages = new Map();
      this.elapsed = 0;
      this.paused = true;
      this.request = 0;
    }

    loadPage(path) {
      if (!this.pages.has(path)) {
        const url = new URL(path, this.base);
        this.pages.set(path, new Promise((resolve, reject) => {
          const image = new Image();
          image.onload = () => resolve(image);
          image.onerror = () => reject(new Error(`Cannot open ${path}`));
          image.src = url;
        }).catch(error => {
          this.pages.delete(path);
          throw error;
        }));
      }
      return this.pages.get(path);
    }

    async play(name) {
      const clip = this.clips[name];
      if (!clip) throw new Error(`Unknown animation ${name}`);
      const request = ++this.request;
      const images = await Promise.all(clip.fallback.pages.map(page => this.loadPage(`${name}/${page.file}`)));
      if (request !== this.request) return false;
      this.images = images;
      this.clip = clip;
      this.duration = clip.durationsMs.reduce((total, ms) => total + ms, 0);
      this.elapsed = 0;
      this.paused = false;
      return true;
    }

    seek(ms) {
      this.elapsed = Math.max(0, Math.min(this.duration, ms));
    }

    update(deltaMs) {
      if (this.paused || !this.duration) return;
      const elapsed = this.elapsed + Math.max(0, deltaMs);
      if (this.clip.loopPolicy === "cycle") this.elapsed = elapsed % this.duration;
      else {
        this.seek(elapsed);
        this.paused = this.elapsed >= this.duration;
      }
    }

    get frame() {
      if (!this.clip) return 0;
      let remain = this.elapsed;
      for (const [index, ms] of this.clip.durationsMs.entries()) {
        if (remain < ms) return index;
        remain -= ms;
      }
      return this.clip.durationsMs.length - 1;
    }

    draw(ctx, anchorX, anchorY, scale = 1) {
      if (!this.clip) return;
      const { fallback, sourceAnchor, sourceRect, contentSize } = this.clip;
      const frame = this.frame;
      const pageIndex = fallback.pages.findIndex(page =>
        frame >= page.firstFrame && frame < page.firstFrame + page.frameCount);
      const page = fallback.pages[pageIndex];
      const slot = frame - page.firstFrame;
      const [cellW, cellH] = fallback.cellSize;
      ctx.imageSmoothingEnabled = this.clip.sampling !== "nearest";
      ctx.drawImage(this.images[pageIndex], (slot % page.columns) * cellW,
        Math.floor(slot / page.columns) * cellH, ...contentSize,
        anchorX + (sourceRect[0] - sourceAnchor[0]) * scale,
        anchorY + (sourceRect[1] - sourceAnchor[1]) * scale,
        sourceRect[2] * scale, sourceRect[3] * scale);
    }
  }

  window.SpritePlayer = SpritePlayer;
})();
