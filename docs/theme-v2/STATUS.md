# LAVKOO Signature Glass & Theme Studio 2.0: the customer app

Branch `feature/lavkoo-theme-studio-v2`, from `main` at `d55d8b9`. Not merged, not released, version number unchanged.
The server half and the contract live in `fullstackfull/lavkoo` on the branch of the same name.

## How it works

The Theme API adds `tokens.experience` for a theme on the signature engine. `Experience` reads it, clamps every number and
answers the contract's default for a value it does not know. `LavkooLook` carries it as a `ThemeExtension`. Where there is no
such key (an older server, a Classic theme) `LavkooLook.maybeOf(context)` is null and each widget draws what it drew before.
A payload that cannot be read leaves the last look in place.

## What is implemented

| Part | State |
|---|---|
| Model, clamping, cache of the last look | Done. A test compares every group, field, range, option, easing and motion level with the contract's JSON |
| Theme | Light and dark `ThemeData` from the palettes. Tajawal for Arabic, Montserrat (OFL, licence shipped) for Latin. The shopper's own light or dark choice wins over the theme's |
| Glass | `LavkooGlass`: blur, tint, bright edge, shadow. Live blur for the first `max_live_layers` on screen, the same pane without blur after that. Solid when glass is off, for high contrast, and after slow frames. Never on a product card |
| Motion | `LavkooMotion`: the device's reduced motion, then the shopper's choice in Settings ("Movement in the app"), then the theme. Switches per feature. Loops stop off screen and in the background |
| Surfaces | See "Screens" |
| Accessibility | Contrast of every preset is tested. Targets of 48 dp in the bar, header and buttons. Labels for screen readers. Text at 1.3 looked at on the main screens |

Section settings `section_motion`, `section_glass` and `image_ratio` are honoured on home; `theme` and any unknown word follow the look.

The hero's caption lies along the bottom over the full width at every size, tablets included. It has no side to choose, so the
rule about physical sides changes nothing here. The picture is not mirrored.

## Screens

Seen running with the look: launch, sign in, sign up, forgotten password, sign in by code, home, drawer, categories, brands, search, product, cart, checkout (up to the confirm
button), wishlist, account, orders, wallet, loyalty, coupons, addresses, notifications, inbox, tickets, refer, settings, and the
language, currency and country sheets. Home was also seen on a tablet's width and with the docked bar, centred header, framed
cards, editorial hero, circles and outline buttons.

Order details: only the upper half was seen. The lower half failed to draw in the browser build (see "Not verified").

## Ideas taken from the private reference

The travelling product photo, the round light and dark reveal, a limit on live blur, the condensing header, a card's
flight to the basket, and one motion policy for the whole app. Written anew for this app; no code, name or picture was copied.

## Defects found by looking at the running app, and fixed

- Cards of a grid laid out whole in the page never appeared (`3e45547`).
- The launch was an empty green page while the settings were awaited (`0114bf4`).
- The product's gallery blinked empty when its details arrived (`3b4d411`).
- The cart's shipping row ran over the edge at a text size of 1.3 (`30de94a`).
- The sign-in pages drew the green logo on dark green in dark mode (`73ee5f3`).

An independent reading of the whole change found twelve more, and all are repaired. Those that mattered:

- An open page lost what was typed in it, or loaded its payment page again, as a look arrived or left while it was open.
- A storefront wore the look of the one the customer had left until its own had answered. Each now has its own on the phone.
- With outline buttons, some buttons wrote green on green. In dark mode a few ticks, plates and labels did the same.
- The movement a shopper or a phone turned off went on in the change of pages; a section's own glass setting did nothing.
- The price in the buying bar stood on thin glass. That bar is now at least 88% solid, as on the website.

`test/theme_v2/look_arrives_test.dart` holds the first four. Each case but two was seen failing on the code before the repair;
those two, the look per storefront and the published draft, need code that was not there.

Of the first list, two also change the Classic theme: that shipping row, only where it overflowed before, and the wishlist's heart, which
now fills or empties once the server has agreed, and ignores a second tap until then.

## Tests

On `26f21ee`, on the development machine:

| Run | Result |
|---|---|
| Whole suite, storefronts off | 1550 passed, 149 skipped, 0 failed |
| Whole suite, `GCC_STOREFRONTS_ENABLED=true` | 1638 passed, 61 skipped, 0 failed |
| `flutter analyze` | 254 findings, 0 errors (the baseline is 255) |
| The other steps of `ci.yml`, run by hand | all passed, formatting included. GitHub's own run has not been seen |
| leak-guard | clean |

`main` before this work, storefronts off: 1476 passed, 149 skipped, 0 failed. New tests are in `test/theme_v2/`.
No existing test was removed or loosened. `storefront_cache_inventory_test.dart` gained entries for the two new stored keys.

## Not verified, and known limits

- **No real device.** Everything seen was a browser build of a patched copy of the app (Firebase, the local database and
  the web image loader replaced; none of it is in this repository). Frame rate, battery, haptics, notches and Impeller's blur
  are unknown. Android and iOS were not built.
- The rest of an order's details, placing an order and its celebration, paying, and the page that takes the code were not seen. No order was placed.
- The very first start after an install shows the classic look for some seconds, until the theme has answered. Later starts open in the look.
- Flutter does not report the system's "reduce transparency". High contrast is what makes glass solid.
- Text at 1.3 was looked at on eight screens (home, categories, product, cart, checkout, wishlist, account, settings), not all of them.
- Health tools and chat keep some colours of their own.

## Pictures and recordings

In `screenshots/`: real screens of that browser build at 390 x 844, with the theme served by the shared development server and the
other data by a private copy of it. The data is synthetic. `after-country` needed a build with storefronts on and an invented
list of countries. The "Internal server error" in one recording is a real failure of the development server.

- Before: `before-home`, `before-product`, `before-cart`, `before-checkout`, `before-account`
- After: `after-launch`, `after-home`, `after-home-scrolled`, `after-home-arabic`, `after-home-arabic-dark`, `after-product`,
  `after-cart`, `after-checkout`, `after-account`, `after-orders`, `after-language`,
  `after-country`, `after-login-dark`
- Recordings: `product-image-transition`, `add-to-cart`, `light-dark-reveal`, `bottom-nav`

## Commits

`bbe500c` model and theme, `59155d4` screens, `3e45547` grids and split banner, `30de94a` shipping row, `0114bf4` launch,
`3b4d411` gallery, `73ee5f3` sign-in logo, this document with its pictures, then the repairs of the independent reading.
