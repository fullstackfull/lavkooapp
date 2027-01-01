# The garden at night: the design kit of the LAVKOO shopping app

A perfume counter in the evening. The page is a dark green room (by day a pale one) with one lamp in the ceiling; what matters is lit, what waits is not. Everything a screen needs is in two folders:

- `lib/theme/experience/`: light, shapes, movement, touch. Nothing here knows about the shop.
- `lib/common/page/` and `lib/common/basewidget/`: the parts a page is built from.

`test/theme_v2/the_kit_is_described_test.dart` fails when a part of these folders is not named on this page.

Which screens are already composed from it, and which still wait, is written in the [register](design-register/README.md). Whoever composes a screen says so there with `dart run tool/design_register.dart composed`.

## 1. How a screen is made

Before any part is chosen, answer three questions: what is the one thing a person comes here for, what of LAVKOO's own world shows it (road, shelf, bottle, niche, ribbon, stamp, ticket, rings, receipt), and how does everything else step back so that it leads? A page that keeps its old order and only wears new parts is not done.

```dart
LavkooPage(
  title: getTranslated('my_coupons', context)!,
  onRefresh: controller.reload,
  slivers: [
    SliverToBoxAdapter(child: TheOneThing()),          // the lamp card, or a stage
    const SliverToBoxAdapter(child: LavkooHeading('…')),
    LavkooProductList(products: controller.products),  // null: still on their way
  ],
  bottom: LavkooActionBar(child: CustomButton(…)),     // what the page is for, under the thumb
);
```

Limits that keep the room quiet: one **solid lit card** to a screen (`PaneKind.lamp`), two lamps in all, one to three corners cut out for a button (`notch`), never a row of equal cards where one of them matters more, never the same entrance on every part.

## 2. The theme has the say

Every colour, letter, corner and time is asked of the look, never written into a widget:

```dart
final look = LavkooLook.of(context);
look.palette.text            // the fifteen colours of the theme
look.garden.sandText         // the light: what a theme has no name for
look.night                   // the same look after dark, for whatever lies on a stage
look.cardCorners             // 28 stage and sheet, 24/20 pane, 16 photograph
look.figure(34)              // thin and large, for a figure
```

A colour a merchant chose is carried into the garden's light and brought towards the ink until it can be read. What a merchant left alone looks as the garden has it (`GardenPalette`). `components` of the look decide the kind of product card, category, button, sign, loading state and header; a new part honours them too.

| Token of `look.garden` | Day | Night | For |
|---|---|---|---|
| `ground` | `#EFF3E9` to `#D9E6DB` | `#051911` to `#061C14` | the page, drawn by `LavkooGround` |
| `lightAbove`, `lightBelow` | sand, leaf | sand, leaf | the two fields of light on it |
| `pane`, `paneOver` | white glass | green glass | a pane; one that lies over others |
| `edgeLit`, `edge` | white | sand, leaf | upper edge under the lamp; further down |
| `line`, `strongLine`, `fill`, `strongFill` | | | separations and quiet grounds |
| `sand`, `sandBright`, `sandText` | `#A8702F` … | `#DFBD8D` … | marks; hearts; words in sand |
| `good`, `goodBright`, `goodFill` | `#0F7A5A` … | `#3CC796` … | arrived, saved, in the bag |
| `back`, `backFill` | `#B03F5C` … | `#EE9AAB` … | **went back, failed or was called off, and nothing else** |
| `warningFill` | | | the ground of a warning |
| `lamp`, `lampInk`, `lampGlow` | emerald | sand | the button that leads, the chosen place of the bar |
| `lampCard`, `lampCardInk` | sand | sand | the one lamp card of a screen |
| `before`, `rest` | | | the period before; everything that is not chosen |
| `heat`, `chart` | | | six steps from nothing to the most; kinds side by side |

Contrast: words 4.5 to 1, marks 3 to 1, held by `palette_contrast_test`.

**Letters.** Words are heavy and small (Tajawal 700 to 800), figures thin and large (Montserrat 250 to 300, `look.figure`). Nothing that is read is under 14, a label not under 13, an axis not under 12. Three sizes to a part at most. No capitals for a label, no "A · B · C".

**Room.** 16 or 18 at the side of a page, twice as much between groups as inside one. A pane has 18 inside.

## 3. Shapes

