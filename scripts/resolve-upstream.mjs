#!/usr/bin/env node
/**
 * Query upstream GitHub refs via `git ls-remote` (no GitHub API rate limit)
 * and compare against `/opt/DeepSeek Harness/build-info.json` using strict SemVer 2.0.
 */
import { execFileSync } from 'node:child_process'
import { existsSync, readFileSync } from 'node:fs'

const args = process.argv.slice(2)
function argValue(flag, fallback) {
  const idx = args.indexOf(flag)
  return idx >= 0 && idx + 1 < args.length ? args[idx + 1] : fallback
}

const upstreamUrl = argValue('--upstream', 'https://github.com/deepseek-ai/deepseek-harness.git')
const channel = argValue('--channel', 'release')
const buildInfoPath = argValue('--build-info', '/opt/DeepSeek Harness/build-info.json')

function parseSemver(raw) {
  const cleaned = raw.replace(/^dsh-v/u, '').replace(/^v/u, '').trim()
  const match = /^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+([0-9A-Za-z.-]+))?$/u.exec(cleaned)
  if (!match) return null
  return {
    raw: cleaned,
    major: Number(match[1]),
    minor: Number(match[2]),
    patch: Number(match[3]),
    prerelease: match[4] ? match[4].split('.') : [],
  }
}

function compareIdentifiers(a, b) {
  const aNum = /^\d+$/u.test(a)
  const bNum = /^\d+$/u.test(b)
  if (aNum && bNum) return Number(a) - Number(b)
  if (aNum && !bNum) return -1
  if (!aNum && bNum) return 1
  return a.localeCompare(b)
}

function compareSemver(vA, vB) {
  if (vA.major !== vB.major) return vA.major - vB.major
  if (vA.minor !== vB.minor) return vA.minor - vB.minor
  if (vA.patch !== vB.patch) return vA.patch - vB.patch
  if (vA.prerelease.length === 0 && vB.prerelease.length === 0) return 0
  if (vA.prerelease.length === 0) return 1
  if (vB.prerelease.length === 0) return -1
  const len = Math.max(vA.prerelease.length, vB.prerelease.length)
  for (let i = 0; i < len; i++) {
    if (i >= vA.prerelease.length) return -1
    if (i >= vB.prerelease.length) return 1
    const diff = compareIdentifiers(vA.prerelease[i], vB.prerelease[i])
    if (diff !== 0) return diff
  }
  return 0
}

const output = execFileSync('git', ['ls-remote', '--heads', '--tags', upstreamUrl], {
  encoding: 'utf8',
  timeout: 45_000,
  env: { ...process.env, GIT_TERMINAL_PROMPT: '0' },
})

let masterCommit = null
const directTags = new Map()
const peeledTags = new Map()

for (const line of output.split('\n')) {
  const trimmed = line.trim()
  if (!trimmed) continue
  const [sha, ref] = trimmed.split(/\s+/u)
  if (!sha || !ref) continue
  if (ref === 'refs/heads/master' || ref === 'refs/heads/main') {
    if (ref === 'refs/heads/master' || !masterCommit) masterCommit = sha
  } else if (ref.startsWith('refs/tags/dsh-v')) {
    if (ref.endsWith('^{}')) {
      peeledTags.set(ref.slice('refs/tags/'.length, -3), sha)
    } else {
      directTags.set(ref.slice('refs/tags/'.length), sha)
    }
  }
}

const releases = []
for (const [tag, directSha] of directTags.entries()) {
  const semver = parseSemver(tag)
  if (!semver) continue
  const commit = peeledTags.get(tag) ?? directSha
  releases.push({ tag, version: semver.raw, semver, commit })
}
releases.sort((a, b) => compareSemver(a.semver, b.semver))
const latestRelease = releases.at(-1) ?? null

let installed = null
if (existsSync(buildInfoPath)) {
  try {
    installed = JSON.parse(readFileSync(buildInfoPath, 'utf8'))
  } catch {
    installed = null
  }
}

let targetRef
let targetTag = null
let targetVersion = null
let targetCommit = null
let updateAvailable = false
let reason = ''

if (channel === 'master') {
  if (!masterCommit) throw new Error('Unable to resolve refs/heads/master from upstream')
  targetRef = 'origin/master'
  targetCommit = masterCommit
  targetTag = latestRelease && latestRelease.commit === masterCommit ? latestRelease.tag : null
  targetVersion = latestRelease ? latestRelease.version : null
  // Local parity builds carry their own commit on top of an upstream base;
  // compare upstream master against that base, not the local patch commit.
  const installedBase = installed?.upstreamCommit || installed?.commit
  if (!installed || !installedBase) {
    updateAvailable = true
    reason = 'No installed build-info.json found'
  } else if (installedBase !== masterCommit) {
    updateAvailable = true
    reason = `Upstream master moved from ${installedBase.slice(0, 10)} to ${masterCommit.slice(0, 10)}`
  } else {
    updateAvailable = false
    reason = `Already up to date with upstream master (${masterCommit.slice(0, 10)})`
  }
} else {
  if (!latestRelease) throw new Error('No dsh-v* release tags found on upstream')
  targetRef = latestRelease.tag
  targetTag = latestRelease.tag
  targetVersion = latestRelease.version
  targetCommit = latestRelease.commit
  if (!installed || !installed.version) {
    updateAvailable = true
    reason = 'No installed build-info.json found'
  } else {
    const instSemver = parseSemver(installed.version)
    if (!instSemver) {
      updateAvailable = installed.commit !== latestRelease.commit
      reason = updateAvailable ? `New upstream release ${latestRelease.tag}` : `At ${latestRelease.tag}`
    } else {
      const cmp = compareSemver(latestRelease.semver, instSemver)
      const installedTag = installed.upstreamTag ?? installed.tag
      const installedBase = installed.upstreamCommit ?? installed.commit
      if (cmp > 0) {
        updateAvailable = true
        reason = `New official version ${latestRelease.version} > installed ${installed.version}`
      } else if (cmp === 0 && installedTag === latestRelease.tag && installedBase && installedBase !== latestRelease.commit) {
        updateAvailable = true
        reason = `Tag ${latestRelease.tag} commit moved to ${latestRelease.commit.slice(0, 10)}`
      } else {
        updateAvailable = false
        reason = `Installed version ${installed.version} (${(installedBase || '').slice(0, 10)}) is already at or newer than latest release ${latestRelease.tag}`
      }
    }
  }
}

process.stdout.write(`${JSON.stringify({
  channel,
  upstreamUrl,
  targetRef,
  targetTag,
  targetVersion,
  targetCommit,
  masterCommit,
  latestReleaseTag: latestRelease?.tag ?? null,
  latestReleaseVersion: latestRelease?.version ?? null,
  latestReleaseCommit: latestRelease?.commit ?? null,
  installedVersion: installed?.version ?? null,
  installedDebVersion: installed?.debVersion ?? null,
  installedCommit: installed?.commit ?? null,
  installedUpstreamCommit: installed?.upstreamCommit ?? null,
  installedUpstreamTag: installed?.upstreamTag ?? null,
  installedChannel: installed?.channel ?? null,
  installedAt: installed?.builtAt ?? null,
  updateAvailable,
  reason,
}, null, 2)}\n`)
