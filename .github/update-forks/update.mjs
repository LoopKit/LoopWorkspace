// Brings LoopKit's latest release to every fork that has the GitHub App installed. With Xcode Cloud set to build
// when the branch changes, that also builds it. Run by .github/workflows/update_forks.yml.
//
//   APP_ID=123 APP_KEY="$(cat key.pem)" node update.mjs OWNER/REPO BRANCH [--monthly] [--list] [--names]
//
// The update is GitHub's own "Sync fork", so it never overwrites a fork's changes.
// --monthly  also asks for a build in forks that have had none lately, because TestFlight builds expire after 90 days
// --list     changes nothing
// --names    prints each fork. Never use it in a public log: it would show who uses Loop.
import { createSign } from 'node:crypto';
import { pathToFileURL } from 'node:url';

export const REBUILD = 'monthly-rebuild'; // Xcode Cloud builds this branch too. It holds the fork's own code, and main is left alone.
const RECENT = 25 * 24 * 3600 * 1000; // checked monthly, so a fork is never much more than 56 days without a build

const b64 = x => Buffer.from(JSON.stringify(x)).toString('base64url');
export function appToken(id, key, now = Math.floor(Date.now() / 1000)) {
  const body = b64({ alg: 'RS256', typ: 'JWT' }) + '.' + b64({ iat: now - 60, exp: now + 540, iss: String(id) });
  return body + '.' + createSign('RSA-SHA256').update(body).sign(key, 'base64url');
}

export async function update({ id, key, upstream, branch, monthly = false, list = false, api = 'https://api.github.com' }) {
  const call = async (token, path, method = 'GET', body) => {
    const r = await fetch(api + path, { method, redirect: 'error', signal: AbortSignal.timeout(30000), body: body && JSON.stringify(body),
      headers: { authorization: 'Bearer ' + token, accept: 'application/vnd.github+json', 'x-github-api-version': '2022-11-28', 'user-agent': 'update-forks' } });
    return { status: r.status, data: await r.json().catch(() => ({})) };
  };
  // Errors name the step, never the fork.
  const must = (r, step) => { if (r.status >= 300) throw new Error(`${step}: ${r.status} ${r.data.message || ''}`); return r.data; };
  const pages = async (token, path, pick) => {
    for (let all = [], page = 1; ; page++) {
      const got = pick(must(await call(token, `${path}?per_page=100&page=${page}`), 'list'));
      all.push(...got);
      if (got.length < 100) return all;
    }
  };

  // Puts a new commit with the same files as the fork's branch on the rebuild branch.
  async function rebuild(token, repo) {
    const git = `/repos/${repo}/git`;
    const commitOf = async name => {
      const ref = await call(token, `${git}/ref/heads/${encodeURIComponent(name)}`);
      return ref.status === 404 ? null : must(await call(token, `${git}/commits/${must(ref, 'read branch').object.sha}`), 'read commit');
    };
    const [main, last] = [await commitOf(branch), await commitOf(REBUILD)];
    const newest = Math.max(...[main, last].filter(Boolean).map(c => Date.parse(c.committer.date)));
    if (Date.now() - newest < RECENT) return 'built recently';
    if (list) return 'would rebuild';
    const made = must(await call(token, `${git}/commits`, 'POST', { message: `Monthly rebuild of ${branch}`, tree: main.tree.sha, parents: [main.sha] }), 'make commit');
    must(last ? await call(token, `${git}/refs/heads/${REBUILD}`, 'PATCH', { sha: made.sha, force: true })
      : await call(token, `${git}/refs`, 'POST', { ref: 'refs/heads/' + REBUILD, sha: made.sha }), 'move branch');
    return 'rebuilding';
  }

  const results = [], add = (repo, result, detail = '') => results.push({ repo, result, detail });
  for (const inst of await pages(appToken(id, key), '/app/installations', d => d)) {
    const who = inst.account?.login;
    if (inst.suspended_at) { add(who, 'suspended'); continue; }
    try { // one fork's trouble must not stop the others
      const { token } = must(await call(appToken(id, key), `/app/installations/${inst.id}/access_tokens`, 'POST', { permissions: { contents: 'write', workflows: 'write' } }), 'token');
      for (const { full_name } of await pages(token, '/installation/repositories', d => d.repositories)) {
        try {
          const repo = must(await call(token, '/repos/' + full_name), 'read fork');
          if (repo.parent?.full_name !== upstream) { add(full_name, 'skipped', 'not a fork of ' + upstream); continue; }
          const has = await call(token, `/repos/${full_name}/branches/${encodeURIComponent(branch)}`);
          if (has.status === 404) { add(full_name, 'skipped', 'no branch ' + branch); continue; }
          must(has, 'read branch');
          let synced = false;
          if (list) add(full_name, 'would sync');
          else {
            const r = await call(token, `/repos/${full_name}/merge-upstream`, 'POST', { branch });
            synced = r.status === 200 && r.data.merge_type !== 'none';
            if (r.status === 200) add(full_name, synced ? 'synced' : 'already current');
            else add(full_name, r.status === 409 ? 'conflict' : 'failed', `sync: ${r.status} ${r.data.message || ''}`);
          }
          if (monthly && !synced) add(full_name, await rebuild(token, full_name)); // a sync starts a build by itself
        } catch (e) { add(full_name, 'failed', e.message); }
      }
    } catch (e) { add(who, 'failed', e.message); }
  }
  return results;
}

// How many forks had each result, without saying which.
export function summary(results) {
  const count = {};
  for (const { result, detail } of results) { const line = detail ? `${result} (${detail})` : result; count[line] = (count[line] || 0) + 1; }
  return Object.entries(count).map(([line, n]) => `${n} ${line}`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const args = process.argv.slice(2), has = flag => args.includes(flag), [upstream, branch] = args.filter(a => !a.startsWith('--'));
  const { APP_ID: id, APP_KEY: key } = process.env;
  if (!upstream || !branch || !id || !key) { console.error('usage: APP_ID=… APP_KEY=… node update.mjs OWNER/REPO BRANCH [--monthly] [--list] [--names]'); process.exit(2); }
  const results = await update({ id, key, upstream, branch, monthly: has('--monthly'), list: has('--list') });
  console.log((has('--names') ? results.map(r => `${r.result}: ${r.repo} ${r.detail}`) : summary(results)).join('\n') || 'No forks have the app installed.');
  if (results.some(r => r.result === 'failed')) process.exitCode = 1;
}
