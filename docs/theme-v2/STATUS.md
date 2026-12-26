# LAVKOO Signature Glass & Theme Studio 2.0: the customer app

Branch `feature/lavkoo-theme-studio-v2`, from `main` at `d55d8b9`. Not merged, not released, version number and package name unchanged.
The server half and the contract live in `fullstackfull/lavkoo` on the branch of the same name.

## One theme, no switching

By the owner's decision Signature Glass is the only look of the app. There is no classic branch, no other preset and no choice of engine.

- A theme's answer without `tokens.experience`, an unknown engine or preset, an older server, and a first start without a network are all drawn in the look the
  app carries in itself. Values the server sends are laid over it, each held within its bounds.
- A shopper still chooses light, dark or the phone's own setting, and how much moves. Nothing else about the look is theirs to choose.
- `test/fixtures/experience_contract.json` is the server's `docs/theme-v2/experience-contract.json`, byte for byte, as it stood on the server's branch on
  25 December, at `0795af1a7`. A test compares every group,
  field, range, option, easing and motion level with the app's own.
- Apps already installed are not affected: the server goes on sending the older fields.

Removed: every classic branch of a widget, the lists of engines and presets and what the other presets were worth, `light_theme.dart` and `dark_theme.dart`, the classic
launch, bar and page transitions, the home pages of the website themes Aster and Fashion with their fifteen widgets, the package `animated_theme_switcher`,
the IBM Plex fonts (1.6 MB) and an unused animation.

## How it works

`Experience` reads the tokens and clamps every number. `LavkooLook` carries it as a `ThemeExtension`. A payload that cannot be read leaves the last look in place.

| Part | State |
|---|---|
| Theme | Light and dark `ThemeData` from the palettes. Tajawal for Arabic, Montserrat (OFL, licence shipped) for Latin |
| Glass | `LavkooGlass`: live blur for the first `max_live_layers` on screen, the same pane without blur after that. Solid when glass is off, for high contrast, and after slow frames. Never on a product card |
| Motion | `LavkooMotion`: the phone's reduced motion, then the shopper's choice in Settings, then the theme. Loops stop off screen and in the background |
| Pages | `lib/common/page`: one page with a large name that gathers into the header, one panel, one row, one sheet, one question before a deed, steps, balances, chips, skeletons, one notice for "nothing here". 49 files of the features are built from it |
| Hero | `layout.hero_height_mobile` (30 to 80 % of the screen), `image_fit` and `focal_point` of a section or of one picture |
| Accessibility | Contrast of the palette is tested in light and dark. Targets of 48 dp in the bar, header and buttons |

## The screens

The first rounds dressed the screens the app had. This one laid them out anew: what a page says first, what stands beside what, how many touches a deed takes.
What a button does, what is asked, checked and sent is as it was.

| Part | Laid out anew |
|---|---|
| Home | The home the published theme draws, and the built-in one of a market without a theme, with every section it has on `main` |
| Finding | Categories, brands, search, lists, sorting and filters on one sheet, deals, offers, clearance, full lists |
| Product | Name, price and kinds first; the sheet of a purchase; pictures, reviews, questions; comparing; waiting for a product to come back |
| Buying | Cart (a panel per shop), checkout (a line per decision, the total beside the button), coupons, ways to pay, a transfer paid by hand, the rest of an order |
| Orders | The list, the order with its progress and what is due, tracking, tracking as a guest, reviewing, giving back and its history |
| Account | The account, profile, addresses and the map, wallet, points, inviting, settings, notifications |
| Talking | Conversations with a shop or whoever delivers, support requests, contact, questions and answers |
| Doors | First pages, sign in, sign up, codes, forgotten password, selling here, maintenance, update |
| Shops | All shops, one shop, its products and coupons, the wishlist |

Not laid out anew, and reached: the viewer of a picture or a video in a conversation, and the frame around the web page of the blog. They wear the colours and letters of the look.
The pages of the health part (`lib/features/health`) are as they were: no customer can reach them, and `no_screen_opens_the_health_records_test.dart` keeps them shut.

## What was kept

`FEATURE_PRESERVATION.md` says how it is held. In short: every page, call, dialog, setting, text, field, use of the phone and address of the server that `main` offers a customer
was written down before the redesign (2,174 entries), and a test of the whole suite fails when one is missing. 134 stand in another part of the app now, each written down.
48 are nowhere any more, each with its reason: most are a second caption for the same thing, or belong to the home pages of the other website templates.

