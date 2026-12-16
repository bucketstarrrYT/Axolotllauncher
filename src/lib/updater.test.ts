import { describe, expect, mock, test } from 'bun:test'

let pluginChecks = 0
let fallbackChecks = 0
let fallbackStages = 0

mock.module('../ipc/tauri', () => ({ hasTauri: () => true, tauri: () => null }))
mock.module('../ipc/commands', () => ({
  appVersion: async () => '0.1.0',
  isFlatpak: async () => false,
  runningGames: async () => [],
  updateFallbackCheck: async () => { fallbackChecks++; return null },
  updateFallbackRun: async () => { throw new Error('updater must remain disabled') },
  updateFallbackStage: async () => { fallbackStages++; throw new Error('updater must remain disabled') },
  updateStaged: async () => null,
  updateDeltaStage: async () => null,
  updateStableReturnStage: async () => null,
  updateFallbackLatest: async () => null,
  showAfterUpdate: async () => {},
  runningGamesCount: async () => 0,
}))
mock.module('@tauri-apps/plugin-updater', () => ({
  check: async () => { pluginChecks++; throw new Error('upstream updater must never be queried') },
}))
mock.module('@tauri-apps/plugin-process', () => ({ exit: async () => {}, relaunch: async () => {} }))
mock.module('./prefs', () => ({ readPref: (_key: string, fallback: string) => fallback, writePref: () => {}, flushPrefs: async () => {} }))
mock.module('../state/ui', () => ({ showToast: () => {} }))
mock.module('./api', () => ({ openExt: () => {} }))
mock.module('./crash', () => ({ reportError: async () => {} }))
mock.module('./telemetry', () => ({ cancelAppExit: () => {}, track: () => {}, trackAppExit: () => {}, trackFailure: () => {} }))

const updater = await import('./updater')

describe('AxolotlLauncher update policy', () => {
  test('automatic update checks are disabled until Axolotl owns a signing key and manifest', async () => {
    expect(await updater.autoUpdate()).toBeNull()
    expect(pluginChecks).toBe(0)
    expect(fallbackChecks).toBe(0)
    expect(fallbackStages).toBe(0)
  })

  test('boot startup does not install a staged upstream update', async () => {
    expect(await updater.bootUpdate()).toBe(false)
    expect(pluginChecks).toBe(0)
    expect(fallbackChecks).toBe(0)
    expect(fallbackStages).toBe(0)
  })

  test('periodic polling is a no-op', async () => {
    updater.pollUpdate()
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(pluginChecks).toBe(0)
    expect(fallbackChecks).toBe(0)
    expect(fallbackStages).toBe(0)
  })
})
