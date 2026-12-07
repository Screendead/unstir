# Copyright © 2026 Jack Lusher. All rights reserved.
# The iPhone Duo: open, upright and folded. Sourced in order by scripts/shots.sh.
# The iPhone Duo opened like a book: a 951 x 669 pt window whatever the portrait lock, its status column on the trailing
# edge (84 pt assumed from the closed display). UNSTIR_FRAME draws that window shrunk to fit this simulator, without the
# system's bars or the fold. The tank alone takes the leading half, centred, at 424 pt (1273 px) for every level but
# endless; the header, title, note and controls, and a result or lost card, take the trailing half (Jack's calls
# D-layout = 3 and DUOMENU = B, round 16). The menu no longer stands beside play: the list that did is gone.
duo=(FRAME=951x669 INSETS=24,0,21,84)
hold=10 shot duo-open-level "Duo open: plughole 11 five moves in, the tank alone and centred in the leading half, its header and title at the top of the trailing half, the note between and the controls at its foot: no half empty." \
  "${duo[@]}" LEVEL=11 PLAYED=2:-6,1:+4,3:+5,0:+1,1:+2
hold=10 shot duo-open-result "Duo open: plughole 06 solved clean, the tank where it was played, the card headed by unstirred. hung from the note in the trailing half under the title." \
  "${duo[@]}" SCREEN=clean LEVEL=6
hold=10 shot duo-open-fullest "Duo open: plughole 30's fullest card (at par with an undo on a replay, what clean takes, new best, again, up a notch) whole in the trailing half, between the title and the foot." \
  "${duo[@]}" SCREEN=undone LEVEL=30 BESTS=plughole:000000000000000000000000000006 CLOCK=0
hold=10 shot duo-open-escapement "Duo open: Escapement 02 a move in, the whole window on paper, the ticks' counter and the serif note in the trailing half, the glass the size of every other level's." \
  "${duo[@]}" PACK=escapement OWNED=escapement LEVEL=2 PLAYED=2:4
hold=10 shot duo-open-prism "Duo open: Prism 01 with the colour letters, the swatches between the note and the controls in the trailing half, the glass the size of every other level's." \
  "${duo[@]}" PACK=prism OWNED=prism LEVEL=1 LETTERS=1
hold=10 shot duo-open-endless "Duo open: endless at three notches, the brim round the tank inside the leading half, the glass 348 pt for it; the title, note and controls beside." \
  "${duo[@]}" MODE=endless BRIM=3
hold=10 shot duo-open-daily-result "Duo open: today's daily solved two over par, the card's again, share and next daily in the trailing half beside the tank." \
  "${duo[@]}" SCREEN=result MODE=daily NOW=17:00
shot duo-open-upright "Duo open and turned upright (669 x 951 pt): today's column, its glass stopped at 1471 px (490 pt; duocap2 = D)." \
  FRAME=669x951 INSETS=59,0,34,0 LEVEL=11 PLAYED=2:-6,1:+4,3:+5,0:+1,1:+2
# At 1471 px the shader runs four taps only to 17 entries less a live picture's fill (Tank.fourTaps(pixels:)), so the
# deepest stacks draw with two, where a phone's 40 draws every stack dealt with four; the harness shrinks the window, so these show the tap switch, not
# the Duo's frame time.
upright=(FRAME=669x951 INSETS=59,0,34,0)
hold=8 shot duo-open-upright-whirlpool-27 "Duo upright at 1471 px: whirlpool 27, Estuary, its 28 stirs as dealt on the glass, two taps here where a phone runs four: with the glass's fill the work is 32." \
  "${upright[@]}" TIER=whirlpool LEVEL=27 CLOCK=3
hold=8 shot duo-open-upright-maelstrom-27 "Duo upright at 1471 px: maelstrom 27, its 26 stirs as dealt on the marbling's twin, two taps here." \
  "${upright[@]}" TIER=maelstrom LEVEL=27 CLOCK=3
hold=8 shot duo-open-upright-endless "Duo upright at 1471 px: endless's tank 20, 28 stirs deep, with 5 of the brim's 8 notches: the column keeps the brim to the screen's edges, the glass at the cap." \
  "${upright[@]}" MODE=endless RESUME= RESUMETANK=19 BRIM=5
hold=8 shot duo-phone-whirlpool-27 "A phone, for comparison: whirlpool 27 as dealt in the Pro Max's 1171 px column, four taps: 28 stirs and the glass's fill of 4 make 32, within 40." \
  TIER=whirlpool LEVEL=27 CLOCK=3
# Folded, the fold as UNSTIR_FOLD draws it: a 19 pt band (assumed), where the system's division region would be.
# UNSTIR_THEN changes pose that many seconds in, as opening or folding the phone would.
played=(LEVEL=11 PLAYED=2:-6,1:+4,3:+5,0:+1,1:+2)
table=(FRAME=669x951 INSETS=59,0,34,0 FOLD=0,466,669,19)
closed=(FRAME=466x678 INSETS=0,0,34,84)
hold=10 shot duo-folded-book "Duo half open like a book: the split clear of the fold's band either side, the tank wholly in the leading half, its chrome wholly in the trailing half." \
  "${duo[@]}" FOLD=466,0,19,669 "${played[@]}"
