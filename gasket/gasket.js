'use strict';
// gasket - merge untrusted JSON into an object without prototype pollution.
//
// Prototype pollution: a deep-merge that copies keys like "__proto__",
// "constructor" or "prototype" from attacker-controlled JSON writes onto
// Object.prototype, so EVERY object in the process gains the attacker's
// properties - flipping access-control flags, poisoning defaults, sometimes
// reaching code execution. The fix is to refuse those keys and copy only an
// object's own properties.
//
//   mergeSafe(target, source)   - skips __proto__/constructor/prototype and
//       non-own keys. Use this for untrusted input.
//   mergeUnsafe(target, source)  - naive recursive merge; included ONLY to
//       demonstrate the pollution in the tests.

const FORBIDDEN = new Set(['__proto__', 'constructor', 'prototype']);

function mergeUnsafe(target, source) {
  for (const key in source) {
    const value = source[key];
    if (typeof value === 'object' && value !== null) {
      if (typeof target[key] !== 'object' || target[key] === null) target[key] = {};
      mergeUnsafe(target[key], value);
    } else {
      target[key] = value;
    }
  }
  return target;
}

function mergeSafe(target, source) {
  for (const key in source) {
    if (!Object.prototype.hasOwnProperty.call(source, key)) continue;
    if (FORBIDDEN.has(key)) continue;
    const value = source[key];
    if (typeof value === 'object' && value !== null) {
      if (typeof target[key] !== 'object' || target[key] === null) target[key] = {};
      mergeSafe(target[key], value);
    } else {
      target[key] = value;
    }
  }
  return target;
}

module.exports = { mergeSafe, mergeUnsafe, FORBIDDEN };
