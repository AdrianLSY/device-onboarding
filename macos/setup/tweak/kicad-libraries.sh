#!/bin/bash
set -e

# kicad-libraries tweak: gives KiCad its global symbol and footprint library
# tables (sym-lib-table, fp-lib-table) without anyone opening KiCad, and registers
# the shared easyeda2kicad library in them.
#
# Why: KiCad writes its global tables only on its first launch, when it asks how
# to set them up. Until then kicad-cli and the KiCad MCP server (kicad-mcp.sh)
# resolve no library at all, so the server's list_symbol_libraries is empty.
#
# Where easyeda2kicad parts go (decided in INFRA-58): one global library,
# ~/Documents/KiCad/easyeda2kicad/easyeda2kicad.{kicad_sym,pretty}, registered
# in the global tables under the nickname `easyeda2kicad`. That is what the
# kicad-design skill's reference says, it is easyeda2kicad's own default folder
# when run without --output, and the nickname must be `easyeda2kicad`, the
# library name easyeda2kicad writes into each symbol's Footprint field. A project
# that has to open on another machine still carries its own tables and copies
# the parts it uses into its own lib/ folder, as the skill says.
#
# SHARED ACROSS TIERS: this file is the canonical script. The Windows tier runs it
# through windows/setup/tweak/kicad-libraries.sh, a two-line exec wrapper (a
# symlink would not survive the USB copy that provisions Windows), so it must
# stay portable to Git Bash/MSYS and to macOS's bash 3.2.
#
# What it does, in order:
#   1. Finds KiCad and its version. No KiCad skips the tweak (exit 0), and the
#      next bootstrap offers it again. KiCad 9 or older skips too: the tables
#      written here use KiCad 10's (type "Table") row.
#   2. For each of sym-lib-table and fp-lib-table in KiCad's settings folder
#      (macOS ~/Library/Preferences/kicad/<major>.0, Windows
#      %APPDATA%\kicad\<major>.0):
#      - missing: writes what KiCad 10's first launch writes when you accept the
#        default table, one row named "KiCad" that points at the installation's
#        own template table, plus the easyeda2kicad row;
#      - present with a row named easyeda2kicad, or one pointing at the
#        easyeda2kicad library: left alone;
#      - present without it: backed up to <file>.bak.<timestamp>, then the
#        easyeda2kicad row is added before the closing parenthesis. Nothing else
#        in the file changes, so a table someone set up (an empty one, a
#        trimmed one) keeps its choices. A file that does not look like a
#        library table is left alone and the tweak exits 1.
#   3. Creates the easyeda2kicad library if it is missing: the folder, an empty
#      easyeda2kicad.pretty folder and an easyeda2kicad.kicad_sym holding exactly
#      the header easyeda2kicad writes for a new library, so KiCad finds a
#      library behind the row before the first part is fetched. An existing
#      library is never touched.
#
# It never writes kicad_common.json: KiCad offers to import an older version's
# settings only while that file is missing.
#
# No --remove: once written, the tables are KiCad's own settings. Take the row
# out in KiCad (Preferences > Manage Symbol/Footprint Libraries).

LIB_NAME="easyeda2kicad"
LIB_DESCR="LCSC parts fetched with easyeda2kicad (kicad-design skill)"
# The header easyeda2kicad 1.0.1 writes for a new symbol library. It reads the
# version back to pick its output format, so keep the value it writes itself.
SYM_HEADER='(kicad_symbol_lib
  (version 20211014)
  (generator https://github.com/uPesy/easyeda2kicad.py)
)'

case "$(uname -s)" in
    Darwin) OS=macos ;;
    MINGW*|MSYS*|CYGWIN*) OS=windows ;;
    *) echo "ℹ️  kicad-libraries: unsupported OS $(uname -s), skipping."; exit 0 ;;
esac

# A path as KiCad should read it: native on macOS, C:/... on Windows.
kicad_path() {
    if [ "$OS" = windows ]; then cygpath -m "$1"; else printf '%s\n' "$1"; fi
}

