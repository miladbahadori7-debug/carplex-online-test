"""Local demo only. Uses fake accounts and sample content; do not deploy."""
import json
import secrets
import sqlite3
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

import reset_demo

PACKAGES = {'france': 'مالتی‌پلکس فرانسه', 'max3': 'Max 3', 'maxfuzz0': 'MaxFuzz0'}


def make_server(db_path, port=0):
    db = sqlite3.connect(db_path, check_same_thread=False)
    db.execute('CREATE TABLE IF NOT EXISTS access (account TEXT, package TEXT, PRIMARY KEY(account, package))')
    reset_demo.init(db)
    tokens = {name: secrets.token_urlsafe(32) for name in ('test-a', 'test-b', 'admin')}
    accounts = {tokens[name]: name for name in ('test-a', 'test-b')
                if not db.execute('SELECT 1 FROM demo_password WHERE account=?', (name,)).fetchone()}

    class Handler(BaseHTTPRequestHandler):
        def reply(self, status, data):
            payload = json.dumps(data, ensure_ascii=False).encode()
            self.send_response(status)
            self.send_header('Content-Type', 'application/json; charset=utf-8')
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Length', str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)

        def token(self):
            return self.headers.get('Authorization', '').removeprefix('Bearer ')

        def do_GET(self):
            if self.path in ('/reset', '/admin'):
                page = (reset_demo.PAGE.encode() if self.path == '/reset' else
                        Path(__file__).with_name('admin_reset.html').read_bytes())
                self.send_response(200)
                self.send_header('Content-Type', 'text/html; charset=utf-8')
                self.send_header('Cache-Control', 'no-store')
                self.send_header('Referrer-Policy', 'no-referrer')
                self.send_header('Content-Length', str(len(page)))
                self.end_headers()
                self.wfile.write(page)
                return
            if self.path == '/packages':
                return self.reply(200, PACKAGES)
            if self.path != '/my-packages' and not self.path.startswith('/content/'):
                return self.reply(404, {'error': 'not found'})
            account = accounts.get(self.token())
            if account is None:
                return self.reply(401, {'error': 'sign in required'})
            owned = {row[0] for row in db.execute('SELECT package FROM access WHERE account = ?', (account,))}
            if self.path == '/my-packages':
                return self.reply(200, sorted(owned))
            package = self.path.removeprefix('/content/')
            if package not in PACKAGES:
                return self.reply(404, {'error': 'unknown package'})
            if package not in owned:
                return self.reply(403, {'error': 'locked'})
            return self.reply(200, {'package': PACKAGES[package], 'content': 'نمونهٔ آزمایشی؛ بدون فایل واقعی'})

        def do_POST(self):
            if self.path in ('/admin/reset-link', '/reset', '/login'):
                return self.handle_account()
            if self.path != '/admin/activate':
                return self.reply(404, {'error': 'not found'})
            if self.token() != tokens['admin']:
                return self.reply(403, {'error': 'admin only'})
            try:
                size = int(self.headers.get('Content-Length', '0'))
                if not 0 < size <= 2048:
                    raise ValueError()
                body = json.loads(self.rfile.read(size))
                account, package = body['account'], body['package']
                if account not in ('test-a', 'test-b') or not isinstance(package, str) or package not in PACKAGES:
                    raise ValueError()
            except (ValueError, KeyError, TypeError):
                return self.reply(400, {'error': 'invalid account or package'})
            with db:
                db.execute('INSERT OR IGNORE INTO access VALUES (?, ?)', (account, package))
            return self.reply(200, {'active': True})

        def handle_account(self):
            if self.path == '/admin/reset-link' and self.token() != tokens['admin']:
                return self.reply(403, {'error': 'admin only'})
            try:
                size = int(self.headers.get('Content-Length', '0'))
                if not 0 < size <= 2048:
                    raise ValueError()
                body = json.loads(self.rfile.read(size))
                if not isinstance(body, dict):
                    raise ValueError()
            except (ValueError, TypeError):
                return self.reply(400, {'error': 'invalid request'})
            if self.path == '/admin/reset-link':
                account = body.get('account')
                if account not in ('test-a', 'test-b'):
                    return self.reply(400, {'error': 'invalid account'})
                token = reset_demo.issue(db, account)
                return self.reply(200, {'link': f'http://127.0.0.1:{self.server.server_port}/reset#{token}'})
            if self.path == '/reset':
                account = reset_demo.redeem(db, body.get('token'), body.get('password'))
                if account is None:
                    return self.reply(400, {'error': 'invalid link or password'})
                for token, owner in list(accounts.items()):
                    if owner == account:
                        del accounts[token]
                return self.reply(200, {'reset': True})
            account = body.get('account')
            if not reset_demo.login(db, account, body.get('password')):
                return self.reply(401, {'error': 'invalid credentials'})
            token = secrets.token_urlsafe(32)
            accounts[token] = account
            return self.reply(200, {'token': token})

        def log_message(self, *_):
            pass

    class Server(HTTPServer):
        def server_close(self):
            super().server_close()
            db.close()

    return Server(('127.0.0.1', port), Handler), tokens


if __name__ == '__main__':
    server, tokens = make_server(Path(__file__).with_name('demo.sqlite3'), 8765)
    print('Local demo: http://127.0.0.1:8765', flush=True)
    print(json.dumps(tokens), flush=True)
    with server:
        server.serve_forever()
