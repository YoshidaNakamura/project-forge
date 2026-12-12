#!/usr/bin/env bash
# Build Godot 4.7.1-stable Windows x86_64 template_release with PCK encryption.
# Reads $HOME/.forge-keys/pck.key (64 hex chars) and never prints it.
# Writes the exe only under $HOME/projects/forge-templates, never inside the repo.
set -euo pipefail

run_priv() {
  if [[ "$(id -u)" -eq 0 ]]; then
    env DEBIAN_FRONTEND=noninteractive "$@"
  else
    sudo env DEBIAN_FRONTEND=noninteractive "$@"
  fi
}

repo_root=""
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if git -C "$script_dir" rev-parse --show-toplevel >/dev/null 2>&1; then
  repo_root="$(git -C "$script_dir" rev-parse --show-toplevel)"
fi

assert_outside_repo() {
  local path="$1"
  local what="$2"
  if [[ -z "$repo_root" ]]; then
    return 0
  fi
  local abs root
  abs="$(realpath -m "$path")"
  root="$(realpath -m "$repo_root")"
  case "$abs" in
    "$root"|"$root"/*)
      echo "error: refusing to place ${what} inside the git repo (${root})" >&2
      exit 1
      ;;
  esac
}

key_file="${HOME}/.forge-keys/pck.key"
assert_outside_repo "$key_file" "the encryption key"
if [[ ! -f "$key_file" ]]; then
  echo "error: missing key file ${key_file}" >&2
  exit 1
fi
key_text="$(tr -d '[:space:]' < "$key_file")"
if [[ ! "$key_text" =~ ^[0-9a-fA-F]{64}$ ]]; then
  echo "error: ${key_file} must contain exactly 64 hexadecimal characters" >&2
  exit 1
fi
export SCRIPT_AES256_ENCRYPTION_KEY="$key_text"
unset key_text

echo "Installing build dependencies..."
run_priv apt-get update
run_priv apt-get install -y build-essential scons pkg-config mingw-w64
if ! command -v git >/dev/null 2>&1; then
  run_priv apt-get install -y git
fi

echo "Package versions:"
dpkg-query -W -f 'build-essential ${Version}\n' build-essential
echo "gcc $(gcc --version | head -n 1)"
echo "g++ $(g++ --version | head -n 1)"
scons_script="$(scons --version 2>/dev/null | sed -n 's/^[[:space:]]*SCons: //p' | head -n 1)"
echo "scons ${scons_script}"
echo "pkg-config $(pkg-config --version)"
dpkg-query -W -f 'mingw-w64 ${Version}\n' mingw-w64

gcc_posix="/usr/bin/x86_64-w64-mingw32-gcc-posix"
gxx_posix="/usr/bin/x86_64-w64-mingw32-g++-posix"
if [[ ! -e "$gcc_posix" || ! -e "$gxx_posix" ]]; then
  echo "error: posix MinGW compilers not found at ${gcc_posix} and ${gxx_posix}" >&2
  run_priv update-alternatives --list x86_64-w64-mingw32-gcc >&2 || true
  exit 1
fi
run_priv update-alternatives --set x86_64-w64-mingw32-gcc "$gcc_posix"
run_priv update-alternatives --set x86_64-w64-mingw32-g++ "$gxx_posix"
echo "mingw $(x86_64-w64-mingw32-gcc --version | head -n 1)"
thread_model="$(x86_64-w64-mingw32-gcc -v 2>&1 | sed -n 's/^Thread model: //p')"
echo "thread model ${thread_model}"
if [[ "$thread_model" != "posix" ]]; then
  echo "error: MinGW thread model is '${thread_model}', expected posix" >&2
  exit 1
fi

src_dir="${HOME}/projects/godot-4.7.1"
assert_outside_repo "$src_dir" "the Godot source tree"
if [[ -e "$src_dir" ]]; then
  echo "Godot source already present, skipping clone: ${src_dir}"
else
  mkdir -p "${HOME}/projects"
  git clone --depth 1 --branch 4.7.1-stable https://github.com/godotengine/godot.git "$src_dir"
fi

out_dir="${HOME}/projects/forge-templates"
out_file="${out_dir}/forge-win-4.7.1-encrypted-release.exe"
assert_outside_repo "$out_file" "the template binary"

(
  cd "$src_dir"
  if [[ ! -d "bin/build_deps/mesa-x86_64-gcc" ]]; then
    echo "Installing Direct3D 12 build dependencies (Windows target defaults d3d12 on)..."
    python3 misc/scripts/install_d3d12_sdk_windows.py
  fi
  scons platform=windows arch=x86_64 target=template_release -j"${JOBS:-3}"
)

built="${src_dir}/bin/godot.windows.template_release.x86_64.exe"
if [[ ! -f "$built" ]]; then
  echo "error: expected binary not found: ${built}" >&2
  ls -la "${src_dir}/bin" >&2 || true
  exit 1
fi
mkdir -p "$out_dir"
cp -f "$built" "$out_file"
echo "output ${out_file}"
sha256sum "$out_file"
echo "size_bytes $(stat -c '%s' "$out_file")"