| Part | For | Example |
|---|---|---|
| `PaneOutline` | what any of the outlines below is | `outline.pathOf(rect, direction)` |
| `RoundOutline` | a pane, a pill | `RoundOutline.all(24)` |
| `NicheOutline` | the arch: whatever is counted or sold | `const NicheOutline()` |
| `NotchOutline` | a corner cut out for a round button | made by `LavkooPane(notch: …)` |
| `TicketOutline` | a coupon, a receipt with a tear | made by `LavkooTicket` |
| `ReceiptOutline` | paper torn off a roll: a foot of small bites | made by `LavkooReceipt` |
| `PocketOutline` | the front of a purse, with a dip for the thumb | made by the wallet |
| `RibbonOutline` | words that run past | `const RibbonOutline()` |
| `ScreenOutline` | a night that fills the whole screen and shows no edge | `LavkooStage(outline: const ScreenOutline(), …)` |
| `SheetOutline` | a sheet from the foot of the screen, with no edge at its own foot | made by `LavkooSheet` |
| `TagOutline` | a paper tag with its hole, for a price that was marked down | made by `LavkooPriceTag` |

`PaneDecoration.of(look, kind:, outline:)` is the same surface for a `Container` or an `AnimatedContainer`. `OutlineClipper` cuts a child to an outline.

## 4. Surfaces and light

| Part | For | Example |
|---|---|---|
| `LavkooGround` | the ground of a page; `LavkooPage` has it already | `LavkooGround(child: …)` |
| `LavkooGroundPatch` | the ground behind something pinned, with a soft edge | `LavkooGroundPatch(strength: 1)` |
| `LavkooSafeGround` | stands once around the whole app: pages end above the phone's own bar and the ground goes on beneath it | `LavkooSafeGround(child: …)` |
| `LavkooOpenPages` | watches the navigator of the app, so that the dimming behind a sheet or a question reaches the edge of the glass as well | `GoRouter(observers: [LavkooOpenPages()])` |
| `LavkooToTheEdge` | what stands on the foot of the screen in a colour of its own, a sheet or a dark page: the strip under the phone's own bar wears that colour too, as long as it is on top. `LavkooSheet` has it already | `LavkooToTheEdge(color: surface, child: …)` |
| `LavkooPane` | a surface. `kind:` `pane` glass, `solid` over others, `inset` pressed in, `stage` dark by day too, `lamp` the lit card | `LavkooPane(isUnderLamp: true, notch: LavkooRoundGlass(…), child: …)` |
| `LavkooStage` | a dark stage with a cone of light, for the one picture that leads | `LavkooStage(light: const StageLight(at: .7), child: …)` |
| `StageLight`, `LavkooStageLight` | where the lamp hangs and how wide it falls | `StageLight(at: .5, floor: .82)` |
| `LavkooDrawnStage` | a stage where nobody gave a photograph | `LavkooDrawnStage(seed: seedOf(id))` |
| `LightOnTheFloor` | the light that falls out of an open window or a niche onto the ground in front of it; none where it is dark inside | `LightOnTheFloor(strength: isOpen ? 1 : 0)` |
| `LavkooHanging`, `CordsPainter` | what hangs from above on two cords: it swings a little as the reader comes in, once, and hangs still | `LavkooHanging(child: CustomPaint(painter: CordsPainter(sand, drop: 24), child: …))` |
| `LavkooNight` | everything inside wears the night | `LavkooNight(child: …)` |
| `LavkooGlass`, `GlassPainter`, `GlassBudget` | glass that blurs, only at the places the theme names; a page has a few of them and no more | `LavkooGlass(look: look, place: GlassPlace.header, child: …)` |
| `PhoneStrength` | the one answer to what a phone keeps up with, in three steps: blur, what moves on its own, the size of pictures and how far ahead a page is made ask it and nothing else. A strong phone draws everything as designed | `PhoneStrength.instance.level` |
| `GroundPainter` | paints the ground | used by `LavkooGround` |
| `LavkooRoundGlass`, `LavkooRoundPlate` | a round button over a picture or in a notch; the disc alone, which gives its icon the ink that is read on it | `LavkooRoundGlass(icon: Icons.add, label: …, onTap: …)` |

## 5. Photographs

