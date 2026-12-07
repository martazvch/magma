#!/bin/sh
set -eu

usage() {
    cat >&2 <<'EOF'
Usage: build_shaders.sh <shader-dir>

Compiles shaders in <shader-dir>/src into <shader-dir>/{spv,msl,dxil,json}.

Expected layout:
  <shader-dir>/src/<name>.<stage>.glsl

Where <stage> is one of: vert, frag, comp.
Requires `glslc` and `shadercross` in PATH.
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    usage
    exit 0
fi

if [ $# -ne 1 ]; then
    usage
    exit 1
fi

DIR=$1
SRC="$DIR/src"
SPV="$DIR/spv"
MSL="$DIR/msl"
DXIL="$DIR/dxil"
JSON_OUT="$DIR/json"

if [ ! -d "$SRC" ]; then
    echo "error: source directory not found: $SRC" >&2
    exit 1
fi

if ! command -v glslc >/dev/null 2>&1; then
    echo "error: glslc is not on PATH" >&2
    exit 1
fi

if ! command -v shadercross >/dev/null 2>&1; then
    echo "error: shadercross is not on PATH" >&2
    exit 1
fi

stage_api_name() {
    case "$1" in
        vert) echo vertex ;;
        frag) echo fragment ;;
        comp) echo compute ;;
        *)
            echo "error: unknown shader stage: $1" >&2
            exit 1
            ;;
    esac
}

mkdir -p "$SPV" "$MSL" "$DXIL" "$JSON_OUT"

found=0
for source in "$SRC"/*.glsl; do
    [ -e "$source" ] || continue

    file=${source##*/}
    base=${file%.glsl}
    stage=${base##*.}
    name=${base%.*}

    case "$stage" in
        vert|frag|comp) ;;
        *)
            echo "error: unsupported shader name (expected <name>.<vert|frag|comp>.glsl): $file" >&2
            exit 1
            ;;
    esac

    if [ -z "$name" ] || [ "$name" = "$stage" ]; then
        echo "error: unsupported shader name (expected <name>.<vert|frag|comp>.glsl): $file" >&2
        exit 1
    fi

    api_stage=$(stage_api_name "$stage")
    stem="$name.$stage"

    echo "[$DIR] $stem"
    glslc -fshader-stage="$api_stage" "$source" -o "$SPV/$stem.spv"
    shadercross "$SPV/$stem.spv" --source SPIRV --dest MSL  --stage "$api_stage" --entrypoint main -o "$MSL/$stem.msl"
    shadercross "$SPV/$stem.spv" --source SPIRV --dest DXIL --stage "$api_stage" --entrypoint main -o "$DXIL/$stem.dxil"

    # JSON metadata is used by graphics shaders (vert/frag).
    if [ "$stage" != "comp" ]; then
        shadercross "$SPV/$stem.spv" --source SPIRV --dest JSON --stage "$api_stage" --entrypoint main -o "$JSON_OUT/$stem.json"
    fi

    found=1
done

if [ "$found" -eq 0 ]; then
    echo "error: no .glsl files found in $SRC" >&2
    exit 1
fi
