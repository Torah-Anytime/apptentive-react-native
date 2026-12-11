const { test } = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');
const withApptentiveKit = require('../app.plugin');

async function applyMod(contents) {
  const config = withApptentiveKit({ name: 'Test', slug: 'test' });
  const result = await config.mods.ios.podfile({
    ...config,
    modResults: { contents, language: 'rb' },
    modRequest: { platform: 'ios', modName: 'podfile' },
  });
  return result.modResults.contents;
}

test('installs both patches once inside the Expo post_install hook', async () => {
  const expo = path.dirname(require.resolve('expo/package.json'));
  const template = execFileSync(
    'tar',
    ['-xOzf', path.join(expo, 'template.tgz'), 'package/ios/Podfile'],
    { encoding: 'utf8' }
  );
  const result = await applyMod(template);
  for (const file of [
    'ApptentiveKit-7.4.0.patch',
    'MessageCenter-7.4.0.patch',
  ]) {
    fs.accessSync(path.join(__dirname, '..', 'ios', 'patches', file));
    const patch = result.indexOf(file);
    assert.ok(patch > result.indexOf('post_install do |installer|'));
    assert.ok(patch < result.indexOf('react_native_post_install('));
    assert.equal(result.lastIndexOf(file), patch);
  }
  assert.equal(await applyMod(result), result);
});

test('fails prebuild if Expo removes the post_install hook', async () => {
  await assert.rejects(applyMod("target 'App' do\nend"), {
    code: 'ERR_NO_MATCH',
  });
});
