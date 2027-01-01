# Feature preservation of the customer app

A new look may move a function, never lose it. This page says what is held, how, and what changed place. The lists themselves are data, read by a test, so they cannot fall behind the app.

## What is held

`test/feature_preservation/baseline.json` was read from the source of `main` as it was before the redesign: every page, every call a button or a page makes, every dialog and sheet, every setting of the shop that decides what is shown, every text, every field and every use of the phone. Only what a customer can reach counts: a widget that nobody builds is not a function.

| Kind | What it is | In the baseline |
|---|---|---:|
| `opens` | Pages it leads to | 163 |
| `does` | Calls of its buttons and pages | 562 |
| `windows` | Dialogs and sheets | 71 |
| `asks` | Settings of the shop that decide what is shown | 127 |
| `says` | Texts | 982 |
| `writes` | Fields to type in | 64 |
| `uses` | What it asks of the phone | 27 |
| `calls` | Addresses of the server | 110 |
| `screens` | Pages with a class of their own | 68 |

## How it is held

`nothing_is_lost_test.dart` runs with the whole suite. It fails when something of the baseline is no longer in its own part of the app, unless

- `moved.json` says in which other part it is now (134 entries), and it is found there; or
- `on_purpose.json` says why it is nowhere (48 entries, each with its reason).

Both lists are exact: an entry whose function came back must be taken off. The test proves its own reading on small made-up apps: a button whose widget is not built any more counts as gone, and a function that changed its place counts as moved.

## What it does not hold

The reading is of the source, not of the behaviour: it knows that the button still calls `placeOrder`, not that the call comes at the right moment. That is held by the tests of the payment guard, of the amounts, by the walk through a whole purchase (`integration_test`), and by the tests of each page.

## What is nowhere any more, and why

| What | Why |
|---|---|
| `address does slideY` | How things come in is the theme's motion now, not an animation of this page's own. |
| `address says label_us` | A caption over the choice of home, office or other, which carries its own words now. |
| `address says usa` | An example country in the address field; the field says what to write there instead. |
| `auth says continue_with_facebook` | The button for Facebook stood behind a condition that is never true, so nobody ever saw it. |
| `banner says check_now` | The button of the banner of the fashion template's own home; one home, drawn by the published theme, takes its place. |
| `cart says choose_shipping` | The row is named choose_shipping_method and opens the same choice. |
| `checkout does fadeIn` | How things come in is the theme's motion now, not an animation of this page's own. |
| `checkout does slideY` | How things come in is the theme's motion now, not an animation of this page's own. |
| `checkout says add` | The coupon row leads to the same sheet by a chevron instead of the word. |
| `checkout says click_one_of_the_option_below` | A hint over the ways to pay, each of which is a row to press. |
| `checkout says invoice` | The button that opens the invoice after an order is named by what it does; the invoice opens as before. |
| `checkout says item` | Counts are written as one, two, few or many things now (items_one, items_two, items_few, items_many). |
| `checkout says keep_it_handy_for_tracking` | The number of the order stands by itself after an order is placed, with the way to follow it. |
| `clearance_sale does changeSelectedIndex` | The dot under a slideshow of clearance products; they stand in a row that is swiped. |
| `clearance_sale says save_more` | A decoration beside the title of the clearance row; the discount of each product is on its card. |
| `dashboard does toggleThemeSilent` | Light or dark is switched on the More page and in the settings by toggleTheme. |
| `dashboard says health_center` | The name of a tab the bottom bar never built: the health pages are taken out by the owner's word of 2026-12-31. |
| `deal does changeSelectedIndex` | The dot under a slideshow of featured deals; they stand in a row that is swiped. |
| `home says flash_sale_fore_any_item` | A second slogan of the home of another template; the deal says how long it lasts. |
| `home says most_demanded` | A second title over the most demanded product; the section keeps most_demanded_product. |
| `home says product_of_this_year` | A claim no data stands behind, printed over the most demanded product. |
| `home says top_fashion_house` | A title of the home of the fashion template for the best shops, which are top_stores. |
| `home says top_seller` | The title of the best shops, which are top_stores in this shop. |
| `more asks softwareVersion` | It showed the version of the server as the version of the app; the version of the app itself is shown now. |
| `more does toggleThemeSilent` | Light or dark is switched on the More page and in the settings by toggleTheme. |
| `order_details says click_one_of_the_option_below` | A hint over the ways to pay, each of which is a row to press. |
| `product says dont_miss_the_chance` | A slogan beside a countdown to midnight that no deal stood behind. |
| `product says hour` | Part of a countdown to midnight that no deal stood behind; real deals count down in FlashStrip. |
| `product says latest_offers` | The title of the newest products, which are latest_product: they are new, not on offer. |
| `product says lets_shopping_today` | A slogan beside a countdown to midnight that no deal stood behind. |
| `product says min` | Part of a countdown to midnight that no deal stood behind; real deals count down in FlashStrip. |
| `product says sec` | Part of a countdown to midnight that no deal stood behind; real deals count down in FlashStrip. |
| `product_details says available` | The product says in_stock with how many there are. |
| `product_details says day` | The deal of a product counts down in one line now, without a box and a word for each unit. |
| `product_details says hour` | The deal of a product counts down in one line now, without a box and a word for each unit. |
| `product_details says min` | The deal of a product counts down in one line now, without a box and a word for each unit. |
| `product_details says sec` | The deal of a product counts down in one line now, without a box and a word for each unit. |
| `refer_and_earn says or_share` | The words stood over the picture of sharing; the button at the foot of the page says it itself. |
| `screen AsterThemeHomeScreen` | The home of the Aster template of the server. One home, drawn by the published theme, takes its place, with every section only this one had. |
| `shared says add` | The word on the button of a product card, which is an icon with add_to_cart for a screen reader. |
| `shared says all_offers` | The title of a row nobody built any more. |
| `shop says OFF` | The coupon of a shop says how much it takes off by coupon_takes_off. |
| `shop says coupon_code` | A caption over the code, which stands in its own frame and is copied by a touch. |
| `splash asks primaryColorCode` | The colours come from the published theme of the market and its tokens. |
| `splash asks secondaryColorCode` | The colours come from the published theme of the market and its tokens. |
| `splash does setThemeColor` | The colours come from the published theme of the market and its tokens. |
| `support says sub` | A caption before the subject of a request, which is its title now. |
| `wallet says to_view_the_wishlist` | A sentence about the wishlist that was shown to a guest who opened the wallet. |
