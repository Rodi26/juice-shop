const http = require('node:http')
const https = require('node:https')
const crypto = require('node:crypto')
const zlib = require('node:zlib')

const targets = [
  ['zod', '4.4.3'],
  ['ajv', '6.15.0'],
  ['uglify-js', '3.19.3']
]
const repo = process.env.NPM_REPO_RESOLVE
const proxyUrl = process.env.JF_URL
const publicUrl = process.env.JF_PUBLIC_URL
const accessToken = process.env.JF_ACCESS_TOKEN
const iapJwt = process.env.IAP_GOOGLE_JWT
const bufferedUrl = process.env.JF_BUFFERED_URL
const repeats = 20
const npmEncoding = 'gzip, deflate, br'

if (![repo, proxyUrl, publicUrl, accessToken, iapJwt].every(Boolean)) {
  throw new Error('Missing npm repository, JFrog URL, public URL, or credentials')
}

function fetchBody (base, path, agent, directIap = false, acceptEncoding = 'identity') {
  const url = new URL(path, base)
  const client = url.protocol === 'https:' ? https : http
  const headers = {
    authorization: `Bearer ${accessToken}`,
    'accept-encoding': acceptEncoding,
    'user-agent': 'juice-shop-iap-integrity-diagnostic'
  }
  if (directIap) headers['proxy-authorization'] = `Bearer ${iapJwt}`

  return new Promise(resolve => {
    const req = client.get(url, { agent, headers }, res => {
      const chunks = []
      let rawSize = 0
      res.on('data', chunk => {
        rawSize += chunk.length
        if (rawSize > 25 * 1024 * 1024) {
          req.destroy(new Error('response exceeded 25 MiB'))
          return
        }
        chunks.push(chunk)
      })
      res.on('end', () => {
        try {
          const raw = Buffer.concat(chunks)
          const encoding = res.headers['content-encoding'] ?? 'identity'
          const body = encoding === 'gzip' ? zlib.gunzipSync(raw)
            : encoding === 'deflate' ? zlib.inflateSync(raw)
              : encoding === 'br' ? zlib.brotliDecompressSync(raw)
                : encoding === 'identity' ? raw
                  : (() => { throw new Error(`unexpected content encoding ${encoding}`) })()
          resolve({
            status: res.statusCode,
            body,
            rawSize,
            announced: res.headers['content-length'] ?? null,
            contentType: res.headers['content-type'] ?? null,
            encoding
          })
        } catch (error) {
          resolve({ error: error.message })
        }
      })
      res.on('error', error => resolve({ error: error.code ?? error.message }))
    })
    req.setTimeout(120000, () => req.destroy(new Error('timeout')))
    req.on('error', error => resolve({ error: error.code ?? error.message }))
  })
}

function describeUrl (value) {
  const url = new URL(value)
  return `${url.protocol}//${url.host}${url.pathname}`
}

function hop (value, headers) {
  const url = new URL(value)
  const client = url.protocol === 'https:' ? https : http
  return new Promise(resolve => {
    const req = client.get(url, { headers }, res => {
      const chunks = []
      let size = 0
      res.on('data', chunk => {
        size += chunk.length
        if (size <= 25 * 1024 * 1024) chunks.push(chunk)
      })
      res.on('end', () => resolve({
        status: res.statusCode,
        location: res.headers.location,
        type: res.headers['content-type'] ?? null,
        encoding: res.headers['content-encoding'] ?? 'identity',
        size,
        head: Buffer.concat(chunks).subarray(0, 60).toString('latin1').replace(/[^\x20-\x7e]/g, '.')
      }))
      res.on('error', error => resolve({ error: error.code ?? error.message }))
    })
    req.setTimeout(60000, () => req.destroy(new Error('timeout')))
    req.on('error', error => resolve({ error: error.code ?? error.message }))
  })
}

async function probeTarballUrl (label, value, headers) {
  let current = value
  for (let i = 0; i < 6; i++) {
    const result = await hop(current, i === 0 ? headers : { 'user-agent': headers['user-agent'] })
    if (result.error) {
      console.log(`${label} hop ${i}: ${describeUrl(current)} error ${result.error}`)
      return
    }
    console.log(`${label} hop ${i}: ${describeUrl(current)} -> HTTP ${result.status}, type ${result.type}, encoding ${result.encoding}, ${result.size} bytes, starts with "${result.head}"${result.location ? `, redirect to ${describeUrl(new URL(result.location, current).toString())}` : ''}`)
    if (!result.location) return
    current = new URL(result.location, current).toString()
  }
}

