"""Qadam local course backend: HTTP JSON + SQLite, Python standard library only.

Run behind HTTPS for device/network access. This is a course mock backend, not a
production identity provider. No database, session or private key belongs in Git.
"""
import argparse
import base64
import hashlib
import hmac
import json
import os
from pathlib import Path
import re
import secrets
import sqlite3
import ssl
import threading
import time
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, quote, urlencode, urlsplit
from urllib.request import Request, urlopen


def load_dotenv():
    """Load optional .env files without overriding explicit environment variables."""
    root = Path(__file__).resolve().parent.parent
    for candidate in (root / '.env', Path(__file__).resolve().parent / '.env'):
        if not candidate.is_file():
            continue
        for raw_line in candidate.read_text(encoding='utf-8').splitlines():
            line = raw_line.strip()
            if not line or line.startswith('#') or '=' not in line:
                continue
            key, value = line.split('=', 1)
            key = key.strip()
            value = value.strip().strip('"').strip("'")
            if key and key not in os.environ:
                os.environ[key] = value


load_dotenv()


def now():
    return datetime.now(timezone.utc).isoformat()


class ApiError(Exception):
    def __init__(self, status, message):
        self.status, self.message = status, message


def require(condition, message, status=422):
    if not condition:
        raise ApiError(status, message)


def stamp(value):
    try:
        parsed = datetime.fromisoformat(value.replace('Z', '+00:00'))
        require(parsed.tzinfo is not None, 'Date requires timezone.')
        return parsed
    except (ValueError, AttributeError, TypeError):
        raise ApiError(422, 'Invalid event date.') from None


def kindred_key():
    return os.environ.get('KINDRED_API_KEY', '').strip()


def kindred_base_url():
    return os.environ.get('KINDRED_BASE_URL', 'https://www.kindredoo.com/api/v1').rstrip('/')


def media_base_url():
    base = (
        os.environ.get('PUBLIC_BASE_URL')
        or os.environ.get('RENDER_EXTERNAL_URL')
        or (f"https://{os.environ['BACKEND_API_HOST']}" if os.environ.get('BACKEND_API_HOST') else '')
    ).rstrip('/')
    return base


def kindred_request(path, query=None):
    key = kindred_key()
    require(bool(key), 'Configure KINDRED_API_KEY on the backend server.', 503)
    qs = ('?' + urlencode({k: v for k, v in (query or {}).items() if v is not None and v != ''})) if query else ''
    url = f'{kindred_base_url()}{path}{qs}'
    request = Request(url, headers={
        'Authorization': f'Bearer {key}',
        'Accept': 'application/json',
        'User-Agent': 'QadamEvents-Backend/1.1',
    })
    try:
        with urlopen(request, timeout=10) as response:
            return json.load(response)
    except HTTPError as error:
        if error.code == 404:
            raise ApiError(404, 'Event not found in Kindred catalogue.') from None
        if error.code in (401, 403):
            raise ApiError(502, 'Catalogue provider authentication failed.') from None
        if error.code == 429:
            retry_after = error.headers.get('Retry-After', '60') if error.headers else '60'
            raise ApiError(429, f'Catalogue rate limit exceeded. Retry after {retry_after}s.') from None
        raise ApiError(503, 'Catalogue unavailable. Retry later.') from None
    except (URLError, TimeoutError, ValueError):
        raise ApiError(503, 'Catalogue unavailable. Retry later.') from None


