# Design references

What the owner showed on 27 December 2026 as the level to reach is kept once for the three projects, beside the website and the panels:
[lavkoo, docs/design-references](https://github.com/fullstackfull/lavkoo/blob/main/docs/design-references/README.md). There are the six pictures, every link, what was learnt from each and what was left there, and the terms of every library.

Read it before drawing a new screen, a chart or a movement, then look into [the kit of this app](../design-system.md): most of what the references taught is already a part of it. The pictures are not copied here. They belong to the designers who made them, and anybody can read this repository.

## What the shopping app took from them

An idea was taken, never a file, a picture, a layout or a line of code. Everything in the third column is drawn for LAVKOO.

| Idea | Where it was seen | What it became here |
|---|---|---|
| A card with a corner cut out for a round button | picture 1 | `LavkooPane(notch: …)` |
| One lit card among quiet ones | picture 1 | `PaneKind.lamp`, one to a screen |
| Hatching and dots that can be told apart without colour | pictures 1 and 5 | `LavkooStatus`, `LavkooFilled`: the state of an order |
| A bar that floats at the foot of the screen, with a lit place for where one is | picture 4 | `LavkooNavBar` |
| Light where something matters, and nowhere else | picture 4 | `LavkooStage`, `StageLight`, `LavkooFlash` |
| Figures that run to their value, digit by digit | Magic UI, Motion Primitives | `LavkooCount`, `LavkooRoll`, `LavkooCountMark` |
| The same thing travels from the list to its page | Motion, shared layout | `SharedPhoto` |
| A marker that slides to the chosen part | Motion, smooth tabs | `LavkooSegments`, `LavkooTabs` |
| A heart that beats once | React Bits | `LavkooHeart` |
| Something goes into the bag | LottieFiles, shopping cart | `flyToBasket`, `BasketMark`: the photograph of the product itself flies, after the shop said yes |
| A clear moment when the order is through | LottieFiles, order success | `LavkooFilm.ringsLink`, `LavkooCelebration`: the two rings of the logo close into each other |
| A delivery told by a small scene | Rive, delivery options | the van, the door and the parcel of `LavkooScene` and `LavkooFilm` |

## What is shipped with the app and under which terms

| What | Terms |
|---|---|
| Tajawal, Montserrat (`assets/fonts`) | SIL Open Font License 1.1 |
| `lottie`, `fl_chart`, `carousel_slider`, `flutter_slidable`, `flutter_zoom_drawer`, `readmore`, `just_the_tooltip`, `dotted_border`, `photo_view`, `chewie` | MIT |
| `flutter_animate`, `shimmer`, `glass` | BSD |
| `awesome_notifications` | Apache License 2.0 |
| `syncfusion_flutter_pdfviewer`, `syncfusion_flutter_datepicker` | Syncfusion's own licence: free of charge only for a company that meets the conditions of its Community License (income of the company, number of developers). The owner has to say whether LAVKOO does |

**Not known:** where the older files in `assets/lottie`, `assets/onboarding`, `assets/music` and a part of `assets/images` came from, and under which terms. They were in the app before this work. Nothing new is built on them, and every screen that is composed anew takes LAVKOO's own scenes in their place.

## Rules for the next reference

1. Read the licence first, and write it into the page in the project `lavkoo`. Paid work is not used without the owner's approval.
2. Take the idea and draw it with the kit. What is shipped with the app and belongs to others keeps its licence text beside it and stands in the table above.
3. A package is added only when the kit and Flutter cannot do it, and never for a movement alone.
