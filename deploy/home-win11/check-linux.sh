#!/usr/bin/env bash
set -euo pipefail
source /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 24.04 && $EUID != 0 ]] || {
  echo "Use a regular user in a fresh Ubuntu 24.04 test distribution." >&2
  exit 1
}
[[ $(cat /proc/1/comm) == systemd ]] || { echo "Enable systemd and restart WSL first." >&2; exit 1; }
cd "$(dirname "$0")"
if [[ ${1:-} == --install-tools ]]; then
  sudo apt-get update
  sudo apt-get install -y git openssl php-cli php-mbstring php-xml php-curl php-mysql php-sqlite3 composer unzip python3 age rclone
fi
umask 077
work=$(mktemp -d "$HOME/coffee-check.XXXXXXXX")
echo "Private test directory: $work"
cp -R backend-skeleton deploy "$work/"
cd "$work/backend-skeleton"
mkdir -p bootstrap/cache storage/framework/{sessions,views,cache/data} storage/logs storage/app/{private,public}
export APP_ENV=testing DB_CONNECTION=sqlite DB_DATABASE=:memory: DB_URL='' CACHE_STORE=array SESSION_DRIVER=array QUEUE_CONNECTION=sync
export APP_KEY="base64:$(php -r 'echo base64_encode(random_bytes(32));')"
unset RUN_OPERATIONS_RELEASE_CHECKS
printf 'APP_ENV=testing\nAPP_DEBUG=false\n' > .env
composer install --no-interaction --prefer-dist --no-progress
php vendor/bin/phpunit --no-progress
python3 -m unittest discover -s ../deploy/tests -p 'test_*.py'
