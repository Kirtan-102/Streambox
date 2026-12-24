// AWS Lambda (Node.js) behind a Function URL.
// Checks the user's Firebase login and VIP status, then returns a
// short-lived presigned S3 link. Environment variables:
//   BUCKET_NAME, FIREBASE_PROJECT_ID
import crypto from 'node:crypto';

const BUCKET = process.env.BUCKET_NAME;
const PROJECT = process.env.FIREBASE_PROJECT_ID;
const REGION = process.env.BUCKET_REGION || process.env.AWS_REGION;
const LINK_LIFETIME_SECONDS = 1800; // video link works for 30 minutes

const json = (statusCode, body) => ({
  statusCode,
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify(body),
});

export const handler = async (event) => {
  try {
    if (!BUCKET || !PROJECT) {
      return json(500, { error: 'Server is not configured.' });
    }

    // 1) Firebase login token from the Authorization header
    const headers = event.headers || {};
    const authHeader = headers.authorization || headers.Authorization || '';
    const idToken = authHeader.startsWith('Bearer ')
      ? authHeader.slice(7).trim()
      : '';
    if (!idToken) return json(401, { error: 'Missing login token.' });

    const uid = uidFromToken(idToken);
    if (!uid) return json(401, { error: 'Invalid login token.' });

    // 2) Which movie?
    let movieId = '';
    try {
      movieId = JSON.parse(event.body || '{}').movieId;
    } catch (_) {
      /* ignore */
    }
    if (typeof movieId !== 'string' || !/^[A-Za-z0-9_-]{1,100}$/.test(movieId)) {
      return json(400, { error: 'Invalid movie.' });
    }

    // 3) Read the user and the movie from Firestore AS THE USER.
    //    Firestore checks the token and the security rules for us.
    const user = await getDoc(`users/${uid}`, idToken);
    if (user.status === 401 || user.status === 403) {
      return json(401, { error: 'Login expired. Please log in again.' });
    }
    if (user.status !== 200) {
      return json(403, { error: 'User profile not found.' });
    }

    const movie = await getDoc(`movies/${movieId}`, idToken);
    if (movie.status === 404) return json(404, { error: 'Movie not found.' });
    if (movie.status !== 200) {
      return json(502, { error: 'Could not read the movie.' });
    }

    if (!flag(movie.fields, 'isAvailable')) {
      return json(404, { error: 'This movie is not available.' });
    }

    // 4) VIP check
    if (flag(movie.fields, 'isVipRequired') && !flag(user.fields, 'isVip')) {
      return json(403, { error: 'VIP access required.' });
    }

    // 5) Safe file name only
    const key = text(movie.fields, 'videoKey');
    if (!/^movies\/[A-Za-z0-9._-]+$/.test(key)) {
      return json(500, { error: 'Movie has no valid video file.' });
    }

    return json(200, {
      url: presignGetUrl(key, LINK_LIFETIME_SECONDS),
      expiresIn: LINK_LIFETIME_SECONDS,
    });
  } catch (e) {
    console.error(e);
    return json(500, { error: 'Server error.' });
  }
};

// ---------- helpers ----------

const flag = (fields, name) => fields?.[name]?.booleanValue === true;
const text = (fields, name) => fields?.[name]?.stringValue || '';

// Reads the uid from the token. This is NOT trusted by itself:
// Firestore rejects the request if the token is fake.
function uidFromToken(token) {
  try {
    const payload = JSON.parse(
      Buffer.from(token.split('.')[1], 'base64url').toString('utf8')
    );
    if (payload.aud !== PROJECT) return null;
    if (payload.iss !== `https://securetoken.google.com/${PROJECT}`) return null;
    if (!payload.exp || payload.exp * 1000 < Date.now()) return null;
    const uid = payload.user_id || payload.sub;
    return typeof uid === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(uid)
      ? uid
      : null;
  } catch (_) {
    return null;
  }
}

async function getDoc(path, idToken) {
  const url = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents/${path}`;
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${idToken}` },
  });
  if (!res.ok) return { status: res.status, fields: null };
  const data = await res.json();
  return { status: 200, fields: data.fields || {} };
}

// Builds a temporary S3 download link (AWS Signature V4, no libraries needed).
function presignGetUrl(key, expiresIn) {
  const accessKey = process.env.AWS_ACCESS_KEY_ID;
  const secretKey = process.env.AWS_SECRET_ACCESS_KEY;
  const sessionToken = process.env.AWS_SESSION_TOKEN;
  const host = `${BUCKET}.s3.${REGION}.amazonaws.com`;

  const amzDate = new Date().toISOString().replace(/[:-]|\.\d{3}/g, '');
  const dateStamp = amzDate.slice(0, 8);
  const scope = `${dateStamp}/${REGION}/s3/aws4_request`;

  const encode = (s) =>
    encodeURIComponent(s).replace(
      /[!'()*]/g,
      (c) => '%' + c.charCodeAt(0).toString(16).toUpperCase()
    );
  const canonicalUri = '/' + key.split('/').map(encode).join('/');

  const params = {
    'X-Amz-Algorithm': 'AWS4-HMAC-SHA256',
    'X-Amz-Credential': `${accessKey}/${scope}`,
    'X-Amz-Date': amzDate,
    'X-Amz-Expires': String(expiresIn),
    'X-Amz-SignedHeaders': 'host',
  };
  if (sessionToken) params['X-Amz-Security-Token'] = sessionToken;

  const canonicalQuery = Object.keys(params)
    .sort()
    .map((k) => `${encode(k)}=${encode(params[k])}`)
    .join('&');

  const canonicalRequest = [
    'GET',
    canonicalUri,
    canonicalQuery,
    `host:${host}\n`,
    'host',
    'UNSIGNED-PAYLOAD',
  ].join('\n');

  const sha256 = (s) => crypto.createHash('sha256').update(s).digest('hex');
  const hmac = (k, s) => crypto.createHmac('sha256', k).update(s).digest();

  const stringToSign = ['AWS4-HMAC-SHA256', amzDate, scope, sha256(canonicalRequest)].join('\n');
  const kDate = hmac('AWS4' + secretKey, dateStamp);
  const kRegion = hmac(kDate, REGION);
  const kService = hmac(kRegion, 's3');
  const kSigning = hmac(kService, 'aws4_request');
  const signature = crypto.createHmac('sha256', kSigning).update(stringToSign).digest('hex');

  return `https://${host}${canonicalUri}?${canonicalQuery}&X-Amz-Signature=${signature}`;
}
