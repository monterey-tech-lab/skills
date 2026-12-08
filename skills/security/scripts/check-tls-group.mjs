#!/usr/bin/env node
// Reports the negotiated TLS 1.3 group for a host using `openssl s_client`.
// Certificate verification is mandatory: unverified handshakes can be MITM'd and must not
// be treated as proof of the real server group.
// Node 22 `tlsSocket.getEphemeralKeyInfo()` returns {} for hybrid ML-KEM groups even when
// OpenSSL 3.5 negotiated X25519MLKEM768; Node 24.19.0+ / 26.5.0+ can report TLSGroup.
// Hybrid groups print `Negotiated TLS1.3 group: <name>`. Classical ECDH prints `Peer Temp Key:`.
// Usage:
//   node scripts/check-tls-group.mjs --host=api.example.com [--port=443] [--servername=api.example.com] [--cafile=corp-ca.pem] [--require-hybrid]
// Status on stderr; JSON on stdout. Requires `openssl` on PATH (OpenSSL 3.5+ for hybrid groups).

import { spawnSync } from 'node:child_process'
import { existsSync } from 'node:fs'

function fail(message, code = 1) {
  process.stderr.write(`check-tls-group: ${message}\n`)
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

function isIpv4(value) {
  const parts = value.split('.')
  if (parts.length !== 4) return false
  return parts.every((part) => /^[0-9]{1,3}$/.test(part) && Number(part) <= 255)
}

function isHostname(value) {
  if (value.length < 1 || value.length > 253) return false
  return value.split('.').every((label) => /^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$/.test(label))
}

const host = arg('host')
if (!host) fail('missing --host=<hostname>. Example: node scripts/check-tls-group.mjs --host=api.example.com --require-hybrid')
if (!isHostname(host) && !isIpv4(host)) {
  fail(`invalid --host=${host}. Use a DNS name or IPv4 address with no spaces or shell characters.`)
}

const port = arg('port', '443')
if (!/^[0-9]+$/.test(port) || Number(port) < 1 || Number(port) > 65535) fail('port must be an integer 1-65535')

const servername = arg('servername', host)
if (!isHostname(servername)) {
  fail(`invalid --servername=${servername}. Pass the certificate DNS name, not an IP address.`)
}
if (isIpv4(host) && servername === host) {
  fail('when --host is an IP address, pass --servername=<cert-dns-name> so hostname verification can run.')
}

const cafile = arg('cafile')
if (cafile) {
  if (cafile.includes('..') || cafile.startsWith('-')) fail('invalid --cafile path')
  if (!existsSync(cafile)) fail(`--cafile not found: ${cafile}`)
}

const requireHybrid = process.argv.includes('--require-hybrid')

const opensslArgs = [
  's_client',
  '-connect', `${host}:${port}`,
  '-servername', servername,
  '-tls1_3',
  '-verify_hostname', servername,
  '-verify_return_error',
]
if (cafile) opensslArgs.push('-CAfile', cafile)

// 15s covers a slow TLS handshake; a hung peer must not stall the helper.
const openssl = spawnSync('openssl', opensslArgs, { encoding: 'utf8', input: 'Q\n', timeout: 15_000 })

if (openssl.error?.code === 'ENOENT') {
  fail('openssl is not on PATH. Install OpenSSL 3.5+ and retry.')
}
if (openssl.error) fail(`openssl failed to start: ${openssl.error.message}`)
if (openssl.signal) fail(`openssl stopped by signal ${openssl.signal}. Retry the handshake.`)
if (openssl.status !== 0) {
  fail(`openssl s_client exited ${openssl.status}. Refusing to trust a group from a failed handshake.`, openssl.status ?? 1)
}

const transcript = `${openssl.stdout || ''}\n${openssl.stderr || ''}`

function fieldAfter(label) {
  for (const line of transcript.split('\n')) {
    if (line.startsWith(label)) return line.slice(label.length).trim()
  }
  return null
}

const verifyLine = fieldAfter('Verify return code:')
if (!verifyLine) {
  fail('openssl s_client did not print a certificate verify result. Confirm the host speaks TLS 1.3 and the handshake completed.')
}
const verifyCode = verifyLine.split(' ')[0]
if (verifyCode !== '0') {
  fail(
    `certificate verification failed (Verify return code: ${verifyCode}). Refusing to trust the negotiated group. Pass --cafile=<pem> for a private CA.`,
    3,
  )
}

const negotiated = fieldAfter('Negotiated TLS1.3 group:')
const tempKey = fieldAfter('Peer Temp Key:')
const group = negotiated || (tempKey ? tempKey.split(',')[0].trim() : null)
if (!group) {
  fail(
    'openssl s_client verified the certificate but printed neither "Negotiated TLS1.3 group" nor "Peer Temp Key". Confirm OpenSSL is 3.5+ and the handshake completed. Node 22 getEphemeralKeyInfo() {} is not a substitute.',
  )
}

const protocol = fieldAfter('Protocol:')
const cipherLine = transcript.split('\n').find((line) => line.startsWith('New, ') && line.includes('Cipher is '))
const cipher = cipherLine ? cipherLine.split('Cipher is ')[1].trim() : fieldAfter('Cipher is')
const hybrid = /MLKEM/i.test(group)
const result = {
  host,
  port: Number(port),
  servername,
  protocol,
  cipher,
  group,
  hybrid,
  verified: true,
  source: 'openssl s_client',
}

process.stdout.write(`${JSON.stringify(result)}\n`)

if (requireHybrid && !hybrid) {
  process.stderr.write(`check-tls-group: negotiated group ${group} is not an ML-KEM hybrid. Enable X25519MLKEM768 (RFC 10024) and retry.\n`)
  process.exit(2)
}
