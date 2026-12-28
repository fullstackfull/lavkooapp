# The register of every screen of the shopping app

One row for everything a person sees as one whole, and how far its new design is. `tool/design_register.dart` reads the
rows from the source of the app and writes this page and the files beside it. Do not write in them by hand.

* `page`: a class whose name ends in Screen or Page, or that a route or a push opens, wherever it lies, and a page that
  takes the place of the one before it without a route.
* `sheet` and `dialog`: what a call opens over a page. Where the call builds a tree without a class of its own, the row has
  the name of the method around the call.
* `frame`: what stands around or before the pages, such as the opening screen, the bar, the maintenance and the update page.
* `section`: a kind of section a merchant can place on a page of the theme.

The key of a row is the file and the class: `lib/…/file.dart#ClassName`. A row says what the screen holds, which old marks it
wears (`old look`), where its code goes one way on an iPhone and another on Android (`ios`), and `"opened": false` if nothing
in the app opens it. Three states are possible:

* `waits`: it is still composed as it was.
* `composed`: it was composed anew by docs/design-system.md; the row says in a sentence what was done. It wears none of the
  old marks, or says in `keeps` why one of them is right.
* `apart`: there is nothing to compose; the row says why.

## How to use it

```
dart run tool/design_register.dart build
dart run tool/design_register.dart list [family]
dart run tool/design_register.dart composed "<key>" "<what was composed>" [--keeps="<why an old mark is right>"]
dart run tool/design_register.dart apart "<key>" "<why there is nothing to compose>"
dart run tool/design_register.dart waits "<key>"
dart run tool/design_register.dart shared
dart run tool/design_register.dart count
```

`build` keeps what people wrote, but a screen with another name or in another file begins again at `waits`. Run it after a
screen was added, renamed, changed or taken away, and after two branches were brought together.
`test/every_screen_is_in_the_design_register_test.dart` fails when a screen has no row, when a row or this page says what is
no longer so, when something is opened that cannot be named, and when more screens wait than before. Its number
`waitingAtMost` is taken down with every screen that was composed.

## What it does not see

The register reads names in the source. It has no row for what the phone or another company draws: the launch picture of the
system, the questions of the system for a permission, the pages of a bank or of a sign-in service. A menu, a list that folds
out of a field, a tab whose class is not named a page and a short message at the edge of the screen belong to the page they
stand on. What a screen leaves to a controller, such as where a file is stored on an iPhone, is not in its row.

These places open something out of a variable or lay something over the page. `ThisApp.unnamed` says what it is, and the test
asks for a word on every new one:

* `lib/common/basewidget/show_custom_snakbar_widget.dart#showOverlaySnackBar`: a short message over the page; it draws the CustomToast of the design system.
* `lib/features/health/health_home_screen.dart#build`: the tools of the health page out of a list; each of them has its row by its name.
* `lib/features/health/health_home_screen.dart#_buildSliverGrid`: the tools of the health page out of a list; each of them has its row by its name.
* `lib/features/splash/screens/splash_screen.dart#_showLaunchOverlay`: the moving picture the app opens with, LavkooLaunch; it belongs to SplashScreen.

## The shared parts

A part that many screens share belongs to none of them and has no row. The register finds old marks in these, so a screen
that shows one may look old although its own row is clean. Whether a mark is right there, such as a button that can hold a
picture, has to be looked at. `shared` tells how often each mark stands there and how many screens show the part.

| Part | Old look |
|---|---|
| `lib/common/basewidget/custom_button_widget.dart#CustomButton` | picture files |
| `lib/common/basewidget/custom_image_widget.dart#CustomImageWidget` | picture files |
| `lib/common/basewidget/lavkoo_shade_picker.dart#LavkooShadePicker` | colours by hand |

## What nothing shows any more

Neither the app nor a screen of the register uses these widgets. They have no row, for there is nobody who could see them.

* `lib/features/dashboard/widgets/dashboard_menu_widget.dart#CustomMenuWidget`
* `lib/features/dynamic_theme/screens/dynamic_home_view.dart#ThemeEngineDiagnostics`
* `lib/features/order/widgets/reorder_items_bottomsheet.dart#ReorderItemsBottomsheet`

