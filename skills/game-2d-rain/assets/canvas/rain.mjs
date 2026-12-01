const layers = [
  { cell: 125, speed: 235, length: 8, alpha: 0.35, salt: 17 },
  { cell: 143, speed: 301, length: 13, alpha: 0.51, salt: 61 },
];
const lifetime = 0.68;
const clamp = (value, low, high) => Math.min(high, Math.max(low, value));
const hash = (x, y, seed) => {
  const value = Math.sin(x * 37.119 + y * 97.733 + seed * 0.719) * 43758.5453;
  return value - Math.floor(value);
};
const ringPoints = Array.from({ length: 24 }, (_, i) => {
  const angle = i * Math.PI * 2 / 24;
  return [Math.cos(angle), Math.sin(angle) * 0.52];
});

function contains(points, x, y) {
  let inside = false;
  for (let i = 0, j = points.length - 1; i < points.length; j = i++) {
    const [ax, ay] = points[i];
    const [bx, by] = points[j];
    if ((ay > y) !== (by > y) && x < (bx - ax) * (y - ay) / (by - ay) + ax) inside = !inside;
  }
  return inside;
}

function patchFrom(points, seed) {
  const path = new Path2D();
  path.moveTo(...points[0]);
  for (const point of points.slice(1)) path.lineTo(...point);
  path.closePath();
  const xs = points.map(([x]) => x);
  const ys = points.map(([, y]) => y);
  const left = Math.min(...xs);
  const top = Math.min(...ys);
  const right = Math.max(...xs);
  const bottom = Math.max(...ys);
  const width = right - left;
  const height = bottom - top;
  const maxSites = clamp(Math.round(width * height / 1700), 2, 12);
  const sites = [];
  for (let i = 0; i < maxSites * 16 && sites.length < maxSites; i++) {
    const x = left + hash(i, 1, seed) * width;
    const y = top + hash(i, 4, seed) * height;
    if (contains(points, x, y)) sites.push({ x, y, offset: hash(i, 6, seed) * 3, period: 1.38 + hash(i, 8, seed) * 1.35 });
  }
  return { points, path, left, top, right, bottom, sites };
}

function drawRing(ctx, x, y, progress, reach, alpha) {
  if (progress < 0 || progress >= 1) return;
  const radius = 2 + (reach - 2) * (1 - (1 - progress) ** 1.8);
  ctx.save();
  ctx.globalAlpha *= (1 - progress) ** 1.18 * alpha;
  ctx.fillStyle = '#cddde2';
  ctx.beginPath();
  ringPoints.forEach(([dx, dy], index) => {
    if (index % 5 !== 3) ctx.rect(Math.round(x + dx * radius), Math.round(y + dy * radius), 1.5, 1.5);
  });
  ctx.fill();
  ctx.restore();
}

export function createRain({ seed = 381, water = [] } = {}) {
  let patches = [];
  let footsteps = [];

  function setWater(polygons) {
    patches = polygons.map((points, index) => {
      if (!Array.isArray(points) || points.length < 3 || !points.every(point =>
        Array.isArray(point) && point.length === 2 && point.every(Number.isFinite))) {
        throw new TypeError('A water polygon needs at least three finite [x, y] points.');
      }
      return patchFrom(points.map(point => [...point]), seed + index * 13);
    });
    footsteps = [];
  }

  function patchAt(x, y) {
    return patches.find(patch => x >= patch.left && x <= patch.right && y >= patch.top &&
      y <= patch.bottom && contains(patch.points, x, y));
  }

  function footstep(x, y, time) {
    const patch = patchAt(x, y);
    if (!patch) return false;
    if (footsteps.length >= 32) footsteps.shift();
    footsteps.push({ patch, x, y, time });
    return true;
  }

  function drawAir(ctx, view, time, { intensity = 0.72, reduced = false, space = 'world' } = {}) {
    const density = clamp(intensity, 0, 1);
    if (!density) return;
    const pinned = space !== 'screen';
    const left = pinned ? view.x : 0;
    const top = pinned ? view.y : 0;
    ctx.save();
    if (!pinned) ctx.translate(view.x, view.y);
    ctx.fillStyle = '#b9cbd5';
    const startingAlpha = ctx.globalAlpha;
    for (const [index, { cell, speed, length, alpha, salt }] of layers.entries()) {
      if (reduced && index > 0) break;
      ctx.globalAlpha = startingAlpha * alpha * (reduced ? 0.6 : 1);
      ctx.beginPath();
      for (let gy = Math.floor((top - length) / cell); gy * cell < top + view.h + length; gy++) {
        for (let gx = Math.floor((left - cell * 0.18) / cell); gx * cell < left + view.w + cell * 0.18; gx++) {
          const phase = time * speed / cell + hash(gx, gy, seed + salt);
          const cycle = Math.floor(phase);
          if (hash(gx, gy, seed + salt + cycle * 7) >= density) continue;
          const drop = (phase - cycle) * cell;
          const x = gx * cell + hash(gx, gy, seed + salt + cycle * 33 + 17) * cell + drop * 0.18;
          const y = gy * cell + drop;
          for (let offset = 0; offset < length; offset += 2) {
            ctx.rect(Math.round(x - offset * 0.18), Math.round(y - offset), 1.15, 2);
          }
        }
      }
      ctx.fill();
    }
    ctx.restore();
  }

  function drawWater(ctx, view, time, { intensity = 0.72, reduced = false, glint = 0.96 } = {}) {
    const density = clamp(intensity, 0, 1);
    footsteps = footsteps.filter(step => time - step.time < lifetime);
    for (const patch of patches) {
      if (patch.right < view.x || patch.left > view.x + view.w ||
          patch.bottom < view.y || patch.top > view.y + view.h) continue;
      ctx.save();
      ctx.clip(patch.path, 'evenodd');
      const active = Math.round(patch.sites.length * density * (reduced ? 0.45 : 1));
      for (let i = 0; i < active; i++) {
        const { x, y, offset, period } = patch.sites[i];
        const clock = time + offset;
        const age = clock - Math.floor(clock / period) * period;
        if (age < 0.08 && !reduced) {
          const fall = 1 - age / 0.08;
          ctx.fillStyle = '#adcad680';
          ctx.fillRect(Math.round(x - fall * 4), Math.round(y - fall * 13), 1, 4);
        } else {
          drawRing(ctx, x, y, (age - 0.08) / 0.59, 8 + i % 5, clamp(glint, 0, 1) * (reduced ? 0.6 : 1));
        }
      }
      for (const step of footsteps) {
        if (step.patch !== patch) continue;
        const progress = (time - step.time) / lifetime;
        drawRing(ctx, step.x, step.y, progress, 23, 0.83);
        if (!reduced) drawRing(ctx, step.x, step.y, (progress - 0.15) / 0.85, 16, 0.55);
      }
      ctx.restore();
    }
  }

  setWater(water);
  return { drawAir, drawWater, footstep, isWet: (x, y) => Boolean(patchAt(x, y)), setWater };
}
