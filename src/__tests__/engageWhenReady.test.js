import { NativeModules, Platform } from 'react-native';
import { Apptentive } from '../index';

jest.mock('react-native', () => ({
  NativeModules: { ApptentiveModule: { engage: jest.fn() } },
  Platform: { OS: 'ios', select: (options) => options.ios },
}));

const bridge = NativeModules.ApptentiveModule;

beforeEach(() => {
  Platform.OS = 'ios';
  bridge.engage.mockReset().mockResolvedValue(true);
  bridge.engageWhenReady = jest.fn().mockResolvedValue(false);
});

it('passes the deadline to iOS and accepts a non-match without retrying', async () => {
  const shown = await Apptentive.engageWhenReady('Launch', { timeoutMs: 2000 });
  expect(shown).toBe(false);
  expect(bridge.engageWhenReady).toHaveBeenCalledTimes(1);
  expect(bridge.engageWhenReady).toHaveBeenCalledWith('Launch', 2000);
  expect(bridge.engage).not.toHaveBeenCalled();
});

it('propagates native errors without engaging a second time', async () => {
  bridge.engageWhenReady.mockRejectedValue(new Error('engagement failed'));
  await expect(
    Apptentive.engageWhenReady('Launch', { timeoutMs: 2000 })
  ).rejects.toThrow('engagement failed');
  expect(bridge.engage).not.toHaveBeenCalled();
});

it('uses ordinary engagement on older iOS builds', async () => {
  delete bridge.engageWhenReady;
  await Apptentive.engageWhenReady('Launch', { timeoutMs: 2000 });
  expect(bridge.engage).toHaveBeenCalledWith('Launch');
});

it('uses ordinary engagement on Android', async () => {
  Platform.OS = 'android';
  await Apptentive.engageWhenReady('Launch', { timeoutMs: 2000 });
  expect(bridge.engage).toHaveBeenCalledWith('Launch');
  expect(bridge.engageWhenReady).not.toHaveBeenCalled();
});
