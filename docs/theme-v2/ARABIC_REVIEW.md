# Arabic words of the customer app: before and after

401 words and sentences of `assets/language/ar.json` were rewritten, 379 in the first round and 22 with the redesigned pages, all of them on screens a customer meets while shopping. They were written by the assistant that did this work. **No human reader has approved them yet.** Every row waits for one; the last column is where that reader writes "yes" or the better word.

No key was removed. 76 keys are new and stand in a table of their own at the end. The other languages kept their words, but for one misspelling in English ("Order Summery"). `test/theme_v2/arabic_words_test.dart` holds the words of the first table so that they do not drift.

## Read these first

The website's list for this round (`docs/theme-v2/ARABIC_REVIEW.md` in the server repository) uses the same words. One differs on purpose of clarity: the website says "المندوب" and the app "مندوب التوصيل"; the website's list already asks its reader which of the two to keep.

| Where | Word | Human reader |
|---|---|---|
| `home` | الرئيسية | awaiting |
| `categories` | الأقسام | awaiting |
| `wishList` | المفضلة | awaiting |
| `cart` | السلة | awaiting |
| `my_account` | حسابي | awaiting |
| `search_hint` | ابحث عن المنتجات | awaiting |
| `brands` | العلامات التجارية | awaiting |
| `add_to_cart` | أضف إلى السلة | awaiting |
| `buy_now` | اشترِ الآن | awaiting |
| `proceed_to_checkout` | إتمام الشراء | awaiting |
| `track_order` | تتبّع الطلب | awaiting |
| `cash_on_delivery` | الدفع عند الاستلام | awaiting |

## Choices a reader should know about

- One word for one thing: "المفضلة" for the wish list, "الأقسام" for categories, "كوبون" for a coupon, "رقم الطلب" for the order number, "رمز التحقق" for the one-time code.
- The app speaks to the customer directly and briefly ("أدخل رقم الطلب") and does not say "يرجى" on every line.
- "أبلغني عند توفره" replaces "طلب إعادة تخزين": it says what the customer gets.
- "الدفع بالتحويل" replaces "الدفع دون اتصال". If a market uses the offline payment for something other than a bank transfer, this word must change.
- "مبلغ الباقي" is the change the courier is asked to bring.
- "نقاط الولاء" and "المحفظة" keep the names the website uses.
- Digits stay Western (0-9) as they were, and a price reads "SAR 56" with a space between letters and number. A discount reads "−15%" and is drawn left to right, so that its sign stays before the number.
- Names of cities, categories, brands and products come from the server and are not part of this file.

## Every word that changed

