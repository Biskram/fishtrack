const tokenKey = 'fishtrack_admin_access_token';
const emailKey = 'fishtrack_admin_email';

const loginCard = document.getElementById('loginCard');
const app = document.getElementById('app');
const statusEl = document.getElementById('status');
const whoamiEl = document.getElementById('whoami');

const reportsBody = document.getElementById('reportsBody');
const usersBody = document.getElementById('usersBody');
const spotsBody = document.getElementById('spotsBody');
const statsEl = document.getElementById('stats');

const setStatus = (text) => {
  statusEl.textContent = text || '';
};

const getToken = () => localStorage.getItem(tokenKey) || '';

async function api(path, opts = {}) {
  const token = getToken();
  const headers = {
    'Content-Type': 'application/json',
    ...(opts.headers || {}),
  };
  if (token) headers.Authorization = `Bearer ${token}`;

  const resp = await fetch(path, { ...opts, headers });
  const text = await resp.text();
  let payload = null;
  try {
    payload = text ? JSON.parse(text) : null;
  } catch {
    payload = text;
  }
  if (!resp.ok) {
    const errText = payload?.error || `${resp.status}`;
    throw new Error(errText);
  }
  return payload;
}

function showApp(isAuthed) {
  loginCard.classList.toggle('hidden', isAuthed);
  app.classList.toggle('hidden', !isAuthed);
  const email = localStorage.getItem(emailKey) || '';
  whoamiEl.textContent = isAuthed ? `Zalogowany: ${email}` : '';
}

function renderStats(stats) {
  const entries = [
    ['Użytkownicy', stats.users],
    ['Miejscówki', stats.spots],
    ['Posty', stats.posts],
    ['Zgłoszenia', stats.reports],
    ['Komentarze 24h', stats.comments24h],
    ['Połowy 24h', stats.catches24h],
  ];
  statsEl.innerHTML = entries
    .map(
      ([label, value]) =>
        `<div class="stat"><div class="muted">${label}</div><div style="font-size:20px;font-weight:800;">${value}</div></div>`,
    )
    .join('');
}

