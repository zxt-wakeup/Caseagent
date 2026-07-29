#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
manifest_root="${project_root}/apps"
install_root="${project_root}/.local/node"

install -d -m 0700 "${install_root}/admin" "${install_root}/web"
install -m 0600 "${manifest_root}/package.json" "${install_root}/package.json"
install -m 0600 "${manifest_root}/package-lock.json" "${install_root}/package-lock.json"
install -m 0600 "${manifest_root}/admin/package.json" "${install_root}/admin/package.json"
install -m 0600 "${manifest_root}/web/package.json" "${install_root}/web/package.json"

npm_no_proxy="${NO_PROXY:-}"
case ",${npm_no_proxy}," in
  *,registry.npmjs.org,*) ;;
  *) npm_no_proxy="${npm_no_proxy:+${npm_no_proxy},}registry.npmjs.org" ;;
esac

NO_PROXY="${npm_no_proxy}" no_proxy="${npm_no_proxy}" npm ci --prefix "${install_root}"
