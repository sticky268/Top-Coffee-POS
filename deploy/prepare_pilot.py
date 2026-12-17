"""Prepare a review-only ZIP from public templates. No deployment or key generation."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = 'api.example.invalid'


def candidate():
    def git(*args):
        return subprocess.check_output(['git', *args], cwd=ROOT, text=True).strip()
    if git('status', '--porcelain', '--untracked-files=all'):
        raise ValueError('Use a clean reviewed checkout for a candidate or --preview for local review.')
    return git('rev-parse', 'HEAD')


def render(host, package, commit):
    preview = not commit
    if preview:
        if host or package:
            raise ValueError('Preview uses placeholders only.')
        host, package = SAMPLE, 'com.example.top_coffee_pos'
    else:
        if not re.fullmatch('[0-9a-f]{40}', commit):
            raise ValueError('Expected a full Git revision.')
        labels = host.split('.')
        if (len(labels) < 2 or len(host) > 253 or
                any(not re.fullmatch('[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?', part) for part in labels)
                or not re.fullmatch('[a-z]{2,63}', labels[-1])
                or labels[-1] in {'invalid', 'localhost', 'test', 'example', 'local'}
                or '.'.join(labels[-2:]) in {'example.org', 'example.net', 'example.com'}):
            raise ValueError('Use the approved lowercase public DNS hostname without a URL or path.')
        if (not re.fullmatch(r'[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z][a-zA-Z0-9_]*)+', package)
                or package.lower().split('.')[:2] == ['com', 'example']):
            raise ValueError('Supply a permanent Android application ID.')

    def template(name):
        path = ROOT / 'deploy' / name
        if path.is_symlink():
            raise ValueError('Expected a regular template.')
        return path.read_text(encoding='utf-8').replace(SAMPLE, host)

    def formatted(value):
        return json.dumps(value, indent=2) + '\n'

    backup = json.loads(template('backup.config.example.json'))
    backup['commit'] = commit
    monitor = json.loads(template('monitor.config.example.json'))
    env = template('production.env.example')
    nginx = template('nginx.conf.example')
    pool = template('php-fpm-pool.conf.example')
    origin = 'https://' + host
    api = origin + '/api/v1'
    settings = dict(line.split('=', 1) for line in env.splitlines() if '=' in line and not line.startswith('#'))
    if (settings['APP_URL'] != origin or monitor['health_url'] != api + '/operations/health'
            or backup['database'] != settings['DB_DATABASE']
            or nginx.count('server_name ' + host + ';') != 2
            or 'fastcgi_pass unix:/run/php/top-coffee.sock;' not in nginx
            or 'listen = /run/php/top-coffee.sock' not in pool
            or settings['APP_DEBUG'] != 'false' or settings['APP_ENV'] != 'production'
            or settings['POS_ALLOWED_PAYMENT_METHODS'] != 'cash'):
        raise ValueError('Server templates disagree with the pilot layout.')
    alerts = json.loads(template('alerts.config.example.json'))
    if (any(settings[k] for k in ['APP_KEY', 'DB_PASSWORD', 'REDIS_PASSWORD', 'POS_HEALTH_TOKEN'])
            or any(alerts.values()) or monitor['health_token'] or monitor['backup_remote']
            or any(backup[k] for k in ['remote', 'closed_window_approved', 'all_writers_listed', 'retention_approved'])):
        raise ValueError('Expected blank credentials and unapproved backup settings.')
    files = {
        'README.md': template('PILOT.md'),
        'server/production.env.example': env,
        'server/nginx.conf.example': nginx,
        'server/php-fpm-pool.conf.example': pool,
        'server/backup.example.json': formatted(backup),
        'monitor/monitor.example.json': formatted(monitor),
        'alerts.example.json': formatted(alerts),
        'android/defines.json': formatted({'FLAVOR': 'prod', 'API_BASE_URL': api}),
        'android/gradle.properties.example': 'POS_APPLICATION_ID=' + package + '\n',
    }
    files['review.json'] = formatted({
        'preview': preview, 'commit': commit, 'approved_for_deployment': False,
        'host': host, 'application_id': package,
        'sha256': {name: hashlib.sha256(text.encode()).hexdigest() for name, text in files.items()},
    })
    return files


def write_pack(path, files):
    with zipfile.ZipFile(path, 'x', compression=zipfile.ZIP_DEFLATED) as archive:
        for name, text in files.items():
            archive.writestr(name, text)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--preview', action='store_true')
    parser.add_argument('--host', default='')
    parser.add_argument('--application-id', default='')
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    try:
        if args.output.suffix.lower() != '.zip':
            raise ValueError('Choose a new .zip file.')
        files = render(args.host, args.application_id, '' if args.preview else candidate())
        write_pack(args.output, files)
    except (ValueError, OSError, subprocess.CalledProcessError) as exc:
        parser.error(str(exc))
    print('Review pack created. No services installed or release built.')


if __name__ == '__main__':
    main()