No change to how an order, a payment, a refund, a wallet, points, stock, tax, shipping, a sign-in or a permission works, and none to what is asked of the server.

## What a merchant sets in the builder

The app says it is of engine 3 and draws all 63 types of section the contract has for it. The server keeps the newer ones from older apps. 14 came with engine 2: formatted text, a
heading, buttons, a line, a film, columns, tabs, a clock, links to the networks, the story of a brand, a gallery, shop the look, a routine and one product. Six came with engine 3:

- **A campaign that fills the screen**, on glass, on the picture itself or on a ground beside it, with a clock and two ways in. Over, it goes, or stays without its clock. What it
  ends on is the server's `source.ends_at` where that is sent, as for the clock that was there before.
- **A strip over the page**, above the tabs, on the home page and on pages made in the builder and nowhere else: a bar to buy from is never covered. It comes after its seconds;
  whoever closes it does not see it again for its days, which the phone remembers. The button for messages stands above it.
- **Messages that run**. They stop under a finger, out of sight, and for whoever asked for less movement, who swipes them. A screen reader hears them once.
- **A story with its products**: beside them, under them, or with them laid over the picture.
- **Every brand under its letter**, with the letters to jump by and a field to find one. The Arabic article and the forms of alef are put in order as the server does it.
- **Products side by side** with price, brand, category, rating and availability. A fact the shop's answer holds of none of them has no row.

The hero has two more styles (`glass`, `fullscreen`), the categories two (`rail`, `mosaic`), a strip of a banner a side for its words, and every section with a picture can turn it
round for one direction of reading. The points on such a picture go with it.


The last round brought what a customer has looked at, a sign-up for letters, articles, what others search for, shops, and the row that stands for a screen itself:

- **Sections around the app's own screens.** 19 screens (`shop-products` to `shop-content`) carry what a merchant arranged above and below them, by one widget, `AroundTheScreen`.
  The screen is there at once and does not wait for them, and stays alone where the shop cannot be reached. A list that goes on goes on; under an empty one they follow at once.
  Beside checkout stands nothing that leads away from it, and beside what is the customer's alone no markup of a merchant's own.
- **As the website draws it.** Every page of the theme Beauty House was laid beside its picture of the website at 390 wide in Arabic, and what differed without a reason was repaired:
  the heading and its link, the tiles, the coupons, the deals, the help panel, the running strip, the routine, the banners of a department. `as_the_website_draws_it_test.dart` holds it.
- **A rating is told or left out.** Where the shop's answer has no average there are no stars, and never 0.0.
- Beside every place where a customer adds a picture or a file stands what fits it, from `/api/v1/media-specifications`.

- **What every section carries** is applied in one place, `ThemeSectionShell` and `SectionStage`: the air above and under it, width, side, its own colours, a frame with its corners,
  line and shadow, glass, the shape of its pictures, how its heading stands and how it comes in. `inherit` is the look of before, and a test draws every type both ways to hold it.
- **Movement** goes through `LavkooMotion`, and what goes on by itself does so only while it is on the screen. For somebody who asked for less of it nothing is moved, and nothing is ever hidden while it waits to come in. A film plays without sound,
  in sight only, and not at all where movement is reduced.
- **Formatted text** is drawn by the app's own widgets. Scripts, frames, forms and films inside it are dropped, and a link opens through `ThemeActionResolver` or not at all.
- **Nothing is left out in silence.** `every_setting_is_drawn_test.dart` moves every setting of every type and of every thing in a section, one after another, and fails unless the
  drawing changes. What has no meaning in an app is in `test/fixtures/website_only_settings.json` with its reason, and the test fails too when such a setting does work.
  A choice of which only one answer says nothing in the app stands there as `setting=answer`.
- `every_section_is_dressed_test.dart` holds the shared settings on every type, and the contrast of a section's own colours by day and by night.
- `the_newer_sections_test.dart` draws the 25 newer types in each arrangement at 360 wide, light and dark, Arabic and English, with letters of twice the size, and every type of the
  63 with nothing in it and with thirteen kinds of nonsense in every field. `the_beauty_sections_test.dart` holds what the six of engine 3 do beyond being drawn.

What looks different from the round before, in a theme nobody touched:

- the opening picture goes on by itself, and grows slowly, at the usual level of movement, as on the website. It stood still before
- categories set to circles or to cards are circles and cards, as on the website, whatever shape the look gives its tiles
- the numbers of a shop stand on the look's own dark surface instead of a purple of their own
- a look whose banners go from edge to edge draws them with square corners

