# Phone UI gap list (2026-12-07)

Thomas plays on an Android phone held sideways and wants two versions of the UI: one made for PC and one made for
phones. Until now the phone got the PC screens: the same 800-pixel-tall layout, stretched sideways and squeezed
into a screen about 2.6 inches tall.

## Measured (tools/phone_audit.gd)

`tools/phone_audit.gd` opens every screen-shot scenario and measures it the way a phone shows it, in Android
units: tap sizes in dp (Apple's 44 pt and Android's 48 dp are the usual minimum) and letter sizes in sp (12 sp is
the smallest size phone guides call readable). Reference phone: 2400x1080, 411 dp tall (a 6.5-6.7 inch 20:9 phone;
small phones are about 360 dp, so everything is about 12% smaller there).

| Layout | Screens | Taps under 44 dp | Letters under 12 sp | Median text |
| --- | --- | --- | --- | --- |
| PC layout on the phone (2.1) | 89 | 71% (1383 of 1932) | 97% | 6.7 sp |

The smallest taps were 6-15 dp (cost filter number chips, check boxes, spin boxes), most buttons 20 dp (40 px of
800), the battle's corner buttons 25 dp. Text was mostly 6-7 sp: about half the size phone games use.

## Gaps

1. **Everything is half size.** The layout is 800 px tall, the phone is about 411 dp, so one layout pixel is half a
   dp. Fix: a phone layout on a smaller canvas (600 px, about a third bigger), letters 12% bigger on top, buttons
   at least 56 px (about 38 dp).
2. **Main menu**: nine entries with captions do not fit bigger letters. Phone home: Adventure/Continue, Champions and
   Quests stay big on the left; the rest is a row of finger-sized pills along the bottom (groups open in the row).
3. **Champion page**: at phone size the hero panel fills the screen and the tabs start below it.
4. **Shop and rewards**: the wares row shrinks to fit one page, so cards in the shop end up at 4 sp. Reward pages
   (heavy run) are 20 px too tall at phone size.
5. **Battle**: still the PC table (its fixed 800 px height). Hand cards are about 67 dp wide, corner buttons 25 dp,
   the attack/pass dial and mana rows small. Needs its own phone layout.
6. **Small controls**: check boxes, sliders, spin boxes, drop-down lists and filter chips are 14-26 dp.
7. **Screen edge space** Medium/Large makes the battle page 10-26 px taller than the screen (known since 0.50).
8. **Constellation**: the currency chips row runs off the right edge at phone size.
9. **Studio**: a dense PC tool; usable on a phone but cramped. Lowest priority.

## Plan

- PR 1: the phone layout switch (Settings > Display "Layout": Automatic picks Phone on Android, or force Phone/PC),
  the phone canvas, bigger letters and buttons, phone home, and every page fitting at phone size
  (`tools/scroll_check.gd -- 2400 1080 touch phone heavy` must print 0 problems). The PC layout is unchanged.
- PR 2: the phone battle layout (bigger hand cards, buttons, dial and mana; edge space fix).
- PR 3: shop and reward rows at phone size, small controls, champion page, then a sweep with phone_audit numbers
  before/after.