| Part | For | Example |
|---|---|---|
| `LavkooNiche` | a photograph in an arch, 84 × 104, `isChosen` lights it | `LavkooNiche(isChosen: true, child: photo)` |
| `LavkooMedal` | the round one | `LavkooMedal(size: 76, child: photo)` |
| `LavkooWindow` | a photograph cut to any outline, dimmed a little after dark | `LavkooWindow(outline: …, child: photo)` |
| `LavkooGoingOver` | a photograph at the head of a pane that goes over into it | `LavkooGoingOver(into: garden.paneOver, child: photo)` |
| `LavkooEmergingPicture` | a large picture that goes out **above** its words | `LavkooEmergingPicture(height: 420, picture: …, words: …)` |
| `LavkooPhotoTile` | a photograph with words on a veil at its foot | `LavkooPhotoTile(photo: …, words: …, onTap: …)` |
| `LavkooGallery` | the photographs of a product, pushed aside with the finger, with their thumbnails in niches | `LavkooGallery(…)`, used by the product page |
| `LavkooLead`, `LavkooLeadingPicture` | the picture that begins a page behind its header and moves slower than it | used by the home |
| `SharedPhoto` | a photograph that travels to the next page | see chapter 8 |
| `LavkooPictureOrLetter`, `LavkooLetter` | the picture of a category, or its first letter | `LavkooPictureOrLetter(name: …, picture: url)` |

Words never lie on a photograph without the night under them. Photographs decode at the size they are drawn.

## 6. Parts of a page

