// Renders the map sprite (pins, transit badges, road shields) into
// assets/map/sprite. Run with `npm install && npm run build` in this folder.
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';

const here = dirname(fileURLToPath(import.meta.url));
const makiDir = join(here, 'node_modules/@mapbox/maki/icons');
const outDir = join(here, '../../assets/map/sprite');

const pinColors = {
  food: '#ff8126',
  shopping: '#0597ff',
  culture: '#b56aff',
  nature: '#17a773',
  civic: '#78909c',
  health: '#f0635c',
  lodging: '#f262a5',
};

const pinIcons = {
  food: ['restaurant', 'fast-food', 'cafe', 'bar', 'beer', 'ice-cream', 'bakery'],
  shopping: ['shop', 'grocery', 'clothing-store', 'alcohol-shop', 'hairdresser', 'laundry', 'music', 'fuel', 'car', 'bank'],
  culture: ['museum', 'attraction', 'castle', 'monument', 'art-gallery', 'theatre', 'cinema', 'zoo', 'aquarium'],
  nature: ['park', 'garden', 'golf', 'campsite', 'stadium', 'swimming', 'playground'],
  civic: ['town-hall', 'college', 'school', 'library', 'police', 'fire-station', 'post', 'place-of-worship', 'cemetery', 'embassy', 'harbor'],
  health: ['hospital', 'pharmacy', 'doctor', 'dentist', 'veterinary'],
  lodging: ['lodging'],
};

const transitBlue = '#4a86e8';

function glyph(icon, cx, cy, size, color = '#fff') {
  const svg = readFileSync(join(makiDir, `${icon}.svg`), 'utf8');
  const inner = svg.replace(/^[\s\S]*?<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '');
  const scale = size / 15;
  return `<g transform="translate(${cx - size / 2} ${cy - size / 2}) scale(${scale})" fill="${color}">${inner}</g>`;
}

// The disc sits in the exact centre of the image so that labels line up with
// it; the tip and its mirrored empty space above balance each other.
function pin(color, icon) {
  const drop = 'M22.6 28.3A12 12 0 1 0 7.4 28.3L13.9 33.9Q15 34.8 16.1 33.9Z';
  return {
    width: 30,
    height: 38,
    svg: `<defs><filter id="s" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="1"/></filter></defs>
      <path d="${drop}" transform="translate(0 .9)" fill="#000" fill-opacity=".38" filter="url(#s)"/>
      <path d="${drop}" fill="#fff"/><circle cx="15" cy="19" r="10.1" fill="${color}"/>${glyph(icon, 15, 19, 12.5)}`,
  };
}

// The place the user selected. Its tip is the lowest point of the drop, so the
// map anchors it at the bottom; the shadow stays inside the image.
const selectedPin = {
  width: 34,
  height: 44,
  svg: `<path d="M17 2.5C9.3 2.5 3 8.7 3 16.4 3 26.2 14.6 31.6 16 42.6Q17 44.4 18 42.6C19.4 31.6 31 26.2 31 16.4 31 8.7 24.7 2.5 17 2.5Z" fill="#ea4335" stroke="#b31412"/><circle cx="17" cy="16.4" r="5.2" fill="#8c0d0b"/>`,
};

function badge(icon, size = 17) {
  return {
    width: size,
    height: size,
    svg: `<rect x=".5" y=".5" width="${size - 1}" height="${size - 1}" rx="4" fill="${transitBlue}" stroke="#fff"/>${glyph(icon, size / 2, size / 2, size * 0.64)}`,
  };
}

// Shields stretch sideways to fit their text; the corners stay untouched.
function shield({ fill, stroke, radius }) {
  return {
    width: 24,
    height: 17,
    svg: `<rect x="1" y="1" width="22" height="15" rx="${radius}" fill="${fill}" stroke="${stroke}"/>`,
    meta: { stretchX: [[9, 15]], stretchY: [[8, 9]], content: [5, 2, 19, 15] },
  };
}

const images = {
  'shield-default': shield({ fill: '#ffffff', stroke: '#8a8f96', radius: 7 }),
  'shield-blue': shield({ fill: '#2f6fd0', stroke: '#ffffff', radius: 4 }),
  'shield-yellow': shield({ fill: '#ffd84d', stroke: '#5f5530', radius: 3 }),
  'transit-rail': badge('rail'),
  'transit-metro': badge('rail-metro'),
  'transit-tram': badge('rail-light', 15),
  'transit-bus': badge('bus', 14),
  'transit-ferry': badge('ferry'),
  'transit-airport': badge('airport', 20),
  'pin-selected': selectedPin,
  'city-dot': {
    width: 9,
    height: 9,
    svg: '<circle cx="4.5" cy="4.5" r="3" fill="#fff" stroke="#3c4043" stroke-width="1.5"/>',
  },
  oneway: {
    width: 12,
    height: 8,
    svg: '<path d="M1 4H10M7 1.4 10 4 7 6.6" fill="none" stroke="#8fa2b4" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/>',
  },
};
for (const [category, icons] of Object.entries(pinIcons)) {
  for (const icon of icons) images[`pin-${category}-${icon}`] = pin(pinColors[category], icon);
}

async function build(ratio) {
  const sheetWidth = 330;
  const index = {};
  const layers = [];
  let x = 0;
  let y = 0;
  let rowHeight = 0;
  for (const [name, img] of Object.entries(images).sort((a, b) => b[1].height - a[1].height)) {
    if (x + img.width > sheetWidth) {
      x = 0;
      y += rowHeight + 1;
      rowHeight = 0;
    }
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${img.width * ratio}" height="${img.height * ratio}" viewBox="0 0 ${img.width} ${img.height}">${img.svg}</svg>`;
    layers.push({ input: await sharp(Buffer.from(svg)).png().toBuffer(), left: x * ratio, top: y * ratio });
    const scaled = Object.fromEntries(
      Object.entries(img.meta ?? {}).map(([k, v]) => [k, v.map((n) => (Array.isArray(n) ? n.map((m) => m * ratio) : n * ratio))]),
    );
    index[name] = { x: x * ratio, y: y * ratio, width: img.width * ratio, height: img.height * ratio, pixelRatio: ratio, ...scaled };
    x += img.width + 1;
    rowHeight = Math.max(rowHeight, img.height);
  }
  const suffix = ratio === 1 ? '' : `@${ratio}x`;
  await sharp({
    create: { width: sheetWidth * ratio, height: (y + rowHeight) * ratio, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } },
  }).composite(layers).png({ compressionLevel: 9 }).toFile(join(outDir, `sprite${suffix}.png`));
  writeFileSync(join(outDir, `sprite${suffix}.json`), JSON.stringify(index, null, 1));
}

await Promise.all([build(1), build(2)]);
console.log(`${Object.keys(images).length} icons written to ${outDir}`);
