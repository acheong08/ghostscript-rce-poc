#!/bin/sh
ulimit -v 524288
exec /opt/upstream/bin/gs -dSAFER -dBATCH -dNOPAUSE -dNOPROMPT -sDEVICE=png16m -r72 -g800x600 \
   -dFIXEDMEDIA -dPDFFitPage -dFirstPage=1 -dLastPage=1 \
   -dNumRenderingThreads=1 -dMaxBitmap=67108864 \
   -sOutputFile=/tmp/output.png -f /poc/exploit.ps
