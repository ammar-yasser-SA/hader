# Hader (حاضر) brand

The mark is a **person circle with a presence dot**: "I'm here". One flat color, no gradient inside the mark, not mirrored in right-to-left layouts.

## Geometry (96 × 96 canvas)

| Part | Value |
|---|---|
| Person circle | centre (43, 43), radius 19 |
| Bite | circle centre (61, 61), radius 11.5, cut from the person circle |
| Presence dot | centre (61, 61), radius 5.5 |
| Path | `M60.85 49.5A19 19 0 1 0 49.5 60.85A11.5 11.5 0 0 1 60.85 49.5Z` + circle (61, 61) r 5.5 |
| Tile | 96 × 96, corner radius 26 (radius = size × 0.2708) |

## Colors

| Use | Value |
|---|---|
| Tile gradient (top-left → bottom-right) | `#14338F` → `#3B82F6` |
| Header gradient | `#0B1F5C` → `#1737A0` → `#2563EB` |
| Mark | white on the gradient tile, navy `#14338F` on a white tile |
| Android launch screen | `#14338F` |

## Sizes

Must stay clear at 64, 48 and 32 px (checked by the golden test `test/goldens/brand_*.png`). The Android adaptive icon puts the mark at 1.125× scale inside the 66 dp safe circle of the 108 dp canvas; a monochrome layer supports themed icons.

## Splash animation (1500 ms)

| Time | What happens | Curve |
|---|---|---|
| 0–400 ms | Person circle fades in and scales 80% → 100% | easeOutCubic |
| 350–800 ms | Presence dot pops in | elasticOut |
| 800–1400 ms | One soft pulse ring around the dot (2 px, 35% → 0%) | easeOut |
| 900–1300 ms | Arabic name (28 px bold), then English name (16 px) fade up 8 px | easeOut |

With "remove animations" on, the final frame shows at once.

## Name and copy

| | English | Arabic |
|---|---|---|
| Name | Hader | حاضر |
| Slogan | Be there. Check in. | كن هناك، وسجّل حضورك. |
| Footer | Hader · Pro Gineous | حاضر · Pro Gineous |

The name is defined once in `AppStrings.brandEn` / `brandAr`.

## Files

- `assets/logo/*.svg`: mark (navy, white), tiles (gradient, white), adaptive icon layers
- `lib/core/brand/hader_mark.dart`: `HaderMarkPainter`, `HaderMark`, `HaderTile`, `HaderSplash`
- `android/app/src/main/res/drawable/ic_launcher_*.xml`: adaptive icon (vector)
- `tool/render_icon_test.dart`: renders the PNG icons from the same painter
