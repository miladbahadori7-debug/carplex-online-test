"""Password reset for the local Carplex demo, not a public deployment."""
import hashlib
import secrets
import time


def password_hash(password, salt):
    return hashlib.scrypt(password.encode(), salt=salt, n=2**14, r=8, p=1)


def init(db):
    db.executescript('''
    CREATE TABLE IF NOT EXISTS demo_password (account TEXT PRIMARY KEY, salt BLOB, hash BLOB);
    CREATE TABLE IF NOT EXISTS demo_reset (account TEXT PRIMARY KEY, digest BLOB UNIQUE, expiry INTEGER);
    ''')


def issue(db, account):
    token = secrets.token_urlsafe(32)
    with db:
        db.execute('INSERT OR REPLACE INTO demo_reset VALUES (?, ?, ?)',
                   (account, hashlib.sha256(token.encode()).digest(), int(time.time()) + 900))
    return token


def redeem(db, token, password):
    if not isinstance(token, str) or len(token) != 43 or not isinstance(password, str) or not 12 <= len(password) <= 128:
        return None
    digest = hashlib.sha256(token.encode()).digest()
    with db:
        row = db.execute('SELECT account FROM demo_reset WHERE digest=? AND expiry>?',
                         (digest, int(time.time()))).fetchone()
        if row is None:
            return None
        account = row[0]
        salt = secrets.token_bytes(16)
        db.execute('DELETE FROM demo_reset WHERE digest=?', (digest,))
        db.execute('INSERT OR REPLACE INTO demo_password VALUES (?, ?, ?)',
                   (account, salt, password_hash(password, salt)))
    return account


def login(db, account, password):
    if not isinstance(account, str) or not isinstance(password, str) or not 12 <= len(password) <= 128:
        return False
    row = db.execute('SELECT salt, hash FROM demo_password WHERE account=?', (account,)).fetchone()
    return bool(row and secrets.compare_digest(password_hash(password, row[0]), row[1]))


PAGE = '''<!doctype html><html lang="fa" dir="rtl"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>بازیابی آزمایشی کارپلکس</title>
<h1>انتخاب رمز جدید</h1><p>فقط برای حساب تست؛ رمز واقعی وارد نکنید.</p>
<form><label>رمز جدید (حداقل ۱۲ نویسه) <input type="password" autocomplete="new-password" required minlength="12" maxlength="128"></label>
<button>ذخیرهٔ رمز</button></form><p id="status" role="status"></p>
<script>
const token = location.hash.slice(1);
history.replaceState(null, '', location.pathname);
const form = document.querySelector('form'), status = document.querySelector('#status');
form.onsubmit = async (e) => {
  e.preventDefault();
  const button = form.querySelector('button'); button.disabled = true;
  try {
    const r = await fetch('/reset', {method:'POST', headers:{'Content-Type':'application/json'},
      body:JSON.stringify({token,password:form.querySelector('input').value})});
    status.textContent = r.ok ? 'رمز جدید ذخیره شد.' : 'لینک نامعتبر، منقضی یا قبلاً استفاده شده است.';
    if (r.ok) form.remove();
  } catch (_) { status.textContent = 'ارتباط با سرور برقرار نشد.'; }
  finally { button.disabled = false; }
};
</script></html>'''