## From the shops that were read

The server's `docs/theme-v2/REFERENCE_STUDY.md` lists the shops, what was taken from each as an idea, and where it stands. In the app:

- **Four sections more**: areas side by side (`container`), a sentence of a named person (`quote`), offers with their dates (`offer_calendar`) and the merchant's own signs on products (`product_signs`).
- **On a card**: pictures that are swiped, a shade that is picked, and "tell me when it is back". Each is asked for in the theme and is off until then.
- **On the page of a product**: all shades or a line with a list, and the price inside each option, which is the price the page computes already.
- **A section for some brands and departments only.** A screen names the brand, department or product it shows, and only where the server says that this decides something.
- **What moves by itself has a button to stop it**, where the merchant turns that on.

The merchant's own links in the menu, a campaign among the products of a list, the head of a list beside a picture and the pair at one total are drawn by the website alone, and the editor says so.

## The ready-made themes

The server brings six: Signature Glass, Pure Ivory, Forest, Soft Beauty, Celebration and Classic. Each is one look and its pages, for the one engine this app has; it is the shop that
chooses one, never the shopper. They were installed and published one after another in a private copy of the server, and the answers this build got for their pages are kept in
`test/fixtures/the_ready_made_themes.json`. `the_ready_made_themes_are_drawn_test.dart` draws every section of every one of these pages at 360 wide, light and dark, with letters
of their own size and twice that, and fails on anything that runs over. The homes are drawn in Arabic and in English, the other pages in Arabic.

What it found, now repaired:

| Seen | Now |
|---|---|
| Rows of products, categories, words of customers and icons were cut at large text | Their height grows with the letters |
| Forest: the announcement stood white on ivory | A bar of the look's own colour takes the letters the look puts on it |
| A single banner in a strip left a quarter of the page empty | It takes the width of the page |
| The price before a discount read as underlined: the shop's letters put the line at their feet | The line goes through the middle, on both lines where a range takes two |

## Older faults met on the way, and repaired

These are on `main` too:

- the most searched products were emptied again right after they had arrived, so their row never showed
- a countdown to midnight stood on the home with no deal behind it, and a deal without products loaded for ever
- a green dot and "Online" stood in a conversation, though nobody knew it
- the account page gave the version of the server as the version of the app
- the discount of a clearance was counted with the product's own kind of discount at the dear end of a range of prices
- a heart was filled before the server had answered, and a second touch asked a second time
- "15%−" in Arabic, "SAR67" without a space, an order's way of payment in English on an Arabic page
- word-for-word Arabic ("الشروع في الخروج", "في الأوراق المالية" for "in stock"): 401 texts rewritten and 62 new ones written, see `ARABIC_REVIEW.md`. **No human reader has approved them yet**
- a shop that never saved its maintenance settings kept the app on its first picture for ever
- the contact page threw where the settings carry no country code

Seen and left alone: `ApiChecker` reports a refused call through the open page, and throws into the log when the refusal comes before a page is open. Nothing is shown and nothing stops.

## Tests

On this code, on the development machine:

| Run | Result |
|---|---|
| Whole suite, storefronts off | 2115 passed, 147 skipped, 0 failed |
| Whole suite, `GCC_STOREFRONTS_ENABLED=true` | 2202 passed, 60 skipped, 0 failed |
| The address catalogue and the draft theme with their own switches on, as `ci.yml` runs them | passed |
| `flutter analyze` | 122 findings, 0 errors, none new. `main` has 254; the recorded number in `tool/analyze_baseline.txt` is lowered from 255 to 125, so none comes back unseen |
| The walk through the look, on a computer against the real server of the branch | passed before the newer sections came, and not taken again since. 29 stops: home, product, add to cart, tabs, light and dark, a look changing around a typed word, cart, checkout, order placed, order details top to bottom, reduced movement |

The skipped ones are those that need a served world, or the other setting of a switch; they skip on `main` in the same way.
Tests that described the classic look went with it, or were rewritten for the one look. No other test was removed, skipped or loosened.

## On a phone

`.github/workflows/the-look-on-a-phone.yml` builds the app itself, not a copy, and runs it against the server of the branch. It uses no secret, nobody's Firebase, and signs
nothing for a store. What is recorded so far:

