#!/usr/bin/env node
// Checks that an AI-suggested package exists on the official registry before install.
// Usage:
//   node scripts/verify-package.mjs --name=stripe
//   node scripts/verify-package.mjs --ecosystem=pypi --name=requests
// Status on stderr; JSON on stdout. Does not install anything.
// npm is required for --ecosystem=npm (default). PyPI uses HTTPS to pypi.org.

const REGISTRY_TIMEOUT_MS = 30_000 // npm view and PyPI lookups hang if the registry is unreachable

function fail(message, code = 1) {
  process.stderr.write(`verify-package: ${message}\n`)
  process.exit(code)
}

function arg(name, fallback) {
  const prefix = `--${name}=`
  const raw = process.argv.slice(2).find((value) => value.startsWith(prefix))
  if (!raw) return fallback
  const value = raw.slice(prefix.length).trim()
  if (!value) fail(`missing ${prefix}<value>`)
  return value
}

const ecosystem = arg('ecosystem', 'npm')
if (ecosystem !== 'npm' && ecosystem !== 'pypi') {
  fail('invalid --ecosystem. Use npm (default) or pypi.')
}

const name = arg('name')
if (!name) fail('missing --name=<pkg>. Example: node scripts/verify-package.mjs --name=stripe')

if (ecosystem === 'npm') {
  if (!/^(@[a-z0-9-~][a-z0-9-._~]*\/)?[a-z0-9-~][a-z0-9-._~]*$/.test(name)) {
    fail(`invalid npm package name: ${name}`)
  }
  await checkNpm(name)
} else {
  if (!/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(name)) {
    fail(`invalid PyPI package name: ${name}`)
  }
  await checkPypi(name)
}

async function checkNpm(packageName) {
  const { spawnSync } = await import('node:child_process')
  const view = spawnSync('npm', ['view', packageName, '--json'], { encoding: 'utf8', timeout: REGISTRY_TIMEOUT_MS })
  if (view.error?.code === 'ENOENT') fail('npm is not on PATH. Install Node.js/npm and retry.')
  if (view.error) fail(`npm failed to start: ${view.error.message}`)

  const stderr = view.stderr || ''
  const stdout = view.stdout || ''
  if (view.status !== 0) {
    if (/E404|404 Not Found|code E404/i.test(`${stdout}\n${stderr}`)) {
      process.stdout.write(`${JSON.stringify({ name: packageName, exists: false, registry: 'https://registry.npmjs.org', ecosystem: 'npm' })}\n`)
      fail(`package ${packageName} is not on the npm registry. Do not install an AI-suggested name that 404s.`, 2)
    }
    fail(`npm view failed (exit ${view.status}). ${stderr.trim() || stdout.trim() || 'Retry after checking network and registry access.'}`)
  }

  let parsed
  try {
    parsed = JSON.parse(stdout)
  } catch {
    fail('npm view returned non-JSON output. Retry with `npm view <name> --json`.')
  }

  const latest = parsed['dist-tags']?.latest || parsed.version || null
  const downloads = await npmWeeklyDownloads(parsed.name || packageName)
  const result = {
    name: parsed.name || packageName,
    exists: true,
    ecosystem: 'npm',
    latest,
    repository: parsed.repository?.url || parsed.repository || null,
    maintainers: Array.isArray(parsed.maintainers) ? parsed.maintainers.map((entry) => entry.name || entry) : [],
    created: parsed.time?.created || null,
    modified: parsed.time?.modified || null,
    downloads,
  }

  process.stderr.write('verify-package: registry hit is not trust. Check maintainers, created/modified, downloads, and repository URL before pinning latest.\n')
  process.stdout.write(`${JSON.stringify(result)}\n`)
}

async function npmWeeklyDownloads(packageName) {
  const url = `https://api.npmjs.org/downloads/point/last-week/${encodeURIComponent(packageName)}`
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(REGISTRY_TIMEOUT_MS), headers: { Accept: 'application/json' } })
    if (!response.ok) return null
    const parsed = await response.json()
    return typeof parsed.downloads === 'number' ? parsed.downloads : null
  } catch {
    return null
  }
}

async function checkPypi(packageName) {
  const url = `https://pypi.org/pypi/${encodeURIComponent(packageName)}/json`
  let response
  try {
    response = await fetch(url, { signal: AbortSignal.timeout(REGISTRY_TIMEOUT_MS), headers: { Accept: 'application/json' } })
  } catch (error) {
    fail(`PyPI lookup failed: ${error.message}. Retry after checking network access to pypi.org.`)
  }

  if (response.status === 404) {
    process.stdout.write(`${JSON.stringify({ name: packageName, exists: false, registry: 'https://pypi.org', ecosystem: 'pypi' })}\n`)
    fail(`package ${packageName} is not on PyPI. Do not install an AI-suggested name that 404s.`, 2)
  }
  if (!response.ok) {
    fail(`PyPI lookup failed (HTTP ${response.status}). Retry after checking network and registry access.`)
  }

  let parsed
  try {
    parsed = await response.json()
  } catch {
    fail('PyPI returned non-JSON output. Retry the lookup.')
  }

  const info = parsed.info || {}
  const uploadTimes = pypiUploadTimes(parsed)
  const result = {
    name: info.name || packageName,
    exists: true,
    ecosystem: 'pypi',
    latest: info.version || null,
    repository: info.project_urls?.Source || info.project_urls?.Homepage || info.home_page || null,
    maintainers: info.author ? [info.author] : [],
    created: uploadTimes.created,
    modified: uploadTimes.modified,
    downloads: null, // PyPI JSON has no official download count; check the project page
  }

  process.stderr.write('verify-package: registry hit is not trust. Check author, upload times, repository URL, and the PyPI project page before pinning latest.\n')
  process.stdout.write(`${JSON.stringify(result)}\n`)
}

function pypiUploadTimes(parsed) {
  const times = []
  const releases = parsed.releases && typeof parsed.releases === 'object' ? parsed.releases : {}
  for (const files of Object.values(releases)) {
    if (!Array.isArray(files)) continue
    for (const file of files) {
      const stamp = file?.upload_time_iso_8601 || file?.upload_time
      if (stamp) times.push(stamp)
    }
  }
  if (times.length === 0) return { created: null, modified: null }
  times.sort()
  return { created: times[0], modified: times[times.length - 1] }
}
