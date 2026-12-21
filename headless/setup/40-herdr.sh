#!/usr/bin/env bash
# Both the upstream installer and `herdr update` follow latest. Use the
# versioned Linux binaries and checksums from https://herdr.dev/latest.json.
install_herdr() {
  local version=0.9.5 arch sha256 tmp
  if [ "$(herdr --version 2>/dev/null)" = "herdr $version" ]; then
    return 0
  fi

  case "$(uname -m)" in
    x86_64|amd64)
      arch=x86_64
      sha256=14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d ;;
    aarch64|arm64)
      arch=aarch64
      sha256=17d7536f2da50859523680ef279dffcac8e4a235f4e46fe8da6c2ec44141897c ;;
    *) warn "herdr: unsupported architecture"; return 0 ;;
  esac

  info "installing herdr $version"
  tmp="$(mktemp "$HOME/.local/bin/.herdr.XXXXXX")" || return 1
  if curl -fsSL --retry 3 --connect-timeout 10 --max-time 120 -o "$tmp" \
       "https://github.com/herdrdev/herdr/releases/download/v$version/herdr-linux-$arch" &&
     printf '%s  %s\n' "$sha256" "$tmp" | sha256sum --check --status &&
     chmod 755 "$tmp" && mv -f "$tmp" "$HOME/.local/bin/herdr"; then
    return 0
  fi
  rm -f "$tmp"
  return 1
}

install_herdr || warn "herdr install failed"
