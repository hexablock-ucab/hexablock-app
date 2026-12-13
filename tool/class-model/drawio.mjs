/**
 * The editable sources of the diagrams, as draw.io files (diagrams.net, Apache-2.0).
 *
 * Why draw.io and not PlantUML: a PlantUML source is laid out again by PlantUML every time it is
 * rendered, so it could never reproduce the delivered image. A .drawio file keeps the positions
 * and routes ELK computed: opened in draw.io (desktop, web or the VS Code extension) it shows the
 * same diagram as the PNG and SVG, and every box, line and label can be moved or edited.
 * The class model stays the source of truth: an edit made only in draw.io is lost at the next
 * generation, so a lasting change goes into class-model.json.
 */
import {
  STYLE, PATTERN_STYLE, RELATION, RELATION_COLOR, DIAGRAM_PAD, MEMBER_LINE, TEMPLATE_OUT,
  badgeTop, boundsOf, compartmentHeight, headerHeight, headerItems, headerScale, textWidth, r2, TITLE_SIZE,
} from './uml.mjs';

const xmlAttr = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/\n/g, '&#xa;');
const html = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const FONT = 'fontFamily=Arial;';

function vertex(id, value, style, x, y, w, h, parent = '1') {
  return `<mxCell id="${xmlAttr(id)}" value="${xmlAttr(value)}" style="${xmlAttr(style)}" vertex="1" parent="${xmlAttr(parent)}"><mxGeometry x="${r2(x)}" y="${r2(y)}" width="${r2(w)}" height="${r2(h)}" as="geometry"/></mxCell>`;
}

function edge(id, style, points, { source, target, value = '' } = {}) {
  const ends = [source ? ` source="${xmlAttr(source)}"` : '', target ? ` target="${xmlAttr(target)}"` : ''].join('');
  const first = points[0];
  const last = points[points.length - 1];
  const middle = points.slice(1, -1).map((p) => `<mxPoint x="${r2(p.x)}" y="${r2(p.y)}"/>`).join('');
  return `<mxCell id="${xmlAttr(id)}" value="${xmlAttr(value)}" style="${xmlAttr(style)}" edge="1" parent="1"${ends}><mxGeometry relative="1" as="geometry"><mxPoint x="${r2(first.x)}" y="${r2(first.y)}" as="sourcePoint"/><mxPoint x="${r2(last.x)}" y="${r2(last.y)}" as="targetPoint"/>${middle ? `<Array as="points">${middle}</Array>` : ''}</mxGeometry></mxCell>`;
}

/** A text cell whose baseline sits at (x, y), as in the SVG. */
function textCell(id, t) {
  const size = t.size || 12;
  const w = Math.ceil(textWidth(t.text, size, !!t.bold)) + 8;
  const h = Math.ceil(size * 1.5);
  const x = t.anchor === 'middle' ? t.x - w / 2 : t.anchor === 'end' ? t.x - w + 4 : t.x - 4;
  const style = `text;html=1;${FONT}fontSize=${size};fontColor=${t.fill || '#1A1A1A'};fontStyle=${(t.bold ? 1 : 0) + (t.italic ? 2 : 0)};align=${t.anchor === 'middle' ? 'center' : t.anchor === 'end' ? 'right' : 'left'};verticalAlign=middle;spacing=0;spacingLeft=4;spacingRight=4;whiteSpace=nowrap;`;
  return vertex(id, html(t.text), style, x, t.y - size * 1.07, w, h);
}

/** One draw.io file with one page per diagram. */
export function drawioFile(pages) {
  const body = pages.map((p) => `<diagram id="${xmlAttr(p.id)}" name="${xmlAttr(p.name)}"><mxGraphModel dx="0" dy="0" grid="0" gridSize="10" guides="1" tooltips="1" connect="1" arrows="1" fold="1" page="1" pageScale="1" pageWidth="${Math.ceil(p.width)}" pageHeight="${Math.ceil(p.height)}" math="0" shadow="0"><root><mxCell id="0"/><mxCell id="1" parent="0"/>${p.cells.join('')}</root></mxGraphModel></diagram>`);
  return `<?xml version="1.0" encoding="UTF-8"?>\n<!-- Generated from docs/diagrams/class-model.json by tool/class-model/generate.mjs. Open with draw.io; see docs/diagrams/README.md. -->\n<mxfile host="hexablock tool/class-model" type="device">${body.join('')}</mxfile>\n`;
}

// ------------------------------------------------------------------ the class diagram

const ARROW = {
  triangle: 'block;endFill=0;endSize=14', open: 'open;endFill=0;endSize=10',
};

function relationStyle(type) {
  const k = RELATION[type];
  const color = type === 'bind' ? RELATION_COLOR.bind : RELATION_COLOR.strong;
  const parts = ['edgeStyle=none', 'html=1', 'rounded=0', `strokeColor=${color}`, `strokeWidth=${type === 'bind' ? 1.6 : 1.1}`];
  parts.push(`endArrow=${k.end ? ARROW[k.end] : 'none'}`);
  if (k.start === 'diamond') parts.push('startArrow=diamondThin;startFill=0;startSize=18');
  else if (k.start === 'filled-diamond') parts.push('startArrow=diamondThin;startFill=1;startSize=18');
  else parts.push('startArrow=none');
  if (k.dashed) parts.push('dashed=1;dashPattern=6 4');
  return `${parts.join(';')};`;
}

