#!/bin/sh
# Proves Plasma works as an ordinary fetched package, the way another project uses it: a small app
# outside this workspace depends on plasma, plasma.mac and plasma.phone at one commit of this
# repository, and builds a Mac app with them. Blood refuses a fetched package
# whose callbacks set up their own services, so this catches one that does. Each package is a folder
# of this repository and is fetched alone, so each must bring the licence with it.
# usage: sh tools/fetched.sh [COMMIT [PROGRAM]]   (HEAD if left out; it must be committed)
# PROGRAM is where to keep the app it builds, to open it.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); commit=$(git -C "$root" rev-parse "${1:-HEAD}")
case "${2:-}" in /*) out=$2 ;; *) out=$PWD/${2:-} ;; esac
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/app"
git_dep() { echo "source: .Git { url: \"file://$root\", rev: \"$commit\", path: \"$1\" }"; }
cat > "$work/app/package.blood" <<EOF
Package {
    name: "fetched"
    src: "."
    entry: "fetched.main"
    caps: []
    toolchain: "$(sed -n 's/.*toolchain: "\([0-9.]*\)".*/\1/p' "$root/workspace.blood")"
    deps: [
        Dep { name: "plasma", $(git_dep core) }
        Dep { name: "plasma.mac", allow_ffi: true, allow_callbacks: ["plasma_dragged", "plasma_draw", "plasma_dropped", "plasma_idle", "plasma_ink", "plasma_links", "plasma_list_cell", "plasma_list_count", "plasma_pasted", "plasma_point", "plasma_row_count", "plasma_row_view", "plasma_screen_again", "plasma_screen_begun", "plasma_screen_ended", "plasma_screen_found", "plasma_screen_frame", "plasma_screen_stopped", "plasma_tool_item", "plasma_tool_names", "plasma_yes"], $(git_dep mac) }
        Dep { name: "plasma.phone", allow_ffi: true, allow_callbacks: ["plasma_phone_answer", "plasma_phone_awake", "plasma_phone_close", "plasma_phone_copied", "plasma_phone_documents", "plasma_phone_drag", "plasma_phone_draw", "plasma_phone_drop", "plasma_phone_ink", "plasma_phone_list_cell", "plasma_phone_list_chosen", "plasma_phone_list_count", "plasma_phone_list_parts", "plasma_phone_list_search", "plasma_phone_list_title", "plasma_phone_photos", "plasma_phone_picked", "plasma_phone_ready", "plasma_phone_rest", "plasma_phone_row", "plasma_phone_rows", "plasma_phone_tab", "plasma_phone_yes"], $(git_dep phone) }
    ]
}
EOF
cat > "$work/app/main.blood" <<'EOF'
namespace fetched

@derive(Copy) pub struct Model { count: u64 = 0 }
const ADD: u32 = 1

fn draw(m: Model) -> plasma.Screen {
    let s = plasma.Screen.new("Fetched", plasma.Primary.action(plasma.Button.icon(.Plus, "Add One", plasma.Msg { kind: ADD })))
    s.body.push(plasma.text("${m.count}", .LargeTitle))
    s
}

fn on(mut m: Model, msg: plasma.Msg) { if msg.kind == ADD { m.count += 1 } }

test "it describes a screen" { assert draw(Model {}).title == "Fetched" }

/// Built, never run: building links plasma.mac's callbacks, which is what Blood checks.
pub fn main() {
    provide { std.sys.Host, plasma.mac.Kit } {
        plasma.mac.run<Model>("Fetched", Model {}, |m: Model| -> plasma.Screen { draw(m) }, |mut m: Model, move msg: plasma.Msg| { on(mut m, msg) })
    }
}
EOF
cd "$work/app"
# A file:// repository is allowed for testing only, and only with this.
export BLOOD_PKG_ALLOW_LOCAL=1
# Fetched afresh, into a cache of its own.
export XDG_CACHE_HOME="$work/cache"
blood pkg lock >/dev/null
blood build fetched.main -o "$work/fetched" >/dev/null || { blood build fetched.main -o "$work/fetched" 2>&1 | tail -20; exit 1; }
blood test >/dev/null
fetched=0
for package in "$work"/cache/blood/v1/pkgs/*/package.blood; do
  cmp -s "$(dirname "$package")/LICENSE" "$root/LICENSE" || { echo "fetched: no licence came with $(sed -n 's/^ *name: "\([a-z.]*\)".*/\1/p' "$package" | head -1)" >&2; exit 1; }
  fetched=$((fetched + 1))
done
[ "$fetched" = 3 ] || { echo "fetched: expected 3 packages in the cache, found $fetched" >&2; exit 1; }
[ -z "${2:-}" ] || { mkdir -p "$(dirname "$out")"; cp "$work/fetched" "$out"; }
echo "fetched: plasma at ${commit%"${commit#???????}"} builds as a fetched package, and its licence comes with it"
