# LAVKOO Signature Glass & Theme Studio 2.0: the customer app

Branch `feature/lavkoo-theme-studio-v2`, from `main` at `d55d8b9`. Not merged, not released, version number and package name unchanged.
The server half and the contract live in `fullstackfull/lavkoo` on the branch of the same name.

## One theme, no switching

By the owner's decision Signature Glass is the only look of the app. There is no classic branch, no other preset and no choice of engine.

- A theme's answer without `tokens.experience`, an unknown engine or preset, an older server, and a first start without a network are all drawn in the look the
  app carries in itself. Values the server sends are laid over it, each held within its bounds.
- A shopper still chooses light, dark or the phone's own setting, and how much moves. Nothing else about the look is theirs to choose.
- `test/fixtures/experience_contract.json` is the server's `docs/theme-v2/experience-contract.json`, byte for byte, at `bd2817f77`. A test compares every group,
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
| Hero | `layout.hero_height_mobile` (30 to 80 % of the screen), `image_fit` and `focal_point` of a section or of one picture |
| Accessibility | Contrast of the palette is tested in light and dark. Targets of 48 dp in the bar, header and buttons |

## The last round: what was seen, and fixed

| Seen | Now |
|---|---|
| The banner's product was cut by the edge of the picture | The picture follows its focal point |
| The chat button lay on prices, links and "add to cart" | It steps aside while the page moves, and comes back only where nothing that is read or pressed lies under it |
| "15%−" in Arabic, "SAR67" without a space | "−15%" and "SAR 67" |
| A category's name was cut in the middle of a word at 320 with large text | The grid takes a column fewer |
| Rows of the sign-in page ran over the edge at 320 and 390 with large text | They wrap |
| The label of the bar touched the edge of its pill at 320 | It has room |
| The Arabic logo stood 8 px outside the line of the search field | On the line |
| Two bins side by side on a line of the cart; uneven gaps in the checkout | One bin; even gaps |
| An order's way of payment, and the word "Address", stayed in English | In the customer's language |
| Word-for-word Arabic ("الشروع في الخروج", "هذا المحل قريب الآن") | 379 texts rewritten, see `ARABIC_REVIEW.md`. **No human reader has approved them yet** |

## Tests

On this commit's code, on the development machine:

| Run | Result |
|---|---|
| Whole suite, storefronts off | 1574 passed, 147 skipped, 0 failed |
| Whole suite, `GCC_STOREFRONTS_ENABLED=true` | 1661 passed, 60 skipped, 0 failed |
| `flutter analyze` | 237 findings, 0 errors, none new (254 on `main`) |
| leak-guard | clean |
| The walk through the look, on a computer against the real server of the branch | passed, 29 stops: home, product, add to cart, tabs, light and dark, a look changing around a typed word, cart, checkout, order placed, order details top to bottom, reduced movement |

Tests that described the classic look went with it, or were rewritten for the one look. No other test was removed, skipped or loosened.

## On a phone

`.github/workflows/the-look-on-a-phone.yml` builds the app itself, not a copy, and runs it against the server of the branch. It uses no secret, nobody's Firebase, and signs
nothing for a store.

| Job | Result |
|---|---|
| iOS, `flutter build ios --simulator --debug`, no signature | **built** in both finished runs ([51765921563](https://github.com/fullstackfull/lavkooapp/actions/runs/51765921563), [51769528252](https://github.com/fullstackfull/lavkooapp/actions/runs/51769528252)): Xcode 26.6, `com.ksacosmetics.app` 16.2.1 (49), iOS 15.6 and later |
| Android, debug APK for arm64 and x86_64 | **built** in both runs. The arm64 one is in the artifact `the-look-on-a-phone`: test key, nobody's Firebase, for looking only |
| Android, the look, on an emulator | **not passed yet**: the emulator itself died in both runs, about a minute in, at the first pages |
| Android, the whole purchase, on an emulator | **not passed yet**, for the same reason |

What the two dead emulators left behind: no error of the app and no shortage of memory. In the first the phone drew through an imitation of Vulkan. In the second Vulkan was
off, and its imitation of OpenGL refused one call over and over (`glFenceSync: invalid GLESv2 context version`) until the emulator went away. That points at the emulator's
graphics; it does not prove it. The workflow now hands the phone the complete software OpenGL of Mesa. If a phone dies, the walk is taken again on one that draws another
way; a walk that stops on a living phone still fails. The result of that change is in the description of the pull request, as it came after this file.

An emulator on such a machine draws with the processor. Even a green run says how the pages look and that they work, never how fast a real phone draws them.

## Still to be done before a launch

Only a real phone can close these, on Android and on iOS:

- frame rate and battery with live glass, the feel of the blur, heat after some minutes
- vibration, notches and rounded corners, the system's own large text and bold text
- TalkBack and VoiceOver through a whole purchase
- a real payment page and the way back from it, push notifications, links that open the app, social sign-in (none of them was touched, none was tried)
- a signed build of either system. Nothing here was signed for a store or sent to one

And a person has to: read `ARABIC_REVIEW.md` and approve or change its words.

## Known limits

- A first start shows the built-in home, in the same look, until the shop's theme has arrived. After that the last theme is kept.
- The titles a shop writes in one language are shown in that language; the theme's texts in the pictures below are Arabic for that reason.
- "Riyadh" and other names of places come from the server as it holds them.
- The frame times of the walk on a computer (median build 2.2 ms with glass, 1.7 ms without) are of a computer and leave out the drawing itself.

## Pictures and recordings

In `screenshots/`: a browser build of the app against a private copy of the server, with invented data.

- This round: `final-hero-before-focal-point` and `final-hero-with-focal-point`, `final-shelf-ar`, `final-cart-ar`, `final-checkout-ar`, and at 320 wide, dark, text at 1.3:
  `final-320-large-text-categories`, `final-320-large-text-end`. Recording: `final-home-scroll-and-chat-button.mp4`
- `before-*`: the app as `main` has it
- `after-*` and the `.webm` recordings: the first round, before the polish above. The direction is the same, details have moved since. The "Internal server error" in one
  recording was a real failure of the development server