async function main () {
  const prefix = `/artifactory/api/npm/${repo}/`
  const metadataAgent = new http.Agent({ keepAlive: true, maxSockets: 1 })
  const packages = []
  for (const [name, version] of targets) {
    const response = await fetchBody(proxyUrl, `${prefix}${name}`, metadataAgent)
    if (response.error || response.status !== 200) {
      throw new Error(`packument ${name}: ${response.error ?? `HTTP ${response.status}`}`)
    }
    const packument = JSON.parse(response.body.toString('utf8'))
    const integrity = packument.versions?.[version]?.dist?.integrity
    if (!integrity?.startsWith('sha512-')) {
      throw new Error(`packument ${name}@${version}: missing SHA-512 integrity`)
    }
    packages.push({
      name, version, integrity,
      tarball: packument.versions[version].dist.tarball,
      path: `${prefix}${name}/-/${name}-${version}.tgz`
    })
  }
  metadataAgent.destroy()

  let failures = 0
  const scenarios = [
    ['local proxy, 1 socket', proxyUrl, false, 1, 'identity'],
    ['local proxy, 5 sockets', proxyUrl, false, 5, 'identity'],
    ['public IAP, 5 sockets', publicUrl, true, 5, 'identity'],
    ['local proxy, 5 sockets, npm-like encoding', proxyUrl, false, 5, npmEncoding],
    ['public IAP, 5 sockets, npm-like encoding', publicUrl, true, 5, npmEncoding]
  ]
  if (bufferedUrl) {
    scenarios.push(
      ['buffered proxy, 5 sockets', bufferedUrl, false, 5, 'identity'],
      ['buffered proxy, 5 sockets, npm-like encoding', bufferedUrl, false, 5, npmEncoding]
    )
  }

  for (const [label, base, directIap, maxSockets, acceptEncoding] of scenarios) {
    const agent = directIap
      ? new https.Agent({ keepAlive: true, maxSockets })
      : new http.Agent({ keepAlive: true, maxSockets })
    const results = await Promise.all(packages.flatMap(pkg =>
      Array.from({ length: repeats }, async () => {
        const response = await fetchBody(base, pkg.path, agent, directIap, acceptEncoding)
        const digest = response.body
          ? `sha512-${crypto.createHash('sha512').update(response.body).digest('base64')}`
          : null
        return { package: `${pkg.name}@${pkg.version}`, expected: pkg.integrity,
          status: response.status, error: response.error, digest,
          bytes: response.body?.length, rawBytes: response.rawSize,
          announced: response.announced, type: response.contentType,
          encoding: response.encoding }
      })
    ))
    agent.destroy()
    const bad = results.filter(r => r.status !== 200 || r.digest !== r.expected)
    failures += bad.length
    const encodings = {}
    for (const result of results) {
      const key = result.encoding ?? result.error ?? 'none'
      encodings[key] = (encodings[key] ?? 0) + 1
    }
    console.log(`${label}: ${results.length - bad.length}/${results.length} valid, encodings ${JSON.stringify(encodings)}`)
    for (const result of bad.slice(0, 12)) {
      console.log(JSON.stringify({ package: result.package, status: result.status,
        error: result.error, bytes: result.bytes, rawBytes: result.rawBytes,
        announced: result.announced, type: result.type, encoding: result.encoding,
        digest: result.digest, expected: result.expected }))
    }
  }
  const sample = packages[0]
  console.log(`dist.tarball announced by the packument for ${sample.name}@${sample.version}: ${describeUrl(sample.tarball)}`)
  await probeTarballUrl('dist.tarball without credentials', sample.tarball, { 'user-agent': 'juice-shop-iap-integrity-diagnostic' })
  await probeTarballUrl('dist.tarball with registry token only', sample.tarball, {
    authorization: `Bearer ${accessToken}`,
    'user-agent': 'juice-shop-iap-integrity-diagnostic'
  })
  if (failures) process.exitCode = 1
}

main().catch(error => { console.error(error.message); process.exitCode = 1 })
