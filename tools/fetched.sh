#!/bin/sh
# Proves Plasma works as an ordinary fetched package, the way another project uses it: a small app
# outside this workspace depends on plasma, plasma.mac and plasma.phone at one commit of this
# repository, and builds a Mac app with them. Blood refuses a fetched package
# whose callbacks set up their own services, so this catches one that does.
# usage: sh tools/fetched.sh [COMMIT]   (HEAD if left out; it must be committed)
set -eu
root=$(cd "$(dirname "$0")/.." && pwd); commit=$(git -C "$root" rev-parse "${1:-HEAD}")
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
        Dep { name: "plasma.mac", allow_ffi: true, allow_callbacks: ["plasma_links", "plasma_point", "plasma_row_count", "plasma_row_view", "plasma_tool_item", "plasma_tool_names", "plasma_yes"], $(git_dep mac) }
        Dep { name: "plasma.phone", allow_ffi: true, allow_callbacks: ["plasma_phone_awake", "plasma_phone_ready", "plasma_phone_row", "plasma_phone_rows", "plasma_phone_tab"], $(git_dep phone) }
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
blood pkg lock >/dev/null
blood build fetched.main -o "$work/fetched" >/dev/null || { blood build fetched.main -o "$work/fetched" 2>&1 | tail -20; exit 1; }
blood test >/dev/null
echo "fetched: plasma at ${commit%"${commit#???????}"} builds as a fetched package"