def kindred_to_canonical_event(raw):
    start = raw.get('start') or '2100-01-01T00:00:00+00:00'
    end = raw.get('end') or (stamp(start) + timedelta(hours=2)).isoformat()
    images = raw.get('images') if isinstance(raw.get('images'), dict) else {}
    cover = images.get('card') or images.get('og')
    return {
        'id': raw['id'],
        'title': raw['title'],
        'description': raw.get('summary') or 'See the official event page.',
        'category': raw.get('category_label') or raw.get('category') or 'Other',
        'categorySlug': raw.get('category'),
        'startAt': start,
        'endAt': end,
        'timeKnown': raw.get('time_known', True),
        'timezone': raw.get('timezone'),
        'venue': {
            'name': raw.get('venue') or 'To be announced',
            'city': raw.get('city') or '',
            'region': raw.get('region'),
            'country': raw.get('country'),
            'countryName': raw.get('country_name'),
        },
        'ownerId': '',
        'organizer': 'Kindred Events',
        'source': 'kindred',
        'status': 'published',
        'archived': False,
        'priceKnown': bool(raw.get('price')),
        'priceText': raw.get('price'),
        'cover': cover,
        'url': raw.get('official_url') or raw.get('ticket_url') or raw.get('kindred_url'),
        'ticketUrl': raw.get('ticket_url'),
        'kindredUrl': raw.get('kindred_url'),
        'tags': ['Time TBA'] if raw.get('time_known') is False else [],
    }


def kindred_event(event_id):
    payload = kindred_request('/events/' + quote(event_id, safe=''))
    raw = payload.get('data') if isinstance(payload, dict) and isinstance(payload.get('data'), dict) else payload
    return kindred_to_canonical_event(raw)


