// Exercise the exported bridge with separate tab stores and a shared origin.
const assert = require('node:assert/strict');
const { webcrypto } = require('node:crypto');
const { readFileSync } = require('node:fs');
const { runInNewContext } = require('node:vm');

const html = readFileSync('build/release/web/index.html', 'utf8');
const bridge = html.match(/<script id="checkpoint">([\s\S]*?)<\/script>/);
assert.ok(bridge, 'missing Web checkpoint bridge');

function storage() {
	const entries = new Map();
	return {
		getItem: key => entries.get(key) ?? null,
		setItem: (key, value) => entries.set(key, String(value)),
		removeItem: key => entries.delete(key),
	};
}

const shared = storage();
function openTab(sessionStorage, localStorage = shared, pathname = '/snakeproject/') {
	const window = {};
	runInNewContext(bridge[1], { window, crypto: webcrypto, location: { pathname }, sessionStorage, localStorage });
	return window.snake3dTab;
}

const first = storage();
const second = storage();
const save = JSON.stringify({ run: { score: 20 } });
const lost = JSON.stringify({ run: null });
openTab(first).write(save);
assert.equal(openTab(first).read(), save);
openTab(second).write(lost);
assert.equal(openTab(second).read(), lost);
assert.equal(openTab(first).read(), null, 'a finished run must stay finished');
openTab(first).write(save);
assert.equal(openTab(second).read(), null, 'an old deletion must not erase a newer run');
openTab(second, shared, '/other/').write(lost);
assert.equal(openTab(first).read(), save);

first.setItem = () => { throw Error('Quota exceeded'); };
openTab(first).write(lost);
assert.equal(openTab(first).read(), null);
const denied = new Proxy({}, { get() { throw Error('Storage unavailable'); } });
openTab(denied, denied).write(save);
assert.equal(openTab(denied, denied).read(), null);
const privateTab = storage();
openTab(privateTab, denied).write(save);
assert.equal(openTab(privateTab, denied).read(), save);
console.log('Web checkpoint recovery verified');