**The page.** `LavkooPage` (large name that gathers into the header, refresh, bottom bar, safe areas), `LavkooHeading` for a group, `LavkooActionBar` for the button under the thumb, with a `summary` above it (it floats where the app's own bar floats, and the page goes out before it), `LavkooPayLine` inside it where something is paid: the total beside its button, and above it where the amount is long, `LavkooPinned` for a row that stays (`LavkooPinned.telling` where it says more once the page runs beneath it, such as the name that has scrolled away), `LavkooRoundButton` in the header, `LavkooRefresh` where a page is not a `LavkooPage`. `LavkooPage(field: …)` keeps one field in the header, where the page is about what is written in it; `LavkooPage.headerOf(context)` is how high the header is, for a picture that begins behind it. A page writes its name once: `beginsWithItsName` where the page itself begins with it, `isNamedByItsHead` where the heading its merchant stood over it is its name. `LavkooNightPage` stands around a page on which it is evening by day as well.

**Rows and panels**

| Part | For | Example |
|---|---|---|
| `LavkooPanel` | a pane with a name | `LavkooPanel(title: …, child: …)` |
| `LavkooRows`, `LavkooRow` | an open list of ways on | `LavkooRows(children: [LavkooRow(icon: …, title: …, onTap: …)])` |
| `LavkooMark` | the round mark at the beginning of a row | `LavkooMark(icon: Icons.lock_outline)` |
| `LavkooFact` | a name and its value | `LavkooFact(total, written, isStrong: true)` |
| `LavkooFold` | questions and answers, details | `LavkooFold(title: …, child: …)` |
| `LavkooTally` | how many of something | `LavkooTally(3)` |
| `LavkooAbout` | what a form is about: photograph, name, facts | `LavkooAbout(picture: url, name: …, facts: […])` |
| `LavkooRated` | what others gave a product or a shop, in one line: the star, the average, and how many they were | `LavkooRated(average: 4.2, reviews: 127)` |
| `LavkooNeed` | what an order cannot go on without: its rim is the lamp's while it is still to be chosen, and quiet once it is; asked to go on without it, `isMissing` says so in it | `LavkooNeed(icon: …, title: …, isGiven: false, onTap: …)` |
| `LavkooCallOrWrite` | the ways to a person of the shop, two cards of one height | `LavkooCallOrWrite(telephone: …, email: …)` |
| `LavkooStars`, `LavkooPictures` | a rating given with lamps; pictures added in niches | `LavkooStars(taken: 4, onTake: …)` |

**What is chosen**

| Part | For | Example |
|---|---|---|
| `LavkooSegments` | two to four views of one page | `LavkooSegments(labels: […], index: 0, onSelect: …)` |
| `LavkooTabs` | several shelves or parts under one heading, however many | `LavkooTabs(labels: […], index: 0, onSelect: …)` |
| `LavkooChip` | a filter; `isGone` strikes through what cannot be had | `LavkooChip(label, isOn: true, onTap: …)` |
| `LavkooChoice` | one of several with an explanation: address, way to pay | `LavkooChoice(title: …, isChosen: …, onTap: …)` |
| `LavkooStepper` | a quantity; with `onWrite` a touch on the number lets it be typed | `LavkooStepper(look: look, quantity: 2, …)` |
| `LavkooSearchField` | a field that finds; `drawnOn(look)` for a field of another kind | `LavkooSearchField(controller: …, hint: …, onSearch: …)` |
| `SearchExamples` | what may be asked, one after the other, in the field's hint | `SearchExamples(usual: hint, builder: …)` |
| `LavkooTick` | whether something is chosen or agreed to; with `words` the whole line is one thing to touch and is read once | `LavkooTick(label: …, isChosen: true, onTap: …, words: Text(…))` |

**A form** stands in groups that say what they ask for: `LavkooFieldGroup('who you are', children: [CustomTextFieldWidget(…), …])`. A field carries its name inside it, lifts it as it is written in, and says beside itself what is wrong with it; `fieldPlate(look, …)` is that plate for a field of another kind. What is one of a closed list is a `LavkooChosenField`, which looks like a field and opens a sheet. Where the list is too long to be held on the phone, `askWith` opens a sheet that asks the shop for it a page at a time: `PlaceSheet` does it for the places of an address.

**Buttons.** `CustomButton` is the usual one, `LavkooButton` the same with everything open. A button that asks the server shows its own work: `ButtonStage.ready`, `working`, `done`, `failed`, and keeps its size. `LavkooPress` makes anything pressable: light comes in 160 ms, goes in 420. The words name what happens; no arrow stands on a button. `note` is a second line in the button, such as the price of what is chosen. A card that puts its product into the bag mixes in `OrdersFromACard` and shows `OrderRoundButton`: the photograph flies only once the shop has said yes, and a refusal shakes the card once and says why.

**Sheets and words that pass**

| Part | For | Example |
|---|---|---|
| `LavkooSheet` | everything that comes from below; `photo` is the thing it is about, in a niche beside its name | `LavkooSheet(title: …, action: …, child: …)` |
| `LavkooConfirm` | a question before something happens, with the `photo` of what it is about | `LavkooConfirm(title: …, confirm: …, onConfirm: …)` |
| `LavkooNotice` | a whole page that says one thing before the garden's gate: an update, the shop at rest | `LavkooNotice(object: LavkooScene.gift, title: …, note: …, foot: CustomButton(…))` |
| `KeptCopyNote` | of when the prices on screen are, while the shop cannot be asked: it stands on the bar of the shell and goes by itself | the shell has it |
| `ShopOutOfReach` | that page where the shop cannot be opened: no connection, or no answer | `ShopOutOfReach(hasConnection: false)` |
| `GardenGate` | the gate itself: it opens as far as what is asked for is done; `high` where it has more of the screen | `GardenGate(opening: .5, object: …)` |
| `CustomToast` | a word that goes by itself, through `showCustomSnackBarWidget` | |

**A page a customer signs in on** (`lib/features/auth/widgets/door.dart`) is the gate over a sheet that always reaches the foot of the screen. A short form leaves the gate more of it, a long one less, so that nothing under a form stands empty.

**A state** is told by a fill **and** a word: `LavkooStatus(label, tone: LavkooTone.good)`, and the texture alone as `LavkooFilled`. Dots are new, hatch confirmed, gloss being prepared, solid on the road, emerald with a check arrived, a rose outline went back. `LavkooSteps` with `LavkooStep` is a road from station to station, `LavkooWay` the piece between two.

**What a shop has**

| Part | For | Example |
|---|---|---|
| `ProductWidget` | a product, in the kind of card the theme chose | `ProductWidget(productModel: product, style: ProductCardStyle.standard)` |
| `LavkooProducts`, `LavkooRail` | a grid; a row to push aside | `LavkooRail(products: …)` |
| `LavkooShelf`, `LavkooBoard` | things standing side by side on one board, what is told of each under it: the favourites | `LavkooShelf(standing: […], told: […])` |
| `LavkooProductList` | a page's whole list: bones, products, pages, nothing | `LavkooProductList(products: null)` |
| `LavkooPager` | asks for the next page near the end of any sliver | `LavkooPager(controller: …, sliver: …, …)` |
| `LavkooSmallProduct`, `LavkooSmallProductBones`, `LavkooCounter` | a small one; a row of them on the edge of a stage | `LavkooCounter(products: …, …)` |
| `ProductPhoto`, `ProductWords`, `ProductPrice` | the photograph of a product in any outline, with its heart and its signs, one of them on a narrow photograph and the rest behind a touch on it; who makes it, what it is called, what others gave it; what it costs. For a page that shows its products in a shape of its own and not on the card | `ProductPhoto(product, photo: key, place: 'offers')`, `ProductPrice(product, photo: key)` with the button that puts it into the bag |
| `ProductShades` | the real colours of a product under its words: a touch shows it in that colour and puts it into the bag so. Nothing where the shop sends none | `ProductShades(product, picked: shade, onPick: …, onMore: …)` |
| `WayToProduct` | what is told of a product beside its photograph leads to its page too; a button within keeps its own touch | `WayToProduct(product, tag: WayToProduct.tagOf(product, place), child: …)` |
| `LavkooName` | the name of a product, never cut to its last word; `withoutMaker` where the maker stands above; `found` lights the letters that were looked for | `LavkooName(name, style: …)` |
| `LavkooWholeWords` | words in a narrow place, such as under an arch: they step down until the longest has room, so that none is broken in the middle | `LavkooWholeWords(Text(name, …))` |
| `LavkooEvenLines` | a sentence in the middle of a page: its lines are about equally long, so that no word is left alone on the last one. `LavkooEmpty` uses it by itself | `LavkooEvenLines(Text(words, textAlign: TextAlign.center, …))` |
| `LavkooPrice`, `LavkooFormerPrice`, `LavkooSaving`, `LavkooTag` | price, price before, what is saved, a sign. With a `button` the round one stands beside the amount where all of it has room, and one line lower where it has not | `LavkooPrice(written, former: before, saving: saving)` |
| `LaterForAProduct`, `LaterForTheBasket` | what a price may be paid in later (`lib/features/pay_plans`): the companies to look at, the plan of the open one in a sentence, its payments as beads as long as they are large, today's full and the later ones open, and the way to all of them in `PlansSheet`. Nothing where the shop shows none. Every figure is the shop's own text, for a plan is the company's and the app works nothing out; the logo is the file the shop has from the company, else the name | `LaterForAProduct(choice: choice)` directly under `ChoicePrice` |
| `LavkooPriceTag` | what is saved, on a paper tag that hangs from the thing on a cord | `LavkooPriceTag(saving)` |
| `LavkooArch`, `LavkooArches`, `LavkooArchRow` | a category; a page of them; a row of them | `LavkooArchRow(count: …, arch: …)` |
| `LavkooBrand`, `LavkooMarkPlate` | the mark of a maker on ivory | `LavkooBrand(name: …, mark: url, onTap: …)` |
| `LavkooAll` | the way to everything, at the end of a row | `LavkooAll(onTap: …)` |
| `LavkooPageLogo`, `LavkooFlower` | the shop's own mark; its flower | `const LavkooPageLogo()` |

**Narrowing a list** (`lib/common/narrowing/`). A `Narrowing` is everything a list is narrowed by and the order it stands in. `askForNarrowing(context, offer: …, now: …)` opens the one sheet that asks for it and gives back what was chosen. `NarrowingButton` opens it from the header, `NarrowedBy` keeps every choice in sight and takes one back at a touch, and `NarrowedProducts` asks the shop for the first part of a list and for all that follow with one and the same question. What can be asked depends on what the server answers to: `whatTheShopOffers`, `whatASellerOffers`.

**A page begins in light.** Where a merchant's first section over one of the app's own screens is a single picture with a heading at its side and nothing else (no way on, no look or room of its own), `LavkooPage` draws it as a `ScreenHead` (`lib/features/dynamic_theme/widgets/screen_head.dart`) and not as a card: the picture lies behind the header up to the edge of the glass and goes out above the name of the page. The screen keeps its own name; what the merchant calls it stands small over that, or is the name itself where the screen says `isNamedByItsHead`. The header writes the name only once the one in the picture has gone under it. Any other section stays the banner it was made as. No screen puts a picture there of its own accord.

**A page its merchant composed** opens with `PageCover`, its first picture up to the edge of the glass, or, where no picture stands first, with `NamedPlace`. From three named parts on `PageChapters` lays their names under the header and lights the one that is read (`lib/features/dynamic_theme/widgets/`).

**What a customer holds**

| Part | For | Example |
|---|---|---|
| `LavkooTicket` | a coupon: what it is worth, a tear, the rest. `.standing` is a receipt | `LavkooTicket(worth: …, child: …)` |
| `LavkooReceipt`, `LavkooSum`, `LavkooSumLine`, `LavkooDots` | what a total is made of, on paper off the roll; one of its lines alone; the dotted line between two parts of a paper | `LavkooReceipt(sums: [LavkooSum(name, amount)], total: …)` |
| `LavkooCode` | a code, copied by a tap that answers in place | `LavkooCode('SUMMER')` |
| `LavkooGoalBar`, `LavkooGoalRing` | towards free delivery, as a road; round the bag of the bar | `LavkooGoalBar(reached: .8, label: …)` |
| `LavkooEntry`, `LavkooLedgerFilter` | what came or went; `entriesByDay` lays them under the reader's own days, `dayInWords` names a day; which of them are shown | `entriesByDay(entries)` |

## 7. Money, figures and direction

- An amount is written by the shop's money writer (`PriceConverter`) and by nobody else. `LavkooMoney(written, size: 30)` draws exactly these words, the currency and the decimals smaller, on one line that gets smaller before it breaks. Try nine digits (SYP) and three decimals (KWD).
- `LavkooCount(value:, text:, write:)` moves to a new figure in 600 ms, can be caught on the way, and ends on exactly `text`. A screen reader hears `text` at once. `LavkooRoll` is for a small whole number, `LavkooCountMark` for the number on the bag.
- Amounts of different currencies are never added.
- Words of the other language are drawn in their own direction and still begin on the page's side: `textDirection: directionOf(words), textAlign: beginningOf(context)` (`words_direction.dart`). Inside a sentence they are written with `keptApart(words)`, or "50 ml" turns into "ml 50" in an Arabic one; `oneAfterAnother(context, names)` puts several beside each other, and `numbered(context, id)` writes the number of an order so that its sign stays before its figures.
- Where words and a figure share a line, the words get the room they need and the figure steps down a size.

## 8. Movement

Ask, do not decide: `LavkooMotion.of(context)` knows the phone's wish, the customer's and the theme's.

```dart
final motion = LavkooMotion.of(context);
if (motion.moves(MotionFeature.addToCart)) …
```

| What | How | Part |
|---|---|---|
| Light on a thing that is touched | in 160 ms, out 420 ms | `LavkooPress` |
| A lamp, a chosen place, a ring | a spring that is caught and goes on (`LavkooSpring.tight`, `.soft`) | `LavkooFollow` |
| What fills the whole screen, a story or a picture | it goes with the hand that pulls it down, and springs back or is gone | `LavkooPulledAway(onGone: …, child: …)` |
| What opens or closes within a page | the page makes room for it; without any time the room is there at once, where a bare `AnimatedSize` breaks the page it stands in | `LavkooGrows(duration: motion.duration, child: …)` |
| A pane whose figure changed | lights up once, 900 ms | `LavkooFlash(of: amount, …)` |
| A figure | 600 ms | `LavkooCount` |
| A bar, a liquid | 620 ms, once | `LavkooGoalBar` |
| The shop said no | one short shake, the reason in words | `LavkooShake(refusals: n, child: …)` |
| Something is there for the first time | once, and never again for the same thing | `LavkooReveal`, `Arrival` |
| Into the bag | the photograph flies, after the server said yes | `flyToBasket(photoKey, url)`, `BasketMark` |
| From a card to its page | the photograph travels, the page's light comes up after it | `SharedPhoto` |
| From page to page | the old one goes out, the new one lights up | `LavkooPageTransitionsBuilder` |
| A part that comes with a page | with the page's light | `LavkooComesUp` |
| An order is through | rings close, once | `LavkooFilmStrip(LavkooFilm.ringsLink)` |
| A bar that makes room | while the page goes on | `LavkooStepsAside` |
| Day to night | from the button that was touched | `ThemeToggle`, `ThemeReveal` |

A card and its page share a photograph like this; the tag has to be the same on both sides and only once on a page:

```dart
SharedPhoto(tag: 'offers-${product.id}', child: photo);
context.push(RouterHelper.getProductDetailsRoute(
    slug: product.slug, heroTag: 'offers-${product.id}', image: url));
```

Nothing of the app moves for ever. A row of a merchant's theme that runs by itself (its brands, its announcement, a banner that turns) stands in `WhileInSight`: out of sight it rests, and a finger holds it. Nothing follows a finger with a light, nothing that was read is hidden to be shown again. With less movement asked for, everything is there at once and still answers.

`tool/film.py` films a movement picture by picture from the app that is held open by `test/served_world/the_app_is_driven_on_a_computer.dart`, as a short film and as a strip of its pictures.

## 9. Touch

`LavkooTouch` and nothing else, never while a page is scrolled.

| Call | When |
|---|---|
| `selection()` | one of several was chosen: a tab, a shade, a quantity |
| `light()` | something arrived: in the bag, among the favourites |
| `success()` | the shop said yes to something that matters |
| `error()` | the shop, or a field, said no |

`LavkooPress` and the parts above call it themselves.

## 10. Waiting, nothing, no answer

- **Waiting** is drawn as the thing that is coming: `LavkooBones` with `LavkooBone` in the outline of what will stand there, or a ready one: `LavkooSkeleton`, `ProductShimmer`, `LavkooArchRow.bones()`, `LavkooSmallProductBones`. No spinner in a window. `LavkooRings` is for a short wait inside something, such as the next page of a list.
- **Gone**: `LavkooLeaving(members: lines, idOf: …, builder: …)` folds away the line that is no longer in a list, and what stood under it comes up.
- **Nothing** is a scene, one line that says what is missing, and a way on: `LavkooEmpty(scene: LavkooScene.bagEmpty, title: …, note: …, action: CustomButton(…))`. Where it helps, products or categories follow. `NoInternetOrDataScreenWidget` stands the scene in a niche under a lamp; while the shop does not answer the lamp is out.
- **No answer** is `LavkooNoAnswer`, which `LavkooPage` shows by itself while the shop does not answer. Where the shop answered and refused, `LavkooAskAgain(onAsk: …)` stands in the place of what did not come, and its button tells while it asks. The page says it, so the controller says nothing more: `ApiChecker.checkApi(answer, isQuiet: true)`. Around the bones of a page, and around the words that there is nothing, stands `LavkooIfReached(child: …)`: neither is true while the shop cannot be reached, and its candle has gone out there. `LavkooBones` stop shining by themselves. When the connection comes back, `Connection.isBack` has the open page and `LavkooAskAgain` ask once more by themselves; a page without `onRefresh` keeps its button, for opened anew it would lose what was written into it.
- **A part that could not be drawn** is `PartThatFailed`, which the app puts there itself in a store build: a quiet pane with a way to try again, and nothing where there is no room for it.
- **A list one can leave** while its answer is on the way (another heading, another talk) counts what it asked for with `NewestList`, and gives up what comes too late.

Scenes (`LavkooScene`) are our own pictures: bag, bag full, bell, bottle empty, low and full, candle out (no answer), card, chat, door (delivered), gift, heart, hourglass, lipstick chart (no figures yet), lock, megaphone, parcel, parcel open, pin, receipt, rings, rings apart, search none, shelf (no products), star, ticket, van. `LavkooStill` draws one, `LavkooHalo` is the light behind it. `LavkooFilmStrip` plays one of six short films once, or shows a level (`LavkooFilm.bottleLevel`).

## 11. Large words

`LavkooHeadline` gets smaller until its words fit two lines and never breaks one. `LavkooFittingWords` leaves out what has no room on a small picture, the least important first, and never the name.

## 12. For who changes the kit

- A new part goes into these two folders, is asked of the look, is drawn by day and by night, in Arabic and English, at 360 wide and with letters twice as large, and gets a line on this page.
- What is pressed is 44 at least, 48 where there is room, and says to a screen reader what it does.
- Every word a customer reads has a key in `assets/language/ar.json` and `en.json`.
- Only what the server said is shown. No invented scarcity, review, offer or clock.
- Tests that hold the kit: `garden_kit_test`, `garden_parts_test`, `garden_objects_test`, `page_kit_test`, `glass_budget_test`, `palette_contrast_test`, `motion_test` (all in `test/theme_v2/`).