shot duo-tabletop "Duo upright and folded on a table: header, note and controls in the upright half, the tank filling the half lying flat." \
  "${table[@]}" "${played[@]}"
shot duo-tabletop-result "Duo tabletop: plughole 06 solved clean, the card and unstirred. in the upright half, above the fold." \
  "${table[@]}" SCREEN=clean LEVEL=6
shot duo-tabletop-daily-result "Duo tabletop: today's daily two over par, its card's again, share and next daily all above the fold." \
  "${table[@]}" SCREEN=result MODE=daily NOW=17:00
shot duo-tabletop-fullest "Duo tabletop: plughole 30 replayed at par with a stir undone against a best of +6, the fullest card a level shows (what clean takes, new best, again, up a notch): the caption risen so the card ends above unstirred., clear of the fold." \
  "${table[@]}" SCREEN=undone LEVEL=30 BESTS=plughole:000000000000000000000000000006 CLOCK=0
shot duo-tabletop-pack-complete "Duo tabletop: Lens 90 solved, Lens complete and its pointer under the card, all above unstirred. and the fold." \
  "${table[@]}" PACK=lens LEVEL=90 SCREEN=clean OWNED=first-stir,lens BESTS=lens:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000- CLOCK=0
shot duo-tabletop-escapement "Duo tabletop: Escapement 02 a move in, the ticks' counter in the upright half." \
  "${table[@]}" PACK=escapement OWNED=escapement LEVEL=2 PLAYED=2:4
shot duo-tabletop-prism "Duo tabletop: Prism 01 with the colour letters, the swatches under the note in the upright half." \
  "${table[@]}" PACK=prism OWNED=prism LEVEL=1 LETTERS=1
# Stage 3: what each level draws round its glass (the brim, the rim lesson, counts, the night forwards) kept inside
# the tank's pane, the glass smaller where it needs the room.
hold=10 shot duo-folded-spill "Duo half open like a book, endless spilling 1.1 s in: the brim's pour, glow and drops whole inside the leading half, the glass smaller than other levels' so the brim clears the fold, the chrome beside it." \
  "${duo[@]}" FOLD=466,0,19,669 MODE=endless BRIM=7 TURNED=1:1 CLOCK=1.1
shot duo-tabletop-brim "Duo tabletop: endless at seven notches, the pin's pulse at its peak, the brim's bloom whole in the lower half, clear of the fold." \
  "${table[@]}" MODE=endless BRIM=7 CLOCK=0.38
shot duo-tabletop-lesson "Duo tabletop: maelstrom 01, the tank never turned: the rim lesson's arc and ghost finger over twelve, below the fold, the glass sat on the half's foot to make room." \
  "${table[@]}" TIER=maelstrom LEVEL=1 CLOCK=3
shot duo-tabletop-lesson-count "Duo tabletop: whirlpool 25 with knobs 2 and 5 seized, rod 1 at the top turned +1: its count beside the lesson's arc, both below the fold." \
  "${table[@]}" TIER=whirlpool LEVEL=25 SEIZED=2,5 LIVE=1:+1 TOUCH=0,-0.3 CLOCK=3
shot duo-tabletop-lens-long "Duo tabletop: Lens 01's top lens held turned nine steps up (UNSTIR_LIVE, a held turn, not a drag), past the pane's top: the lens stops at +7, the last step its track shows inside the pane (d3-lenscap = B), its count and dashes clear of the fold." \
  "${table[@]}" PACK=lens LEVEL=1 LIVE=0:+9 TOUCH=0,-0.42
hold=25 shot duo-phone-lens-long "A phone, for comparison: the same held turn of nine steps up in the column, which caps nothing, so the lens zooms all nine." \
  PACK=lens LEVEL=1 LIVE=0:+9 TOUCH=0,-0.42
shot duo-tabletop-ending "Duo tabletop: the night forwards 1 s in, its lines (the beat, the time, tap to skip) at the foot of the upright half, where unstirred. stands, as the glass fills the lower half." \
  "${table[@]}" PACK=first-stir LEVEL=25 OWNED=first-stir SCREEN=clean ENDING=1.1
shot duo-tabletop-ladder-end-ax5 "Duo tabletop at the largest accessibility text size: the last tier's last level over par, its more puzzles in the packs line at that size, the card whole above unstirred. and the fold." \
  "${table[@]}" SCREEN=result TIER=charybdis LEVEL=$(grep -c '"level\.C[0-9]*\.title"' Sources/Levels.swift) STACK=0:+3,1:-4 PAR=2 KEYS= OWNED=first-stir CLOCK=0 TYPESIZE=accessibility5