| Key | English | Before | After | Human reader |
|---|---|---|---|---|
| `on_boarding_title_one` | Welcome to | مرحبا بكم في | مرحبًا بك في | awaiting |
| `on_boarding_description_one` | Here shopping is easy and fun with 50 thousands products, exclusive deals, offers and promotions. | التسوق هنا سهل وممتع مع 50 ألف منتج وعروض حصرية وعروض وعروض ترويجية. | تسوّق بسهولة من بين آلاف المنتجات، واستفد من العروض الحصرية والتخفيضات. | awaiting |
| `on_boarding_description_two` | Enjoy safer & faster payments. We offer world famous four payment gateway for smooth and safe payment for your purchase. | استمتع بمدفوعات أكثر أمانًا وأسرع. نحن نقدم أربع بوابات دفع مشهورة عالميًا للدفع السلس والآمن لمشترياتك. | ادفع بأمان وسرعة بوسائل دفع موثوقة تناسبك. | awaiting |
| `on_boarding_description_three` | Thousand of seller are waiting for your order, place an order, get fast delivery and enjoy your daily life. | الآلاف من البائعين ينتظرون طلبك، قدموا طلبًا، واحصلوا على توصيل سريع واستمتعوا بحياتكم اليومية. | اطلب الآن من متاجرنا، ويصلك طلبك سريعًا إلى بابك. | awaiting |
| `on_boarding_title_two` | Easy and Secure Checkout | إتمام الشراء بسهولة وأمان | شراء سهل وآمن | awaiting |
| `on_boarding_title_three` | Fastest Delivery | توصيل سريع للغاية | توصيل سريع | awaiting |
| `search_hint` | Search Product... | بحث عن منتج... | ابحث عن المنتجات… | awaiting |
| `search_products_hint` | Search authentic products… | ابحث في المنتجات الأصلية… | ابحث عن المنتجات… | awaiting |
| `search` | Search... | يبحث... | ابحث… | awaiting |
| `search_product` | Search Product | بحث عن المنتج | ابحث عن منتج | awaiting |
| `search_products` | Search Products | منتجات البحث | ابحث عن المنتجات | awaiting |
| `type_something_to_search_for_products` | Type something to search for products | اكتب شيئًا للبحث عن المنتجات | اكتب اسم المنتج الذي تبحث عنه | awaiting |
| `enter_somethings` | Please input product name and then search | الرجاء إدخال اسم المنتج ومن ثم البحث | اكتب اسم المنتج أولًا ثم ابحث | awaiting |
| `search_history` | Search | سجل البحث | عمليات البحث السابقة | awaiting |
| `all_product_search` | All | الجميع | الكل | awaiting |
| `search_location` | Search location | موقع البحث | ابحث عن موقع | awaiting |
| `popular_tag` | Popular Tags | العلامات الشعبية | الأكثر بحثًا | awaiting |
| `CATEGORY` | Categories | فئات | الأقسام | awaiting |
| `categories` | Categories | تصنيفات | الأقسام | awaiting |
| `category` | Category | تصنيفات | القسم | awaiting |
| `sub_categories` | Sub Categories | الفئات الفرعية | الأقسام الفرعية | awaiting |
| `shop_by_category` | Shop by category | تسوّق حسب الفئة | تسوّق حسب القسم | awaiting |
| `select_your_category` | Select your category | حدد الفئة الخاصة بك | اختر القسم | awaiting |
| `select_brand_or_category_first` | Select brand or category first | حدد العلامة التجارية أو الفئة أولاً | اختر العلامة التجارية أو القسم أولًا | awaiting |
| `wishList` | WishList | قائمة الرغبات | المفضلة | awaiting |
| `wishlist` | Wishlist | قائمة الرغبات | المفضلة | awaiting |
| `wish_listed` | Wish Listed | قائمة الرغبات | في المفضلة | awaiting |
| `no_wishlist_product` | You haven’t add any product ⏎ to wishlist | لم تقم بإضافة أي منتج ⏎ إلى قائمة الرغبات | لم تُضف أي منتج ⏎ إلى المفضلة بعد | awaiting |
| `remove_from_wish` | Remove from Wish List | إزالة من قائمة الرغبات | إزالة من المفضلة | awaiting |
| `remove_this_item` | Remove this item form your Wish list | قم بإزالة هذا العنصر من قائمة أمنياتك | هل تريد إزالة هذا المنتج من المفضلة؟ | awaiting |
| `successfully_added_to_wishlist` | Successfully added to wishlist | تمت الإضافة بنجاح إلى قائمة الرغبات | أُضيف إلى المفضلة | awaiting |
| `successfully_removed_from_wishlist` | Successfully removed from wishlist | تمت الإزالة بنجاح من قائمة الرغبات | أُزيل من المفضلة | awaiting |
| `WISH_LIST_SEARCH` | Wish List Search | البحث في المفضلة | ابحث في المفضلة | awaiting |
| `cart` | Cart | سلة التسوق | السلة | awaiting |
| `shopping_cart` | Shopping Cart | سلة التسوق | السلة | awaiting |
| `my_cart` | My Cart | سلة التسوق الخاصة بي | سلتي | awaiting |
| `added_to_cart` | Added to cart | تمت إضافته إلى سلة التسوق | أُضيف المنتج إلى السلة | awaiting |
| `no_product_in_cart` | There are no products in your cart | لا توجد منتجات في سلة التسوق الخاصة بك | سلتك فارغة | awaiting |
| `continue_shopping` | Continue Shopping | مواصلة التسوق | متابعة التسوق | awaiting |
| `stock_out_product_in_your_cart` | Stock out product in your cart | قم بتخزين المنتج في سلة التسوق الخاصة بك | في سلتك منتج نفد من المخزون | awaiting |
| `unavailable_shop_product_in_your_cart` | Unavailable shop product in your cart | منتج المتجر غير متوفر في سلة التسوق الخاصة بك | في سلتك منتج من متجر غير متاح حاليًا | awaiting |
| `proceed_to_checkout` | Proceed to Checkout | الشروع في الخروج | إتمام الشراء | awaiting |
| `proceed` | Confirm Order | متابعة | تأكيد الطلب | awaiting |
| `proceed_text` | Proceed | المتابعة | متابعة | awaiting |
| `please_select_items` | Please select items | الرجاء تحديد العناصر | اختر المنتجات أولًا | awaiting |
| `select_at_least_one_product` | Select at least one product. | حدد منتجًا واحدًا على الأقل. | اختر منتجًا واحدًا على الأقل. | awaiting |
| `buy_now` | Buy now | اشتري الآن | اشترِ الآن | awaiting |
| `grab_now` | Grab Now | احصل عليه الآن | اطلبه الآن | awaiting |
| `grab_this_deal` | Grab this deal | الاستيلاء على هذه الصفقة | اغتنم العرض | awaiting |
| `flash_deal` | Flash Deal | صفقة فلاش | عروض خاطفة | awaiting |
| `this_product_is_now_on_a_flash_deal` | This product is now on a flash deal. Grab it while it lasts! | هذا المنتج في عرض سريع الآن. احصل عليه قبل نفاد الكمية! | هذا المنتج ضمن العروض الخاطفة. اطلبه قبل نفاد الكمية! | awaiting |
| `deal_of_the_day` | Deal of the Day | صفقة اليوم | عرض اليوم | awaiting |
| `clearance_sale` | Clearance Sale | بيع التخليص | تصفية | awaiting |
| `clearance_sale_banner` | CLEARANCE SALE | بيع التخليص | تصفية | awaiting |
| `featured_products` | Featured Products | المنتجات المميزة | منتجات مميزة | awaiting |
| `top_brand` | Top Brand | العلامة التجارية الأعلى | أبرز العلامات التجارية | awaiting |
| `recommanded_products` | Recommanded Products | المنتجات الموصى بها | منتجات نرشحها لك | awaiting |
| `related_products` | Related Products | المنتجات ذات الصلة | منتجات مشابهة | awaiting |
| `just_for_you` | Just for You | فقط لأجلك | مختارات لك | awaiting |
| `find_what_you_need` | Find what you need | اعثر على ما تحتاجه | ابحث عمّا تحتاجه | awaiting |
| `dont_miss_the_chance` | Don’t Miss the Chance ! | لا تفوت الفرصة! | لا تفوّت الفرصة! | awaiting |
| `lets_shopping_today` | Let’s Shopping Today | هيا بنا نتسوق اليوم | ابدأ التسوق اليوم | awaiting |
| `save_more` | Save More | حفظ أكثر | وفّر أكثر | awaiting |
| `super_fast_delivery` | Super Fast Delivery | توصيل سريع للغاية | توصيل سريع | awaiting |
| `discounted_product` | Discounted Products | المنتجات المخفضة | منتجات مخفّضة | awaiting |
| `best_selling` | Best Sellings | الأكثر مبيعاً | الأكثر مبيعًا | awaiting |
| `new_arrival` | New Arrivals | وصل حديثاً | وصل حديثًا | awaiting |
| `currently_no_offers_available` | Currently No Offers Available | حاليا لا توجد عروض متاحة | لا توجد عروض حاليًا | awaiting |
| `explore_more_items` | Explore More Items | استكشف المزيد من العناصر | متابعة التسوق | awaiting |
| `off` | off | عن | خصم | awaiting |
| `OFF` | OFF | عن | خصم | awaiting |
| `discount` | Discount | تخفيض | الخصم | awaiting |
| `price` | Price | سعر | السعر | awaiting |
| `amount` | Amount | كمية | المبلغ | awaiting |
| `items` | Items | أغراض | منتجات | awaiting |
| `item` | Item | غرض | منتج | awaiting |
| `color` | Color | لون | اللون | awaiting |
| `description` | Description | وصف | الوصف | awaiting |
| `note` | Note | ملحوظة | ملاحظة | awaiting |
| `phone` | Phone | هاتف | الهاتف | awaiting |
| `email` | Email | بريد إلكتروني | البريد الإلكتروني | awaiting |
| `message` | Message | رسالة | الرسالة | awaiting |
| `subject` | Subject | موضوع | الموضوع | awaiting |
| `reason` | Reason | سبب | السبب | awaiting |
| `priority` | Priority | أولوية | الأولوية | awaiting |
| `country` | Country | دولة | الدولة | awaiting |
| `tax` | Tax | ضريبة | الضريبة | awaiting |
| `settings` | Settings | إعدادات | الإعدادات | awaiting |
| `version` | Version | إصدار | الإصدار | awaiting |
| `wallet` | Wallet | محفظة | المحفظة | awaiting |
| `loyalty_point` | Loyalty Point | نقطة الولاء | نقاط الولاء | awaiting |
| `profile` | Profile | حساب تعريفي | الملف الشخصي | awaiting |
| `code` | Code | شفرة | الرمز | awaiting |
| `card` | Card | بطاقة | البطاقة | awaiting |
| `mobile` | Mobile | متحرك | الجوال | awaiting |
| `office` | Office | المكتب | العمل | awaiting |
| `shipping` | Shipping | شحن | الشحن | awaiting |
| `vendor` | Vendor | بائع | البائع | awaiting |
| `blog` | Blog | مدونة | المدونة | awaiting |
| `cancel` | Cancel | يلغي | إلغاء | awaiting |
| `close` | Close | يغلق | إغلاق | awaiting |
| `send` | Send | يرسل | إرسال | awaiting |
| `copy` | Copy | ينسخ | نسخ | awaiting |
| `copied` | Copied! | منسوخ! | تم النسخ | awaiting |
| `ok` | Ok | نعم | حسنًا | awaiting |
| `done` | Done | منتهي | تم | awaiting |
| `exit` | Exit | مخرج | خروج | awaiting |
| `see_more` | See More | رؤية المزيد | عرض المزيد | awaiting |
| `see_less` | See Less | انظر أقل | عرض أقل | awaiting |
| `reset` | Reset | إعادة ضبط | إعادة تعيين | awaiting |
| `filter` | Filter | فلتر | تصفية | awaiting |
| `sort` | Sort | ترتيب | الترتيب | awaiting |
| `refer_and_earn` | Refer & Earn | الرجوع وكسب | ادعُ صديقًا واكسب | awaiting |
| `alphabetically_az` | Alphabetically A-Z | أبجديًا من الألف إلى الياء | أبجديًا: من الألف إلى الياء | awaiting |
| `alphabetically_za` | Alphabetically Z-A | أبجديًا Z-A | أبجديًا: من الياء إلى الألف | awaiting |
| `low_to_high_price` | Low to high price | سعر منخفض إلى مرتفع | السعر: من الأقل إلى الأعلى | awaiting |
| `high_to_low_price` | High to low price | السعر مرتفع إلى منخفض | السعر: من الأعلى إلى الأقل | awaiting |
| `min_price_should_not_grater` | Min price should not grater then max price | يجب ألا يكون الحد الأدنى للسعر أكبر من الحد الأقصى للسعر | يجب ألّا يزيد أقل سعر على أعلى سعر | awaiting |
| `min_price` | Min price | الأدنى | أقل سعر | awaiting |
| `max_price` | Max price | الأعلى | أعلى سعر | awaiting |
| `temporary_closed` | Temporary Close | إغلاق مؤقت | مغلق مؤقتًا | awaiting |
| `close_for_now` | Close Now | إغلاق الآن | مغلق الآن | awaiting |
| `temporarily_closed` | Temporarily closed | مغلق مؤقتاً | مغلق مؤقتًا | awaiting |
| `this_shop_is_close_now` | This shop is close now | هذا المحل قريب الآن | هذا المتجر مغلق الآن | awaiting |
| `all_seller` | All Store | كل المتجر | كل المتاجر | awaiting |
| `top_rated_vendors` | Top rated | الأعلى تقييماً | الأعلى تقييمًا | awaiting |
| `on_all_shop` | On All Shop | على جميع المحلات | في جميع المتاجر | awaiting |
| `coupon_voucher` | Coupon & Voucher | كوبون خصم | كوبونات الخصم | awaiting |
| `coupons` | Coupons | كوبونات | الكوبونات | awaiting |
| `no_coupon_available` | No coupon available | لا توجد قسيمة متاحة | لا توجد كوبونات حاليًا | awaiting |
| `coupon_code` | Coupon Code | رمز القسيمة | رمز الكوبون | awaiting |
| `add_coupon` | Add Coupon | أضف قسيمة | أضف كوبونًا | awaiting |
| `enter_coupon` | Enter Coupon | أدخل القسيمة | أدخل رمز الكوبون | awaiting |
| `coupon_applied` | Coupon Applied | تم تطبيق القسيمة | تم تطبيق الكوبون | awaiting |
| `available_promo` | Available Promo | العرض الترويجي المتاح | العروض المتاحة | awaiting |
| `available_from` | Available from minimum purchase | متاح من الحد الأدنى للشراء | عند الشراء بقيمة لا تقل عن | awaiting |
| `minimum_order_amount_is` | Minimum order amount is | الحد الأدنى لمبلغ الطلب هو | الحد الأدنى للطلب | awaiting |
| `minimum_purchase_amount` | Minimum purchase amount | الحد الأدنى لمبلغ الشراء | الحد الأدنى للشراء | awaiting |
| `valid_till` | Valid till | صالحة حتى | صالح حتى | awaiting |
| `enter_refer_code` | Enter refer code | أدخل رمز الإحالة | أدخل رمز الدعوة | awaiting |
| `referral_code` | Referral Code (Optional) | رمز الإحالة (اختياري) | رمز الدعوة (اختياري) | awaiting |
| `referral_discount` | Referral discount | خصم الإحالة | خصم الدعوة | awaiting |
| `first_order` | First Order | الطلب الأول | أول طلب | awaiting |
| `total_payable` | Total | إجمالي الدفع | المبلغ المستحق | awaiting |
| `total_price` | Total Price | السعر الإجمالي | الإجمالي | awaiting |
| `total` | Total | المجموع | الإجمالي | awaiting |
| `inc_vat_tax` | (Tax: inc.) | (شاملة ضريبة القيمة المضافة/الضريبة) | (شامل الضريبة) | awaiting |
| `free_delivery` | Free Delivery | التوصيل مجاني | توصيل مجاني | awaiting |
| `you_got_free_delivery` | You've got free delivery! | لقد حصلت على التوصيل المجاني! | حصلت على توصيل مجاني! | awaiting |
| `add_more_for_free_delivery` | Add more for free delivery | أضف المزيد للتوصيل المجاني | أضف المزيد لتحصل على توصيل مجاني | awaiting |
| `shipping_info` | Delivery info | معلومات التسليم | معلومات التوصيل | awaiting |
| `please_set_your_delivery_info` | Please set your delivery info | يرجى ضبط معلومات التوصيل الخاصة بك | أضف معلومات التوصيل | awaiting |
| `choose_a_method_for_your_delivery` | Choose a method for your delivery | اختر طريقة التسليم الخاصة بك | اختر طريقة التوصيل | awaiting |
| `select_all_shipping_method` | Select all shipping method | حدد كل طريقة الشحن | اختر طريقة الشحن لكل المتاجر | awaiting |
| `no_shipping_method_available` | No shipping method available | لا توجد طريقة الشحن المتاحة | لا توجد طريقة شحن متاحة | awaiting |
| `select_a_shipping_address` | Select a delivery address | حدد عنوان التسليم | اختر عنوان التوصيل | awaiting |
| `select_delivery_address` | Select Delivery Address | حدد عنوان التسليم | اختر عنوان التوصيل | awaiting |
| `delivery_address` | Delivery Address | عنوان التسليم | عنوان التوصيل | awaiting |
| `select_a_billing_address` | Select a billing address | حدد عنوان إرسال الفواتير | اختر عنوان الفواتير | awaiting |
| `you_cant_place_order_of_digital_product_without_billing_address` | You can't place order of only digital product without billing address | لا يمكنك تقديم طلب لمنتج رقمي فقط بدون عنوان إرسال الفواتير | أضف عنوان الفواتير لإتمام طلب المنتجات الرقمية | awaiting |
| `delivery_service_name` | Delivery service name | إسم خدمة التوصيل | شركة التوصيل | awaiting |
| `delivery_man` | Delivery man | رجل التسليم | مندوب التوصيل | awaiting |
| `tracking_id` | Tracking id | معرف التتبع | رقم التتبّع | awaiting |
| `contact_person_name` | Contact Person Name | اسم جهة الاتصال | اسم المستلم | awaiting |
| `enter_contact_person_name` | Enter contact person name | أدخل اسم جهة الاتصال | أدخل اسم المستلم | awaiting |
| `contact_person_name_is_required` | Contact person name is required | اسم جهة الاتصال مطلوب | اسم المستلم مطلوب | awaiting |
| `enter_contact_person_email` | Enter contact person email | أدخل البريد الإلكتروني لجهة الاتصال | أدخل البريد الإلكتروني للمستلم | awaiting |
| `remove_this_address` | Remove this Address | قم بإزالة هذا العنوان | هل تريد إزالة هذا العنوان؟ | awaiting |
| `address_will_remove` | Address will be remove from you list. | سيتم إزالة العنوان من قائمتك. | سيُزال العنوان من قائمتك. | awaiting |
| `change_something_to_update` | Change something to update | تغيير شيء للتحديث | لم تغيّر شيئًا لتحديثه | awaiting |
| `payment_by` | Payment By | الدفع عن طريق | الدفع بواسطة | awaiting |
| `payment_note` | Payment Note | مذكرة الدفع | ملاحظة الدفع | awaiting |
| `transaction_id` | Transaction ID | معرف المعاملة | رقم العملية | awaiting |
| `digital_payment` | Digital Payment | الدفع الرقمي | الدفع الإلكتروني | awaiting |
| `offline_payment` | Offline Payment | الدفع دون اتصال بالإنترنت | الدفع بالتحويل | awaiting |
| `pay_offline` | Pay Offline | الدفع دون الاتصال بالإنترنت | الدفع بالتحويل | awaiting |
| `offline_payment_info` | Offline Payment info | معلومات الدفع غير المتصل | معلومات التحويل | awaiting |
| `offline_payment_helper_text` | Pay your bill using any of the payment method below and input the required information in the form | ادفع فاتورتك باستخدام أي من طرق الدفع أدناه وأدخل المعلومات المطلوبة في النموذج | ادفع بإحدى الطرق أدناه، ثم أدخل بيانات التحويل في النموذج | awaiting |
| `pay_on_this_account` | Pay on this account | الدفع على هذا الحساب | حوّل إلى هذا الحساب | awaiting |
| `pay_via_online` | Pay via Online | الدفع عن طريق الانترنت | الدفع الإلكتروني | awaiting |
| `pay_via_wallet` | Pay via Wallet | الدفع عبر المحفظة | الدفع من المحفظة | awaiting |
| `wallet_payment` | Wallet Payment | الدفع بالمحفظة | الدفع من المحفظة | awaiting |
| `click_one_of_the_option_below` | (Click one of the option below) | (انقر فوق أحد الخيارات أدناه) | (اختر إحدى الطرق أدناه) | awaiting |
| `payment_method_not_properly_configured` | Payment method not properly configured | لم يتم تكوين طريقة الدفع بشكل صحيح | طريقة الدفع هذه غير متاحة حاليًا | awaiting |
| `your_payment_failed` | Something went wrong. Your payment failed. | حدث خطأ ما. فشل الدفع الخاص بك. | حدث خطأ ولم تكتمل عملية الدفع. | awaiting |
| `your_payment_cancelled` | You cancelled your payment. | لقد ألغيت دفعتك. | ألغيت عملية الدفع. | awaiting |
| `payment_failed` | Payment Failed | فشل الدفع | لم تكتمل عملية الدفع | awaiting |
| `payment_cancelled` | Payment Cancelled | تم إلغاء الدفع | أُلغيت عملية الدفع | awaiting |
| `change_amount` | Change Amount | تغيير المبلغ | مبلغ الباقي | awaiting |
| `insert_amount_if_you_need` | Insert amount if you need deliveryman to bring | أدخل المبلغ إذا كنت بحاجة إلى توصيل | أدخل مبلغ الباقي الذي تريد أن يحضره المندوب | awaiting |
| `please_bring` | Please bring | يرجى إحضار | يرجى إحضار باقٍ بقيمة | awaiting |
| `in_change_when_making_the_delivery` | in change when making the delivery | كمبلغ فكة عند تسليم الطلب | عند تسليم الطلب | awaiting |
| `insufficient_balance` | Insufficient Balance | رصيد غير كاف | الرصيد غير كافٍ | awaiting |
| `fund_added_into_wallet` | Fund added into wallet | تمت إضافة الصندوق إلى المحفظة | أُضيف المبلغ إلى المحفظة | awaiting |
| `your_fund_successfully_added_to_your_wallet` | Your fund successfully added to your wallet | تمت إضافة أموالك إلى محفظتك بنجاح | أُضيف المبلغ إلى محفظتك | awaiting |
| `add_fund_by_admin` | Add Fund by Admin | إضافة صندوق من قبل المشرف | رصيد أضافه المتجر | awaiting |
| `earned_by_referral` | Earned by Referral | إضافة صندوق من قبل المشرف | مكافأة دعوة صديق | awaiting |
| `point_to_wallet` | Converted from Loyalty Point | تم التحويل من نقطة الولاء | نقاط ولاء حُوّلت إلى المحفظة | awaiting |
| `add_funds_to_wallet` | Added via Payment Method | تمت الإضافة عبر طريقة الدفع | رصيد أُضيف بوسيلة دفع | awaiting |
| `credit` | Credit | ائتمان | إضافة | awaiting |
| `debit` | Debit | دَين | خصم | awaiting |
| `order_place` | Order Transactions | معاملات الطلب | عمليات الطلبات | awaiting |
| `order_placed` | Order Placed Successfully ! | تم تقديم الطلب بنجاح! | تم استلام طلبك! | awaiting |
| `order_placed_Account_Created` | Order Placed & Account Created Successfully ! | تم تقديم الطلب وتم إنشاء الحساب بنجاح! | تم استلام طلبك وإنشاء حسابك! | awaiting |
| `your_order_placed` | We have received your order and will ship it shortly. Your Order ID | يمكنك العثور على رقم الطلب وتفاصيله في بريدك الإلكتروني. | استلمنا طلبك وسنشحنه قريبًا. رقم الطلب وتفاصيله في بريدك الإلكتروني. | awaiting |
| `your_order_placed_and_it_will_process` | We have received your order and will process it shortly. | لقد استلمنا طلبك وسيتم معالجته قريبًا. | استلمنا طلبك وسنجهّزه قريبًا. | awaiting |
| `you_can_use_this_id_to_track` | You can track your order at any time using your order details. We have also emailed a copy of your order confirmation for your reference. | يمكنك استخدام هذا الرقم لتتبع طلبك. كما أرسلنا التفاصيل إلى بريدك الإلكتروني | يمكنك تتبّع طلبك في أي وقت برقم الطلب، وقد أرسلنا التفاصيل إلى بريدك الإلكتروني | awaiting |
| `keep_it_handy_for_tracking` | keep it handy for tracking. | — احتفظ به لتتبع الطلب. | — احتفظ به لتتبّع الطلب. | awaiting |
| `order_could_not_be_placed` | Your order was not placed. Please try again. | لم يتم تنفيذ طلبك. يرجى المحاولة مرة أخرى. | لم يكتمل طلبك. يرجى المحاولة مرة أخرى. | awaiting |
| `TRACK_ORDER` | Track Order | تتبع الطلب | تتبّع الطلب | awaiting |
| `track_order` | Track Order | ترتيب المسار | تتبّع الطلب | awaiting |
| `track_your_order_from_here` | Track your order from here | تتبع طلبك من هنا | تتبّع طلبك من هنا | awaiting |
| `order_id` | Order ID | معرف الطلب | رقم الطلب | awaiting |
| `enter_order_id` | Enter Order ID | أدخل معرف الطلب | أدخل رقم الطلب | awaiting |
| `order_id_is_required` | Order id is required | معرف الطلب مطلوب | رقم الطلب مطلوب | awaiting |
| `order_id_refund_details` | Order id | معرف الطلب | رقم الطلب | awaiting |
| `search_order` | Search Order | ترتيب البحث | ابحث عن طلب | awaiting |
| `re_order` | Reorder | إعادة الترتيب | اطلب مرة أخرى | awaiting |
| `pos_order_small` | POS Order | ترتيب نقاط | طلب من الفرع | awaiting |
| `your_order_is` | Your Order is | طلبك هو | طلبك | awaiting |
| `processing` | Packaging | جاري التجهيز | قيد التجهيز | awaiting |
| `confirmed` | Confirmed | مؤكد | مؤكّد | awaiting |
| `out_for_delivery` | Out for delivery | خارج للتسليم | في الطريق إليك | awaiting |
| `order_is_on_the_way` | Order is On the Way | الطلب في الطريق | طلبك في الطريق | awaiting |
| `order_delivered` | Order Delivered | تم تسليم الطلب | تم توصيل الطلب | awaiting |
| `returned` | Returned | عاد | مُرتجع | awaiting |
| `failed` | Failed to Deliver | فشل التسليم | تعذّر التوصيل | awaiting |
| `order_failed` | Order Delivery Failed | فشل توصيل الطلب | تعذّر توصيل الطلب | awaiting |
| `order_returned` | Order Returned Failed | تم إرجاع الطلب | أُعيد الطلب | awaiting |
| `canceled` | Canceled | تم الإلغاء | ملغي | awaiting |
| `CANCELED` | Canceled | تم الإلغاء | ملغي | awaiting |
| `preparing_for_shipment` | Preparing for Shipment | التحضير للشحن | نجهّز طلبك للشحن | awaiting |
| `RUNNING` | Running | مستمر | جارية | awaiting |
| `are_you_sure_you_want_to_cancel_your_order` | Are you sure you want to cancel ⏎ your order? | هل أنت متأكد أنك تريد إلغاء ⏎ الطلب الخاص بك؟ | هل تريد إلغاء ⏎ طلبك؟ | awaiting |
| `minimum_order_quantity` | Minimum order quantity | كمية الحد الأدنى للطلب | أقل كمية للطلب | awaiting |
| `to_order_this_item_minimum_order_quantity_is` | To order this item minimum order quantity is | لطلب هذا العنصر الحد الأدنى لترتيب كمية | أقل كمية يمكن طلبها من هذا المنتج هي | awaiting |
| `min_order_quantity_is` | Minimum order quantity is | كمية الحد الأدنى للطلب | أقل كمية هي | awaiting |
| `minimum_quantity_is` | Minimum quantity is | الحد الأدنى للكمية هو | أقل كمية هي | awaiting |
| `order_refund` | Order refund | استرداد الطلب | استرداد مبلغ الطلب | awaiting |
| `no_order_found` | No Order Found | لم يتم العثور على أي طلب | لا توجد طلبات | awaiting |
| `req_refund` | Req. Refund | طلب استرجاع | طلب استرداد | awaiting |
| `view_refund` | View Refund | عرض الاسترجاع | عرض الاسترداد | awaiting |
| `choose_the_item` | Choose the item you’d like to refund. | اختر العنصر الذي ترغب في استرجاعه. | اختر المنتج الذي تريد استرداد مبلغه. | awaiting |
| `refund_reason` | Refund Reason : | سبب استرداد: | سبب الاسترداد: | awaiting |
| `request_reason_refund_details` | Refund Reason | سبب استرداد | سبب الاسترداد | awaiting |
| `reason_required` | Refund reason is required | سبب استرداد المبلغ مطلوب | سبب الاسترداد مطلوب | awaiting |
| `refundable_amount` | Refundable amount | مبلغ قابل للاسترداد | المبلغ القابل للاسترداد | awaiting |
| `refund_amount` | Refund Amount | مبلغ الاسترداد | المبلغ المسترد | awaiting |
| `return_policy` | Return Policy | سياسة العائدات | سياسة الإرجاع | awaiting |
| `upload_image` | Upload Image | تحميل الصورة | إرفاق صورة | awaiting |
| `approved_note` | Approved Note | ملاحظة معتمدة | ملاحظة القبول | awaiting |
| `rejected_note` | Rejected Note | ملاحظة مرفوضة | ملاحظة الرفض | awaiting |
| `updated_by` | Updated By | تم التحديث بواسطة | حدّثه | awaiting |
| `successfully_requested_for_refund` | Successfully requested for refund | تم طلب استرداد الأموال بنجاح | أُرسل طلب الاسترداد | awaiting |
| `review` | Review | مراجعة | التقييم | awaiting |
| `write_a_review` | Write a review | اكتب مراجعة | اكتب تقييمًا | awaiting |
| `write_your_experience_here` | Write your experience here | اكتب تجربتك هنا | اكتب رأيك في المنتج | awaiting |
| `review_submitted_successfully` | Review submitted successfully | تم إرسال المراجعة بنجاح | أُرسل تقييمك | awaiting |
| `review_product` | Review Product | مراجعة المنتج | قيّم المنتج | awaiting |
| `update_review` | Update Review | تحديث مراجعة | تعديل التقييم | awaiting |
| `no_review_found` | No review found | لم يتم العثور على مراجعة | لا توجد تقييمات بعد | awaiting |
| `no_rating_and_review_found` | No ratings or reviews found | لا توجد تقييمات أو مراجعات | لا توجد تقييمات بعد | awaiting |
| `modify_review_before_resubmitting` | You need to modify your review before resubmitting. | تحتاج إلى تعديل مراجعتك قبل إعادة تقديمها. | عدّل تقييمك قبل إرساله مرة أخرى. | awaiting |
| `rate_the_quality` | Rate the Quality | تقييم الجودة | قيّم الجودة | awaiting |
| `have_thoughts_to_share` | Have thoughts to share? | هل لديك أفكار للمشاركة؟ | ما رأيك في المنتج؟ | awaiting |
| `reply_by_seller` | Reply by Seller | الرد من قبل البائع | رد البائع | awaiting |
| `very_bad` | Very Bad! | سيء جدا! | سيئ جدًا | awaiting |
| `bad` | Bad! | سيء! | سيئ | awaiting |
| `good` | Good! | جيد! | جيد | awaiting |
| `very_good` | Very Good! | جيد جدًا! | جيد جدًا | awaiting |
| `best` | Best! | أفضل! | ممتاز | awaiting |
| `request_restock` | Request Restock | طلب إعادة تخزين | أبلغني عند توفره | awaiting |
| `restock_request` | Restock Request | طلب إعادة تخزين | أبلغني عند توفره | awaiting |
| `restock_requests` | Restock Requests | طلبات إعادة التخزين | طلبات التنبيه عند التوفر | awaiting |
| `this_product_has_been_restock` | This product has been restocked | تم إعادة تخزين هذا المنتج | عاد هذا المنتج إلى المخزون | awaiting |
| `want_to_remove_all_restock` | Want to remove all restock request data? | هل تريد إزالة جميع بيانات طلب إعادة التخزين؟ | هل تريد حذف كل طلبات التنبيه عند التوفر؟ | awaiting |
| `to_request_the_restock` | To restock request you need to login | لإعادة طلب الطلب تحتاج إلى تسجيل الدخول | سجّل الدخول لنبلغك عند توفر المنتج | awaiting |
| `out_of_stock` | Out of Stock | نفد من المخزون | نفدت الكمية | awaiting |
| `stock_out` | Stock Out | غير متوفر | نفدت الكمية | awaiting |
| `product_not_uploaded_yet` | Product not uploaded yet | لم يتم تحميل المنتج بعد | لا توجد منتجات بعد | awaiting |
| `no_product_found` | No Product Found | لم يتم العثور على منتج | لا توجد منتجات | awaiting |
| `product_not_found` | Product not found | لم يتم العثور على المنتج | المنتج غير متاح | awaiting |
| `no_data_found` | No data found | لم يتم العثور على بيانات | لا توجد بيانات | awaiting |
| `remember` | Remember Me? | تذكرنى؟ | تذكّرني | awaiting |
| `forget_password` | Forgot Password | هل نسيت كلمة السر | نسيت كلمة المرور؟ | awaiting |
| `sign_up` | Sign Up | تسجيل حساب | إنشاء حساب | awaiting |
| `signup_here` | Sign Up | تسجيل حساب | إنشاء حساب | awaiting |
| `create_an_account` | Don't have an account ? | ليس لديك حساب ؟ | ليس لديك حساب؟ | awaiting |
| `already_have_account` | Already Have an Account? | هل لديك بالفعل حساب؟ | لديك حساب بالفعل؟ | awaiting |
| `continue_as` | Continue as | الاستمرار كما | المتابعة باسم | awaiting |
| `sign_in_with` | Login with | تسجيل الدخول مع | الدخول باستخدام | awaiting |
| `or_sign_in_with` | Or Sign in with | أو قم بتسجيل الدخول باستخدام | أو سجّل الدخول باستخدام | awaiting |
| `continue_with_google` | Continue with Google | تواصل مع جوجل | المتابعة باستخدام جوجل | awaiting |
| `continue_with_facebook` | Continue with Facebook | تواصل مع الفيسبوك | المتابعة باستخدام فيسبوك | awaiting |
| `continue_with_apple` | Continue with Apple | أبل | المتابعة باستخدام آبل | awaiting |
| `otp` | OTP | مكتب المدعي العام | رمز التحقق | awaiting |
| `get_otp` | Get OTP | احصل على كلمة مرور لمرة واحدة | أرسل رمز التحقق | awaiting |
| `otp_verification` | OTP Verification | التحقق من OTP | إدخال رمز التحقق | awaiting |
| `verify_otp` | Verify OTP | التحقق من كلمة المرور لمرة واحدة (OTP). | تأكيد رمز التحقق | awaiting |
| `input_valid_otp` | Input valid Otp | إدخال Otp صالح | أدخل رمز تحقق صحيحًا | awaiting |
| `i_didnt_receive_the_code` | Didn't Received the Code? | لم تتلق الرمز؟ | لم يصلك الرمز؟ | awaiting |
| `resend_code_successful` | Resend code successful | إعادة تقديم رمز ناجح | أُعيد إرسال الرمز | awaiting |
| `password_hint` | Enter 7+ Character | أدخل 7+ حرف | 7 أحرف على الأقل | awaiting |
| `enter_7_plus_character` | Enter 7+ Character | أدخل 7+ حرف | 7 أحرف على الأقل | awaiting |
| `last_name_field_is_required` | Last name field is required | حقل الاسم الأخير مطلوب | اسم العائلة مطلوب | awaiting |
| `last_name_is_required` | Last name is required | الاسم الأخير مطلوب | اسم العائلة مطلوب | awaiting |
| `first_name_field_is_required` | First name field is required | حقل الاسم الأول مطلوب | الاسم الأول مطلوب | awaiting |
| `phone_number` | Phone Number | رقم التليفون | رقم الهاتف | awaiting |
| `is_it_you` | Is It You? | هل أنت؟ | هل هذا أنت؟ | awaiting |
| `it_looks_like_the_email` | It looks like the email | يبدو مثل البريد الإلكتروني | يبدو أن البريد الإلكتروني | awaiting |
| `already_used_existing_account` | you entered has already been used and has an existing account. | الذي أدخلته قد تم استخدامه بالفعل ولديه حساب موجود. | الذي أدخلته مسجّل لدينا بحساب قائم. | awaiting |
| `yes_its_me` | Yes, It's Me | نعم، إنه أنا | نعم، هذا أنا | awaiting |
| `just_one_step_away_will_help_make_your_profile` | Just one step away! This will help make your profile more personalized | على بعد خطوة واحدة فقط! سيساعد هذا في جعل ملفك الشخصي أكثر تخصيصًا | خطوة أخيرة لإكمال ملفك الشخصي | awaiting |
| `i_agree_with_the` | I agree with the | وأنا أتفق مع | أوافق على | awaiting |
| `i_have_read_and_agree_to_the_website` | I HAVE READ AND AGREE TO THE WEBSITE'S | لقد قرأت وأوافق على الموقع الإلكتروني | قرأت وأوافق على | awaiting |
| `please_login` | Please Login | الرجاء تسجيل الدخول | سجّل الدخول | awaiting |
| `need_to_login` | You need to login to view this feature | تحتاج إلى تسجيل الدخول لعرض هذه الميزة | سجّل الدخول لاستخدام هذه الميزة | awaiting |
| `GOTO_LOGIN_SCREEN_ANDTRYAGAIN` | Go to login screen and try again | انتقل إلى شاشة تسجيل الدخول وحاول مرة أخرى | سجّل الدخول ثم حاول مرة أخرى | awaiting |
| `session_time_out` | Session Time Out | مهلة الجلسة | انتهت الجلسة | awaiting |
| `your_provided_phone_number_use_as_a_login_credential` | Your provided phone number use as a login credential | سيُستخدم رقم الهاتف الذي قدمته كبيانات اعتماد لتسجيل الدخول | سيُستخدم رقم هاتفك لتسجيل الدخول | awaiting |
| `forgot_password_configuration_is_not` | Forgot Password configuration is not available right now. To reset your password please contact us with our support. | نسيت تكوين كلمة المرور غير متوفر الآن. لإعادة تعيين كلمة المرور الخاصة بك ، يرجى الاتصال بنا مع دعمنا. | استعادة كلمة المرور غير متاحة حاليًا. تواصل مع الدعم لإعادة تعيينها. | awaiting |
| `want_to_sign_out` | Are you sure you want to sign out? | هل أنت متأكد أنك تريد تسجيل الخروج؟ | هل تريد تسجيل الخروج؟ | awaiting |
| `want_to_delete_account` | Are you sure? You Want to delete your account forever. | هل أنت متأكد؟ تريد حذف حسابك إلى الأبد. | هل تريد حذف حسابك نهائيًا؟ | awaiting |
| `user_not_exist` | User not exist | المستخدم غير موجود | لا يوجد حساب بهذه البيانات | awaiting |
| `please_submit_a_valid_phone_number` | Please submit a valid phone number. | يرجى تقديم رقم هاتف صالح. | أدخل رقم هاتف صحيحًا. | awaiting |
| `enter_valid_phone_number` | Enter valid phone number | أدخل رقم هاتف صالح | أدخل رقم هاتف صحيحًا | awaiting |
| `enter_valid_email_address` | Enter valid email address | أدخل عنوان بريد إلكتروني صالحًا | أدخل بريدًا إلكترونيًا صحيحًا | awaiting |
| `confirm_password_not_matched` | Confirm password not matched | تأكيد كلمة المرور غير متطابقة | كلمتا المرور غير متطابقتين | awaiting |
| `password_did_not_match` | Password does not matched | كلمة المرور غير متطابقة | كلمتا المرور غير متطابقتين | awaiting |
| `inbox` | Inbox | صندوق الوارد | الرسائل | awaiting |
| `support_ticket` | Support Tickets | تذاكر الدعم | طلبات الدعم | awaiting |
| `add_new_ticket` | Add new ticket | إضافة تذكرة جديدة | طلب دعم جديد | awaiting |
| `no_ticket_created` | No Ticket Created | لم يتم إنشاء تذكرة | لا توجد طلبات دعم | awaiting |
| `ticket_closed_successfully` | Ticket closed successfully | تم إغلاق التذكرة بنجاح | أُغلق طلب الدعم | awaiting |
| `support_ticket_created_successfully` | Support ticket created successfully | تم إنشاء تذكرة الدعم بنجاح | أُرسل طلب الدعم | awaiting |
| `select_priority` | Select Priority | حدد الأولوية | اختر الأولوية | awaiting |
| `medium` | Medium | واسطة | متوسطة | awaiting |
| `high` | High | عالي | عالية | awaiting |
| `low` | Low | قليل | منخفضة | awaiting |
| `urgent` | Urgent | عاجل | عاجلة | awaiting |
| `write_your_subject` | Write your subject | اكتب موضوعك | اكتب الموضوع | awaiting |
| `partner_request` | Partner request | طلب الشريك | طلب شراكة | awaiting |
| `info_inquiry` | Info inquiry | استفسار عن المعلومات | استفسار | awaiting |
| `please_enter_your_name` | Please enter your name | الرجاء إدخال اسمك | أدخل اسمك | awaiting |
| `any_query_feel_free_to_call` | Any query? Feel free to call or mail Us | أي استفسار؟ لا تتردد في الاتصال بنا أو مراسلتنا عبر البريد الإلكتروني | لديك استفسار؟ اتصل بنا أو راسلنا | awaiting |
| `no_notification` | No Notification | لا يوجد إشعار | لا توجد إشعارات | awaiting |
| `THIS_SECTION_IS_LOCK` | This section is locked | هذا القسم مغلق | هذه الصفحة تحتاج إلى تسجيل الدخول | awaiting |
| `internal_server_error` | Internal server error | خطأ في الخادم الداخلي | حدث خطأ. حاول مرة أخرى. | awaiting |
| `failed_to_validate_file_type` | Failed to validate file type | فشل في التحقق من نوع الملف | تعذّر التحقق من نوع الملف | awaiting |
| `failed_to_validate_file_size` | Failed to validate file size | فشل في التحقق من حجم الملف | تعذّر التحقق من حجم الملف | awaiting |
| `you_denied` | You denied the location permission. Allow it to use your current location. | لقد رفضت إذن تحديد الموقع. اسمح به لاستخدام موقعك الحالي. | لم تسمح بتحديد الموقع. اسمح به لاستخدام موقعك الحالي. | awaiting |
| `close_the_app` | Close The App | أغلق التطبيق | إغلاق التطبيق | awaiting |
| `do_you_want_to_close_and_exit_app` | Do you want to close and exit app? | هل تريد إغلاق التطبيق والخروج منه؟ | هل تريد الخروج من التطبيق؟ | awaiting |
| `remove_all_compare` | Are you sure? Remove all compare list | هل أنت متأكد؟ إزالة كافة قائمة المقارنة | هل تريد مسح قائمة المقارنة؟ | awaiting |
| `compare_products` | Compare Products | قارن المنتجات | مقارنة المنتجات | awaiting |
| `maintenance_title` | We are Working On Something Special! | نحن نعمل على شيء خاص! | نعمل على تحسين المتجر | awaiting |
| `maintenance_body` | We apologize for any inconvenience. For immediate assistance, please contact with our support team | ونحن نعتذر عن أي إزعاج. للحصول على مساعدة فورية، يرجى الاتصال بفريق الدعم لدينا | نعتذر عن الإزعاج. للمساعدة العاجلة تواصل مع فريق الدعم | awaiting |
| `physical` | Physical | مادي | منتج عادي | awaiting |
| `hr_ago` | hr ago | منذ ساعة | ساعة مضت | awaiting |
| `days_ago` | Days ago | منذ أيام | يوم مضى | awaiting |
| `back_to_home` | Back to Home | العودة للصفحة الرئيسية | العودة إلى الرئيسية | awaiting |
| `hour` | Hours | ساعات | ساعة | awaiting |
| `you_will_pay_due_the_amount` | You will pay due the amount | ستقوم بدفع المبلغ المستحق | ستدفع المبلغ المستحق | awaiting |
| `admin_return_the_excess_amount_to_you` | Admin return the excess amount to you. | المشرف يعيد المبلغ الزائد إليك. | سيعيد إليك المتجر المبلغ الزائد. | awaiting |
| `return_order_amount_by_admin` | Return order amount by admin | إرجاع مبلغ الطلب بواسطة المشرف | مبلغ أعاده المتجر | awaiting |
| `amount_to_return` | Amount to Return | المبلغ لإرجاعه | المبلغ المُعاد إليك | awaiting |
| `amount_to_be_returned` | Amount to Be Returned | المبلغ الذي سيتم إرجاعه | المبلغ الذي سيُعاد إليك | awaiting |
| `pay_due_bill` | Pay Due Bill | دفع الفاتورة المستحقة | دفع المبلغ المستحق | awaiting |
| `wallet_balance_is_insufficient_to_pay` | Wallet balance is insufficient to pay the due bill. | رصيد المحفظة غير كافٍ لدفع الفاتورة المستحقة. | رصيد المحفظة لا يكفي لدفع المبلغ المستحق. | awaiting |
| `after_editing_your_product_list` | After editing your product list, the order total has increased. Please pay the amount to continue processing the order. | بعد تعديل قائمة المنتجات الخاصة بك، زاد إجمالي الطلب. يرجى دفع المبلغ لمتابعة معالجة الطلب. | زاد إجمالي طلبك بعد تعديل منتجاته. ادفع الفرق لنتابع تجهيزه. | awaiting |
| `after_editing_your_product_list_you_will_receive_this` | After editing your product list, you will receive this amount. Please wait for the admin to process the returned. | بعد تعديل قائمة المنتجات الخاصة بك، ستتلقى هذا المبلغ. يرجى الانتظار حتى يقوم المشرف بمعالجة الإرجاع. | نقص إجمالي طلبك بعد تعديل منتجاته، وسيعيد إليك المتجر هذا المبلغ. | awaiting |
| `customer_payment_info` | Customer Payment Info | معلومات دفع العميل | معلومات الدفع | awaiting |
| `choose_your_country` | Choose your country | اختر بلدك | اختر الدولة | awaiting |
| `contact_via_whatsapp` | Contact via WhatsApp | تواصل عبر الواتساب | تواصل معنا عبر واتساب | awaiting |
| `could_not_launch_whatsapp` | Could not launch WhatsApp | تعذر فتح تطبيق الواتساب | تعذّر فتح واتساب | awaiting |
| `welcome_to_shoppe` | Welcome to our store | مرحباً بك في متجرنا | مرحبًا بك في متجرنا | awaiting |
| `messages_contact` | Messages | الرسائل والتواصل | الرسائل | awaiting |
| `offers_discounts` | Offers | العروض والخصومات | العروض | awaiting |
| `shoppe_user` | Shoppe User | مستخدم Shoppe | مستخدم لافكو | awaiting |
| `order_note` | Additional Note | ملاحظة إضافية | ملاحظة على الطلب | awaiting |
| `enter_note` | Enter note | أدخل الملاحظة | اكتب ملاحظتك للمتجر | awaiting |
| `delivery-man` | Delivery Man | رجل التسليم | المندوب | awaiting |
| `invite_your_friends` | Invite your friends & businesses | دعوة أصدقائك والشركات | ادعُ أصدقاءك | awaiting |
| `they_register` | They register | يقومون بالتسجيل | يسجّلون في | awaiting |
| `with_special_offer` | with special offer | مع عرض خاص | بعرض خاص | awaiting |
| `you_made_your_earning` | You made your earning ! | لقد حققت مكاسبك! | تصلك مكافأتك | awaiting |
| `fast_and_secure` | (Faster & secure way to pay bill) | (طريقة أسرع وآمنة لدفع الفاتورة) | دفع إلكتروني سريع وآمن | awaiting |
| `enter_point_amount` | Enter Point Amount | أدخل مبلغ النقطة | أدخل عدد النقاط | awaiting |
| `convert_point_to_wallet_money` | Convert point to wallet money | تحويل النقطة إلى أموال المحفظة | تحويل النقاط إلى رصيد في المحفظة | awaiting |
| `add_fund_form_secured_digital_payment_gateways` | Add fund Form secured Digital payment gateways | إضافة نموذج صندوق بوابات الدفع الرقمية المضمونة | أدخل المبلغ واختر طريقة الدفع. | awaiting |
| `add_fund` | Add fund | أضف الصندوق | إضافة رصيد | awaiting |
| `add_money_via_online` | Add money via online | أضف المال عبر الإنترنت | طريقة الدفع | awaiting |
| `skip` | Skip | يتخطى | تخطّي | awaiting |
| `create_account_with` | Create an account with the above info. | قم بإنشاء حساب بالمعلومات المذكورة أعلاه. | أنشئ لي حسابًا بهذه البيانات | awaiting |
| `in_stock` | in Stock | في الأوراق المالية | متوفر | awaiting |
| `sent_attachment` | Send Attachment | إرسال المرفق | مرفق | awaiting |
| `clear_filter` | Clear Filter | مرشح واضح | مسح التصفية | awaiting |
| `earn_by` | Earn by | كسب من قبل | مصدر الحركة | awaiting |
| `no_vendor_found` | No Vendor Found | لم يتم العثور على بائع | لا محادثات مع المتاجر بعد | awaiting |
| `no_deliveryman_found` | No Deliveryman Found | لم يتم العثور على تسليم | لا محادثات مع المندوبين بعد | awaiting |
| `change_request` | Change Request | طلب تعديل | طلب باقٍ نقدي | awaiting |