class Backend:
    def __init__(self, database, catalogue=kindred_event, catalogue_api=kindred_request):
        self.catalogue = catalogue
        self.catalogue_api = catalogue_api
        self.lock = threading.RLock()
        self.db = sqlite3.connect(database, check_same_thread=False)
        self.db.row_factory = sqlite3.Row
        self.db.executescript('''
            PRAGMA journal_mode=WAL;
            PRAGMA synchronous=NORMAL;
            PRAGMA busy_timeout=5000;
            CREATE TABLE IF NOT EXISTS users(id TEXT PRIMARY KEY, email TEXT UNIQUE NOT NULL, salt TEXT NOT NULL, password TEXT NOT NULL, profile TEXT NOT NULL);
            CREATE TABLE IF NOT EXISTS sessions(digest TEXT PRIMARY KEY, user_id TEXT NOT NULL, expires REAL NOT NULL);
            CREATE TABLE IF NOT EXISTS records(kind TEXT NOT NULL, id TEXT NOT NULL, owner TEXT NOT NULL, data TEXT NOT NULL, PRIMARY KEY(kind,id));
            CREATE TABLE IF NOT EXISTS registrations(id TEXT PRIMARY KEY, user_id TEXT NOT NULL, event_id TEXT NOT NULL, data TEXT NOT NULL, UNIQUE(user_id,event_id));
            CREATE TABLE IF NOT EXISTS media(id TEXT PRIMARY KEY, owner TEXT NOT NULL, mime TEXT NOT NULL, payload BLOB NOT NULL);
        ''')
        self.attempts = {}

    def close(self):
        self.db.close()

    @staticmethod
    def password(value, salt):
        return hashlib.pbkdf2_hmac('sha256', value.encode(), bytes.fromhex(salt), 310_000).hex()

    def create_user(self, name, email, password, verified=False):
        require(isinstance(name, str) and 1 <= len(name.strip()) <= 100, 'Invalid name.')
        require(isinstance(email, str) and re.fullmatch(r'[^\s@]+@[^\s@]+\.[^\s@]+', email) and len(email) <= 254, 'Invalid email.')
        require(isinstance(password, str) and 8 <= len(password) <= 256, 'Password must contain 8–256 characters.')
        salt = secrets.token_hex(16)
        user = {'id': secrets.token_hex(16), 'name': name.strip(), 'email': email.lower(), 'verified': verified, 'photo': None}
        try:
            self.db.execute('INSERT INTO users VALUES(?,?,?,?,?)', (user['id'], user['email'], salt, self.password(password, salt), json.dumps(user)))
        except sqlite3.IntegrityError:
            raise ApiError(409, 'Email already registered.') from None
        return user

    def session(self, user):
        token = secrets.token_urlsafe(32)
        self.db.execute('INSERT INTO sessions VALUES(?,?,?)', (hashlib.sha256(token.encode()).hexdigest(), user['id'], time.time() + 7*86400))
        return {'token': token, 'user': user}

    def user(self, token):
        row = self.db.execute('SELECT u.profile FROM users u JOIN sessions s ON s.user_id=u.id WHERE s.digest=? AND s.expires>?', (hashlib.sha256(token.encode()).hexdigest(), time.time())).fetchone()
        require(row is not None, 'Session expired or missing.', 401)
        return json.loads(row['profile'])

    def rows(self, kind, owner=None):
        rows = self.db.execute('SELECT data FROM records WHERE kind=?' + (' AND owner=?' if owner is not None else ''), (kind, owner) if owner is not None else (kind,)).fetchall()
        return [json.loads(row['data']) for row in rows]

    def record(self, kind, identifier):
        row = self.db.execute('SELECT data FROM records WHERE kind=? AND id=?', (kind, identifier)).fetchone()
        require(row is not None, 'Record gone. Go back.', 404)
        return json.loads(row['data'])

    def put(self, kind, item, owner):
        self.db.execute('INSERT OR REPLACE INTO records VALUES(?,?,?,?)', (kind, item['id'], owner, json.dumps(item)))
        return item

    def event(self, identifier):
        require(isinstance(identifier, str) and re.fullmatch(r'[A-Za-z0-9_-]{1,200}', identifier), 'Invalid event id.')
        gone = self.db.execute("SELECT 1 FROM records WHERE kind='gone' AND id=?", (identifier,)).fetchone()
        require(gone is None, 'Event gone. Go back.', 404)
        row = self.db.execute('SELECT data FROM records WHERE kind IN (\'events\',\'catalogue\') AND id=?', (identifier,)).fetchone()
        if row:
            return json.loads(row['data'])
        event = self.catalogue(identifier)
        return self.put('catalogue', event, '')

    @staticmethod
    def authorize(event, user):
        require(user['verified'] and event['ownerId'] == user['id'], 'Only the verified owner can manage this event.', 403)

    def validate_event(self, item, user, existing=None):
        for field in ('title', 'description', 'category'):
            require(isinstance(item.get(field), str) and 1 <= len(item[field].strip()) <= 10000, 'Invalid ' + field)
        require(isinstance(item.get('venue'), dict) and bool(item['venue'].get('name')), 'Venue is required.')
        require(stamp(item.get('endAt')) > stamp(item.get('startAt')), 'End must follow start.')
        require(isinstance(item.get('archived', False), bool), 'Invalid archived state.')
        capacity = item.get('capacity')
        require(capacity is None or type(capacity) is int and capacity > 0, 'Invalid capacity.')
        price = item.get('price', 0)
        require(type(price) in (int, float) and 0 <= price < 1e10, 'Invalid price.')
        require(isinstance(item.get('tags', []), list) and all(isinstance(tag, str) for tag in item.get('tags', [])), 'Invalid tags.')
        for field in ('cover', 'url'):
            value = item.get(field)
            require(value is None or value == '' or isinstance(value, str) and value.startswith('https://'), field + ' requires HTTPS. Upload local images before live sharing.')
        result = dict(item)
        result.update(id=existing['id'] if existing else secrets.token_hex(16), ownerId=user['id'], organizer=user['name'], contactEmail=user['email'], source='personal', status=existing['status'] if existing else 'pending')
        return result

    def member(self, event_id, user):
        row = self.db.execute('SELECT 1 FROM registrations WHERE user_id=? AND event_id=?', (user['id'], event_id)).fetchone()
        owner = self.db.execute('SELECT owner FROM records WHERE kind=\'events\' AND id=?', (event_id,)).fetchone()
        require(row is not None or owner is not None and owner['owner'] == user['id'], 'Register before opening the event group.', 403)

    def handle(self, method, path, query=None, body=None, token=''):
        with self.lock:
            try:
                status, result = self.route(method, path, query or {}, body or {}, token)
                self.db.commit()
                return status, result
            except Exception:
                self.db.rollback()
                raise

    def route(self, method, path, query, body, token):
        if path == '/api/health' and method in ('GET', 'HEAD'):
            self.db.execute('SELECT 1').fetchone()
            return 200, {
                'service': 'qadam-course-backend',
                'storage': 'sqlite',
                'status': 'ok',
                'catalogueConfigured': bool(kindred_key()),
                'mediaBaseConfigured': media_base_url().startswith('https://'),
            }
        if path.startswith('/api/auth/') and method == 'POST':
            email, password = body.get('email', ''), body.get('password', '')
            require(isinstance(email, str) and isinstance(password, str), 'Invalid credentials.', 422)
            email = email.lower()
            if path == '/api/auth/register':
                return 201, self.session(self.create_user(body.get('name'), email, password))
            if path == '/api/auth/login':
                failures, retry = self.attempts.get(email, (0, 0))
                require(retry < time.time(), 'Too many attempts. Retry later.', 429)
                row = self.db.execute('SELECT * FROM users WHERE email=?', (email,)).fetchone()
                valid = row is not None and len(password) <= 256 and hmac.compare_digest(row['password'], self.password(password, row['salt']))
                if not valid:
                    self.attempts[email] = (failures + 1, time.time() + 60 if failures >= 9 else 0)
                    raise ApiError(401, 'Incorrect email or password.')
                self.attempts.pop(email, None)
                return 200, self.session(json.loads(row['profile']))
        user = self.user(token)
        if path == '/api/media' and method == 'POST':
            encoded = body.get('base64')
            require(isinstance(encoded, str), 'Image data required.')
            try:
                image = base64.b64decode(encoded, validate=True)
            except ValueError:
                raise ApiError(422, 'Invalid image encoding.') from None
            require(0 < len(image) <= 5_000_000, 'Image limit is 5 MB.', 413)
            mime = 'image/png' if image.startswith(b'\x89PNG\r\n\x1a\n') else 'image/jpeg' if image.startswith(b'\xff\xd8\xff') else 'image/webp' if image.startswith(b'RIFF') and image[8:12] == b'WEBP' else None
            require(mime is not None, 'Use PNG, JPEG or WebP.')
            base = media_base_url()
            require(base.startswith('https://'), 'Set PUBLIC_BASE_URL to the HTTPS backend URL.', 503)
            identifier = secrets.token_hex(24)
            self.db.execute('INSERT INTO media VALUES(?,?,?,?)', (identifier, user['id'], mime, image))
            return 201, {'id': identifier, 'url': base + '/api/media/' + identifier}
        if path == '/api/auth/logout' and method == 'POST':
            self.db.execute('DELETE FROM sessions WHERE digest=?', (hashlib.sha256(token.encode()).hexdigest(),))
            return 204, None
        if path == '/api/me':
            if method == 'GET':
                return 200, user
            if method == 'PUT':
                name = body.get('name')
                require(isinstance(name, str) and 1 <= len(name.strip()) <= 100, 'Invalid name.')
                photo = body.get('photo')
                require(photo is None or isinstance(photo, str) and photo.startswith('https://'), 'Photo requires HTTPS.')
                user.update(name=name.strip(), photo=photo)
                self.db.execute('UPDATE users SET profile=? WHERE id=?', (json.dumps(user), user['id']))
                return 200, user
        if path == '/api/verification-requests' and method == 'POST':
            return 201, self.put('verification', {'id': user['id'], 'status': 'pending', 'createdAt': now()}, user['id'])
        pieces = path.strip('/').split('/')
        require(len(pieces) >= 2 and pieces[0] == 'api', 'Route gone.', 404)
        if pieces[1] == 'catalogue' and method == 'GET':
            sub = pieces[2] if len(pieces) >= 3 else ''
            if sub == 'events' and len(pieces) == 3:
                allowed = ('country', 'city', 'category', 'from', 'to', 'q', 'page', 'limit', 'sort')
                forwarded = {k: query[k] for k in allowed if k in query and query[k] != ''}
                return 200, self.catalogue_api('/events', forwarded)
            if sub == 'events' and len(pieces) == 4:
                identifier = pieces[3]
                require(bool(re.fullmatch(r'[A-Za-z0-9_-]{1,200}', identifier)), 'Invalid event id.')
                payload = self.catalogue_api('/events/' + quote(identifier, safe=''))
                if isinstance(payload, dict) and isinstance(payload.get('data'), dict):
                    self.put('catalogue', kindred_to_canonical_event(payload['data']), '')
                elif isinstance(payload, dict) and 'id' in payload:
                    self.put('catalogue', kindred_to_canonical_event(payload), '')
                return 200, payload
            if sub == 'categories' and len(pieces) == 3:
                return 200, self.catalogue_api('/categories')
            if sub == 'countries' and len(pieces) == 3:
                return 200, self.catalogue_api('/countries')
            raise ApiError(404, 'Route gone. Go back.')
        resource, identifier = pieces[1], pieces[2] if len(pieces) == 3 else None
        if resource == 'events':
            if method == 'GET':
                if identifier:
                    event = self.event(identifier)
                    require(event.get('status') == 'published' or event.get('ownerId') == user['id'], 'Event unavailable.', 404)
                    return 200, event
                return 200, self.rows('events', user['id'])
            require(user['verified'], 'Organizer verification required.', 403)
            if method == 'POST' and not identifier:
                item = self.validate_event(body, user)
                return 201, self.put('events', item, user['id'])
            existing = self.record('events', identifier)
            self.authorize(existing, user)
            if method == 'PUT':
                return 200, self.put('events', self.validate_event(body, user, existing), user['id'])
            if method == 'DELETE':
                self.db.execute('DELETE FROM records WHERE kind=? AND id=?', ('events', identifier))
                self.put('gone', {'id': identifier}, user['id'])
                return 204, None
        if resource in ('saves', 'likes'):
            if method == 'GET' and not identifier:
                return 200, self.rows(resource, user['id'])
            if method == 'POST' and not identifier:
                event_id = body.get('id')
                require(isinstance(event_id, str) and 0 < len(event_id) < 200, 'Invalid event id.')
                event = self.event(event_id)
                require(event.get('status') == 'published' or event.get('ownerId') == user['id'], 'Event unavailable.', 404)
                self.put(resource, dict(event, id=user['id'] + ':' + event_id), user['id'])
                return 201, event
            if method == 'DELETE' and identifier:
                self.db.execute('DELETE FROM records WHERE kind=? AND id=?', (resource, user['id'] + ':' + identifier))
                return 204, None
        if resource == 'registrations':
            if method == 'GET' and not identifier:
                return 200, [json.loads(row['data']) for row in self.db.execute('SELECT data FROM registrations WHERE user_id=?', (user['id'],))]
            if method == 'POST' and identifier == 'check-in':
                event = self.event(body.get('eventId'))
                self.authorize(event, user)
                parts = str(body.get('payload', '')).split(':')
                require(len(parts) == 4 and parts[:3] == ['qadam', 'v1', event['id']], 'Wrong event or invalid QR.')
                row = self.db.execute('SELECT data FROM registrations WHERE id=? AND event_id=?', (parts[3], event['id'])).fetchone()
                require(row is not None, 'Ticket gone.', 404)
                registration = json.loads(row['data'])
                require(not registration['attended'], 'Attendance already confirmed.', 409)
                registration['attended'] = True
                self.db.execute('UPDATE registrations SET data=? WHERE id=?', (json.dumps(registration), registration['id']))
                return 200, registration
            if method == 'POST' and not identifier:
                event = self.event(body.get('eventId'))
                require(event.get('status') == 'published' and not event.get('archived'), 'Event is not open.', 409)
                count = self.db.execute('SELECT count(*) FROM registrations WHERE event_id=?', (event['id'],)).fetchone()[0]
                require(event.get('capacity') is None or count < event['capacity'], 'Event is full.', 409)
                item = {'id': secrets.token_hex(16), 'userId': user['id'], 'eventId': event['id'], 'createdAt': now(), 'attended': False}
                try:
                    self.db.execute('INSERT INTO registrations VALUES(?,?,?,?)', (item['id'], user['id'], event['id'], json.dumps(item)))
                except sqlite3.IntegrityError:
                    raise ApiError(409, 'Already registered.') from None
                return 201, item
        if resource == 'community':
            if method == 'GET' and not identifier:
                kind, parent = query.get('kind', ''), query.get('parentId')
                if kind == 'message':
                    require(bool(parent), 'Event required.')
                    self.member(parent, user)
                items = [item for item in self.rows('community') if item['kind'] == kind and (parent is None or item.get('parentId') == parent)]
                if kind in ('report', 'follow'):
                    items = [item for item in items if item['authorId'] == user['id']]
                return 200, sorted(items, key=lambda item: item['createdAt'])
            if method == 'POST' and not identifier:
                kind, text = body.get('kind'), body.get('text')
                require(kind in ('post', 'reel', 'comment', 'message', 'follow', 'report'), 'Unknown community kind.')
                require(isinstance(text, str) and 1 <= len(text.strip()) <= 10000, 'Message is required.')
                if kind == 'message':
                    require(body.get('parentId') == body.get('eventId') and bool(body.get('eventId')), 'Wrong event group.')
                    self.member(body['eventId'], user)
                media = body.get('media')
                require(media is None or isinstance(media, str) and media.startswith('https://'), 'Media requires HTTPS.')
                item = {field: body.get(field) for field in ('kind', 'parentId', 'eventId', 'media')}
                item.update(id=secrets.token_hex(16), authorId=user['id'], author=user['name'], text=text.strip(), createdAt=now(), likes=[], saves=[])
                return 201, self.put('community', item, user['id'])
            if method == 'PUT' and identifier:
                item = self.record('community', identifier)
                require(item['kind'] in ('post', 'reel', 'comment'), 'Reactions not available.', 403)
                for field in ('likes', 'saves'):
                    incoming = body.get(field, [])
                    require(isinstance(incoming, list), 'Invalid reactions.')
                    item[field] = [value for value in item[field] if value != user['id']]
                    if user['id'] in incoming:
                        item[field].append(user['id'])
                return 200, self.put('community', item, item['authorId'])
        raise ApiError(404, 'Route gone. Go back.')

    def seed_demo(self):
        with self.lock, self.db:
            users = []
            for name, email, verified in [('Demo organizer', 'organizer@qadam.demo', True), ('Demo student', 'student@qadam.demo', False)]:
                row = self.db.execute('SELECT profile FROM users WHERE email=?', (email,)).fetchone()
                users.append(json.loads(row['profile']) if row else self.create_user(name, email, 'Qadam2026!', verified))
            if not self.db.execute("SELECT 1 FROM records WHERE kind='events' AND id='local-workshop'").fetchone():
                start = datetime.now(timezone.utc) + timedelta(days=7)
                self.put('events', {'id': 'local-workshop', 'title': 'Qadam backend workshop', 'description': 'Local HTTP backend demonstration. This is course demo data.', 'category': 'Workshop', 'startAt': start.isoformat(), 'endAt': (start + timedelta(hours=2)).isoformat(), 'venue': {'name': 'Campus workshop room', 'city': 'Almaty'}, 'ownerId': users[0]['id'], 'organizer': users[0]['name'], 'contactEmail': users[0]['email'], 'status': 'published', 'archived': False, 'price': 0, 'currency': 'KZT', 'capacity': 20, 'source': 'personal', 'tags': ['Course demo']}, users[0]['id'])


