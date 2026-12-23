# Copyright © 2026 Jack Lusher. All rights reserved.
# The rings (docs/rings.md), the menu. Sourced in order by scripts/shots.sh.
ringsBests=plughole:000000010000000000100010000,whirlpool:00001000100100,escapement:0,prism:00
shot rings-launch "The rings at rest on whirlpool, 14 of 27 solved (05, 09 and 12 over par), Lens owned, so the supporter mark after UNSTIR: the sun in the ring with the tier, its count and level 15 dark on it, the daily's star over the ring four days running, three covers under it." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens
shot rings-locked "The rings on vortex, shut: its sun down, a dusk disc rimmed in the tier's blue, with what opens it; every bead dark." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens RINGSPOSE=ring:3
shot rings-bead "The rings on whirlpool, bead 09 tapped: a halo round it, and the middle names it, its best and par, and says tap again to play." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens RINGSPOSE=pick:9
shot rings-swipe "The rings stopped halfway from whirlpool to vortex (UNSTIR_RINGSPOSE=place:2.5): whirlpool's ring grown and fading, vortex's coming up small, the suns crossing, the floor's lines mid-run." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens RINGSPOSE=place:2.5
shot rings-plughole "The rings on plughole, every level solved and three over par: its own sun, and the middle on the first level short of par." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens RINGSPOSE=ring:1
shot rings-today "The archive's ring above plughole, Lens owned so it is open: a bead for each past daily, the three before today at par and two over, today's date on the sun with the past dailies' count." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens ARCHIVED=9:1,13:2 RINGSPOSE=ring:0
shot rings-today-shut "The archive's ring with no pack owned: its sun down, what opens it." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 RINGSPOSE=ring:0
shot rings-endless "Endless's ring below maelstrom, a run saved on tank 6 at brim 3, best 9: a neon circle, continue and new run on its sun." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests,endless:9 DAILIES=4 OWNED=lens MODE=endless SCREEN=menu RESUME= RESUMETANK=5 BRIM=3 RINGSPOSE=ring:6
shot rings-ax3 "The rings at rest on whirlpool at accessibility3, the mock's accessibility size: the sun whole over a lower horizon, its words at the system's sizes and stacked, the daily's words flat under its star, a line under each cover." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens TYPESIZE=accessibility3
shot rings-ax5 "The same at accessibility5, the largest: drawn exactly as accessibility3, as the rings' text stops growing there." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens TYPESIZE=accessibility5
nine=plughole:000000000
shot rings-pass "The foot with nothing bought: the every-pack pass's cover first of four, then Lens, Escapement and Prism." \
  MENU=rings BESTS=$nine STORE=lens:unowned
shot rings-pass-owned "The pass owned: its cover gone, the three packs owned." MENU=rings BESTS=$nine STORE=everypack:owned
shot rings-pass-se "The four covers on the smallest screen iOS 17 runs on, 375 by 667, none cut off." \
  MENU=rings BESTS=$nine STORE=lens:unowned FRAME=375x667 INSETS=20,0,0,0
shot rings-pass-mini "The four covers on a 375 by 812 screen." MENU=rings BESTS=$nine STORE=lens:unowned FRAME=375x812 INSETS=50,0,34,0
shot rings-pass-ax3 "The four covers at accessibility3: their names in two rows, over the packs' line in its short form." \
  MENU=rings BESTS=$nine STORE=lens:unowned TYPESIZE=accessibility3
shot rings-pass-ax3-mini "The same on a 375 by 812 screen." \
  MENU=rings BESTS=$nine STORE=lens:unowned TYPESIZE=accessibility3 FRAME=375x812 INSETS=50,0,34,0
shot rings-pass-ax3-pro "The same on a 402 by 874 screen." \
  MENU=rings BESTS=$nine STORE=lens:unowned TYPESIZE=accessibility3 FRAME=402x874 INSETS=62,0,34,0
shot rings-pass-ax3-played "Accessibility3 with levels of each pack played: the news wraps under each name." \
  MENU=rings BESTS=$nine,lens:00,escapement:00,prism:00 STORE=lens:unowned TYPESIZE=accessibility3
shot rings-ax3-bead "Accessibility3, bead 09 tapped: the word stays put, the picked level's best, number, name and tap again to play stacked under it." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens TYPESIZE=accessibility3 RINGSPOSE=pick:9
shot rings-ax3-shut "Accessibility3 on vortex, shut: its word and what opens it at the system's sizes." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests DAILIES=4 OWNED=lens TYPESIZE=accessibility3 RINGSPOSE=ring:3
shot rings-ax3-endless "Accessibility3 on endless's ring, a run saved: continue and new run stacked under its count." \
  MENU=rings TIER=whirlpool BESTS=$ringsBests,endless:9 DAILIES=4 OWNED=lens MODE=endless SCREEN=menu RESUME= RESUMETANK=5 BRIM=3 TYPESIZE=accessibility3 RINGSPOSE=ring:6
shot rings-fresh "The rings before plughole 01 is solved: the ring alone, with no daily and no packs yet, as the old menu shows neither." \
  MENU=rings MUSIC=0 SOUNDS=0
