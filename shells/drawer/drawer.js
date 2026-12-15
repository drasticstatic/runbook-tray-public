/* The drawer: draws window.MENU (menu.json v1, see CONTRACT.md). Read only: it never runs anything.
   Text goes in through textContent, never innerHTML: the menu is data, not markup. */
(function () {
  'use strict';
  var M = window.MENU;
  /* A demo (demo/menu.js) adds window.DRAWER_DEMO: a note to show, and for each entry the words of what the tray would
     run. The drawer still runs nothing; it only shows those words. */
  var DEMO = window.DRAWER_DEMO && typeof window.DRAWER_DEMO === 'object' ? window.DRAWER_DEMO : null;
  var $ = function (id) { return document.getElementById(id); };
  var SVGNS = 'http://www.w3.org/2000/svg';

  /* ---------- tiny DOM helpers ---------- */
  function h(tag, attrs) {
    var e = document.createElement(tag);
    if (attrs) for (var k in attrs) {
      var v = attrs[k];
      if (v == null || v === false) continue;
      if (k === 'class') e.className = v;
      else if (k === 'text') e.textContent = v;
      else if (k === 'style') for (var s in v) e.style.setProperty(s, v[s]);
      else if (k.slice(0, 2) === 'on') e.addEventListener(k.slice(2), v);
      else e.setAttribute(k, v === true ? '' : v);
    }
    for (var i = 2; i < arguments.length; i++) add(e, arguments[i]);
    return e;
  }
  function add(e, c) {
    if (c == null || c === false) return;
    if (Array.isArray(c)) c.forEach(function (x) { add(e, x); });
    else e.appendChild(typeof c === 'string' ? document.createTextNode(c) : c);
  }
  function svg(tag, attrs) {
    var e = document.createElementNS(SVGNS, tag);
    for (var k in attrs || {}) e.setAttribute(k, attrs[k]);
    for (var i = 2; i < arguments.length; i++) if (arguments[i]) e.appendChild(arguments[i]);
    return e;
  }

  /* ---------- icons: inline SVG, drawn here (24 x 24, stroked) ---------- */
  var P = {
    good: '<circle cx="12" cy="12" r="10"/><path d="m8.5 12.5 2.5 2.5 4.5-5"/>',
    look: '<path d="m21.7 18-8-14a2 2 0 0 0-3.4 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.7-3z"/><path d="M12 9v4M12 17h.01"/>',
    bad: '<circle cx="12" cy="12" r="10"/><path d="m15 9-6 6m0-6 6 6"/>',
    off: '<circle cx="12" cy="12" r="10"/><path d="M8 12h8"/>',
    unknown: '<circle cx="12" cy="12" r="10"/><path d="M9.1 9a3 3 0 0 1 5.8 1c0 2-3 3-3 3M12 17h.01"/>',
    now: '<path d="M22 12h-4l-3 9L9 3l-3 9H2"/>',
    machine: '<rect x="5" y="5" width="14" height="14" rx="2"/><rect x="9" y="9" width="6" height="6"/><path d="M9 2v3M15 2v3M9 19v3M15 19v3M2 9h3M2 15h3M19 9h3M19 15h3"/>',
    jobs: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
    accounts: '<path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
    connections: '<path d="M10 13a5 5 0 0 0 7.5.5l3-3a5 5 0 0 0-7-7l-1.7 1.7"/><path d="M14 11a5 5 0 0 0-7.5-.5l-3 3a5 5 0 0 0 7 7l1.7-1.7"/>',
    actions: '<path d="M13 2 3 14h9l-1 8 10-12h-9z"/>',
    play: '<circle cx="12" cy="12" r="10"/><path d="m10 8 6 4-6 4z"/>',
    open: '<path d="M15 3h6v6M10 14 21 3M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
    chev: '<path d="m9 6 6 6-6 6"/>',
    down: '<path d="m6 9 6 6 6-6"/>',
    eye: '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    pointer: '<path d="m4 4 7.1 16.1 2.4-6.6 6.6-2.4z"/>',
    logo: '<path d="M4 6h10M4 12h16M4 18h7"/><path d="m16 17 2 2 3.5-4"/>'
  };
  function icon(name, cls) {
    var d = h('span', { class: cls || 'ico', 'aria-hidden': 'true' });
    d.innerHTML = '<svg viewBox="0 0 24 24">' + (P[name] || P.unknown) + '</svg>'; /* constant strings above only */
    return d;
  }
  var stateIcon = function (s, pulse) { var e = icon(P[s] ? s : 'unknown', 'sico'); if (pulse && (s === 'look' || s === 'bad')) e.firstChild.classList.add('pulse'); if (pulse && (s === 'look' || s === 'bad')) e.classList.add('pulse'); return e; };

  /* ---------- the empty case ---------- */
  if (!M || typeof M !== 'object' || !Array.isArray(M.items)) {
    $('app').replaceChildren(h('div', { class: 'emptystate' }, h('h2', { text: 'No menu to draw yet' }),
      h('p', { text: 'The drawer draws sample/menu.js, which is copied from the tray’s live menu.json. Make it with:' }),
      h('code', { text: 'sh shells/drawer/make-sample.sh' }),
      h('p', { text: 'Or open demo/index.html beside this page: the drawer with the first tray’s menu.' })));
    return;
  }

  /* ---------- words and numbers ---------- */
  var STATES = ['good', 'look', 'bad', 'off', 'unknown'];
  var STATE_WORD = { good: 'Good', look: 'Look', bad: 'Bad', off: 'Off', unknown: 'Not checked' };
  var str = function (v) { return v == null ? '' : String(v); };
  var pct = function (v) { return Math.round(Math.max(0, Math.min(1, +v || 0)) * 100); };
  var stateOf = function (it) { return STATES.indexOf(it.state) >= 0 ? it.state : (it.tint === 'green' ? 'good' : it.tint === 'amber' ? 'look' : it.tint === 'red' ? 'bad' : 'unknown'); };
  var splitDetail = function (s) { return str(s).split(' · ').map(function (x) { return x.trim(); }).filter(Boolean); };
  var clock = function (epoch) { var d = new Date(epoch * 1000); return d.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', second: '2-digit' }); };

  /* Demo-safe: paths, addresses and account names are wrapped, and a body class blurs them. */
  var SENSITIVE = /((?:~|\/Users|\/Volumes|\/private|\/opt|\/Library)\/[^\s,;)·]+|[\w.+-]+@[\w-]+\.[\w.-]+|https?:\/\/[^\s,;)·]+)/g;
  function safe(text, all) {
    text = str(text);
    if (all) return h('span', { class: 'blur' }, text);
    var out = [], last = 0, m;
    SENSITIVE.lastIndex = 0;
    while ((m = SENSITIVE.exec(text))) {
      if (m.index > last) out.push(text.slice(last, m.index));
      out.push(h('span', { class: 'blur', text: m[0] }));
      last = m.index + m[0].length;
    }
    if (!out.length) return text;
    if (last < text.length) out.push(text.slice(last));
    return out;
  }

  /* ---------- sort the menu into tabs ---------- */
  var TABS = [
    { id: 'now', name: 'Now', icon: 'now' }, { id: 'machine', name: 'Machine', icon: 'machine' }, { id: 'jobs', name: 'Jobs', icon: 'jobs' },
    { id: 'accounts', name: 'Accounts', icon: 'accounts' }, { id: 'connections', name: 'Connections', icon: 'connections' }, { id: 'actions', name: 'Actions', icon: 'actions' }
  ];
  var route = function (title) {
    title = str(title).toLowerCase();
    if (/mcp|connection|server/.test(title)) return 'connections';
    if (/inactiv|account|clock/.test(title)) return 'accounts';
    if (/this mac|your mac|machine|memory|swap|cpu|processor|disk|holding/.test(title)) return 'machine';
    if (/job|schedul|check|backup/.test(title)) return 'jobs';
    return null;
  };
  var content = {}, lead = null;
  TABS.forEach(function (t) { content[t.id] = []; });
  (function () {
    var cur = 'jobs', seenHeader = false;
    M.items.forEach(function (it) {
      if (!it || typeof it !== 'object') return;
      var k = it.kind;
      if (k === 'separator') return;
      if (k === 'header') { cur = route(it.title) || cur; seenHeader = true; content[cur].push(it); return; }
      if (k === 'info' && !seenHeader && !lead) { lead = it; return; }
      if (k === 'action') { content.actions.push(it); return; }
      if (k === 'meter' || k === 'parts' || k === 'swatch' || k === 'spark') { content.machine.push(it); return; }
      if (k === 'group') { content[route(it.title) || cur].push(it); return; }
      content[cur].push(it); /* info, and any kind the drawer does not know yet */
    });
  })();

  /* every row that carries a state, with where it sits */
  function leaves(items, crumbs, out) {
    (items || []).forEach(function (it) {
      if (!it) return;
      if (it.kind === 'info') out.push({ it: it, crumbs: crumbs });
      else if (it.kind === 'group') leaves(it.items, crumbs.concat(str(it.title)), out);
    });
    return out;
  }
  var tabLeaves = {}, allLeaves = [];
  TABS.forEach(function (t) { tabLeaves[t.id] = leaves(content[t.id], [], []); allLeaves = allLeaves.concat(tabLeaves[t.id]); });
  if (lead) lead = Object.assign({}, lead);
  var tally = {}; STATES.forEach(function (s) { tally[s] = 0; });
  allLeaves.forEach(function (l) { tally[stateOf(l.it)]++; });
  var worst = tally.bad ? 'bad' : tally.look ? 'look' : lead ? stateOf(lead) : 'good';
  var worstOf = function (arr) { var w = null; arr.forEach(function (l) { var s = stateOf(l.it); if (s === 'bad') w = 'bad'; else if (s === 'look' && w !== 'bad') w = 'look'; }); return w; };

  /* ---------- selection and the side pane ---------- */
  var selected = null, selNode = null;
  function select(rec, node) {
    if (selNode) selNode.classList.remove('sel');
    selected = rec; selNode = node;
    if (node) node.classList.add('sel');
    renderPane();
  }
  function bindSelect(node, it, crumbs, sens) { node.addEventListener('click', function () { select({ it: it, crumbs: crumbs || [], sens: !!sens }, node); }); return node; }

  function sparkSvg(values, big) {
    var v = (values || []).map(Number).filter(isFinite);
    if (v.length < 2) return null;
    var lo = Math.min.apply(null, v), hi = Math.max.apply(null, v), span = hi - lo || 1, W = 300, Hh = 60;
    var pts = v.map(function (x, i) { return [i / (v.length - 1) * W, Hh - 4 - (x - lo) / span * (Hh - 8)]; });
    var line = pts.map(function (p, i) { return (i ? 'L' : 'M') + p[0].toFixed(1) + ' ' + p[1].toFixed(1); }).join(' ');
    var last = pts[pts.length - 1];
    var s = svg('svg', { viewBox: '0 0 ' + W + ' ' + Hh, preserveAspectRatio: 'none', 'class': big ? 'big' : '' },
      svg('path', { 'class': 'area', d: line + ' L' + W + ' ' + Hh + ' L0 ' + Hh + ' Z' }), svg('path', { 'class': 'line', d: line }));
    return { svg: s, lo: lo, hi: hi, last: last };
  }

  function renderPane() {
    var pane = $('pane');
    if (!selected) {
      var calm = h('div', { class: 'empty' }, icon('pointer'), h('strong', { text: 'Details appear here' }),
        h('span', { text: 'Click any row. Nothing pops up over what you are reading, so screenshots stay clean.' }));
      if (DEMO) calm = h('div', { class: 'empty demo-note' }, h('strong', { text: str(DEMO.title || 'A demo') }),
        (DEMO.lines || []).map(function (l) { return h('span', { text: str(l) }); }),
        h('span', { text: 'Click any row or button to see its details here.' }),
        DEMO.back && DEMO.back.href ? h('a', { href: str(DEMO.back.href), text: str(DEMO.back.text || 'Back') }) : null);
      pane.replaceChildren(calm);
      return;
    }
    var it = selected.it, kind = it.kind, st = kind === 'meter' ? null : stateOf(it);
    var box = h('div', null);
    var eyebrow = h('div', { class: 'eyebrow' }, st ? stateIcon(st) : icon(kind === 'action' ? 'actions' : 'machine', 'sico'),
      kind === 'info' || kind === 'group' ? STATE_WORD[st] : kind);
    if (st) box.setAttribute('data-state', st);
    box.appendChild(eyebrow);
    box.appendChild(h('h2', null, safe(it.title || it.name || '(untitled)', selected.sens)));
    box.appendChild(h('div', { class: 'path', text: selected.crumbs.length ? selected.crumbs.join('  ›  ') : TABS.filter(function (t) { return content[t.id].indexOf(it) >= 0; }).map(function (t) { return t.name; }).join('') }));
    if (kind === 'meter') {
      box.appendChild(h('div', { class: 'bigv', 'data-tint': it.tint || 'blue' }, pct(it.value) + '%'));
      box.appendChild(meterBar(it));
    }
    if (kind === 'spark') {
      var sp = sparkSvg(it.values, true);
      if (sp) { var w = h('div', { 'data-tint': it.tint || 'blue', class: 'spark', style: { padding: '0' } }, sp.svg); box.appendChild(w);
        box.appendChild(h('div', { class: 'note', text: 'low ' + pct(sp.lo) + '%  ·  high ' + pct(sp.hi) + '%  ·  ' + it.values.length + ' points' })); }
    }
    if (kind === 'parts' || (kind === 'group' && it.parts)) box.appendChild(stack(it.parts));
    var lines = splitDetail(it.subtitle);
    if (lines.length) box.appendChild(h('ul', null, lines.map(function (l) { return h('li', null, safe(l, selected.sens && kind !== 'info' ? false : false)); })));
    if (kind === 'group' && it.items) box.appendChild(h('div', { class: 'note', style: { 'margin-top': '12px' }, text: it.items.length + ' rows inside' }));
    if (kind === 'action') {
      box.appendChild(h('div', { class: 'callbox' }, h('span', { text: it.enabled === false ? 'Not available right now.' : 'Would call, once a host is wired in:' }),
        h('code', { text: 'act ' + str(it.id) }), h('span', { text: 'The drawer is read only. It shows the id; the core runs it.' })));
      if (DEMO && DEMO.runs && DEMO.runs[it.id]) box.appendChild(h('div', { class: 'callbox' }, h('span', { text: 'In the tray, choosing it runs:' }),
        h('code', null, safe(DEMO.runs[it.id])), h('span', { text: 'This is a demo: nothing runs from this page.' })));
    }
    if (kind !== 'info' && kind !== 'group' && kind !== 'meter' && kind !== 'spark' && kind !== 'action' && kind !== 'parts' && kind !== 'swatch')
      box.appendChild(h('div', { class: 'note', text: 'The drawer does not know the kind “' + str(kind) + '” yet, so it shows only its words.' }));
    box.appendChild(h('div', { class: 'hint', text: 'Esc clears this pane.' }));
    pane.replaceChildren(box);
  }

  /* ---------- pieces ---------- */
  function meterBar(it) { return h('div', { class: 'bar', 'data-tint': it.tint || 'blue' }, h('i', { style: { width: pct(it.value) + '%' } })); }
  function stack(parts) {
    var list = (parts || []).filter(function (p) { return p && +p.value > 0; });
    var total = list.reduce(function (a, p) { return a + +p.value; }, 0) || 1, norm = total > 1 ? total : 1;
    return h('div', { class: 'stack', title: '' }, list.map(function (p) {
      return h('i', { class: 'pc', style: { flex: (+p.value / norm) + ' 1 0', '--cl': p.light || '#888', '--cd': p.dark || p.light || '#888' } });
    }));
  }
  function rowInfo(it, crumbs, sens) {
    var st = stateOf(it), d = str(it.subtitle);
    var row = h('button', { class: 'row' + (d ? '' : ' nodet'), type: 'button', 'data-state': st },
      stateIcon(st, true),
      h('span', { class: 't' }, safe(it.title, sens)),
      h('span', { class: 'r' }, ''),
      icon('chev', 'ico go'),
      h('span', { class: 'd' }, safe(splitDetail(d)[0] || '', false)));
    if (it.symbol === 'questionmark.circle' && st === 'unknown') row.title = '';
    return bindSelect(row, it, crumbs, sens);
  }
  function rowMeter(it, crumbs) {
    var r = h('button', { class: 'mrow', type: 'button', 'data-tint': it.tint || 'grey' },
      h('span', { class: 't', text: str(it.title) }), meterBar(it), h('span', { class: 'v', text: str(it.subtitle) || pct(it.value) + '%' }));
    return bindSelect(r, it, crumbs);
  }
  function swatchRow(it, crumbs) {
    var r = h('button', { class: 'swatch', type: 'button' }, h('i', { class: 'dot', style: { '--cl': it.light || '#888', '--cd': it.dark || it.light || '#888' } }),
      h('span', { class: 't', text: str(it.title) }), h('span', { class: 'd', text: splitDetail(it.subtitle)[0] || '' }));
    return bindSelect(r, it, crumbs);
  }
  function sparkCard(it, crumbs) {
    var sp = sparkSvg(it.values, false);
    var b = h('button', { class: 'spark', type: 'button', 'data-tint': it.tint || 'blue' }, sp ? sp.svg : h('div', { class: 'note', text: 'not enough points yet' }),
      h('div', { class: 'd', text: splitDetail(it.subtitle)[0] || '' }));
    return bindSelect(b, it, crumbs);
  }
  function meterTile(it, crumbs) {
    var b = h('button', { class: 'mtile', type: 'button', 'data-tint': it.tint || 'blue' },
      h('div', { class: 'h' }, h('span', { text: str(it.title) })),
      h('div', { class: 'big' }, String(pct(it.value)), h('small', { text: '%' })), meterBar(it),
      h('div', { class: 'd', text: str(it.subtitle) }));
    return bindSelect(b, it, crumbs);
  }
  function actionCard(it) {
    var on = it.enabled !== false;
    var glyph = /arrow|up\.right/.test(str(it.symbol)) ? 'open' : 'play';
    var b = h('button', { class: 'act' + (on ? '' : ' off'), type: 'button' },
      h('div', { class: 'top' }, icon(glyph), h('div', { class: 't' }, safe(it.title))),
      h('div', { class: 'd' }, safe(splitDetail(it.subtitle)[0] || '')),
      h('span', { class: 'idtag', text: 'act ' + str(it.id) }));
    return bindSelect(b, it, []);
  }

  function groupCard(g, crumbs, sens) {
    var st = stateOf(g), kids = g.items || [], path = crumbs.concat(str(g.title));
    var gsens = sens || /inactiv|account/i.test(str(g.title));
    var card = h('section', { class: 'card', 'data-state': st });
    var head = h('button', { class: 'card-head click', type: 'button' }, g.state || g.symbol ? stateIcon(st) : null, h('h3', { text: str(g.title) }),
      h('span', { class: 'sub' }, safe(str(g.subtitle))), icon('down', 'ico chev'));
    head.addEventListener('click', function () { card.classList.toggle('closed'); select({ it: g, crumbs: crumbs, sens: false }, head); });
    card.appendChild(head);
    var infoKids = kids.filter(function (k) { return k && k.kind === 'info'; });
    var body = h('div', { class: 'card-body' });
    if (g.parts && !kids.some(function (k) { return k && k.kind === 'parts'; })) body.appendChild(stack(g.parts));
    if (infoKids.length > 8) {
      var counts = {}; infoKids.forEach(function (k) { var s = stateOf(k); counts[s] = (counts[s] || 0) + 1; });
      var bar = h('div', { class: 'filters' });
      var active = null;
      var apply = function () { body.querySelectorAll('.row').forEach(function (r) { r.style.display = !active || r.getAttribute('data-state') === active ? '' : 'none'; }); };
      STATES.forEach(function (s) {
        if (!counts[s]) return;
        var c = h('button', { class: 'chip', type: 'button', 'data-state': s, 'aria-pressed': 'false' }, stateIcon(s), counts[s] + ' ' + STATE_WORD[s].toLowerCase());
        c.addEventListener('click', function () { active = active === s ? null : s; bar.querySelectorAll('.chip').forEach(function (x) { x.setAttribute('aria-pressed', String(x === c && !!active)); }); apply(); });
        bar.appendChild(c);
      });
      card.insertBefore(bar, head.nextSibling);
    }
    kids.forEach(function (k) { var n = entry(k, path, gsens, true); if (n) body.appendChild(n); });
    card.appendChild(body);
    return card;
  }

  /* one entry, whatever its kind; a kind the drawer does not know is drawn plainly, never dropped */
  function entry(it, crumbs, sens, inGroup) {
    if (!it || typeof it !== 'object') return null;
    switch (it.kind) {
      case 'separator': return null;
      case 'header': return h('div', { class: 'section-label', text: str(it.title) });
      case 'info': return rowInfo(it, crumbs, sens);
      case 'group': return groupCard(it, crumbs, sens);
      case 'meter': return inGroup ? rowMeter(it, crumbs) : meterTile(it, crumbs);
      case 'parts': return stack(it.parts);
      case 'swatch': return swatchRow(it, crumbs);
      case 'spark': return h('section', { class: 'card' }, h('div', { class: 'card-head' }, h('h3', { text: str(it.title) })), sparkCard(it, crumbs));
      case 'action': return actionCard(it);
      default:
        return bindSelect(h('div', { class: 'unknown-kind', role: 'button', tabindex: '0', text: 'Unknown kind “' + str(it.kind) + '”' + (it.title ? ': ' + str(it.title) : '') }), it, crumbs);
    }
  }

  /* ---------- the tabs ---------- */
  function heroCard() {
    var gauge = M.bar && typeof M.bar.gauge === 'number' ? M.bar.gauge : null;
    var gm = null;
    M.items.forEach(function (i) { if (i && i.kind === 'meter' && gauge != null && Math.abs(+i.value - gauge) < 0.002) gm = i; });
    var headline = lead ? str(lead.title) : (worst === 'good' ? 'All clear' : 'Something needs a look');
    var hero = h('section', { class: 'card hero', 'data-state': worst, 'data-tint': (M.bar && M.bar.tint) || 'blue' });
    if (gauge != null) {
      var C = 2 * Math.PI * 52, val = svg('circle', { 'class': 'val', cx: 66, cy: 66, r: 52, 'stroke-dasharray': C.toFixed(1), 'stroke-dashoffset': C.toFixed(1) });
      hero.appendChild(h('div', { class: 'ring' }, svg('svg', { viewBox: '0 0 132 132' }, svg('circle', { 'class': 'trk', cx: 66, cy: 66, r: 52 }), val),
        h('div', { class: 'mid' }, h('div', { class: 'pct' }, String(pct(gauge)), h('small', { text: '%' })), h('div', { class: 'lbl', text: gm ? str(gm.title) : 'gauge' }))));
      requestAnimationFrame(function () { requestAnimationFrame(function () { val.setAttribute('stroke-dashoffset', (C * (1 - Math.max(0, Math.min(1, gauge)))).toFixed(1)); }); });
    } else hero.style.gridTemplateColumns = '1fr';
    hero.appendChild(h('div', null, h('div', { class: 'eyebrow' }, stateIcon(worst), worst === 'good' ? 'All good' : worst === 'bad' ? 'Needs action' : 'Needs a look'),
      h('h1', null, safe(headline)), lead && lead.subtitle ? h('p', null, safe(lead.subtitle)) : null));
    return hero;
  }
  function tallyRow() {
    return h('div', { class: 'tally' }, STATES.map(function (s) {
      return h('div', { class: 'tile' + (tally[s] ? '' : ' zero'), 'data-state': s }, h('div', { class: 'n', text: String(tally[s]) }), h('div', { class: 'k' }, stateIcon(s), STATE_WORD[s]));
    }));
  }
  function attention() {
    var list = allLeaves.filter(function (l) { var s = stateOf(l.it); return s === 'look' || s === 'bad'; });
    var card = h('section', { class: 'card' }, h('div', { class: 'card-head' }, h('h3', { text: 'Needs a look' }), h('span', { class: 'sub', text: list.length ? list.length + ' to read' : 'nothing' })));
    var body = h('div', { class: 'card-body' });
    if (!list.length) body.appendChild(h('div', { class: 'note', style: { padding: '8px 10px 14px' }, text: 'Everything the check can see is fine.' }));
    list.forEach(function (l) {
      var sens = /inactiv|account/i.test(l.crumbs.join(' '));
      var r = rowInfo(l.it, l.crumbs, sens);
      if (l.crumbs.length) r.querySelector('.r').textContent = l.crumbs[l.crumbs.length - 1];
      body.appendChild(r);
    });
    card.appendChild(body);
    return card;
  }
  function renderNow() {
    var st = $('stage'), mini = M.items.filter(function (i) { return i && i.kind === 'meter'; });
    st.appendChild(heroCard()); st.appendChild(tallyRow()); st.appendChild(attention());
    if (mini.length) {
      st.appendChild(h('div', { class: 'section-label', text: 'This Mac, at a glance' }));
      st.appendChild(h('div', { class: 'tiles' }, mini.map(function (m) { return meterTile(m, []); })));
    }
  }

  /* ---------- the Accounts timeline: today on the left, each account's last safe day as a bar ---------- */
  var MONTHS = { Jan: 0, Feb: 1, Mar: 2, Apr: 3, May: 4, Jun: 5, Jul: 6, Aug: 7, Sep: 8, Oct: 9, Nov: 10, Dec: 11 };
  var DAYMS = 86400000;
  function dayStart(ms) { var d = new Date(ms); return new Date(d.getFullYear(), d.getMonth(), d.getDate()); }
  /* what the core wrote in the row's subtitle: "trade by Mon Dec 7, 2 days left", "trade TODAY, Mon Dec 7",
     "missed: the last safe day was Mon Dec 7", or "no date in the ledger yet". Read, never guessed. */
  function clockOf(it, today) {
    var d = str(it.subtitle), m, left = null, label = '';
    if ((m = /trade by (\w{3}) (\w{3}) (\d+), (\d+) days? left/.exec(d))) { left = +m[4]; label = m[1] + ' ' + m[2] + ' ' + m[3]; }
    else if ((m = /trade TODAY, (\w{3}) (\w{3}) (\d+)/.exec(d))) { left = 0; label = m[1] + ' ' + m[2] + ' ' + m[3]; }
    else if ((m = /last safe day was (\w{3}) (\w{3}) (\d+)/.exec(d)) && MONTHS[m[2]] != null) {
      var dt = new Date(today.getFullYear(), MONTHS[m[2]], +m[3]);
      if (dt - today > 180 * DAYMS) dt = new Date(today.getFullYear() - 1, MONTHS[m[2]], +m[3]);
      left = Math.round((dt - today) / DAYMS); label = m[1] + ' ' + m[2] + ' ' + m[3];
    }
    return { it: it, left: left, label: label, name: str(it.title), state: stateOf(it) };
  }
  function timelineCard() {
    var g = content.accounts.filter(function (x) { return x && x.kind === 'group' && /inactiv/i.test(str(x.title)); })[0];
    if (!g || !(g.items || []).length) return null;
    var today = dayStart(M.epoch ? M.epoch * 1000 : Date.now());
    var rows = g.items.filter(function (k) { return k && k.kind === 'info'; }).map(function (k) { return clockOf(k, today); });
    var dated = rows.filter(function (r) { return r.left != null; }).sort(function (a, b) { return a.left - b.left; });
    var undated = rows.filter(function (r) { return r.left == null; });
    var far = dated.reduce(function (mx, r) { return Math.max(mx, r.left); }, 0), early = dated.reduce(function (mn, r) { return Math.min(mn, r.left); }, 0);
    var span = Math.max(14, Math.ceil((far + 2) / 7) * 7), lo = Math.min(0, early - 1);   /* a missed day draws left of today */
    var total = span - lo, X = function (d) { return ((d - lo) / total * 100).toFixed(2) + '%'; };
    var card = h('section', { class: 'card tl' }, h('div', { class: 'card-head' }, h('h3', { text: 'Inactivity timeline' }),
      h('span', { class: 'sub', text: dated.length + ' dated · ' + undated.length + ' waiting for a date' })));
    var body = h('div', { class: 'card-body tl-body' });
    var axis = h('div', { class: 'tl-axis' });
    for (var d = Math.ceil(lo / 7) * 7; d <= span; d += 7) {
      var when = new Date(today.getTime() + d * DAYMS);
      axis.appendChild(h('span', { class: 'tick' + (d === 0 ? ' now' : ''), style: { left: X(d) },
        text: d === 0 ? 'today' : when.toLocaleDateString(undefined, { month: 'short', day: 'numeric' }) }));
    }
    body.appendChild(h('div', { class: 'tl-row tl-head' }, h('span', {}), axis));
    var line = function (r) {
      var track = h('div', { class: 'tl-track' });
      var ticks = []; for (var t = Math.ceil(lo / 7) * 7; t <= span; t += 7) ticks.push(t);
      ticks.forEach(function (t) { track.appendChild(h('i', { class: 'grid' + (t === 0 ? ' now' : ''), style: { left: X(t) } })); });
      var txt;
      if (r.left != null) {
        var a = Math.min(0, r.left), b = Math.max(0, r.left);
        track.appendChild(h('b', { class: 'bar', style: { left: X(a), width: ((b - a) / total * 100).toFixed(2) + '%' } }));
        track.appendChild(h('b', { class: 'end', style: { left: X(r.left) } }));
        txt = (r.left < 0 ? 'late ' + (-r.left) + 'd' : r.left === 0 ? 'today' : r.left + 'd') + ' · ' + r.label;
      } else { track.appendChild(h('b', { class: 'nodate', style: { left: X(0) } })); txt = 'no date yet'; }
      var row = h('button', { class: 'tl-row', type: 'button', 'data-state': r.state },
        h('span', { class: 'who' }, safe(r.name, true)), track, h('span', { class: 'when', text: txt }));
      return bindSelect(row, r.it, [str(g.title)], true);
    };
    dated.forEach(function (r) { body.appendChild(line(r)); });
    undated.forEach(function (r) { body.appendChild(line(r)); });
    body.appendChild(h('p', { class: 'note', text: 'Each bar runs from today to the last safe day. Dates come from the ledger; an account with no date is listed, never guessed.' }));
    card.appendChild(body);
    return card;
  }
  function renderList(id, why) {
    var st = $('stage'), items = content[id], run = [];
    if (id === 'machine') { /* the meters sit together as tiles, then the rest in menu order */
      var k = function (x) { return x.kind === 'header' ? 0 : x.kind === 'meter' ? 1 : 2; };
      items = items.map(function (x, i) { return [x, i]; }).sort(function (a, b) { return k(a[0]) - k(b[0]) || a[1] - b[1]; }).map(function (p) { return p[0]; });
    }
    if (id === 'accounts') { var tl = timelineCard(); if (tl) st.appendChild(tl); }
    if (!items.length) { st.appendChild(h('div', { class: 'emptystate', text: why || 'Nothing in this menu belongs here.' })); return; }
    var flush = function () { if (run.length) { st.appendChild(h('div', { class: 'tiles' }, run.map(function (m) { return meterTile(m, []); }))); run = []; } };
    var loose = null;
    var flushLoose = function () { if (loose) { st.appendChild(loose.card); loose = null; } };
    items.forEach(function (it) {
      if (id === 'machine' && it.kind === 'meter') { flushLoose(); run.push(it); return; }
      flush();
      if (it.kind === 'header') { flushLoose(); st.appendChild(h('div', { class: 'section-label', text: str(it.title) })); return; }
      if (it.kind === 'info' || it.kind === 'meter' || it.kind === 'swatch' || it.kind === 'parts') { /* loose rows share one card */
        if (!loose) { var body = h('div', { class: 'card-body', style: { 'padding-top': '8px' } }); loose = { card: h('section', { class: 'card' }, body), body: body }; }
        var n = entry(it, [], id === 'accounts', true); if (n) loose.body.appendChild(n); return;
      }
      flushLoose();
      var node = entry(it, [], id === 'accounts', false);
      if (node) st.appendChild(node);
    });
    flush(); flushLoose();
  }
  function renderActions() {
    var st = $('stage');
    st.appendChild(h('p', { class: 'note', text: 'Read only for now: each button shows the id it would call. No host is wired in.' }));
    var g = h('div', { class: 'actions' });
    content.actions.forEach(function (a) { var n = entry(a, [], false, false); if (n) g.appendChild(n); });
    if (!content.actions.length) g.appendChild(h('div', { class: 'emptystate', text: 'No actions in this menu.' }));
    st.appendChild(g);
  }

  var current = null;
  function show(id) {
    if (!content[id]) id = 'now';
    current = id; selected = null; selNode = null;
    try { history.replaceState(null, '', '#' + id); } catch (e) { /* file:// may refuse */ }
    document.querySelectorAll('.tab').forEach(function (t) { t.setAttribute('aria-selected', String(t.dataset.id === id)); });
    var stage = $('stage'); stage.replaceChildren();
    stage.style.animation = 'none'; void stage.offsetWidth; stage.style.animation = '';
    if (id === 'now') renderNow(); else if (id === 'actions') renderActions();
    else renderList(id, { machine: 'No meters in this menu. "machine": true in a config adds memory, swap, processor and disk here.', accounts: 'No rows with deadlines in this menu. A group whose name holds “account” or “clock” lands here.', connections: 'No connections in this menu. A group whose name holds “server” or “connection” lands here.', jobs: 'No jobs in this menu. A group whose name holds “job”, “check” or “backup” lands here.' }[id]);
    renderPane();
  }

  /* ---------- the frame: top bar, rail, demo-safe ---------- */
  $('brandName').textContent = str(M.name || 'Runbook');
  $('logo').appendChild(icon('logo', null)); $('logo').firstChild.style.cssText = 'display:block;width:18px;height:18px'; $('logo').firstChild.firstChild.style.cssText = 'stroke:#fff;width:18px;height:18px';
  document.title = str(M.name || 'Runbook') + ': the drawer';
  var top = $('topState');
  top.appendChild(h('span', { class: 'chip', 'data-state': worst }, stateIcon(worst), (M.bar && M.bar.text ? (worst === 'good' ? 'all good' : M.bar.text + ' need a look') : worst === 'good' ? 'all good' : 'look')));
  STATES.forEach(function (s) { if (tally[s] && s !== 'good') top.appendChild(h('span', { class: 'chip plain' }, tally[s] + ' ' + STATE_WORD[s].toLowerCase())); });
  var age = M.epoch ? Math.round(Date.now() / 1000 - M.epoch) : null;
  var stale = age != null && M.stale_after && age > M.stale_after;
  if (DEMO) { /* a demo is kept as it was: say so, instead of how old it is */
    $('snap').appendChild(h('span', { class: 'chip', 'data-state': 'off', text: 'demo' }));
    $('snap').appendChild(h('span', { text: str(DEMO.rendered || 'a fixed menu') }));
    stale = false; age = null;
  } else {
  $('snap').appendChild(h('span', { class: 'chip', 'data-state': stale ? 'look' : 'good', text: stale ? 'snapshot' : 'fresh' }));
  $('snap').appendChild(h('span', { text: M.epoch ? 'checked ' + clock(M.epoch) + (age != null && age > 90 ? ' · ' + (age > 3600 ? Math.round(age / 3600) + ' h' : Math.round(age / 60) + ' min') + ' ago' : '') : 'no time in this menu' }));
  if (stale) $('snap').appendChild(h('span', { class: 'refresh-how', text: ' · to refresh, choose "Open the drawer" in the menu' }));
  }

  var rail = $('rail');
  TABS.forEach(function (t, i) {
    var w = t.id === 'now' ? worst : worstOf(tabLeaves[t.id]);
    var n = t.id === 'now' ? tally.look + tally.bad : tabLeaves[t.id].filter(function (l) { var s = stateOf(l.it); return s === 'look' || s === 'bad'; }).length;
    var b = h('button', { class: 'tab', type: 'button', role: 'tab', 'data-id': t.id, 'aria-selected': 'false' }, icon(t.icon), h('span', { text: t.name }),
      n ? h('span', { class: 'badge', 'data-state': w || 'look', text: String(n) }) : null,
      t.id === 'actions' && content.actions.length ? h('span', { class: 'key', text: String(content.actions.length) }) : h('span', { class: 'key', text: String(i + 1) }));
    b.addEventListener('click', function () { show(t.id); });
    rail.appendChild(b);
  });

  var tog = $('demoToggle');
  $('demoIcon').appendChild(icon('eye', null)); $('demoIcon').firstChild.style.cssText = 'display:block;width:15px;height:15px';
  var setDemo = function (on) { document.body.classList.toggle('demo', on); tog.setAttribute('aria-pressed', String(on)); try { localStorage.setItem('drawer-demo', on ? '1' : '0'); } catch (e) { /* ignore */ } };
  tog.addEventListener('click', function () { setDemo(!document.body.classList.contains('demo')); });
  try { if (localStorage.getItem('drawer-demo') === '1') setDemo(true); } catch (e) { /* ignore */ }

  document.addEventListener('keydown', function (e) {
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    if (e.key === 'Escape') { if (selNode) selNode.classList.remove('sel'); selected = null; selNode = null; renderPane(); }
    else if (/^[1-6]$/.test(e.key)) show(TABS[+e.key - 1].id);
    else if (e.key === 'd') setDemo(!document.body.classList.contains('demo'));
  });

  show((location.hash || '').slice(1) || 'now');
})();
