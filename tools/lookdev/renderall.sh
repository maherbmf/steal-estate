#!/bin/bash
cd "$(dirname "$0")"
for q in "hero:shot=hero" "crew:shot=crew" "street:shot=street" "p0:shot=p0" "p1:shot=p1" "p2:shot=p2" "p3:shot=p3" "rush:shot=hero&mood=rush"; do
  n=${q%%:*}; a=${q#*:}
  for try in 1 2; do node shoot.js "$a" final/$n.png 3200 1800 2>&1 | grep -E "^time|pageerror" && [ -f final/$n.png ] && break; done
done
echo ALLDONE
