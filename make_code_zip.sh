#!/bin/sh
# Build code.zip for submission: code and the data it needs to run, only.
#
# Usage:  sh make_code_zip.sh  [output path, default ~/Downloads/code.zip]
#
# NOT included, on purpose:
#   paper/                the report, its source, and its figures
#   docs/, *.md briefs    design notes and planning prose
#   results/*.md          the written-up numbers
#   *.ipynb               development notebooks
#   data/RAW_PDB          unmodified PDB entries, re-downloadable from
#                         data/ads_codes.txt
#   superseded results    earlier decoy sets and render directories
#   unused src/ scripts   analysis from earlier rounds that the
#                         pipeline never imports
#   caches the pipeline does not read

set -e

OUT="${1:-$HOME/Downloads/code.zip}"
ROOT="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"
STAGE="$TMP/docking-from-scratch"

mkdir -p "$STAGE"

# ------------------------------------------------------------- entry points
cp "$ROOT/generate_paper_results.py" "$STAGE/"
cp "$ROOT/README.md"                 "$STAGE/"
cp "$ROOT/make_code_zip.sh"          "$STAGE/"

# ------------------------------------------------ only the code that runs
# The import closure of the twelve pipeline stages plus the figure scripts.
# Everything else in src/ is from earlier rounds and is not shipped.
SRC_FILES="
analysis.py
atomtypes.py
build_set6.py
compose_decoy_figure.py
compose_hbond_failure.py
contact_audit_set6.py
decisive_character_set6.py
distill_vina_gbdt_set6.py
distill_vina_set6.py
fig_method_trees.py
fig_tree_dot_set6.py
fig_trees_set6.py
figs_paper.py
interaction_test_set6.py
joint_structure_set6.py
make_hbond_failure_poses.py
paper_numbers_set6.py
pose.py
scoring.py
single_trees_set6.py
template.py
validate_set6_scoreonly.py
write_set6_paper_numbers.py
"
mkdir -p "$STAGE/src"
for f in $SRC_FILES; do cp "$ROOT/src/$f" "$STAGE/src/$f"; done
mkdir -p "$STAGE/src/pymol"
cp "$ROOT"/src/pymol/*.pml "$STAGE/src/pymol/" 2>/dev/null || true

# ----------------------------------------------------- the Vina patch only
mkdir -p "$STAGE/vendor"
cp "$ROOT/vendor/vina-intermediates.patch" "$STAGE/vendor/"

# -------------------------------------------------------- data to run from
mkdir -p "$STAGE/data"
cp "$ROOT/data/ads_codes.txt"  "$STAGE/data/"
cp "$ROOT/data/templates.pkl"  "$STAGE/data/"
cp -R "$ROOT/data/CCD"         "$STAGE/data/CCD"
cp -R "$ROOT/data/PREP"        "$STAGE/data/PREP"
cp -R "$ROOT/data/RECEPTOR"    "$STAGE/data/RECEPTOR"

# ------------------------------------------- pose data the pipeline reads
mkdir -p "$STAGE/results/cache"
cp "$ROOT/results/pose_dataset_set6_v2.csv"               "$STAGE/results/"
cp "$ROOT/results/cache/set6-vina-intermediates_v2.pkl"   "$STAGE/results/cache/"
cp "$ROOT/results/cache/set6-vina-intermediates.pkl"      "$STAGE/results/cache/" 2>/dev/null || true
# selected_poses.csv fixes which 4,920 comparisons the analysis uses; the rest
# of this directory is regenerated output and is left out.
mkdir -p "$STAGE/results/set6_paper_v2"
cp "$ROOT/results/set6_paper_v2/selected_poses.csv" "$STAGE/results/set6_paper_v2/"

# --------------------------------------------------------------- scrub junk
find "$STAGE" \( -name '.DS_Store' -o -name '*.pyc' -o -name '*.log' \) -delete
find "$STAGE" -name '__pycache__' -type d -exec rm -rf {} + 2>/dev/null || true

# ------------------------------------------------------- no prose smuggled
if find "$STAGE" -name '*.md' -not -name 'README.md' | grep -q .; then
    echo "refusing to ship: stray markdown found" >&2
    find "$STAGE" -name '*.md' -not -name 'README.md' >&2
    exit 1
fi

rm -f "$OUT"
( cd "$TMP" && zip -rq "$OUT" docking-from-scratch -x '*.DS_Store' )

echo "staged: $(du -sh "$STAGE" | cut -f1)"
echo "zip:    $(du -h "$OUT" | cut -f1)  ->  $OUT"
rm -rf "$TMP"
