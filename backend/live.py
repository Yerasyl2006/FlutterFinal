"""Run only the Qadam course backend through a temporary HTTPS tunnel.

No installation or login is required. Ctrl+C stops both owned child processes.
The generated URL changes on every start. Use a hosted HTTPS service for a
permanent endpoint. The official cloudflared binary is kept outside Git.
"""
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import signal
import subprocess
import sys
import tarfile
import time
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent.parent
BACKEND = ROOT / 'backend'


def download_tool():
    existing = shutil.which('cloudflared')
    if existing:
        return Path(existing)
    if sys.platform == 'win32':
        filename = 'cloudflared-windows-amd64.exe'
    elif sys.platform == 'darwin':
        arch = 'arm64' if platform.machine().lower() in ('arm64', 'aarch64') else 'amd64'
        filename = f'cloudflared-darwin-{arch}.tgz'
    else:
        arch = 'arm64' if platform.machine().lower() in ('arm64', 'aarch64') else 'amd64'
        filename = f'cloudflared-linux-{arch}'
    target_name = 'cloudflared' if sys.platform == 'darwin' else filename
    target = BACKEND / 'tools' / target_name
    if target.exists():
        return target
    target.parent.mkdir(exist_ok=True)
    request = Request('https://api.github.com/repos/cloudflare/cloudflared/releases/latest', headers={'User-Agent': 'Qadam-course-backend'})
    with urlopen(request, timeout=30) as response:
        release = json.load(response)
    asset = next(asset for asset in release['assets'] if asset['name'] == filename)
    digest = asset.get('digest', '')
    if not digest.startswith('sha256:'):
        raise RuntimeError('Official release has no SHA-256 digest; download and verify cloudflared manually into backend/tools.')
    request = Request(asset['browser_download_url'], headers={'User-Agent': 'Qadam-course-backend'})
    with urlopen(request, timeout=90) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != digest.split(':', 1)[1]:
        raise RuntimeError('cloudflared checksum mismatch.')
    if filename.endswith('.tgz'):
        archive = BACKEND / 'tools' / filename
        archive.write_bytes(data)
        with tarfile.open(archive, 'r:gz') as tar:
            member = next(m for m in tar.getmembers() if m.name.endswith('cloudflared'))
            extracted = tar.extractfile(member)
            if extracted is None:
                raise RuntimeError('Missing cloudflared binary in archive.')
            target.write_bytes(extracted.read())
        archive.unlink(missing_ok=True)
    else:
        target.write_bytes(data)
    target.chmod(0o755)
    print('Official cloudflared downloaded and SHA-256 verified.', flush=True)
    return target


def main():
    config = ROOT / 'env/prod.json'
    supplied = json.loads(config.read_text(encoding='utf-8')) if config.exists() else {}
    key = os.environ.get('KINDRED_API_KEY', '').strip()
    if not key:
        print('KINDRED_API_KEY missing: backend/CRUD can be tested; Kindred catalogue proxy remains unconfigured.', flush=True)
    tool = download_tool()
    logs = BACKEND / 'logs'
    logs.mkdir(exist_ok=True)
    children = []
    options = {'creationflags': subprocess.CREATE_NO_WINDOW} if sys.platform == 'win32' else {}
    try:
        with (logs/'tunnel.log').open('w', encoding='utf-8') as tunnel_log, (logs/'server.log').open('w', encoding='utf-8') as server_log:
            tunnel = subprocess.Popen([str(tool), 'tunnel', '--no-autoupdate', '--protocol', 'http2', '--url', 'http://127.0.0.1:8787'], stdout=tunnel_log, stderr=tunnel_log, **options)
            children.append(tunnel)
            deadline = time.monotonic() + 60
            url = None
            while time.monotonic() < deadline:
                if tunnel.poll() is not None:
                    raise RuntimeError('Tunnel exited. See backend/logs/tunnel.log.')
                text = (logs/'tunnel.log').read_text(encoding='utf-8', errors='replace')
                matches = re.findall(r'https://[a-z0-9-]+\.trycloudflare\.com', text)
                if matches:
                    url = matches[0]
                    break
                time.sleep(.5)
            if url is None:
                raise RuntimeError('No HTTPS URL received. See backend/logs/tunnel.log.')
            env = dict(os.environ, PUBLIC_BASE_URL=url)
            if key:
                env['KINDRED_API_KEY'] = key
            server = subprocess.Popen([sys.executable, '-u', str(BACKEND/'server.py'), '--seed-demo'], stdout=server_log, stderr=server_log, env=env, **options)
            children.append(server)
            live = {
                'USE_FAKES': False,
                'ENV_NAME': 'local-https-demo',
                'BACKEND_API_HOST': urlsplit_host(url),
                'BACKEND_API_PATH': '/api',
            }
            (ROOT/'env/live.local.json').write_text(json.dumps(live, indent=2), encoding='utf-8')
            deadline = time.monotonic() + 90
            last_error = None
            while time.monotonic() < deadline:
                if server.poll() is not None:
                    raise RuntimeError('Backend exited. Port 8787 may already be used. See backend/logs/server.log.')
                try:
                    with urlopen(url + '/api/health', timeout=5) as response:
                        if response.status == 200:
                            break
                except Exception as error:
                    last_error = str(error)
                    time.sleep(1)
            else:
                raise RuntimeError('HTTPS health check failed: ' + str(last_error) + '. See backend/logs/tunnel.log.')
            print('QADAM_LIVE_READY ' + url, flush=True)
            print('Run from project root: flutter run --dart-define-from-file=env/live.local.json', flush=True)
            print('Temporary course DEMO service. No real personal data. Ctrl+C stops the backend and URL.', flush=True)
            while all(child.poll() is None for child in children):
                time.sleep(1)
    except KeyboardInterrupt:
        print('Stopping the owned Qadam backend and tunnel.', flush=True)
    finally:
        for child in reversed(children):
            if child.poll() is None:
                child.terminate()
                try:
                    child.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    child.kill()
                    child.wait(timeout=5)


def urlsplit_host(url):
    from urllib.parse import urlsplit
    return urlsplit(url).netloc


if __name__ == '__main__':
    main()
