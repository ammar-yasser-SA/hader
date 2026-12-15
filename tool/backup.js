// Firestore backup for the free Spark plan (scheduled exports need Blaze).
// Usage: firebase login, then: node tool/backup.js
// Writes backups/firestore-YYYY-MM-DD.json (gitignored). Run it daily with
// Windows Task Scheduler if you want automatic backups.
const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

const PROJECT = 'attendance-f675c';
const COLLECTIONS = ['users', 'attendance', 'leaves', 'settings', 'logoutCodes', 'resetRequests'];
const BASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;

// Any firebase CLI call refreshes the saved owner token.
execSync(`firebase projects:list`, { stdio: 'ignore' });
const cfg = JSON.parse(
  fs.readFileSync(path.join(process.env.USERPROFILE || process.env.HOME, '.config/configstore/firebase-tools.json')),
);
const headers = { Authorization: `Bearer ${cfg.tokens.access_token}` };

async function dump(name) {
  const docs = [];
  let page = '';
  do {
    const r = await fetch(`${BASE}/${name}?pageSize=300${page ? `&pageToken=${page}` : ''}`, { headers });
    if (!r.ok) throw new Error(`${name}: HTTP ${r.status}`);
    const j = await r.json();
    docs.push(...(j.documents || []));
    page = j.nextPageToken || '';
  } while (page);
  return docs;
}

(async () => {
  const out = { project: PROJECT, at: new Date().toISOString(), collections: {} };
  for (const c of COLLECTIONS) {
    out.collections[c] = await dump(c);
    console.log(`${c}: ${out.collections[c].length} docs`);
  }
  const dir = path.join(__dirname, '..', 'backups');
  fs.mkdirSync(dir, { recursive: true });
  const file = path.join(dir, `firestore-${out.at.slice(0, 10)}.json`);
  fs.writeFileSync(file, JSON.stringify(out, null, 1));
  console.log(`saved ${file}`);
})().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