class Handler(BaseHTTPRequestHandler):
    server_version = 'QadamCourseBackend/1.1'

    def log_message(self, fmt, *args):
        # Never print a query string, request body, password or Authorization.
        return

    def send_json(self, status, body, head_only=False):
        payload = b'' if body is None else json.dumps(body, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(payload)))
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Headers', 'Authorization,Content-Type')
        self.send_header('Access-Control-Allow-Methods', 'GET,HEAD,POST,PUT,DELETE,OPTIONS')
        self.send_header('Access-Control-Max-Age', '600')
        self.end_headers()
        if not head_only:
            self.wfile.write(payload)

    def do_OPTIONS(self):
        self.send_json(204, None)

    def dispatch(self):
        try:
            parsed = urlsplit(self.path)
            length = int(self.headers.get('Content-Length', '0'))
            require(0 <= length <= 7_000_000, 'Request too large.', 413)
            if self.command == 'GET' and parsed.path.startswith('/api/media/'):
                identifier = parsed.path.removeprefix('/api/media/')
                with self.server.backend.lock:
                    row = self.server.backend.db.execute('SELECT mime,payload FROM media WHERE id=?', (identifier,)).fetchone()
                require(row is not None, 'Image gone.', 404)
                self.send_response(200)
                self.send_header('Content-Type', row['mime'])
                self.send_header('Content-Length', str(len(row['payload'])))
                self.send_header('Cache-Control', 'public, max-age=86400')
                self.send_header('X-Content-Type-Options', 'nosniff')
                self.send_header('Access-Control-Allow-Origin', '*')
                self.end_headers()
                self.wfile.write(row['payload'])
                return
            body = json.loads(self.rfile.read(length)) if length else {}
            require(isinstance(body, dict), 'Expected JSON object.')
            authorization = self.headers.get('Authorization', '')
            token = authorization[7:] if authorization.startswith('Bearer ') else ''
            query = {key: values[-1] for key, values in parse_qs(parsed.query).items()}
            status, result = self.server.backend.handle(self.command, parsed.path, query, body, token)
            # Saved snapshots have an internal scoped storage key; expose source id.
            if parsed.path in ('/api/saves', '/api/likes') and isinstance(result, list):
                result = [dict(item, id=item['id'].split(':', 1)[1]) for item in result]
            self.send_json(status, result, head_only=self.command == 'HEAD')
        except ApiError as error:
            self.send_json(error.status, {'error': error.message})
        except (ValueError, UnicodeError):
            self.send_json(400, {'error': 'Malformed JSON request.'})
        except (BrokenPipeError, ConnectionResetError):
            return
        except Exception as error:
            # Type only: exception details may contain user input or credentials.
            print('Backend failure:', type(error).__name__, flush=True)
            self.send_json(500, {'error': 'Server error. Retry.'})

    do_GET = do_HEAD = do_POST = do_PUT = do_DELETE = dispatch