function memberHtml(line) {
  let t = html(line.text);
  if (line.abstract) t = `<i>${t}</i>`;
  if (line.static) t = `<u>${t}</u>`;
  return line.continuation ? `${'&nbsp;'.repeat(6)}${t}` : t;
}

function classCells(n, dx, dy) {
  const c = n.cls;
  const m = n.m;
  const s = m.style;
  const bx = n.x + m.box.x + dx;
  const by = n.y + m.box.y + dy;
  const id = `class:${c.name}`;
  const header = [...m.header.map((h) => `<font style="font-size:10.5px" color="${s.text}">${html(h)}</font>`), m.abstract ? `<b><i>${html(c.name)}</i></b>` : `<b>${html(c.name)}</b>`].join('<br>');
  const cells = [];
  cells.push(vertex(id, `<font color="${s.stroke}" style="font-size:10.5px">${html(s.mark)}</font> ${header}`,
    `swimlane;html=1;${FONT}fontSize=13;startSize=${m.headerHeight};fillColor=${s.fill};swimlaneFillColor=#FFFFFF;strokeColor=${s.stroke};strokeWidth=1.2;align=center;verticalAlign=top;spacingTop=2;whiteSpace=nowrap;collapsible=0;container=1;recursiveResize=0;swimlaneLine=1;`,
    bx, by, m.box.width, m.box.height));
  let y = m.headerHeight;
  m.compartments.forEach((comp, k) => {
    const h = compartmentHeight(comp);
    const value = comp.length ? `<div style="line-height:${MEMBER_LINE}px">${comp.map(memberHtml).join('<br>')}</div>` : '';
    cells.push(vertex(`${id}:${k}`, value, `text;html=1;${FONT}fontSize=11;align=left;verticalAlign=top;spacingLeft=8;spacingTop=3;whiteSpace=nowrap;overflow=visible;fillColor=none;strokeColor=${s.stroke};`, 0, y, m.box.width, h, id));
    y += h;
  });
  m.badges.forEach((b, i) => {
    cells.push(vertex(`badge:${c.name}:${i}`, html(b.text), `rounded=1;absoluteArcSize=1;arcSize=14;html=1;${FONT}fontSize=10;fillColor=${PATTERN_STYLE.fill};strokeColor=${PATTERN_STYLE.stroke};fontColor=${PATTERN_STYLE.text};align=center;verticalAlign=middle;whiteSpace=nowrap;spacing=0;`, (m.box.width - b.width) / 2, badgeTop(m, i), b.width, b.height, id));
  });
  if (m.template) {
    const tx = bx + m.box.width + TEMPLATE_OUT - m.template.width;
    cells.push(vertex(`template:${c.name}`, html(m.template.text), `rounded=0;html=1;${FONT}fontSize=10.5;dashed=1;dashPattern=4 2;fillColor=#FFFFFF;strokeColor=#333333;align=left;verticalAlign=middle;spacingLeft=4;whiteSpace=nowrap;`, tx, n.y + dy, m.template.width, m.template.height));
  }
  return cells;
}

/** The title and the legend of the class diagram, with the words and places of the SVG. */
function headerCells(scene, title) {
  const k = headerScale(scene.width);
  const at = (n) => DIAGRAM_PAD + n * k;
  return headerItems({ title, bounds: boundsOf(scene.nodes.map((n) => n.cls)) }).filter((it) => it.type !== 'text' || it.text).map((it, i) => {
    const id = `header:${i}`;
    if (it.type === 'text') return textCell(id, { ...it, x: at(it.x), y: at(it.y), size: r2(it.size * k) });
    if (it.type === 'rect') return vertex(id, '', `rounded=${it.rx ? 1 : 0};absoluteArcSize=1;arcSize=${r2(2 * (it.rx || 0) * k)};html=1;fillColor=${it.fill};strokeColor=${it.stroke};`, at(it.x), at(it.y), it.w * k, it.h * k);
    return edge(id, relationStyle(it.relation), [{ x: at(it.x), y: at(it.y) }, { x: at(it.x + it.w), y: at(it.y) }]);
  });
}

