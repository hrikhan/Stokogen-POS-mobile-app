# StokoGen Mobile — Design System (Modern Neumorphism)

Colors are taken from the live portal (https://stokogenrestu.mrshakil.com/login): deep-navy brand panel, indigo accents, cool-grey canvas, **Outfit** font, 14–16px radii. The mobile app keeps the same identity but renders surfaces in **soft neumorphism**.

## 1. Color tokens

### Brand (from website)
| Token | Hex | Use |
| --- | --- | --- |
| `brandNavy` | `#02108E` | Splash, headers, login hero, primary-dark |
| `brandNavyDeep` | `#01095C` | Gradient start |
| `brandNavyEnd` | `#100B74` | Gradient end |
| `brand` | `#6366F1` | Primary actions, active icons |
| `brandStrong` | `#4F46E5` | Pressed / emphasis |
| `brandSoft` | `#EEF0FF` | Tinted backgrounds, chips |
| `violet` | `#8B5CF6` / `#A78BFA` | Secondary accent, gradients |

### Surfaces & text
| Token | Hex | Use |
| --- | --- | --- |
| `canvas` | `#F4F6FD` | Screen background **and** neumorphic base surface (light) |
| `ink` | `#16162E` | Primary text |
| `inkSoft` | `#4B4C69` | Secondary text |
| `muted` | `#8A8DA6` | Hints, disabled |
| `line` / `lineStrong` | `#EAECF5` / `#DFE2EF` | Dividers |

### Status
| Token | Hex | Use |
| --- | --- | --- |
| `success` | `#00BB7F` (dark `#007956`, soft `#ECFDF5`) | Paid, Available, Ready |
| `warning` | `#F99C00` (dark `#B75000`, soft `#FFFBEB`) | Pending, Partial, Low stock |
| `danger` | `#FF2357` (dark `#C20039`, soft `#FFF1F2`) | Cancelled, Unpaid, Occupied-alert |
| `info` | `#0EA5E9` (soft `#DFF2FE`) | Reserved, info |

### Neumorphic shadow pair (light)
| Token | Value |
| --- | --- |
| `shadowLight` | `#FFFFFF` |
| `shadowDark` | `#D3D8EC` (canvas darkened ≈ 8%, cool tint) |

### Dark theme (derived)
| Token | Hex |
| --- | --- |
| `canvasDark` | `#14152B` |
| `shadowLightDark` | `#1D1F3B` |
| `shadowDarkDark` | `#0B0C1C` |
| `inkDark` | `#EDEEFA` |

## 2. Neumorphism rules

1. **One base color per theme.** Cards, buttons, and screen share `canvas`; depth comes only from two shadows (light top-left, dark bottom-right).
2. Elevation levels:
   - `raised` — blur 16, offset ±8 (cards, buttons)
   - `raisedSm` — blur 8, offset ±4 (chips, list tiles)
   - `pressed` / `inset` — inner shadow (pressed buttons, inputs, selected tabs, toggles)
3. **Pressed = inset.** Every tappable raised element animates raised → inset in 120ms with light haptic.
4. **Accessibility guard (non-negotiable):** neumorphism has low contrast. Therefore:
   - Text is always `ink`/`inkSoft` (≥ 7:1 on canvas).
   - Primary CTA is a **filled brand gradient** (`brand → brandStrong`, white text) with soft colored glow — not a same-color extruded button.
   - Status is conveyed by colored pills/icons + text, never by shadow only.
   - Focus and selected states use a 2px `brand` ring in addition to inset.
5. Use sparingly on dense screens: POS grid, kitchen board, and tables use neumorphic **containers** with flat, high-contrast content inside.
6. Performance: cache `BoxDecoration`s as `const`/static; avoid stacking > 3 nested shadow layers; no blur > 20.

## 3. Tokens (spacing, radius, type)

- **Spacing** (4pt grid): `xs 4`, `sm 8`, `md 12`, `lg 16`, `xl 24`, `2xl 32`, `3xl 40`.
- **Radius**: `sm 10`, `md 14`, `lg 20` (cards), `xl 28` (sheets), `pill 999`.
- **Typography**: **Outfit** (matches web). `display 28/700`, `title 20/600`, `subtitle 16/600`, `body 14/400`, `caption 12/500`, `label 11/600 tracking +0.8`. Numerals use tabular figures on prices.
- **Motion**: 120ms press, 220ms transitions, `Curves.easeOutCubic`. Respect reduced-motion.

## 4. Components to build (`shared/design_system`)

`NeuContainer` (raised/inset), `NeuButton` (primary gradient / secondary raised / ghost), `NeuIconButton`, `NeuTextField` (inset), `NeuSearchBar`, `NeuCard`, `NeuListTile`, `NeuChip`/`StatusPill`, `NeuSwitch`, `NeuSegmentedControl`, `NeuTabBar`, `NeuBottomNav` (floating, raised, selected item inset), `NeuDialog`, `NeuBottomSheet`, `QuantityStepper`, `MoneyText`, `Skeleton*`, `EmptyState`, `ErrorState`, `ConnectionBanner`, `SubscriptionBanner`, `TableTile` (status colored), `TicketCard`.

Implementation hint: `flutter_neumorphic_plus` is acceptable, but a small custom `NeuContainer` using `BoxShadow` pairs (and `CustomPainter` for inset) is preferred for full theme/token control.

## 5. Mobile UX principles (restaurant context)

- **Speed first**: POS reachable in ≤ 2 taps after login; add item = 1 tap; recent/popular items on top; persistent cart bar with total.
- **One-hand/thumb zone**: primary actions bottom; floating bottom nav; sheets over full-page dialogs.
- **Glanceable status**: tables and tickets are color-coded + icon + label; kitchen ticket timers turn warning/danger by age.
- **Role-shaped home**: cashier → POS/orders/tables; kitchen → ticket board; admin → dashboard KPIs; super admin → income dashboard.
- **Live & forgiving**: realtime updates with subtle highlight on change; optimistic UI where safe; undo for destructive actions; confirm before cancel/refund/release.
- **Resilient**: offline banner, retry buttons, queued read cache for menu/tables; never lose a cart on app background.
- **Feedback**: haptics on add/pay/send, sound + vibration on new kitchen ticket, toasts that don't block touch.
- **Branch & subscription awareness**: branch switcher in app bar; read-only banner disables write actions with explanation.
- **Clarity**: money in business currency, times in branch tz, big numerals for totals, no jargon in errors.
- **Adaptive**: phone portrait default; tablet/landscape split-view for POS (menu | cart) and kitchen board.
- **Accessibility**: 48dp targets, dynamic text scaling up to 1.3×, semantics labels, contrast per §2.4.

## 6. Key screen sketches

**Login** — navy gradient hero (brand mark in rounded 14px glass tile, headline "Run your restaurant smarter."), canvas-colored bottom card with inset text fields and gradient "Sign in" button; role is detected from the account.

**Cashier home** — floating neumorphic bottom nav: POS · Orders · Tables · Reservations · More. Table grid of raised tiles; selected = inset + brand ring; status pill on each.

**POS** — category chips (inset when active), 2-col raised item cards, sticky cart bar (raised, brand gradient total button) opening a bottom sheet with stepper rows and payment CTA.

**Kitchen** — column/swipe board NEW · ACCEPTED · IN PROGRESS · READY; big cards with timer ring and item checklist.
