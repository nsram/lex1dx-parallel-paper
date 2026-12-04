#!/usr/bin/env bash
# Rebuild the three table fragments and Figure 1 from one run of the replication driver, and compare them
# with tables/ and figs/. From the repository root:
#   bash scripts/figs_tables.sh                      # from results/mac_run_20261202/final (the Mac run behind the paper)
#   bash scripts/figs_tables.sh replication/out      # from your own run
# Writes regen/ only. Needs Python 3 with numpy, pandas and matplotlib (requirements.txt).
# The committed files are named by content (tab_threads_phase, tab_ree,
# tab_memory, fig_phase_breakdown), not by paper table number, so they can be
# refreshed if the paper is restructured: run this script and copy regen/tables
# and regen/figs over tables/ and figs/, then update the table numbers in these
# comments and in the README if they change. In the 2 December 2026 draft those
# items are Tables 5, 9 and 10 and Figure 1.
set -euo pipefail
cd "$(dirname "$0")/.."
RUN="${1:-results/mac_run_20261202/final}"; OUT=regen
rm -rf "$OUT"; mkdir -p "$OUT"
PACK18_OUT="$RUN" PACK18_LABEL="$RUN" PAPER_OUT="$OUT" python3 scripts/make_figs.py
bad=0
for t in tab_threads_phase tab_ree tab_memory; do
  if cmp -s "$OUT/tables/$t.tex" "tables/$t.tex"; then echo "tables/$t.tex: same"; else echo "tables/$t.tex: DIFFERS"; bad=1; fi
done
if command -v pdftoppm >/dev/null; then
  pdftoppm -r 80 -png figs/fig_phase_breakdown.pdf "$OUT/ref" && pdftoppm -r 80 -png "$OUT/figs/fig_phase_breakdown.pdf" "$OUT/new"
  if cmp -s "$OUT/ref-1.png" "$OUT/new-1.png"; then echo "figs/fig_phase_breakdown.pdf: same at 80 dpi"; else echo "figs/fig_phase_breakdown.pdf: DIFFERS"; bad=1; fi
else
  echo "figs/fig_phase_breakdown.pdf rebuilt in $OUT/figs (pdftoppm not found; compare by eye)"
fi
echo "other numbers from this run: $OUT/numbers.csv"
exit $bad