/** The class diagram as a draw.io page, with the positions of the scene and the SVG's offsets. */
export function classDiagramPage(scene, { title = '' } = {}) {
  const dx = DIAGRAM_PAD;
  const top = headerHeight(scene.width, boundsOf(scene.nodes.map((n) => n.cls)).length);
  const dy = DIAGRAM_PAD + top;
  const cells = headerCells(scene, title);
  for (const c of scene.containers) {
    const s = STYLE[c.layer] || STYLE.adapters;
    if (c.kind === 'band') {
      cells.push(vertex(c.id, html(`${s.mark}  ${c.title}`), `rounded=1;absoluteArcSize=1;arcSize=28;html=1;${FONT}fillColor=${s.band};strokeColor=${s.stroke};strokeWidth=1.5;fontSize=${TITLE_SIZE.band};fontStyle=1;fontColor=${s.text};align=left;verticalAlign=top;spacingLeft=${r2(c.titleX - c.x)};spacingTop=6;`, c.x + dx, c.y + dy, c.width, c.height));
    } else {
      cells.push(vertex(c.id, html(c.title), `rounded=1;absoluteArcSize=1;arcSize=16;html=1;${FONT}fillColor=#FFFFFF;opacity=55;strokeColor=${s.stroke};dashed=1;dashPattern=7 4;fontSize=${TITLE_SIZE.scope};fontStyle=1;fontColor=${s.text};align=left;verticalAlign=top;spacingLeft=${r2(c.titleX - c.x)};spacingTop=6;textOpacity=100;`, c.x + dx, c.y + dy, c.width, c.height));
    }
  }
  const boxes = new Map();
  for (const n of scene.nodes) {
    cells.push(...classCells(n, dx, dy));
    boxes.set(n.id, { x: n.x + n.m.box.x + dx, y: n.y + n.m.box.y + dy, w: n.m.box.width, h: n.m.box.height });
  }
  for (const e of scene.edges) {
    // A line that joins another one before its class ends there, as in the image.
    const own = scene.stretches.get(e.id);
    if (own) {
      const pts = own.points.map((p) => ({ x: p.x + dx, y: p.y + dy }));
      const anchor = (p, b, side) => `${side}X=${r2((p.x - b.x) / b.w)};${side}Y=${r2((p.y - b.y) / b.h)};${side}Dx=0;${side}Dy=0;${side}Perimeter=0;`;
      let style = relationStyle(e.rel.type);
      if (own.start) style += anchor(pts[0], boxes.get(e.source), 'exit');
      else style = style.replace(/startArrow=[^;]+/, 'startArrow=none');
      if (own.end) style += anchor(pts[pts.length - 1], boxes.get(e.target), 'entry');
      else style = style.replace(/endArrow=[^;]+/, 'endArrow=none');
      cells.push(edge(`rel:${e.id}`, style, pts, { source: own.start ? `class:${e.source}` : null, target: own.end ? `class:${e.target}` : null }));
    }
    e.labels.forEach((l, k) => {
      const color = e.rel.type === 'bind' ? RELATION_COLOR.bind : '#444444';
      cells.push(vertex(`label:${e.id}:${k}`, html(l.text), `text;html=1;${FONT}fontSize=10.5;fontColor=${color};labelBackgroundColor=#FFFFFF;align=left;verticalAlign=middle;spacing=0;spacingLeft=2;whiteSpace=nowrap;`, l.x + dx, l.y + dy, l.width, l.height));
    });
  }
  const width = Math.max(scene.width, 1900) + 2 * DIAGRAM_PAD;
  return { id: 'class-diagram', name: 'Class diagram', width, height: scene.height + top + 2 * DIAGRAM_PAD, cells };
}

// ------------------------------------------------------------------ figures (layers, extensibility)

/** A figure from figures.mjs as a draw.io page. */
export function figurePage(fig, { id, name }) {
  const cells = [];
  fig.items.forEach((it, i) => {
    const key = `${id}:${i}`;
    const dash = it.dashed ? 'dashed=1;dashPattern=8 5;' : '';
    if (it.type === 'ellipse') {
      cells.push(vertex(key, '', `ellipse;html=1;fillColor=${it.fill};strokeColor=${it.stroke};strokeWidth=${it.strokeWidth || 2};${dash}`, it.cx - it.r, it.cy - it.r, 2 * it.r, 2 * it.r));
    } else if (it.type === 'box') {
      const label = (it.lines || []).map((l) => {
        const font = `<font style="font-size:${l.size}px" color="${l.fill || '#1A1A1A'}">${html(l.text)}</font>`;
        const slanted = l.italic ? `<i>${font}</i>` : font;
        return l.bold ? `<b>${slanted}</b>` : slanted;
      }).join('<br>');
      cells.push(vertex(key, label, `rounded=1;absoluteArcSize=1;arcSize=${2 * (it.rx ?? 6)};html=1;${FONT}fillColor=${it.fill};strokeColor=${it.stroke};strokeWidth=${it.strokeWidth || 1.2};align=center;verticalAlign=middle;whiteSpace=nowrap;spacing=0;${dash}`, it.x, it.y, it.w, it.h));
    } else if (it.type === 'text') {
      cells.push(textCell(key, it));
    } else if (it.type === 'arrow') {
      const end = it.head === 'triangle' ? 'block;endFill=0;endSize=14' : it.head === 'filled' ? 'block;endFill=1;endSize=12' : it.head === 'open' ? 'open;endFill=0;endSize=10' : 'none';
      cells.push(edge(key, `edgeStyle=none;html=1;rounded=0;strokeColor=${it.color};strokeWidth=${it.width || 1.4};endArrow=${end};startArrow=none;${it.dashed ? 'dashed=1;dashPattern=7 5;' : ''}`, it.points));
    }
  });
  return { id, name, width: fig.width, height: fig.height, cells };
}