function escapeHtml(value) {
  return String(value || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

function renderReports(items) {
  reportsBody.innerHTML = items
    .map((row) => {
      const reasons = row.reasons.length
        ? row.reasons.map((r) => `<span class="tag">${escapeHtml(r)}</span>`).join('')
        : '<span class="muted">Brak</span>';
      const reporters = row.reporters
        .slice(0, 5)
        .map((u) => `<span class="tag">${escapeHtml(u.username)}</span>`)
        .join('');
      return `
        <tr>
          <td>
            <div class="row" style="align-items:center;">
              <img class="thumb" src="${escapeHtml(row.postPhotoUrl)}" alt="post" />
              <div>
                <div><b>${escapeHtml(row.postFish)}</b></div>
                <div class="muted">${escapeHtml(row.postAuthor.username)} (${escapeHtml(row.postAuthor.email)})</div>
                <div class="mono">postId: ${escapeHtml(row.postId)}</div>
              </div>
            </div>
          </td>
          <td>${escapeHtml(row.spot.name)}<div class="muted">${escapeHtml(row.spot.region || '—')}</div></td>
          <td>
            <b>${row.reportsCount}</b>
            <div class="muted">L: ${row.likes}, K: ${row.comments}</div>
            <div class="muted">${new Date(row.latestReportAt).toLocaleString()}</div>
          </td>
          <td>
            ${reasons}
            <div style="margin-top:6px">${reporters}</div>
          </td>
          <td>
            <div class="row">
              <button class="btn-danger" data-action="delete-post" data-post-id="${escapeHtml(row.postId)}">Usuń post</button>
              <button class="btn-ok" data-action="dismiss" data-post-id="${escapeHtml(row.postId)}">Odrzuć zgłoszenia</button>
            </div>
          </td>
        </tr>
      `;
    })
    .join('');
}

function renderUsers(items) {
  usersBody.innerHTML = items
    .map(
      (u) => `
      <tr>
        <td>
          <b>${escapeHtml(u.username)}</b>
          <div class="muted">${escapeHtml(u.email)}</div>
          <div class="mono">${escapeHtml(u.id)}</div>
        </td>
        <td>${u.xp}<div class="muted">${escapeHtml(u.trustLevel)}</div></td>
        <td>
          spoty: ${u._count.spots}<br/>
          połowy: ${u._count.catches}<br/>
          posty: ${u._count.posts}
        </td>
      </tr>
    `,
    )
    .join('');
}

function renderSpots(items) {
  spotsBody.innerHTML = items
    .map(
      (s) => `
      <tr>
        <td>
          <b>${escapeHtml(s.name)}</b>
          <div class="muted">${escapeHtml(s.region || '—')} ${s.isPrivate ? '(Prywatna)' : ''}</div>
          <div class="mono">${escapeHtml(s.id)}</div>
        </td>
        <td>
          ${escapeHtml(s.owner.username)}
          <div class="muted">${escapeHtml(s.owner.email)}</div>
        </td>
        <td>
          połowy: ${s._count.catches}<br/>
          posty: ${s._count.posts}<br/>
          oceny: ${s._count.ratings}<br/>
          porady: ${s._count.tips}
        </td>
      </tr>
    `,
    )
    .join('');
}

async function loadAll() {
  setStatus('Ładowanie...');
  try {
    const [overview, reports, users, spots] = await Promise.all([
      api('/api/admin/overview'),
      api('/api/admin/reports?limit=80'),
      api('/api/admin/users?limit=40'),
      api('/api/admin/spots?limit=40'),
    ]);
    renderStats(overview);
    renderReports(reports.items || []);
    renderUsers(users.items || []);
    renderSpots(spots.items || []);
    setStatus(`OK • ${new Date().toLocaleTimeString()}`);
  } catch (err) {
    setStatus(`Błąd: ${err.message}`);
  }
}

async function login() {
  const email = document.getElementById('email').value.trim();
  const password = document.getElementById('password').value;
  if (!email || !password) return;
  setStatus('Logowanie...');
  try {
    const result = await api('/api/auth/login', {
      method: 'POST',
      body: JSON.stringify({ email, password }),
      headers: {},
    });
    localStorage.setItem(tokenKey, result.accessToken || '');
    localStorage.setItem(emailKey, email);
    showApp(true);
    await loadAll();
  } catch (err) {
    setStatus(`Logowanie nieudane: ${err.message}`);
  }
}

async function handleAction(ev) {
  const target = ev.target;
  if (!(target instanceof HTMLElement)) return;
  const action = target.dataset.action;
  const postId = target.dataset.postId;
  if (!action || !postId) return;

  if (action === 'delete-post') {
    const ok = confirm('Usunąć post i wszystkie jego relacje (komentarze/like/report)?');
    if (!ok) return;
    try {
      await api(`/api/admin/posts/${postId}`, { method: 'DELETE' });
      await loadAll();
    } catch (err) {
      alert(`Błąd: ${err.message}`);
    }
  }

  if (action === 'dismiss') {
    try {
      await api(`/api/admin/reports/${postId}/dismiss`, { method: 'POST' });
      await loadAll();
    } catch (err) {
      alert(`Błąd: ${err.message}`);
    }
  }
}

async function searchUsers() {
  const q = document.getElementById('usersQ').value.trim();
  try {
    const users = await api(`/api/admin/users?limit=80&q=${encodeURIComponent(q)}`);
    renderUsers(users.items || []);
  } catch (err) {
    alert(`Błąd users: ${err.message}`);
  }
}

async function searchSpots() {
  const q = document.getElementById('spotsQ').value.trim();
  try {
    const spots = await api(`/api/admin/spots?limit=80&q=${encodeURIComponent(q)}`);
    renderSpots(spots.items || []);
  } catch (err) {
    alert(`Błąd spots: ${err.message}`);
  }
}

function logout() {
  localStorage.removeItem(tokenKey);
  localStorage.removeItem(emailKey);
  showApp(false);
  setStatus('Wylogowano');
}

document.getElementById('loginBtn').addEventListener('click', login);
document.getElementById('refreshAll').addEventListener('click', loadAll);
document.getElementById('logoutBtn').addEventListener('click', logout);
document.getElementById('reportsBody').addEventListener('click', handleAction);
document.getElementById('usersSearch').addEventListener('click', searchUsers);
document.getElementById('spotsSearch').addEventListener('click', searchSpots);

document.getElementById('usersQ').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') searchUsers();
});

document.getElementById('spotsQ').addEventListener('keydown', (e) => {
  if (e.key === 'Enter') searchSpots();
});

(function init() {
  const token = getToken();
  showApp(Boolean(token));
  if (token) {
    loadAll();
  }
})();
