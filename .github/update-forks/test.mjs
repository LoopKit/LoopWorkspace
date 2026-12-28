// node test.mjs   Runs update.mjs against a stand-in for GitHub. Contacts nothing else and needs no key.
import { createServer } from 'node:http';
import { generateKeyPairSync, createVerify } from 'node:crypto';
import { update, summary, REBUILD } from './update.mjs';
const { privateKey, publicKey } = generateKeyPairSync('rsa', { modulusLength: 2048 }), key = privateKey.export({ type: 'pkcs1', format: 'pem' });
const up = 'Up/W', ago = days => new Date(Date.now() - days * 86400000).toISOString();
// installation: fork, parent, answer to a sync, kind of sync, age of main, age of the rebuild branch
const forks = {
  1: ['a/W', up, 200, 'fast-forward', 60], 2: ['b/W', up, 200, 'none', 60], 3: ['c/W', up, 409, '', 60], 4: ['d/W', up, 422, '', 5], 5: ['e/Other', 'X/Y', 200, 'none', 60],
  6: ['f/W', up, 200, 'none', 60], 8: ['h/W', up, 200, 'merge', 60], 9: ['i/W', up, 200, 'none', 60, 40], 11: ['j/W', up, 200, 'none', 60, 3], 12: ['k/W', up, 200, 'none', 10],
};
for (let i = 100; i < 205; i++) forks[i] = [`u${i}/W`, up, 200, 'none', 1];
let writes = [], bad = 0;
const server = createServer((q, s) => { let b = ''; q.on('data', d => b += d).on('end', () => {
  const u = new URL(q.url, 'http://x'), p = u.pathname, t = q.headers.authorization.slice(7), body = b && JSON.parse(b);
  const send = (c, d) => { s.writeHead(c, { 'content-type': 'application/json' }); s.end(JSON.stringify(d)); };
  const jwt = () => { const [h, c, g] = t.split('.'), claims = JSON.parse(Buffer.from(c, 'base64url')); if (!createVerify('RSA-SHA256').update(h + '.' + c).verify(publicKey, g, 'base64url') || claims.exp - claims.iat > 600 || claims.iss !== '9') bad++; };
  if (p === '/app/installations') { jwt(); const all = [...Object.keys(forks), '7', '10'].map(id => ({ id: +id, account: { login: 'i' + id }, suspended_at: id === '7' ? 'x' : null })), n = +u.searchParams.get('page'); return send(200, all.slice((n - 1) * 100, n * 100)); }
  const m = p.match(/^\/app\/installations\/(\d+)\/access_tokens$/);
  if (m) { jwt(); return m[1] === '10' ? send(500, { message: 'boom' }) : send(201, { token: 't' + m[1] }); }
  const f = forks[t.slice(1)]; if (!f) { bad++; return send(401, {}); }
  if (p === '/installation/repositories') return send(200, { repositories: [{ full_name: f[0] }] });
  const base = '/repos/' + f[0], rest = p.slice(base.length); if (!p.startsWith(base)) { bad++; return send(404, {}); }
  if (q.method !== 'GET') writes.push({ repo: f[0], what: q.method + ' ' + rest, body });
  if (rest === '/merge-upstream') return send(f[2], { merge_type: f[3], message: 'm' });
  if (rest.startsWith('/branches/')) return send(f[0] === 'f/W' ? 404 : 200, {});
  if (rest === '/git/ref/heads/main') return send(200, { object: { sha: 'M' } });
  if (rest === '/git/ref/heads/' + REBUILD) return f[5] === undefined ? send(404, {}) : send(200, { object: { sha: 'R' } });
  if (rest === '/git/commits' && q.method === 'POST') return send(201, { sha: 'NEW' });
  if (rest.startsWith('/git/commits/')) { const main = rest.endsWith('M'); return send(200, { sha: main ? 'M' : 'R', tree: { sha: main ? 'TREE' : 'OLD' }, committer: { date: ago(main ? f[4] : f[5]) } }); }
  if (rest.startsWith('/git/refs')) return send(200, {});
  if (rest === '') return send(200, { full_name: f[0], parent: { full_name: f[1] } });
  bad++; send(404, {});
}); }).listen(0, 'localhost', async () => {
  const o = { id: 9, key, upstream: up, branch: 'main', api: 'http://localhost:' + server.address().port }; let fails = 0;
  const ok = (n, v) => { console.log(v ? 'pass' : 'FAIL', n); if (!v) fails++; };
  await update({ ...o, list: true, monthly: true }); ok('list changes nothing', writes.length === 0);
  let r = await update(o); const is = (repo, ...want) => ok(`${repo} ${want}`, r.filter(x => x.repo === repo).map(x => x.result).join() === want.join());
  is('a/W', 'synced'); is('h/W', 'synced'); is('b/W', 'already current'); is('c/W', 'conflict'); is('d/W', 'failed'); is('e/Other', 'skipped'); is('f/W', 'skipped'); is('i7', 'suspended'); is('i10', 'failed'); is('u204/W', 'already current');
  ok('an update only syncs', writes.every(w => w.what === 'POST /merge-upstream' && w.body.branch === 'main'));
  ok('leaves other repos and missing branches alone', !writes.some(w => ['e/Other', 'f/W'].includes(w.repo)));
  const text = summary(r).join('\n'), names = [...Object.values(forks).map(f => f[0]), 'i7', 'i10'];
  ok('the summary counts forks and names none', /^2 synced$/m.test(text) && !names.some(n => text.includes(n)));
  writes = []; r = await update({ ...o, monthly: true });
  is('a/W', 'synced'); is('b/W', 'already current', 'rebuilding'); is('c/W', 'conflict', 'rebuilding'); is('d/W', 'failed', 'built recently'); is('i/W', 'already current', 'rebuilding'); is('j/W', 'already current', 'built recently'); is('k/W', 'already current', 'built recently');
  const of = repo => writes.filter(w => w.repo === repo && w.what !== 'POST /merge-upstream');
  ok('a rebuild holds the same files as main', of('b/W')[0].body.tree === 'TREE' && of('b/W')[0].body.parents.join() === 'M');
  ok('makes the rebuild branch', of('b/W')[1].what === 'POST /git/refs' && of('b/W')[1].body.ref === 'refs/heads/' + REBUILD && of('b/W')[1].body.sha === 'NEW');
  ok('or moves it', of('i/W')[1].what === 'PATCH /git/refs/heads/' + REBUILD && of('i/W')[1].body.sha === 'NEW');
  ok('never writes to main', !writes.some(w => /heads\/main/.test(w.what + JSON.stringify(w.body)))); ok('signatures and requests right', bad === 0);
  server.close(); process.exit(fails ? 1 : 0);
});
