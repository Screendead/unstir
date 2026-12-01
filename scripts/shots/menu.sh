# Copyright © 2026 Jack Lusher. All rights reserved.
# A fresh install's first screen, a past daily and going back to the menu. Sourced in order by scripts/shots.sh.
# UNSTIR_BESTS registers bests for the one launch: a digit per level, that many over par; later areas read these.
par30=$(printf '0%.0s' {1..30})
shot first-launch "A fresh install's first screen (UNSTIR_FRESH): plughole 01 once its opening has played, as a plain launch opens it, its note lit and under it, once ever, the line pointing at the settings." FRESH=1 OPEN=1
hold=9 shot first-launch-pointer "The same, its note at rest after 4 s, the knob lesson's ghost finger on knob 0 clear of it." FRESH=1 OPEN=1
# The daily archive (to-do 47): a past day's own tank.
shot archive-day "The daily from five days ago, opened from the archive: its own tank, and its way out reads archive." \
  MODE=archive DAY=5 OWNED=lens
shot back-swipe "Plughole 05 held 40% into an edge swipe back: the level sliding right over the menu, centred on 05, 01 to 04 solved." LEVEL=5 BACKSWIPE=0.4 BESTS=plughole:0000
shot card-back-solved "Back from Lens 02's result card after a solve, Lens's card up (UNSTIR_CARD): the card centred on 03, the row next › opens." \
  SCREEN=clean PACK=lens LEVEL=2 CARD=lens EXIT=solved