# --- 1. KiCad and its version ----------------------------------------------------
TEMPLATE_DIR=""
MAJOR=""
if [ "$OS" = macos ]; then
    APP="/Applications/KiCad/KiCad.app"
    if [ -d "$APP" ]; then
        TEMPLATE_DIR="$APP/Contents/SharedSupport/template"
        ver="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
            "$APP/Contents/Info.plist" 2>/dev/null || true)"
        MAJOR="${ver%%.*}"
    fi
    CONFIG_ROOT="$HOME/Library/Preferences/kicad"
else
    # The newest "<major>.<minor>" folder under Program Files\KiCad that has
    # the template tables.
    best=""
    for d in "/c/Program Files/KiCad"/*/; do
        d="${d%/}"
        [ -f "$d/share/kicad/template/sym-lib-table" ] || continue
        v="${d##*/}"
        case "$v" in [0-9]*) ;; *) continue ;; esac
        if [ -z "$best" ] || [ "${v%%.*}" -gt "${best%%.*}" ]; then best="$v"; fi
    done
    if [ -n "$best" ]; then
        TEMPLATE_DIR="/c/Program Files/KiCad/$best/share/kicad/template"
        MAJOR="${best%%.*}"
    fi
    CONFIG_ROOT=""
    if [ -n "${APPDATA:-}" ]; then CONFIG_ROOT="$(cygpath -u "$APPDATA")/kicad"; fi
fi

if [ -z "$TEMPLATE_DIR" ]; then
    echo "⏭️  kicad-libraries: KiCad is not installed yet. Skipping; it will be offered"
    echo "    again on the next bootstrap."
    exit 0
fi
case "$MAJOR" in
    ''|*[!0-9]*)
        echo "❌ kicad-libraries: could not read KiCad's version from the installation."
        exit 1 ;;
esac
if [ "$MAJOR" -lt 10 ]; then
    echo "⏭️  kicad-libraries: KiCad $MAJOR is older than 10; open KiCad once to set up"
    echo "    its library tables. Skipping."
    exit 0
fi
if [ -z "$CONFIG_ROOT" ]; then
    echo "❌ kicad-libraries: APPDATA is not set, so KiCad's settings folder is unknown."
    exit 1
fi
for t in sym-lib-table fp-lib-table; do
    if [ ! -f "$TEMPLATE_DIR/$t" ]; then
        echo "❌ kicad-libraries: KiCad's default $t is missing from $TEMPLATE_DIR."
        exit 1
    fi
done

CONFIG_DIR="$CONFIG_ROOT/$MAJOR.0"
LIB_DIR="$HOME/Documents/KiCad/$LIB_NAME"
SYM_LIB="$LIB_DIR/$LIB_NAME.kicad_sym"
FP_LIB="$LIB_DIR/$LIB_NAME.pretty"

# --- 2. The two tables -----------------------------------------------------------
# One table row, as KiCad 10 writes it.
row() { # <name> <type> <uri> <descr>
    printf '\t(lib (name "%s") (type "%s") (uri "%s") (options "") (descr "%s"))' \
        "$1" "$2" "$3" "$4"
}

# Write <content> to <file> through a temporary file in the same folder, so an
# interrupted run never leaves half a table.
write_file() { # <file> <content>
    tmp="$1.tmp.$$"
    printf '%s\n' "$2" > "$tmp" && mv -f "$tmp" "$1"
}

STAMP="$(date +%Y%m%d%H%M%S)"
changed=""
summary=""