## Words that are new

The redesigned pages needed them. Each was written in English and in Arabic at once.

| Key | English | Arabic | Human reader |
|---|---|---|---|
| `tab_search` | Search | بحث | awaiting |
| `motion_setting` | Movement in the app | الحركة في التطبيق | awaiting |
| `motion_as_theme` | As the shop chooses | كما يختار المتجر | awaiting |
| `motion_off` | Off | بدون حركة | awaiting |
| `motion_subtle` | Subtle | خفيفة | awaiting |
| `motion_elegant` | Elegant | أنيقة | awaiting |
| `motion_enhanced` | Enhanced | معززة | awaiting |
| `admin_bonus` | Bonus from the shop | مكافأة من المتجر | awaiting |
| `items_one` | 1 item | منتج واحد | awaiting |
| `items_two` | 2 items | منتجان | awaiting |
| `items_few` | %s items | %s منتجات | awaiting |
| `items_many` | %s items | %s منتجًا | awaiting |
| `address_home` | Home | المنزل | awaiting |
| `address_office` | Work | العمل | awaiting |
| `who_receives_it` | Who receives it? | من يستلم الطلب؟ | awaiting |
| `delivery_address_hint` | Area, street, building | الحي، الشارع، رقم المبنى | awaiting |
| `not_read_yet` | Not read yet | غير مقروء | awaiting |
| `sort_and_filter` | Sort and filter | الترتيب والتصفية | awaiting |
| `no_product_found_here` | Try another word, or browse another category. | جرّب كلمة أخرى، أو تصفّح قسمًا آخر. | awaiting |
| `more_of_it` | Increase quantity | زيادة الكمية | awaiting |
| `less_of_it` | Decrease quantity | تقليل الكمية | awaiting |
| `coupon_takes_off` | (-%s off) | (خصم %s) | awaiting |
| `choose_from_gallery` | Choose a picture from the gallery | اختر صورة من المعرض | awaiting |
| `a_code_will_be_sent` | We send you a code in a text message | نرسل إليك رمزًا في رسالة قصيرة | awaiting |
| `start_shopping` | Start shopping | ابدأ التسوق | awaiting |
| `compare_add` | Add a product to compare | أضف منتجًا للمقارنة | awaiting |
| `share_the_code` | Share the code | شارك الرمز | awaiting |
| `use_current_location` | Use my current location | استخدم موقعي الحالي | awaiting |
| `previous` | Previous | السابق | awaiting |
| `read_more` | Read more | اقرأ المزيد | awaiting |
| `discover` | Discover | اكتشف | awaiting |
| `discover_the_brand` | Discover the brand | اكتشف العلامة التجارية | awaiting |
| `view_details` | View details | عرض التفاصيل | awaiting |
| `shop_now` | Shop now | تسوّق الآن | awaiting |
| `minutes` | minutes | دقائق | awaiting |
| `seconds` | seconds | ثوانٍ | awaiting |
| `play_the_film` | Play the video | تشغيل الفيديو | awaiting |
| `stop_the_film` | Pause the video | إيقاف الفيديو مؤقتًا | awaiting |
| `the_time_is_over` | The time is over | انتهى الوقت | awaiting |
| `get_the_app` | Get the app | حمّل التطبيق | awaiting |
| `search_brands` | Search brands | ابحث عن علامة تجارية | awaiting |
| `a_field_to_find_a_brand` | Find a brand by its name | ابحث عن علامة تجارية باسمها | awaiting |
| `letters_to_jump_by` | Go to a letter | انتقل إلى حرف | awaiting |
| `no_brand_has_this_name` | No brand has this name | لا توجد علامة تجارية بهذا الاسم | awaiting |
| `no_ratings_yet` | No ratings yet | لا توجد تقييمات بعد | awaiting |
| `brand_of_the_product` | Brand | العلامة التجارية | awaiting |
| `subscribe` | Subscribe | اشترك | awaiting |
| `the_address_was_not_sent` | Your address was not sent. Please try again. | لم يُرسل بريدك. حاول مرة أخرى. | awaiting |
| `from_the_blog` | From the blog | من المدونة | awaiting |
| `closed_now` | Closed now | مغلق الآن | awaiting |
| `curated_for_you` | Curated for you | مختارة لك | awaiting |
| `all_brands` | All brands | جميع العلامات التجارية | awaiting |
| `customer_voices` | Customer voices | آراء العملاء | awaiting |
| `shop_the_deal` | Shop the deal | تسوّق العرض | awaiting |
| `grab_the_best_offers_before_time_runs_out` | Grab the best offers before time runs out | اغتنم أفضل العروض قبل انتهاء الوقت | awaiting |
| `featured_deal` | Featured deals | عروض مميزة | awaiting |
| `minimum_purchase` | Minimum purchase | الحد الأدنى للشراء | awaiting |
| `frequently_asked_questions` | Frequently asked questions | الأسئلة الشائعة | awaiting |
| `best_size` | Best size | أفضل مقاس | awaiting |
| `pixels` | pixels | بكسل | awaiting |
| `file_types` | Formats | الصيغ | awaiting |
| `at_most` | At most | لا يزيد عن | awaiting |
| `choose_your_shade` | Choose your shade | اختر درجتك | awaiting |
| `choose_this_shade` | Choose this shade | اختيار هذه الدرجة | awaiting |
| `see_all_shades` | See all shades | كل الدرجات | awaiting |
| `about_this_sign` | About this sign | تفاصيل الشارة | awaiting |
| `on_now` | On now | متاح الآن | awaiting |
| `coming_on` | Starts on | يبدأ في | awaiting |
| `until` | Until | حتى | awaiting |
| `this_offer_is_over` | This offer is over | انتهى العرض | awaiting |
| `search_in_the_questions` | Search the questions | ابحث في الأسئلة | awaiting |
| `no_question_was_found` | No question has these words | لا يوجد سؤال بهذه الكلمات | awaiting |
| `stop_the_movement` | Stop the movement | إيقاف الحركة | awaiting |
| `let_it_move_again` | Let it move again | متابعة الحركة | awaiting |
| `app_rating` | App rating | تقييم التطبيق | awaiting |
| `downloads` | Downloads | مرات التنزيل | awaiting |
