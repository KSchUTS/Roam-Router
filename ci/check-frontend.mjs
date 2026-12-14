// Checks that the LuCI front end and its rpcd ACL fit together, without a router.
// Run: npm --prefix ci run validate   (exits 1 and prints ::error lines on problems)
//
//  1. Every .json file under src/ parses.
//  2. The rpcd ACL (luci-app-roam.json) has the shape rpcd expects.
//  3. What the pages call is granted by that ACL:
//     - helpers ('/usr/libexec/roam/...') need an "exec" grant, and the helper must exist,
//     - fs.read('...') of a fixed path needs a "read" grant,
//     - uci.load('...') configs need a uci "read" grant,
//     - rpc.declare({ object, method }) needs a ubus grant.
//  4. Menu entries (menu.d/*.json) point at views that exist and at ACL groups that exist.
//  5. 'require roam.x' modules exist.
import { readFileSync, readdirSync, statSync, existsSync } from 'node:fs';
import { join, relative, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const SRC = join(ROOT, 'src');
const TREES = [ 'src/files', 'src/container-files' ];   // what ends up on the router
const ACL_FILE = 'src/files/usr/share/rpcd/acl.d/luci-app-roam.json';

let errors = 0;
const rel = (p) => relative(ROOT, p);
function fail(file, msg, line) {
	errors++;
	console.log(`::error file=${file}${line ? ',line=' + line : ''}::${msg}`);
}

function walk(dir, out = []) {
	for (const name of readdirSync(dir)) {
		const p = join(dir, name);
		if (statSync(p).isDirectory()) walk(p, out); else out.push(p);
	}
	return out;
}
const files = walk(SRC);
const lineOf = (text, index) => text.slice(0, index).split('\n').length;
const onRouter = (path) => TREES.some((t) => existsSync(join(ROOT, t, path)));

/* ---- 1. JSON ---- */
const json = {};
for (const f of files.filter((p) => p.endsWith('.json'))) {
	try {
		json[rel(f)] = JSON.parse(readFileSync(f, 'utf8'));
	} catch (e) {
		fail(rel(f), `invalid JSON: ${e.message}`);
	}
}

/* ---- 2. ACL shape ---- */
const FILE_PERMS = new Set([ 'read', 'write', 'exec', 'list', 'stat' ]);
const isStrList = (v) => Array.isArray(v) && v.every((x) => typeof x == 'string' && x.length > 0);
const dupes = (list) => list.filter((x, i) => list.indexOf(x) != i);

const acls = {};   // group name -> definition, from every acl.d file
for (const [ file, doc ] of Object.entries(json)) {
	if (!file.includes('/rpcd/acl.d/')) continue;
	if (!doc || typeof doc != 'object' || Array.isArray(doc)) { fail(file, 'an ACL file must be an object of groups'); continue; }
	for (const [ group, def ] of Object.entries(doc)) {
		acls[group] = def;
		const where = `ACL group "${group}"`;
		if (!def || typeof def != 'object') { fail(file, `${where} must be an object`); continue; }
		for (const k of Object.keys(def))
			if (![ 'description', 'read', 'write' ].includes(k)) fail(file, `${where}: unknown key "${k}"`);
		if (typeof def.description != 'string') fail(file, `${where}: "description" must be a string`);
		for (const mode of [ 'read', 'write' ]) {
			const m = def[mode];
			if (m === undefined) continue;
			if (typeof m != 'object' || Array.isArray(m)) { fail(file, `${where}.${mode} must be an object`); continue; }
			for (const k of Object.keys(m))
				if (![ 'ubus', 'file', 'uci', 'cgi-io' ].includes(k)) fail(file, `${where}.${mode}: unknown scope "${k}"`);
			for (const [ obj, methods ] of Object.entries(m.ubus || {})) {
				if (!isStrList(methods)) fail(file, `${where}.${mode}.ubus["${obj}"] must be a list of method names`);
				else if (dupes(methods).length) fail(file, `${where}.${mode}.ubus["${obj}"]: listed twice: ${dupes(methods)}`);
			}
			for (const [ path, perms ] of Object.entries(m.file || {})) {
				if (!path.startsWith('/')) fail(file, `${where}.${mode}.file: "${path}" is not an absolute path`);
				if (!isStrList(perms) || perms.some((p) => !FILE_PERMS.has(p)))
					fail(file, `${where}.${mode}.file["${path}"] must be a list of ${[ ...FILE_PERMS ].join('/')}`);
			}
			for (const k of [ 'uci', 'cgi-io' ]) {
				if (m[k] === undefined) continue;
				if (!isStrList(m[k])) fail(file, `${where}.${mode}.${k} must be a list of names`);
				else if (dupes(m[k]).length) fail(file, `${where}.${mode}.${k}: listed twice: ${dupes(m[k])}`);
			}
		}
	}
}

const ACL = json[ACL_FILE];
if (!ACL || !ACL['luci-app-roam']) {
	fail(ACL_FILE, 'missing, or has no "luci-app-roam" group');
	process.exit(1);
}
const G = ACL['luci-app-roam'];
const grants = (mode, scope) => (G[mode] && G[mode][scope]) || {};
/* rpcd matches ACL paths with fnmatch() without FNM_PATHNAME: '*' also matches '/'. */
const glob = (pattern) => new RegExp('^' + pattern.replace(/[.+^${}()|\\]/g, '\\$&').replace(/\*/g, '.*').replace(/\?/g, '.') + '$');
const fileGranted = (path, perm) => [ 'read', 'write' ].some((mode) =>
	Object.entries(grants(mode, 'file')).some(([ p, perms ]) => perms.includes(perm) && glob(p).test(path)));
const ubusGranted = (obj, method) => [ 'read', 'write' ].some((mode) =>
	Object.entries(grants(mode, 'ubus')).some(([ o, ms ]) => glob(o).test(obj) && ms.some((x) => glob(x).test(method))));
const uciRead = new Set((G.read && G.read.uci) || []);

/* Every exec grant must name a helper that is shipped. */
for (const [ path, perms ] of Object.entries(grants('write', 'file')))
	if (perms.includes('exec') && !path.includes('*') && !onRouter(path))
		fail(ACL_FILE, `exec grant for ${path}, but no such file in ${TREES.join(' or ')}`);
if (!(grants('write', 'ubus').file || []).includes('exec'))
	fail(ACL_FILE, 'helpers need ubus "file": ["exec"] in the write section');

/* ---- 3. What the pages use ---- */
/* Comments mention helper paths too; only code counts. Blank them out, keeping line breaks. */
const stripComments = (t) => t.replace(/\/\*[\s\S]*?\*\//g, (c) => c.replace(/[^\n]/g, ' '))
	.replace(/(^|[^:'"\\])\/\/[^\n]*/g, (c, pre) => pre + ' '.repeat(c.length - pre.length));

const jsFiles = files.filter((p) => p.endsWith('.js'));
for (const f of jsFiles) {
	const file = rel(f), raw = readFileSync(f, 'utf8'), code = stripComments(raw);
	let m;

	const helperRe = /['"`](\/usr\/libexec\/roam\/[\w.-]+)['"`]/g;
	while ((m = helperRe.exec(code))) {
		const line = lineOf(code, m.index);
		if (!fileGranted(m[1], 'exec')) fail(file, `${m[1]} is run here but has no "exec" grant in ${ACL_FILE}`, line);
		if (!onRouter(m[1])) fail(file, `${m[1]} is run here but is not in ${TREES.join(' or ')}`, line);
	}

	const readRe = /\bfs\.(read|read_direct|lines|trimmed)\(\s*'([^']+)'\s*[,)]/g;
	while ((m = readRe.exec(code)))
		if (!fileGranted(m[2], 'read')) fail(file, `fs.${m[1]}('${m[2]}') has no "read" grant in ${ACL_FILE}`, lineOf(code, m.index));

	const uciRe = /\buci\.load\(\s*(\[[^\]]*\]|'[^']*')\s*\)/g;
	while ((m = uciRe.exec(code)))
		for (const c of m[1].match(/'[^']*'/g) || [])
			if (!uciRead.has(c.slice(1, -1))) fail(file, `uci config ${c} is loaded here but not granted in ${ACL_FILE}`, lineOf(code, m.index));

	const rpcRe = /\brpc\.declare\(\s*\{([^}]*)/g;
	while ((m = rpcRe.exec(code))) {
		const obj = (/object:\s*'([^']+)'/.exec(m[1]) || [])[1], method = (/method:\s*'([^']+)'/.exec(m[1]) || [])[1];
		if (obj && method && !ubusGranted(obj, method))
			fail(file, `ubus ${obj}.${method} is called here but not granted in ${ACL_FILE}`, lineOf(code, m.index));
	}

	/* ---- 5. roam.* modules ---- */
	const reqRe = /^\s*'require\s+([\w.]+)(?:\s+as\s+\w+)?'\s*;?\s*$/gm;
	while ((m = reqRe.exec(raw))) {
		if (!m[1].includes('.')) continue;   // LuCI's own classes (ui, uci, view, ...)
		const path = `/www/luci-static/resources/${m[1].replace(/\./g, '/')}.js`;
		if (m[1].startsWith('roam.') && !onRouter(path)) fail(file, `'require ${m[1]}': no ${path} in ${TREES.join(' or ')}`, lineOf(raw, m.index));
	}
}

/* ---- 4. Menus ---- */
for (const [ file, doc ] of Object.entries(json)) {
	if (!file.includes('/luci/menu.d/')) continue;
	for (const [ node, def ] of Object.entries(doc || {})) {
		const action = def && def.action;
		if (action && action.type == 'view' && !onRouter(`/www/luci-static/resources/view/${action.path}.js`))
			fail(file, `menu "${node}" opens view "${action.path}", but there is no view/${action.path}.js`);
		for (const group of (def && def.depends && def.depends.acl) || [])
			if (!acls[group]) fail(file, `menu "${node}" depends on ACL group "${group}", which no acl.d file defines`);
	}
}

if (errors) {
	console.log(`\n${errors} problem(s) in the front end checks.`);
	process.exit(1);
}
console.log(`Front end checks passed: ${Object.keys(json).length} JSON files, ${jsFiles.length} JS files.`);
