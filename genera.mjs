// Legge i log locali di Claude Code, Codex e Gemini CLI e genera dashboard.html e riepilogo.json (per il widget). Nessun dato esce dal PC.
import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import rl from 'node:readline'; import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';
const QUI = path.dirname(fileURLToPath(import.meta.url)), CASA = os.homedir();
const giorno = t => { const d = new Date(t), p = n => String(n).padStart(2, '0'); return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`; }; // ora locale

function nomeProgetto(cwd) {
  if (!cwd) return 'Sconosciuto';
  if (/scratch-workspaces/i.test(cwd)) return 'Claude Desktop (senza cartella)';
  if (/[\\/]AppData[\\/]Local[\\/]Temp/i.test(cwd)) return 'Prove tecniche (Temp)';
  return cwd.split(/[\\/]/).filter(Boolean).pop();
}
const testo = c => typeof c === 'string' ? c : (c || []).map(x => x.text || '').join(' ');
const elenco = (dir, re) => fs.existsSync(dir) ? fs.readdirSync(dir, { recursive: true }).filter(f => re.test(f)).map(f => path.join(dir, f)) : [];
let illeggibili = 0;

// Prezzi ufficiali API in dollari per milione di token, letti il 25 dicembre 2026 da
// platform.claude.com/docs/en/about-claude/pricing e developers.openai.com/api/docs/pricing (Standard).
// [input, cache scritta 5 min, cache scritta 1 ora, cache letta, output]; "oltre" = tariffa sopra la soglia di token in ingresso.
const PREZZI = [
  [/^claude-(fable|mythos)-5-2/, [8, 10, 16, 0.2, 40]], [/^claude-(fable|mythos)-5-1/, [10, 12.5, 20, 0.25, 50]], [/^claude-(fable|mythos)-5/, [10, 12.5, 20, 1, 50]],
  [/^claude-opus-5-[56]/, [4, 5, 8, 0.2, 20]], [/^claude-opus-(5|4-[5678])/, [5, 6.25, 10, 0.5, 25]],
  [/^claude-sonnet-5-[56]/, [2, 2.5, 4, 0.1, 10]], [/^claude-sonnet-5/, [2, 2.5, 4, 0.2, 10]], [/^claude-sonnet-4/, [3, 3.75, 6, 0.3, 15]],
  [/^claude-haiku-5-5/, [0.1, 0.125, 0.2, 0.01, 0.5], 1e5, [0.5, 0.625, 1, 0.05, 2.5]], [/^claude-haiku-4-5/, [1, 1.25, 2, 0.1, 5]],
  [/^gpt-6\.3-astra/, [8, 10, 10, 0.4, 40], 272000, [16, 20, 20, 0.8, 60]], [/^gpt-6\.[12]-sol/, [2, 2.5, 2.5, 0.1, 10], 272000, [4, 5, 5, 0.2, 15]],
  [/:free$/, [0, 0, 0, 0, 0]],
];
const senzaPrezzo = new Map();
function costo(m, v, w1 = 0) { // w1 = parte della cache scritta che dura 1 ora
  const p = PREZZI.find(x => x[0].test(m));
  if (!p) { senzaPrezzo.set(m, (senzaPrezzo.get(m) || 0) + v.i + v.o + v.w + v.r); return 0; }
  const t = p[2] && v.i + v.w + v.r > p[2] ? p[3] : p[1];
  return (v.i * t[0] + (v.w - w1) * t[1] + w1 * t[2] + v.r * t[3] + v.o * t[4]) / 1e6;
}
async function* righe(f, serve) { // solo le righe utili vengono interpretate
  let s = fs.createReadStream(f);
  if (f.endsWith('.zst')) s = s.pipe(zlib.createZstdDecompress());
  for await (const l of rl.createInterface({ input: s, crlfDelay: Infinity })) {
    if (!l || (serve && !serve.test(l))) continue;
    try { yield JSON.parse(l); } catch { illeggibili++; }
  }
}
const risposte = new Map(), messaggi = new Map(), sessioni = new Map();
const sess = k => { if (!sessioni.has(k)) sessioni.set(k, { titolo: '', custom: '', cwd: '' }); return sessioni.get(k); };

async function claude() {
  const R = path.join(CASA, '.claude', 'projects');
  for (const f of elenco(R, /\.jsonl$/)) {
    const parti = path.relative(R, f).split(path.sep);
    const sid = parti.length > 2 ? parti[1] : path.basename(f, '.jsonl'); // i subagenti contano nella chat che li ha avviati
    const s = sess(sid);
    for await (const o of righe(f)) {
      if (o.cwd && !s.cwd) s.cwd = o.cwd;
      if (o.type === 'ai-title') s.titolo = o.aiTitle;
      if (o.type === 'custom-title') s.custom = o.customTitle;
      if (o.type === 'assistant' && o.message?.usage && o.message.model !== '<synthetic>') {
        // Una risposta occupa piu' righe (una per blocco) con lo stesso consumo: si conta una volta sola.
        const g = o.message.usage, k = o.message.id || o.uuid, v = risposte.get(k);
        const n = { i: g.input_tokens || 0, o: g.output_tokens || 0, w: g.cache_creation_input_tokens || 0, r: g.cache_read_input_tokens || 0 };
        if (v) for (const c of 'iowr') v[c] = Math.max(v[c], n[c]);
        else risposte.set(k, { ...n, a: 'claude', d: giorno(o.timestamp), m: o.message.model, s: sid, w1: 0 });
        const x = risposte.get(k); x.w1 = Math.max(x.w1, g.cache_creation?.ephemeral_1h_input_tokens || 0); x.x2 = g.speed === 'fast'; x.cerca = g.server_tool_use?.web_search_requests || 0;
      }
      // Solo messaggi scritti dall'utente: niente risultati di strumenti, riassunti, notifiche o prove automatiche.
      if (o.type === 'user' && o.origin?.kind === 'human' && !o.isMeta && !o.isSidechain && !o.isCompactSummary && !/^\[Request interrupted/.test(testo(o.message.content)))
        messaggi.set(o.uuid, { a: 'claude', d: giorno(o.timestamp), s: sid });
      const q = o.attachment; // messaggi inviati mentre Claude stava lavorando
      if (o.type === 'attachment' && q?.type === 'queued_command' && q.origin?.kind === 'human')
        messaggi.set(o.uuid, { a: 'claude', d: giorno(o.timestamp), s: sid });
    }
  }
}

async function codex() {
  const R = path.join(CASA, '.codex'), padre = new Map(), serve = /"(session_meta|turn_context|token_usage_record|UserMessage)"/;
  const file = [...elenco(path.join(R, 'sessions'), /\.jsonl(\.zst)?$/), ...elenco(path.join(R, 'archived_sessions'), /\.jsonl(\.zst)?$/)];
  const nuove = [];
  for (const f of file) {
    let id = '', sub = false, modello = 'Codex';
    for await (const o of righe(f, serve)) {
      const p = o.payload || {};
      if (o.type === 'session_meta' && !id) {
        id = p.id; sub = !!p.source?.subagent; sess(id).cwd ||= p.cwd || '';
        const g = p.source?.subagent?.thread_spawn?.parent_thread_id; if (g) padre.set(id, g);
        if (sub && !g) sess(id).titolo = 'Revisione automatica';
      }
      if (o.type === 'turn_context' && p.model) modello = p.model;
      // Le chat dei subagenti ricopiano parte di quella principale: ogni risposta conta una volta, per codice.
      if (o.type === 'token_usage_record' && p.usage && !risposte.has(p.response_id)) {
        const u = p.usage, r = u.cached_input_tokens || 0, w = u.cache_write_input_tokens || 0;
        const v = { a: 'codex', d: giorno(o.timestamp), m: modello, s: id, i: Math.max(0, (u.input_tokens || 0) - r - w), o: u.output_tokens || 0, w, r };
        risposte.set(p.response_id, v); nuove.push(v);
      }
      if (!sub && p.type === 'item_completed' && p.item?.type === 'UserMessage') messaggi.set(p.item.id, { a: 'codex', d: giorno(o.timestamp), s: id });
    }
  }
  for (const v of nuove) { let n = 0; while (padre.has(v.s) && n++ < 20) v.s = padre.get(v.s); sess(v.s); }
  const ix = path.join(R, 'session_index.jsonl');
  if (fs.existsSync(ix)) for await (const o of righe(ix)) if (sessioni.has(o.id) && o.thread_name) sessioni.get(o.id).custom = o.thread_name;
}

async function gemini() { // formato di Gemini CLI: le chat di Antigravity non salvano consumi leggibili
  for (const f of elenco(path.join(CASA, '.gemini', 'tmp'), /[\\/]chats[\\/].*\.jsonl$/)) {
    const sid = path.basename(f, '.jsonl');
    for await (const o of righe(f)) {
      if (!o.timestamp || !o.type) continue;
      const t = testo(o.content), k = 'g' + (o.id || sid + o.timestamp);
      if (o.type === 'user' && t.trim() && !/^\s*<session_context>/.test(t)) { messaggi.set(k, { a: 'gemini', d: giorno(o.timestamp), s: sid }); sess(sid).titolo ||= 'Chat di Gemini'; }
      if (o.type === 'gemini' && o.tokens) {
        const u = o.tokens, r = u.cached || 0; sess(sid).titolo ||= 'Chat di Gemini';
        risposte.set(k, { a: 'gemini', d: giorno(o.timestamp), m: o.model || 'Gemini', s: sid, i: Math.max(0, (u.input || 0) - r), o: (u.output || 0) + (u.thoughts || 0), w: 0, r });
      }
    }
  }
}
await Promise.all([claude(), codex(), gemini()]);
for (const v of risposte.values()) v.c = costo(v.m, v, v.w1) * (v.x2 ? 2 : 1) + (v.cerca || 0) * 0.01;

const scrivi = (nome, t) => { const f = path.join(QUI, nome); fs.writeFileSync(f + '.tmp', t); fs.renameSync(f + '.tmp', f); };
const uso = new Map(), msg = new Map(), usate = new Set();
for (const v of risposte.values()) {
  const k = [v.d, v.m, v.s].join('|'), a = uso.get(k) || { a: v.a, d: v.d, m: v.m, s: v.s, n: 0, i: 0, o: 0, w: 0, r: 0, c: 0 };
  a.n++; for (const c of 'iowrc') a[c] += v[c]; uso.set(k, a); usate.add(v.s);
}
for (const v of messaggi.values()) { const k = v.d + '|' + v.s, a = msg.get(k) || { ...v, n: 0 }; a.n++; msg.set(k, a); usate.add(v.s); }
const dati = {
  generato: new Date().toISOString(), oggi: giorno(Date.now()), uso: [...uso.values()], msg: [...msg.values()],
  sessioni: Object.fromEntries([...sessioni].filter(([k]) => usate.has(k)).map(([k, s]) => [k, { t: s.custom || s.titolo || 'Senza titolo', p: nomeProgetto(s.cwd) }])),
};
scrivi('dashboard.html', fs.readFileSync(path.join(QUI, 'modello.html'), 'utf8').replace('/*DATI*/null', () => JSON.stringify(dati).replace(/</g, '\\u003c')));

// Riepilogo per il widget: per ogni AI e periodo, i numeri gia' pronti
const indietro = n => { const d = new Date(); d.setHours(12, 0, 0, 0); d.setDate(d.getDate() - n); return giorno(d); };
function riepilogo(app) {
  const G = new Map(), g = d => { if (!G.has(d)) G.set(d, { t: 0, o: 0, m: 0, c: 0 }); return G.get(d); };
  for (const v of dati.uso) if (app === 'tutti' || v.a === app) { const x = g(v.d); x.t += v.i + v.o + v.w + v.r; x.o += v.o; x.c += v.c; }
  for (const v of dati.msg) if (app === 'tutti' || v.a === app) g(v.d).m += v.n;
  const primo = [...G.keys()].sort()[0]; let tutti = 0;
  if (primo) while (indietro(tutti) >= primo) tutti++;
  let serie = 0, record = 0, c = 0;
  for (let n = G.has(indietro(0)) ? 0 : 1; G.has(indietro(n)); n++) serie++;
  for (let n = 0; n < tutti; n++) { c = G.has(indietro(n)) ? c + 1 : 0; record = Math.max(record, c); }
  const periodo = max => {
    const r = { token: 0, scritti: 0, messaggi: 0, spesa: 0, attivi: 0, su: Math.min(max, tutti), top: '' }; let mt = 0;
    for (let n = 0; n < r.su; n++) { const x = G.get(indietro(n)); if (!x) continue; r.token += x.t; r.scritti += x.o; r.messaggi += x.m; r.spesa += x.c; r.attivi++; if (x.t > mt) { mt = x.t; r.top = indietro(n); } }
    return r;
  };
  const lun = (new Date().getDay() + 6) % 7; // 5 settimane, dal lunedi'
  return { serie, record, p1: periodo(1), p7: periodo(7), p30: periodo(30), tutto: periodo(Infinity),
    griglia: Array.from({ length: 28 + lun + 1 }, (_, i) => { const d = indietro(28 + lun - i); return { d, ...(G.get(d) || { t: 0, o: 0, m: 0, c: 0 }) }; }) };
}
scrivi('riepilogo.json', JSON.stringify(Object.fromEntries(['tutti', 'claude', 'codex', 'gemini'].map(a => [a, riepilogo(a)]))));
for (const a of ['claude', 'codex', 'gemini']) { const R = [...risposte.values()].filter(v => v.a === a); console.log(`${a}: risposte ${R.length}, messaggi ${[...messaggi.values()].filter(v => v.a === a).length}, token ${R.reduce((s, v) => s + v.i + v.o + v.w + v.r, 0).toLocaleString('it-IT')}, spesa ${R.reduce((s, v) => s + v.c, 0).toFixed(2)} $`); }
console.log('righe illeggibili: ' + illeggibili);
if (senzaPrezzo.size) console.log('senza prezzo (contati 0 $): ' + [...senzaPrezzo].map(x => x.join(' ')).join(', '));
