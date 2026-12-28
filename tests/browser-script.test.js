import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

function inlineScripts(file, expression) {
  const html = readFileSync(file, 'utf8');
  return [...html.matchAll(expression)].map(match => match[1]);
}

test('main page inline JavaScript parses', () => {
  const scripts = inlineScripts('index.html', /<script>([\s\S]*?)<\/script>/g);
  assert.ok(scripts.length > 0, 'expected main inline script');
  for (const source of scripts) assert.doesNotThrow(() => new vm.Script(source));
});

test('content admin inline JavaScript parses', () => {
  const scripts = inlineScripts('public/admin.html', /<script>([\s\S]*?)<\/script>/g);
  assert.ok(scripts.length > 0, 'expected admin inline script');
  for (const source of scripts) assert.doesNotThrow(() => new vm.Script(source));
});

test('community admin module body parses after its import declaration', () => {
  const scripts = inlineScripts('public/admin-community.html', /<script type="module">([\s\S]*?)<\/script>/g);
  assert.ok(scripts.length > 0, 'expected community admin module');
  for (const source of scripts) {
    const body = source.replace(/^\s*import\s+.*?;\s*/m, '');
    assert.doesNotThrow(() => new vm.Script(body));
  }
});