# Stage 4: the menu wide. The list keeps the leading half, its dock under it as on a phone; a pack's card or the archive
# opens in the trailing half beside it, not over it. A tall window, folded or not, keeps today's menu.
hold=10 shot duo-open-upright-menu "Duo open and turned upright (669 x 951 pt): today's menu, Prism's card over it, its way out ‹ menu as on a phone." \
  FRAME=669x951 INSETS=59,0,34,0 SCREEN=menu BESTS=plughole:$nine OWNED= CARD=prism CLOCK=1
# A card keeps its scroll through a change of pose (d4-pose = B): the same card, moved, not opened again.
hold=5 shot duo-opened "Duo closed (466 x 678 pt), opened a second in: the same game glided into the split, its five moves kept, the tank to the leading half and its chrome to the trailing half." \
  "${closed[@]}" THEN=1 THENFRAME=951x669 THENINSETS=24,0,21,84 "${played[@]}"
hold=4 shot duo-opened-mid-drag "Duo closed with rod 1 held two steps round, opened 1.5 s in: the turn let go as a lift would (moves 1), nothing held." \
  "${closed[@]}" THEN=1.5 THENFRAME=951x669 THENINSETS=24,0,21,84 LEVEL=11 LIVE=1:+2 TOUCH=0.3,0.2
hold=5 shot duo-folded-to-tabletop "Duo upright, folded a second in: the tank glided down into the lower half." \
  FRAME=669x951 INSETS=59,0,34,0 THEN=1 THENFOLD=0,466,669,19 "${played[@]}"
# More of the open split. Solved live, not through SCREEN=clean, which solves before the first layout.
hold=12 shot duo-open-live-solve "Duo open: plughole 19 solved live at par (UNSTIR_MOVES), the card coming up in the trailing half with whirlpool's up a notch, the tank where it was played." \
  "${duo[@]}" LEVEL=19 MOVES=4:-7,1:+7,0:+4,3:+5,2:-4 BESTS=plughole:000000000000000000-00000000000 OWNED= CLOCK=1
hold=8 shot duo-open-ax3 "Duo open at accessibility3: plughole 30's fullest card in the trailing half under the header and title, all held at the play screen's type cap (xxxLarge), so the card is the cap's." \
  "${duo[@]}" SCREEN=undone LEVEL=30 BESTS=plughole:000000000000000000000000000006 OWNED= CLOCK=0 TYPESIZE=accessibility3
hold=8 shot duo-open-ax5 "Duo open at the largest accessibility size: the last tier's last level over par, its more puzzles in the packs line, the card held at the play screen's type cap and whole in the trailing half under the header and title." \
  "${duo[@]}" SCREEN=result TIER=charybdis LEVEL=$(grep -c '"level\.C[0-9]*\.title"' Sources/Levels.swift) STACK=0:+3,1:-4 PAR=2 KEYS= OWNED=first-stir CLOCK=0 TYPESIZE=accessibility5
hold=10 shot duo-open-pack-complete "Duo open: Lens 90 solved, Lens complete and its pointer on the card in the trailing half." \
  "${duo[@]}" PACK=lens LEVEL=90 SCREEN=clean OWNED=first-stir,lens BESTS=lens:00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000- CLOCK=0
hold=10 shot duo-open-lost "Duo open: Escapement 02 out of ticks: the lost card in the trailing half on the level's paper, the stamp on the glass." \
  "${duo[@]}" PACK=escapement OWNED=escapement LEVEL=2 PLAYED=0:1,0:1,0:1 CLOCK=1
hold=9 shot duo-open-fresh "Duo open: a fresh install's first screen, plughole 01 opening, its note in the trailing half." \
  "${duo[@]}" FRESH=1 OPEN=1
hold=8 shot duo-open-lesson "Duo open: maelstrom 01, the tank never turned: the rim lesson's arc and ghost finger over twelve, inside the leading half, the glass the size of every other level's." \
  "${duo[@]}" TIER=maelstrom LEVEL=1 CLOCK=3
hold=12 shot duo-open-lens-long "Duo open: Lens 01's top lens held turned nine steps up: all nine fit its track, which stays inside the leading half." \
  "${duo[@]}" PACK=lens LEVEL=1 LIVE=0:+9 TOUCH=0,-0.42 OWNED=lens
hold=12 shot duo-open-lens-wrong "Duo open: a lens on the four-rod glass's top right rod (Lens 01's panel) held fourteen steps up, the wrong way: capped where its track meets the leading half's top, the count beside the tank and moves / par across the fold." \
  "${duo[@]}" PACK=lens LEVEL=1 BESTS=lens:0 LAYOUT=quad LENSES=0,2 STACK=1:+4,0:+2 LIVE=0:+14 TOUCH=0.25,-0.354 OWNED=lens
hold=6 shot duo-open-closed "Duo open with plughole 11, closed a second in: the tank and its chrome glided back into today's column." \
  "${duo[@]}" THEN=1 THENFRAME=466x678 THENINSETS=0,0,34,84 "${played[@]}" BESTS=plughole:$nine OWNED= CLOCK=1
