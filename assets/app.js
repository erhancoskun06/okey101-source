const BASE = (window.APP_BASE || document.querySelector('meta[name="app-base"]')?.content || '').trim();

function getAdmin(){
  try { return JSON.parse(localStorage.getItem('okey101_admin') || 'null'); }
  catch { return null; }
}
function setAdmin(obj){ localStorage.setItem('okey101_admin', JSON.stringify(obj || {})); }
function clearAdmin(){ localStorage.removeItem('okey101_admin'); }

async function _apiOnce(path, opts={}){
  const o = { ...opts };
  const headers = { ...(o.headers || {}) };

  const hasBody = (o.body !== undefined && o.body !== null);
  if (hasBody && !o.method) o.method = 'POST';

  // If body is an object, stringify automatically
  if (hasBody && typeof o.body !== 'string') {
    try { o.body = JSON.stringify(o.body); } catch { o.body = ''; }
  }

  const admin = getAdmin();

  // Bearer token works even if PHP sessions are flaky on shared hosting
  if (admin?.token && !headers['Authorization']) headers['Authorization'] = `Bearer ${admin.token}`;

  // CSRF for session-protected admin routes
  if (admin?.csrf) headers['X-CSRF-Token'] = admin.csrf;

  if (hasBody && !headers['Content-Type']) headers['Content-Type'] = 'application/json; charset=utf-8';

  const r = await fetch(`${BASE}/api.php?r=${path}`, {
    credentials: 'same-origin',
    ...o,
    headers
  });

  const txt = await r.text();
  let j=null;
  try { j = JSON.parse(txt); }
  catch { j = { error:'bad_json', raw: txt.slice(0, 800) }; }
  return { ok:r.ok, status:r.status, data:j };
}

async function api(path, opts={}){
  const isAdminCall = path.startsWith('admin/') && !['admin/login','admin/me','admin/logout'].includes(path);

  // If calling admin endpoints without csrf, try refresh from admin/me
  const admin = getAdmin();
  if (isAdminCall && !admin?.csrf) {
    const me = await _apiOnce('admin/me', { method:'GET' });
    if (me.ok && me.data?.ok && me.data?.csrf) setAdmin({ ...(admin||{}), csrf: me.data.csrf, ts: Date.now() });
  }

  let res = await _apiOnce(path, opts);

  // If CSRF fails, refresh once and retry
  if (isAdminCall && res?.data?.error === 'csrf') {
    const me = await _apiOnce('admin/me', { method:'GET' });
    if (me.ok && me.data?.ok && me.data?.csrf) setAdmin({ ...(getAdmin()||{}), csrf: me.data.csrf, ts: Date.now() });
    res = await _apiOnce(path, opts);
  }

  return res;
}

async function requireAdminLogin(opts={}) {
  const redirect = (opts && typeof opts.redirect === 'boolean') ? opts.redirect : false;
  const res = await api('admin/me', { method:'GET' });
  if (!res.ok || !res.data.ok) {
    if (redirect) location.href = `${BASE}/admin_login.html`;
    return false;
  }
  const cur = getAdmin() || {};
  setAdmin({ ...cur, csrf: res.data.csrf || cur.csrf, ts: Date.now() });
  return true;
}

function logoutAdmin(){
  clearAdmin();
  fetch(`${BASE}/api.php?r=admin/logout`, { method:'POST', credentials:'same-origin' }).catch(()=>{});
  location.href = `${BASE}/admin_login.html`;
}