# Called as `ensure_table ... || failed=1`, where set -e does not apply, so each
# step that can fail returns 1 itself.
# <table> is sym-lib-table or fp-lib-table; <head> its opening token;
# <lib_uri> the easyeda2kicad library as KiCad should read it.
ensure_table() { # <table> <head> <lib_uri>
    file="$CONFIG_DIR/$1"
    lib_row="$(row "$LIB_NAME" KiCad "$3" "$LIB_DESCR")"
    if [ ! -e "$file" ]; then
        mkdir -p "$CONFIG_DIR" || return 1
        stock_row="$(row KiCad Table "$(kicad_path "$TEMPLATE_DIR/$1")" "KiCad Default Libraries")"
        write_file "$file" "($2
	(version 7)
$stock_row
$lib_row
)" || return 1
        summary="$summary
    $1: written (KiCad's default libraries and $LIB_NAME)."
        changed=1
        return 0
    fi

    content="$(cat "$file")"
    # Trailing blanks, including a Windows line ending, off the end.
    while :; do
        case "$content" in
            *[[:space:]]) content="${content%?}" ;;
            *) break ;;
        esac
    done
    lead="$(printf '%s\n' "$content" | tr -d '\r' | sed -n '/[^[:space:]]/{p;q;}' \
        | sed 's/^[[:space:]]*//')"
    case "$lead" in
        "($2"|"($2 "*) ;;
        *)
            echo "❌ kicad-libraries: $file does not start with ($2; left as it is."
            return 1 ;;
    esac
    case "$content" in
        *")") ;;
        *)
            echo "❌ kicad-libraries: $file does not end with a closing parenthesis;"
            echo "    left as it is."
            return 1 ;;
    esac
    # Balanced parentheses outside quoted strings, so the last one closes the
    # table and not a row of a truncated file.
    bare="$(printf '%s\n' "$content" | sed -e 's/\\.//g' -e 's/"[^"]*"//g')"
    opens="$(printf '%s' "$bare" | tr -cd '(' | wc -c | tr -d ' ')"
    closes="$(printf '%s' "$bare" | tr -cd ')' | wc -c | tr -d ' ')"
    if [ "$opens" != "$closes" ]; then
        echo "❌ kicad-libraries: $file has unbalanced parentheses; left as it is."
        return 1
    fi

    if printf '%s\n' "$content" | grep -Eq "\(name[[:space:]]+\"?$LIB_NAME\"?[[:space:]]*\)|$LIB_NAME/$LIB_NAME\.(kicad_sym|pretty)"; then
        summary="$summary
    $1: already lists $LIB_NAME; nothing changed."
        return 0
    fi

    body="${content%)}"
    while :; do
        case "$body" in
            *[[:space:]]) body="${body%?}" ;;
            *) break ;;
        esac
    done
    cp -p "$file" "$file.bak.$STAMP" || return 1
    write_file "$file" "$body
$lib_row
)" || return 1
    summary="$summary
    $1: added $LIB_NAME (previous table kept as $1.bak.$STAMP)."
    changed=1
}

failed=""
ensure_table sym-lib-table sym_lib_table "$(kicad_path "$SYM_LIB")" || failed=1
ensure_table fp-lib-table fp_lib_table "$(kicad_path "$FP_LIB")" || failed=1

# --- 3. The easyeda2kicad library ------------------------------------------------
lib_note=""
if [ ! -d "$FP_LIB" ] || [ ! -e "$SYM_LIB" ]; then
    mkdir -p "$FP_LIB"
    if [ ! -e "$SYM_LIB" ]; then printf '%s' "$SYM_HEADER" > "$SYM_LIB"; fi
    lib_note="    Created the empty $LIB_NAME library in $LIB_DIR."
    changed=1
fi

if [ -n "$failed" ]; then exit 1; fi
if [ -n "$changed" ]; then
    echo "✅ kicad-libraries: KiCad $MAJOR's global library tables in $CONFIG_DIR:$summary"
    if [ -n "$lib_note" ]; then echo "$lib_note"; fi
    echo "    Open KiCad windows pick this up after a restart."
else
    echo "✅ kicad-libraries: KiCad $MAJOR's global library tables already list $LIB_NAME;"
    echo "    nothing changed."
fi
