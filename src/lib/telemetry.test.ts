import { describe, expect, mock, test } from 'bun:test'

const store = new Map<string, string>()
Object.defineProperty(globalThis, 'localStorage', {
  value: {
    getItem: (key: string) => store.get(key) ?? null,
    setItem: (key: string, value: string) => void store.set(key, String(value)),
    removeItem: (key: string) => void store.delete(key),
  },
  configurable: true,
})

const networkCalls: string[] = []
mock.module('../ipc/tauri', () => ({ hasTauri: () => true }))
mock.module('../ipc/commands', () => ({
  appVersion: async () => '0.1.0',
  deviceSpecs: async () => ({}),
  diskKind: async () => 'unknown',
  millidaApi: async (path: string) => { networkCalls.push(path); return {} },
  realtimeBeat: async () => { networkCalls.push('realtime'); return 'sent' },
  rememberBeat: async () => {},
  rememberInstallId: async () => {},
  setGameTelemetry: async () => {},
}))
mock.module('./api', () => ({ LAUNCHER_API: 'https://example.invalid', apiHeaders: () => ({}) }))
mock.module('./gpu', () => ({ detectGpu: () => 'test-gpu' }))
mock.module('./telemetryPrivacy', () => ({ errorCode: () => 'test', scrubText: (value: string) => value }))
mock.module('./errorKind', () => ({ classifyError: () => 'unknown' }))
mock.module('./prefs', () => ({ readPref: (_key: string, fallback: string) => fallback, writePref: (key: string, value: string) => void store.set(key, value) }))
mock.module('./noted', () => ({ noted: () => () => {} }))

const telemetry = await import('./telemetry')

describe('AxolotlLauncher privacy defaults', () => {
  test('telemetry is always disabled even with no preference stored', () => {
    expect(telemetry.telemetryEnabled()).toBe(false)
    expect(store.has('m-telemetry-off')).toBe(false)
  })

  test('track and flush do not send usage or hardware information', async () => {
    telemetry.track('app_start', { screen: 'launcher' })
    telemetry.track('game_launch', { version: '1.21.11' })
    await telemetry.flushTelemetry()
    await telemetry.initTelemetry(20)
    expect(networkCalls).toEqual([])
    expect(store.has('m-telemetry-queue')).toBe(false)
  })

  test('the settings bridge cannot turn telemetry back on', () => {
    telemetry.setTelemetryEnabled(true)
    expect(telemetry.telemetryEnabled()).toBe(false)
    expect(store.get('m-telemetry-off')).toBe('1')
  })

  test('disabling telemetry clears any stale local queue', () => {
    store.set('m-telemetry-queue', JSON.stringify([{ type: 'old_event' }]))
    telemetry.setTelemetryEnabled(false)
    expect(store.has('m-telemetry-queue')).toBe(false)
    expect(networkCalls).toEqual([])
  })
})
