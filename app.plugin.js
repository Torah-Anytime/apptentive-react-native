const { withPodfile } = require('@expo/config-plugins');
const {
  mergeContents,
} = require('@expo/config-plugins/build/utils/generateCode');

// CocoaPods downloads the SDK after patch-package runs. Patch only the installed
// copy and fail the build if a new SDK version needs a fresh review.
module.exports = (config) =>
  withPodfile(config, (config) => {
    config.modResults.contents = mergeContents({
      src: config.modResults.contents,
      tag: 'apptentive-dialog-rendering',
      anchor: /^\s*post_install do \|installer\|\s*$/m,
      offset: 1,
      comment: '#',
      newSrc: `    sdk = installer.pod_targets.find { |target| target.pod_name == 'ApptentiveKit' }
    raise 'Review the ApptentiveKit patches before upgrading' unless sdk&.version.to_s == '7.4.0'
    patches = installer.sandbox.pod_dir('apptentive-react-native').join('ios', 'patches')
    Dir.chdir(installer.sandbox.pod_dir('ApptentiveKit')) do
      %w[ApptentiveKit-7.4.0.patch MessageCenter-7.4.0.patch].each do |name|
        patch = patches.join(name).to_s
        next if system('git', 'apply', '--reverse', '--check', '--quiet', patch)
        system('git', 'apply', patch) or raise "Failed to apply #{name}"
      end
    end`,
    }).contents;
    return config;
  });
