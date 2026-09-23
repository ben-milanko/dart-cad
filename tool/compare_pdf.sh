#!/bin/zsh
# Renders DGN files next to the PDF plots that came with them.
#
# usage: tool/compare_pdf.sh NAME...   (basenames in corpus/dgn/v8)
#
# Writes corpus/_renders/cmp_NAME.png: our first layout (or model space)
# above the PDF. Needs pdftoppm (poppler) and ImageMagick.
cd "${0:A:h}/../corpus"
list=()
for n in "$@"; do list+=("../../corpus/dgn/v8/$n.dgn"); done
(cd ../packages/dart_cad_viewer && RENDER=${(j:,:)list} LIGHT=1 fvm flutter test test/render_corpus_test.dart >/dev/null 2>&1)
for n in "$@"; do
  ours=$(ls _renders/${n}_dgn_*.png | grep -v _model | sort | head -1)
  [ -z "$ours" ] && ours=_renders/${n}_dgn_model.png
  pdftoppm -r 96 -png -singlefile dgn/v8/$n.pdf _renders/pdf_$n 2>/dev/null
  magick "$ours" -resize 1600x "_renders/pdf_$n.png" -resize 1600x -append _renders/cmp_$n.png
done