def create_server(backend, host='127.0.0.1', port=8787):
    server = ThreadingHTTPServer((host, port), Handler)
    server.backend = backend
    server.daemon_threads = True
    return server


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--host', default=os.environ.get('HOST', '127.0.0.1'))
    parser.add_argument('--port', type=int, default=int(os.environ.get('PORT', '8787')))
    parser.add_argument('--db', default=os.environ.get('QADAM_DB_PATH', str(Path(__file__).parent / 'data/qadam.sqlite3')))
    parser.add_argument('--seed-demo', action='store_true')
    parser.add_argument('--verify-email')
    parser.add_argument('--publish-event')
    parser.add_argument('--cert')
    parser.add_argument('--key')
    args = parser.parse_args()
    Path(args.db).parent.mkdir(parents=True, exist_ok=True)
    backend = Backend(args.db)
    seed_demo = args.seed_demo or os.environ.get('QADAM_SEED_DEMO', '').lower() == 'true'
    if seed_demo:
        backend.seed_demo()
    if args.verify_email or args.publish_event:
        with backend.db:
            if args.verify_email:
                row = backend.db.execute('SELECT id,profile FROM users WHERE email=?', (args.verify_email.lower(),)).fetchone()
                require(row is not None, 'User not found.', 404)
                user = dict(json.loads(row['profile']), verified=True)
                backend.db.execute('UPDATE users SET profile=? WHERE id=?', (json.dumps(user), row['id']))
            if args.publish_event:
                event = backend.record('events', args.publish_event)
                backend.put('events', dict(event, status='published'), event['ownerId'])
        print('Local operator action completed.')
        backend.close()
        return
    server = create_server(backend, args.host, args.port)
    require(bool(args.cert) == bool(args.key), 'Supply both --cert and --key.')
    if args.cert:
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.minimum_version = ssl.TLSVersion.TLSv1_2
        context.load_cert_chain(args.cert, args.key)
        server.socket = context.wrap_socket(server.socket, server_side=True)
    print(f'Qadam backend listening on {args.host}:{args.port}; demo_seed={seed_demo}.', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
        backend.close()


if __name__ == '__main__':
    main()