## The figures

| Kind | Waits | Composed | Apart | All |
|---|---|---|---|---|
| dialog | 4 | 0 | 9 | 13 |
| frame | 6 | 3 | 0 | 9 |
| page | 62 | 10 | 30 | 102 |
| section | 15 | 46 | 0 | 61 |
| sheet | 47 | 0 | 6 | 53 |
| **all** | 134 | 59 | 45 | 238 |

44 of them are opened by nothing in the app.

| Family | Waits | Composed | Apart | All |
|---|---|---|---|---|
| [address](address.json) | 5 | 0 | 0 | 5 |
| [auth](auth.json) | 9 | 0 | 1 | 10 |
| [banner](banner.json) | 0 | 1 | 0 | 1 |
| [blog](blog.json) | 2 | 0 | 0 | 2 |
| [brand](brand.json) | 0 | 1 | 0 | 1 |
| [cart](cart.json) | 1 | 0 | 0 | 1 |
| [category](category.json) | 0 | 1 | 0 | 1 |
| [chat](chat.json) | 4 | 0 | 0 | 4 |
| [checkout](checkout.json) | 7 | 0 | 0 | 7 |
| [clearance_sale](clearance_sale.json) | 0 | 2 | 0 | 2 |
| [compare](compare.json) | 3 | 0 | 0 | 3 |
| [contact_us](contact_us.json) | 1 | 0 | 0 | 1 |
| [coupon](coupon.json) | 1 | 0 | 0 | 1 |
| [dashboard](dashboard.json) | 3 | 1 | 0 | 4 |
| [deal](deal.json) | 0 | 2 | 0 | 2 |
| [deep_link](deep_link.json) | 2 | 0 | 0 | 2 |
| [dynamic_theme](dynamic_theme.json) | 20 | 47 | 0 | 67 |
| [health](health.json) | 0 | 0 | 40 | 40 |
| [home](home.json) | 1 | 1 | 0 | 2 |
| [location](location.json) | 0 | 0 | 2 | 2 |
| [loyaltyPoint](loyaltyPoint.json) | 4 | 0 | 0 | 4 |
| [maintenance](maintenance.json) | 0 | 1 | 0 | 1 |
| [marketing_consent](marketing_consent.json) | 1 | 0 | 0 | 1 |
| [more](more.json) | 5 | 0 | 0 | 5 |
| [notification](notification.json) | 2 | 0 | 0 | 2 |
| [offline_payment](offline_payment.json) | 1 | 0 | 0 | 1 |
| [onboarding](onboarding.json) | 1 | 0 | 0 | 1 |
| [order](order.json) | 1 | 0 | 0 | 1 |
| [order_details](order_details.json) | 8 | 0 | 0 | 8 |
| [product](product.json) | 2 | 0 | 0 | 2 |
| [product_details](product_details.json) | 8 | 0 | 0 | 8 |
| [profile](profile.json) | 2 | 0 | 0 | 2 |
| [refer_and_earn](refer_and_earn.json) | 1 | 0 | 0 | 1 |
| [refund](refund.json) | 2 | 0 | 0 | 2 |
| [restock](restock.json) | 4 | 0 | 0 | 4 |
| [review](review.json) | 1 | 0 | 1 | 2 |
| [search_product](search_product.json) | 1 | 0 | 0 | 1 |
| [setting](setting.json) | 4 | 0 | 0 | 4 |
| [shared](shared.json) | 8 | 0 | 0 | 8 |
| [shipping](shipping.json) | 1 | 0 | 0 | 1 |
| [shop](shop.json) | 4 | 1 | 0 | 5 |
| [splash](splash.json) | 1 | 0 | 0 | 1 |
| [storefront](storefront.json) | 3 | 0 | 0 | 3 |
| [support](support.json) | 4 | 0 | 0 | 4 |
| [tracking](tracking.json) | 1 | 0 | 0 | 1 |
| [update](update.json) | 0 | 1 | 0 | 1 |
| [wallet](wallet.json) | 3 | 0 | 1 | 4 |
| [wishlist](wishlist.json) | 2 | 0 | 0 | 2 |
