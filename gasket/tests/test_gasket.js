'use strict';
// Two-way proof for gasket: a __proto__ payload pollutes Object.prototype via a
// naive merge, and is refused by the safe merge; benign merges still work.
const { mergeSafe, mergeUnsafe } = require('../gasket.js');

let passed = 0, failed = 0;
function check(name, cond, detail) {
  if (cond) { console.log('  PASS: ' + name); passed++; }
  else { console.log('  FAIL: ' + name + (detail ? ' ' + detail : '')); failed++; }
}

// 1) The attack is real: a naive merge pollutes Object.prototype.
mergeUnsafe({}, JSON.parse('{"__proto__": {"polluted": "yes"}}'));
check('the attack is real: naive merge pollutes Object.prototype', ({}).polluted === 'yes');
delete Object.prototype.polluted; // clean up before testing the safe path

// 2) The safe merge refuses the __proto__ key - no pollution.
mergeSafe({}, JSON.parse('{"__proto__": {"polluted": "yes"}}'));
check('safe merge does not pollute via __proto__', ({}).polluted === undefined);
delete Object.prototype.polluted;

// 3) The safe merge also refuses constructor.prototype pollution.
mergeSafe({}, JSON.parse('{"constructor": {"prototype": {"polluted": "yes"}}}'));
check('safe merge does not pollute via constructor.prototype', ({}).polluted === undefined);
delete Object.prototype.polluted;

// 4) A benign nested merge produces the expected object.
const out = mergeSafe({ a: 1, c: { d: 3 } }, { b: 2, c: { e: 4 } });
check('safe merge performs a correct benign deep merge',
  JSON.stringify(out) === JSON.stringify({ a: 1, c: { d: 3, e: 4 }, b: 2 }),
  '(' + JSON.stringify(out) + ')');

// 5) A normal own property named like a field still copies.
const out2 = mergeSafe({}, { name: 'alice', role: 'user' });
check('safe merge copies ordinary own properties', out2.name === 'alice' && out2.role === 'user');

console.log('');
console.log('='.repeat(46));
console.log(' gasket prototype pollution: ' + passed + ' passed, ' + failed + ' failed');
console.log('='.repeat(46));
process.exit(failed ? 1 : 0);
