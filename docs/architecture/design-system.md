# Design system

SpendWise looks like an account book: pale green paper, blue ink, and marigold for what matters now. Its sign is the **double line under a total**, which bookkeepers draw when a sum is final. It is in the app icon, under totals and in the picture of an empty page.

![The Home and Settings pages in the light and the dark theme](../images/foundation.png)

*Milestone 3, running on Linux. The three tabs are placeholders until Milestone 4.*

## Rules

| Rule | Reason |
|---|---|
| Spending has the colour of normal text and a minus. Only income is green | Most entries are spending. A list full of red would look like a list of mistakes |
| Red is for mistakes and for deleting | It keeps its meaning |
| Marigold marks the chosen tab and the line under a total. It is never the colour of a text on paper | On light paper it is too pale to read |
| A colour is never the only sign | Not everybody sees colours, so a minus, a word or an icon says the same |
| Digits have equal width, and amounts are set a little wider | Amounts in a list line up like in a book |
| Sheets have nearly sharp corners, and what can be tapped is rounder | The shape shows what reacts |

## Files

| File | Job |
|---|---|
| `core/theme/app_colors.dart` | Every colour, for light and dark. Colours that Material has no name for are in `AppColors` |
| `core/theme/app_sizes.dart` | Distances, corners and widths |
| `core/theme/app_theme.dart` | Puts both together and styles Material's own controls |
| `shared/widgets/message_view.dart` | A page that is empty or has a problem: picture, reason, next step |
| `shared/widgets/loading_view.dart` | A circle that waits 0.3 seconds, so that fast pages do not flicker |
| `shared/widgets/amount_text.dart` | Every amount in the app. It shrinks when there is no room, because an amount that is cut off could be read as another one |
| `shared/widgets/ask_before.dart` | The question before something that cannot be undone. Only a tap on the action means yes |

There are no wrappers around Material's buttons and lists. The theme styles them, so a new page looks right without extra work.

## What tests check

- Texts have a contrast of at least 4.5 : 1 in both themes, and frames at least 3 : 1. The test calculates it from the colours.
- Colours and font sizes stand only in `core/theme/`.
- Every page fits on 320 pixels with 200% text, upright and sideways, and every touch area has at least 48 pixels.

## Font

[Anek Latin](https://github.com/EkType/Anek) by the Indian type foundry Ek Type, under the SIL Open Font License. It has the rupee sign, digits of equal width, and one file for all weights and widths. The file is part of the app, so nothing is downloaded.
