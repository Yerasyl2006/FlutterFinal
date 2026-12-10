"""Integration tests send real HTTP requests to the local SQLite backend."""
from concurrent.futures import ThreadPoolExecutor
import json
import base64
import os
from pathlib import Path
import tempfile
import threading
import unittest
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from unittest.mock import patch
from server import Backend, create_server


class BackendTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.database = str(Path(self.temp.name) / 'test.sqlite3')
        self.backend = Backend(self.database)
        self.backend.seed_demo()
        self.server = create_server(self.backend, port=0)
        self.thread = threading.Thread(target=self.server.serve_forever, kwargs={'poll_interval': 0.01}, daemon=True)
        self.thread.start()
        self.url = 'http://127.0.0.1:' + str(self.server.server_port)
        self.organizer = self.login('organizer')
        self.student = self.login('student')

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
        self.backend.close()
        self.temp.cleanup()

    def call(self, method, path, body=None, token=''):
        data = json.dumps(body).encode() if body is not None else None
        request = Request(self.url + '/api' + path, data=data, method=method, headers={'Content-Type': 'application/json', 'Authorization': 'Bearer ' + token})
        try:
            response = urlopen(request, timeout=10)
        except HTTPError as error:
            response = error
        with response:
            raw = response.read()
            return response.code, json.loads(raw) if raw else None

    def login(self, role):
        status, body = self.call('POST', '/auth/login', {'email': role + '@qadam.demo', 'password': 'Qadam2026!'})
        self.assertEqual(status, 200)
        return body['token']

    def event(self):
        return self.call('GET', '/events/local-workshop', token=self.organizer)[1]

    def test_auth_gate_and_logout(self):
        self.assertEqual(self.call('GET', '/me')[0], 401)
        self.assertEqual(self.call('GET', '/me', token=self.organizer)[0], 200)
        self.assertEqual(self.call('POST', '/auth/logout', {}, self.organizer)[0], 204)
        self.assertEqual(self.call('GET', '/me', token=self.organizer)[0], 401)

    def test_registration_cannot_self_verify_or_edit_email(self):
        status, created = self.call('POST', '/auth/register', {'name': 'Test person', 'email': 'test@example.org', 'password': 'TestPassword123', 'verified': True})
        self.assertEqual(status, 201)
        self.assertFalse(created['user']['verified'])
        status, changed = self.call('PUT', '/me', {'name': 'Changed', 'verified': True, 'email': 'owner@example.org'}, created['token'])
        self.assertEqual(status, 200)
        self.assertFalse(changed['verified'])
        self.assertEqual(changed['email'], 'test@example.org')

    def test_crud_owner_moderation_and_404(self):
        draft = self.event()
        draft.update(title='New workshop', ownerId='forged', status='published')
        status, created = self.call('POST', '/events', draft, self.organizer)
        self.assertEqual(status, 201)
        self.assertNotEqual(created['ownerId'], 'forged')
        self.assertEqual(created['status'], 'pending')
        created.update(title='Updated workshop', status='published')
        status, updated = self.call('PUT', '/events/' + created['id'], created, self.organizer)
        self.assertEqual(status, 200)
        self.assertEqual(updated['title'], 'Updated workshop')
        self.assertEqual(updated['status'], 'pending')
        self.assertEqual(self.call('GET', '/events/' + created['id'], token=self.student)[0], 404)
        self.assertEqual(self.call('DELETE', '/events/' + created['id'], token=self.organizer)[0], 204)
        self.assertEqual(self.call('GET', '/events/' + created['id'], token=self.organizer)[0], 404)

    def test_unverified_user_cannot_create_or_delete(self):
        self.assertEqual(self.call('POST', '/events', self.event(), self.student)[0], 403)
        self.assertEqual(self.call('DELETE', '/events/local-workshop', token=self.student)[0], 403)

    def test_verified_other_user_cannot_change_owner_event(self):
        with self.backend.lock, self.backend.db:
            other = self.backend.create_user('Other owner', 'other@example.org', 'OtherPassword123', True)
            other_token = self.backend.session(other)['token']
        self.assertEqual(self.call('PUT', '/events/local-workshop', self.event(), other_token)[0], 403)

    def test_invalid_end_time_and_capacity(self):
        event = self.event()
        event['endAt'] = event['startAt']
        self.assertEqual(self.call('POST', '/events', event, self.organizer)[0], 422)
        event = self.event()
        event['capacity'] = -1
        self.assertEqual(self.call('POST', '/events', event, self.organizer)[0], 422)

    def test_saves_are_scoped_and_keep_original_event_id(self):
        event = self.event()
        self.assertEqual(self.call('POST', '/saves', event, self.student)[0], 201)
        status, saved = self.call('GET', '/saves?userId=forged', token=self.student)
        self.assertEqual(status, 200)
        self.assertEqual(saved[0]['id'], 'local-workshop')
        self.assertEqual(self.call('GET', '/saves', token=self.organizer)[1], [])
        self.assertEqual(self.call('DELETE', '/saves/local-workshop', token=self.student)[0], 204)
        self.assertEqual(self.call('GET', '/saves', token=self.student)[1], [])

    def test_registration_is_unique_under_concurrent_requests(self):
        def register(_):
            return self.call('POST', '/registrations', {'eventId': 'local-workshop'}, self.student)[0]
        with ThreadPoolExecutor(max_workers=2) as pool:
            self.assertEqual(sorted(pool.map(register, [0, 1])), [201, 409])
        self.assertEqual(len(self.call('GET', '/registrations?userId=forged', token=self.student)[1]), 1)
        self.assertEqual(self.call('GET', '/registrations', token=self.organizer)[1], [])

    def test_capacity_is_atomic_across_users(self):
        with self.backend.lock, self.backend.db:
            event = self.backend.record('events', 'local-workshop')
            self.backend.put('events', dict(event, capacity=1), event['ownerId'])
        def register(token):
            return self.call('POST', '/registrations', {'eventId': 'local-workshop'}, token)[0]
        with ThreadPoolExecutor(max_workers=2) as pool:
            self.assertEqual(sorted(pool.map(register, [self.student, self.organizer])), [201, 409])

    def test_check_in_owner_wrong_event_and_duplicate(self):
        registration = self.call('POST', '/registrations', {'eventId': 'local-workshop'}, self.student)[1]
        body = {'eventId': 'local-workshop', 'payload': 'qadam:v1:local-workshop:' + registration['id']}
        self.assertEqual(self.call('POST', '/registrations/check-in', body, self.student)[0], 403)
        self.assertEqual(self.call('POST', '/registrations/check-in', dict(body, payload='qadam:v1:other:123'), self.organizer)[0], 422)
        status, checked = self.call('POST', '/registrations/check-in', body, self.organizer)
        self.assertEqual(status, 200)
        self.assertTrue(checked['attended'])
        self.assertEqual(self.call('POST', '/registrations/check-in', body, self.organizer)[0], 409)

    def test_chat_requires_registration_and_author_is_server_owned(self):
        message = {'kind': 'message', 'parentId': 'local-workshop', 'eventId': 'local-workshop', 'text': 'Hello group', 'authorId': 'forged'}
        self.assertEqual(self.call('POST', '/community', message, self.student)[0], 403)
        self.assertEqual(self.call('GET', '/community?kind=message&parentId=local-workshop', token=self.student)[0], 403)
        self.call('POST', '/registrations', {'eventId': 'local-workshop'}, self.student)
        status, created = self.call('POST', '/community', message, self.student)
        self.assertEqual(status, 201)
        self.assertNotEqual(created['authorId'], 'forged')
        self.assertEqual(len(self.call('GET', '/community?kind=message&parentId=local-workshop', token=self.student)[1]), 1)

    def test_reactions_cannot_forge_other_users(self):
        created = self.call('POST', '/community', {'kind': 'post', 'text': 'A real post'}, self.organizer)[1]
        status, updated = self.call('PUT', '/community/' + created['id'], {'likes': ['forged'], 'saves': []}, self.student)
        self.assertEqual(status, 200)
        self.assertEqual(updated['likes'], [])

    def test_data_and_sessions_survive_reopening_sqlite(self):
        self.call('POST', '/saves', self.event(), self.student)
        with self.backend.lock:
            reopened = Backend(self.database)
            try:
                self.assertFalse(reopened.user(self.student)['verified'])
                self.assertEqual(len(reopened.rows('saves', reopened.user(self.student)['id'])), 1)
            finally:
                reopened.close()

    def test_verification_request_does_not_grant_access(self):
        self.assertEqual(self.call('POST', '/verification-requests', {}, self.student)[0], 201)
        self.assertFalse(self.call('GET', '/me', token=self.student)[1]['verified'])

    def test_media_upload_requires_auth_and_downloads_typed_image(self):
        image = b'\x89PNG\r\n\x1a\n' + b'course-test-image'
        body = {'base64': base64.b64encode(image).decode()}
        self.assertEqual(self.call('POST', '/media', body)[0], 401)
        with patch.dict(os.environ, {'PUBLIC_BASE_URL': 'https://example.test'}):
            status, uploaded = self.call('POST', '/media', body, self.student)
        self.assertEqual(status, 201)
        self.assertTrue(uploaded['url'].startswith('https://example.test/api/media/'))
        with urlopen(self.url + '/api/media/' + uploaded['id']) as response:
            self.assertEqual(response.headers['Content-Type'], 'image/png')
            self.assertEqual(response.read(), image)

    def test_media_rejects_html_and_invalid_encoding(self):
        with patch.dict(os.environ, {'PUBLIC_BASE_URL': 'https://example.test'}):
            self.assertEqual(self.call('POST', '/media', {'base64': base64.b64encode(b'<script>alert(1)</script>').decode()}, self.student)[0], 422)
            self.assertEqual(self.call('POST', '/media', {'base64': '%%%not-base64'}, self.student)[0], 422)


if __name__ == '__main__':
    unittest.main(verbosity=2)