| Job | Result |
|---|---|
| iOS, `flutter build ios --simulator --debug`, no signature | **built**, last at `d4914ca` ([51806698272](https://github.com/fullstackfull/lavkooapp/actions/runs/51806698272)). At `715848c` GitHub had no macOS machine to give, so nothing ran |
| Android, debug APK for arm64 and x86_64 | **built** in the same run. The arm64 one is in the artifact `the-look-on-a-phone`: test key, nobody's Firebase, for looking only |
| Android, the whole purchase, on an emulator | **passed** at `715848c`, on the redesigned pages |
| Android, the look, on an emulator | **passed** at `715848c`, with the newer sections in the app ([51822179498](https://github.com/fullstackfull/lavkooapp/actions/runs/51822179498)) |

The run on the last commit came after this file; its result is in the description of [pull request 38](https://github.com/fullstackfull/lavkooapp/pull/38).

The first emulators died at the first pages, in their own imitation of the graphics. Handed the software OpenGL of Mesa they live. If a phone dies all the same, the walk is taken
again on one that draws another way; a walk that stops on a living phone fails.

### The time of a frame

The home scrolled down and up, median of two rounds each. These are software pictures: they compare glass with no glass, and say nothing of how fast a real phone draws.

| Where | Building a frame, with glass | without | Drawing it, with glass | without |
|---|---:|---:|---:|---:|
| Emulator on a machine without a graphics card, `9930aea` | 2.0 to 2.1 ms | 1.8 to 1.9 ms | 109 to 120 ms | 100 to 107 ms |
| The same, with the newer sections, `715848c`, before the repair below | 3.2 to 5.4 ms | 2.7 to 3.3 ms | 83 to 85 ms | 81 to 82 ms |
| Test on a computer, before the newer sections | 1.1 to 1.6 ms | 1.0 to 1.1 ms | not measured | not measured |

The opening picture had begun to go on by itself, and went on under a page that had been scrolled past it. Now whatever goes on by itself stands still out of sight
(`WhileInSight`, held by `while_in_sight_test.dart`). A whole frame of a home scrolled in a test on one computer, median of each round after a first one to warm up:

| Home | Before the newer sections | With them | After the repair |
|---|---:|---:|---:|
| Signature Glass | 2.6 to 2.8 ms | 3.0 to 3.7 ms | 2.6 to 3.0 ms |
| Celebration, whose page is longer than it was | 1.7 to 1.9 ms | 2.1 to 2.4 ms | 2.1 to 2.8 ms |
| Forest | 1.6 to 1.9 ms | 1.5 to 1.6 ms | 1.6 to 1.8 ms |

The computer had other work to do at the time, so differences of a few tenths mean nothing. What the emulator measures after the repair is in the description of the pull request.

## What remains open

Only a real phone can close these, on Android and on iOS:

- frame rate and battery with live glass, the feel of the blur, heat after some minutes
- vibration, notches and rounded corners, the system's own large text and bold text
- TalkBack and VoiceOver through a whole purchase
- a real payment page and the way back from it, push notifications, links that open the app, social sign-in (none of them was touched, none was tried)

On iOS the app was built and never run: no walk was taken on a simulator or a phone. There is no signed build of either system; nothing was sent to a store.

And a person has to read `ARABIC_REVIEW.md` and approve or change its words: 475 rows, all awaiting a native reader.

## Known limits

- The columns and the height of a section on a phone are the ones chosen for the phone. Where none is chosen, a phone keeps the number the app always had, and a tablet takes the page's.
- Every page of the ready-made theme Beauty House was drawn by the app's own code from the answers of a test server and laid beside the website, at the width of a phone, in Arabic, by day. No
  phone has opened them yet.
- A set of products is shown with the price of each: the website's price of the whole set is not one the basket charges.
- A first start shows the built-in home, in the same look, until the shop's theme has arrived. After that the last theme is kept.
- The titles a shop writes in one language are shown in that language; the theme's texts in the pictures below are Arabic for that reason.
- "Riyadh" and other names of places come from the server as it holds them.

## Pictures and recordings

In `screenshots/`: a browser build of the app against a private copy of the server, with invented data.

- **As it is now**: `now-shopping-ar` (home, categories, a list, search, a product, the cart, the wishlist, a shop), `now-account-ar` (orders, an order, wallet, account,
  addresses, settings, support, signing in), `now-dark-en` (eight of these pages, dark, in English), `now-six-themes` (the home of each ready-made theme)
- `before-*`: the app as `main` has it
- `final-*`: the round before the redesign. `after-*` and the `.webm` recordings: the first round. The direction is the same, the pages have moved since. The "Internal server
  error" in one recording was a real failure of the development server
