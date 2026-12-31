# Component Status

Tier ledger for the modelrails_ui hardening program (see
`docs/design/2026-06-03-component-hardening-program-design.md`). Keeps the library
honest mid-program: only `proven`/`hardened` components are safe to adopt downstream
without extra verification.

Render-test and app-adoption are now computed by `rake modelrails_ui:adoption`; this
ledger is human judgment (Tier + Notes) only.

- **proven** — render test + real app browser-axe AAA proof (0a + 0b).
- **hardened** — meets the 10-point DoD with a render test (0a); app adoption in progress.
- **experimental** — structurally present but unverified. Adopt at your own risk.
- **broken** — known generation/runtime bug. Do not adopt.

| Component | Tier | Notes |
| --- | --- | --- |
| button | proven | SP1 exemplar |
| alert | proven | Wave 1 exemplar (gem #4 + app #222 merged) |
| select | proven | Wave 1 (native AAA select; id fallback; invalid/describedby) — app #223 merged |
| checkbox | proven | Wave 1 form-control pattern-setter — app #223 merged |
| radio_group | proven | Wave 1 (group aria-label; per-option ids; invalid on group) — app #223 |
| switch | proven | Wave 1 (aria-checked bug fixed; peer-sibling track; 44px) — app #223 |
| toggle | proven | Wave 1 (fail-loud size guard; 44px sizes; sm≈default nit deferred) — app #223 |
| badge | proven | Wave 1 (fail-loud guard; destructive dark-AAA fix; href polymorphism) — app #224 |
| data_table | proven | Wave 1 (kbd-sort + aria-sort; live region; 44px; i18n; sort-reorder bug fixed #7) — app #224 |
| input | proven | Wave 2 (full form-control API; SP2-adopted) — render test added |
| textarea | proven | Wave 2 (form-control API; SP2-adopted) — render test added |
| file_input | proven | Wave 2 (form-control API + a11y; SP2-adopted) — render test added |
| label | proven | Wave 2 (explicit AAA token; for-assoc; decorative required `*`) |
| search_input | proven | Wave 2 (form-control API; aria-label accessible name; 44px) |
| number_input | proven | Wave 2 (form-control API; id fallback; 44px; spinners hidden) |
| range | proven | Wave 2 (native slider; invalid/describedby; id fallback) |
| floating_label | proven | Wave 2 (sets aria-invalid/required/describedby; always-on id/for; peer float) |
| rating_input | proven | Wave 2 (semantic warning-icon token, was raw yellow-400; group aria-label; 44px stars; i18n) |
| form_field | proven | Convention pass B1 (gem #32 + app #255): repaired the broken standalone field — binds `<label for>`, hint/error ids, yields `input_attrs` (id+describedby+invalid+required) to the slotted control; data-slot adjacency spacing |
| kbd | proven | Wave 3 display-primitive exemplar (doc + 0a + template-backed preview + 0b). text-text-muted is AAA here (same neutral as body) — no contrast change |
| separator | proven | Wave 3 (aria-orientation only when semantic; role none/separator) |
| chip_group | proven | Checkbox-backed multi-select chips (#169 option B). Real inputs, so the selection posts natively and no client state can desync |
| empty_state | proven | Added on evidence: 7 hand-rolled instances in the reference app (#135). Title is a `<p>`, never a heading, so it cannot inject one into a page outline |
| skeleton | proven | Wave 3 (aria-hidden decorative placeholder; motion-reduce:animate-none) |
| spinner | proven | Wave 3 (i18n sr-only loading text via t default; role=status; sizes) |
| progress | proven | Wave 3 (optional label: → aria-label accessible name; clamp; valuenow/min/max) |
| indicator | proven | Wave 3 (raw palette → semantic success/warning + text-on-interactive; fail-loud variant) |
| image | proven | Wave 3 (required alt; loading-mode validation; conditional srcset/sizes/width/height) |
| figure | proven | Wave 3 (figcaption only when caption given; text-text-muted is AAA here) |
| aspect_ratio | proven | Display-2 (presentational ratio wrapper; already clean — layout-only `overflow-hidden`, no enum so no fail-loud; slotted media carries its own a11y). 0a + app 0b/AAA CI green (#256) |
| card | proven | Display-2 (bare `border` → `border-border`; card_title hardcoded `<h3>` heading-hijack → caller-owned `level:` + fail-loud guard + `text-text-heading`). 0a + app 0b/AAA CI green (#256) |
| banner | proven | Display-2 (raw palette → tinted signal tokens; `role=region` + i18n aria-label; fail-loud variant; dismissible close button w/ focus-ring + co-located `banner_controller.js`). 0a + app 0b/AAA CI green (#256) |
| list_group | proven | Display-2 (invalid `<a>`-in-`<ul>` → `li>a`; added link focus-ring + aria-current=page on active; fail-loud variant). 0a + app 0b/AAA CI green (#256) |
| chat_bubble | proven | Display-2 (who-spoke by color/alignment alone → always-present sr-only direction label + optional author; received `text-text-heading`→`text-text-body`; fail-loud on non-boolean sent). 0a + app 0b/AAA CI green (#256) |
| footer | proven | Display-2 (`<footer>` contentinfo landmark; link columns are heading + `<ul>`/`<li>`/`<a>`; added the missing `focus-ring` on links; interpolated `md:grid-cols-#{n}` phantom class → static COLS map; optional i18n `label:` for multi-footer pages). 0a + app 0b/AAA CI green (#256) |
| avatar | proven | Display-1b (added fail-loud `coerce_size`; image alt / initials accessible-name / decorative aria-hidden; `bg-hue-initials`+white is the fixed AAA hue utility — correctly NOT "fixed"). 0a + app 0b/AAA CI green (#257) |
| iframe | proven | Display-1b (required non-blank `title:` accessible name; loading clamp). 0a + app 0b/AAA CI green (#257) |
| picture | proven | Display-1b (required base-img `alt`; `<source>` art-direction/format fallbacks; loading clamp — mirrors `image`). 0a + app 0b/AAA CI green (#257) |
| device_mockup | proven | Display-1b (raw palette `bg-white`/`bg-red-400`… → semantic tokens; decorative notch/browser-chrome aria-hidden; fail-loud phone/browser/tablet variant). 0a + app 0b/AAA CI green (#257) |
| map_area | proven | Display-1b (fail-loud alt-per-`<area href>` — was silent `alt=""`; img alt + usemap↔map-name match; legacy mechanism, documented). 0a + app 0b/AAA CI green (#257) |
| timeline | proven | Display-1b (raw `bg-green-500`/`amber-500` → semantic signal dots; `<ol>`/`<li>` order + decorative aria-hidden dots; `<time datetime>`; fail-loud). 0a + app 0b/AAA CI green (#257) |
| scroll_area | proven | Display-1b (WCAG 2.1.1: focusable region `tabindex=0`+`role=region`+mandatory name+`focus-ring`; `focusable:false` opt-out; fail-loud orientation + missing-name). 0a + app 0b/AAA CI green (#257) |
| dialog | proven | Wave 4 overlays exemplar (native <dialog>; 0a + JS-behavior 0b: open/escape/aria-modal + AAA on live modal). Was adopted unverified; now app-adopted + 0b green (#241) |
| drawer | proven | native bottom `<dialog>` slide-up (Wave 4); shared `modal` controller (translateY); decorative drag-handle + 44px close; 0a |
| sheet | proven | native side `<dialog>` per-side slide (Wave 4); fail-loud `coerce_side`; shared `modal` controller; 0a |
| popover | proven | Wave 5a floating exemplar (CSS positioning + shared `floating` controller; real button trigger w/ aria-haspopup/expanded/controls; role=dialog panel named by label:; Escape + outside-click close w/ focus return; fail-loud side/align). 0a render test |
| tooltip | proven | Wave 5b floating (shows on hover+focus; role=tooltip + aria-describedby; Escape-dismiss via shared `floating` controller w/ group-data-[dismissed]!; fail-loud side). 0a render test |
| hover_card | proven | Wave 5b floating (JS hover-intent open/close w/ close-delay so the pointer can cross to the card + click its content; Escape closes + returns focus to trigger; optional role=group label; fail-loud side). 0a render test |
| dropdown_menu | proven | Menu-band exemplar (Wave 6): APG menu-button via shared `menu` controller (roving tabindex, type-ahead, Escape/Tab/outside-click dismissal); CSS anchor positioning (side×align). 0a render test; app 0b green + AAA CI (#246) |
| context_menu | proven | Menu-band (Wave 6): right-click + Shift+F10 APG menu; reuses the shared `menu` controller via EXTRA_STIMULUS (+ openAt); focusable host trigger; JS pointer positioning (no side/align). 0a render test; app 0b green + AAA CI (#248) |
| menubar | proven | Menu-band (Wave 6) final: APG menubar (role=menubar, roving ←/→/Home/End/type-ahead) via a thin `menubar` coordinator + Stimulus outlets; single-level submenus. 0a render test; app 0b green + AAA CI (#249) |
| menubar_menu | proven | menubar sub-component: bar item (role=menuitem, aria-haspopup) + role=menu submenu reusing the shared `menu` controller via EXTRA_STIMULUS; CSS anchor positioning; dropdown_menu item model. Covered by the menubar 0a/0b (#249) |
| table | proven | Server-rendered counterpart to `data_table` (sorting/filtering/paging are the caller's). Required caption; toolbar/header/body/footer slots; `scroll: :horizontal` wraps ONLY the `<table>` so the toolbar and pager stay pinned at phone width. Ported from the reference app, in production shape across four call sites since 2026-09-18 (#201) |
| tabs | proven | Navigation band (Wave 7) exemplar: APG tabs (automatic activation) — role=tablist/tab/tabpanel, roving tabindex, ←/→/Home/End, aria-controls/labelledby, focusable panels; slots-only API. 0a render test; app 0b green + AAA CI (#250) |
| navbar | proven | Navigation band (Wave 7): `<nav>` landmark (i18n label) + APG disclosure mobile menu (hamburger aria-expanded/controls + Escape + outside-click, target-based controller; added the missing menu panel); aria-current on active link. 0a render test; app 0b green + AAA CI (#251) |
| breadcrumb | proven | Navigation band (Wave 7): `<nav aria-label>` landmark (i18n label) + ol/li; current page aria-current=page (not a link); decorative aria-hidden separators; focus-visible links. 0a render test; app 0b green + AAA CI (#252) |
| audio | proven | Media band (fail-loud `preload` guard; native `<audio>` controls). 0a + app 0b/AAA CI green (#259) |
| video | proven | Media band (fail-loud track-`kind` guard; `<track>` captions; native controls). 0a + app 0b/AAA CI green (#259) |
| gallery | proven | Media band (`<figure>`→focusable `<button>` trigger [2.1.1]; lightbox reuses the `modal` `<dialog>` via `EXTRA_STIMULUS` — focus-trap/escape/restore; caption off text-over-image → semantic surface; `alt` required when `lightbox:`). 0b asserts open/focus-in/Escape-restore. 0a + app 0b/AAA CI green (#259) |
| carousel | proven | Media band (APG-basic ARIA: `aria-roledescription` carousel/slide + `aria-current` dots + live region; 44px prev/next + dots; compliant autoplay [pause/play + hover/focus suspend + `prefers-reduced-motion` + `aria-live` flip]; `focus-visible:ring`→`focus-ring`; **slide `min-w-full`→`w-full`+`overflow-hidden`** so wide images don't land partial; i18n). 0b asserts slide lands flush; pause/play 2.2.2 verified. 0a + app 0b/AAA CI green (#259) |
| embed | proven | Media band (i18n `unsupported` msg + per-provider iframe titles; render-time title; `bg-black` letterbox commented; **`CGI.parse`→`URI.decode_www_form`** — Ruby 4.0 removed `CGI.parse`, `watch?v=`/maps `?q=` 500'd). 0a + app 0b/AAA CI green (#259) |
| accordion | proven | Disclosure-band exemplar — box-shadow `focus-visible:ring`→AAA `focus-ring`; decorative aria-hidden chevron + corrected SVG attr keys (dead `stroke_width`→`"stroke-width"`, mirrors carousel); native webkit marker hidden; sidecar `.html.erb`→`call` (the lib's only sidecar — tabs precedent + generator guard); `**html_attrs` passthrough. 0a render test (10) + app 0b/AAA CI green (gem #38 / app #262) |
| collapsible | proven | Disclosure band (parallel fan-out) — CSS-only native `<details>`/`<summary>`; added the missing AAA `focus-ring` on the focusable summary. 0a (7) + app 0b/AAA CI green (gem #39 / app #264) |
| stepper | proven | Disclosure band — i18n status labels (`I18n.t` default:); fail-loud `coerce` on orientation + step status (mirrors indicator); **`role="img"` on the status circles so `aria-label` is legal (4.1.2)** — caught by the live-axe 0b, the 0a only checked the label was present (gem #40). 0a (11) + app 0b/AAA CI green (gem #39+#40 / app #264) |
| button_group | proven | Disclosure band — presentational `role="group"` segmented wrapper; optional `aria_label:`; formalize (0a + preview). 0a (8) + app 0b/AAA CI green (gem #39 / app #264) |
| toggle_group | proven | Disclosure band — REQUIRED accessible name (`aria_label`/`aria_labelledby`, mirrors scroll_area); fail-loud `type`; kept `role="group"` for single+multiple (items are `aria-pressed` buttons, not radios — a true radiogroup variant is deferred). 0a (12) + app 0b/AAA CI green (gem #39 / app #264) |
| sidebar | proven | Nav-remainder exemplar — `focus-ring` ×2 (toggle + items); named `<nav>` landmark (`label:`→`aria-label`, i18n default); i18n toggle. 0a (9) + app 0b/AAA CI green (gem #41 / app #265) |
| bottom_nav | proven | Nav-remainder — named `<nav>` landmark; added the missing `focus-ring` on items; `border-t`→semantic `border-border`. 0a (8) + app 0b/AAA CI green (gem #41 / app #265) |
| speed_dial | proven | Nav-remainder — `focus-ring` ×3; FAB disclosure `aria-controls` + controller-synced `aria-expanded`; i18n label; fail-loud `position`; **fixed a caller-`data:` attr-clobber that dropped the controller wiring**. 0a (12) + app 0b/AAA CI green (gem #41 / app #265) |
| mega_menu | proven | Nav-remainder — `focus-ring` ×2; disclosure aria (expanded/controls, no `aria-haspopup`); panel → named `<nav>`; documented **nav-disclosure, not `role="menu"`** (owns its `mega-menu` controller, not the shared menu). 0a (13) + app 0b/AAA CI green (gem #41 / app #265) |
| navigation_menu | proven | Nav-remainder — `focus-ring` ×3; named `<nav>` landmark; disclosure-flyout aria; fail-loud `align`; flyouts open by click, keyboard and hover; owns its `navigation-menu` controller (not the shared menu). 0a (12) + app 0b/AAA CI green (gem #41 / app #265) |
| rating | proven | Final band — raw `yellow-400` → semantic `warning-icon` token; `role="img"` + i18n value name (color-filled stars alone fail 1.1.1); decorative stars aria-hidden. 0a (12) + app 0b/AAA (gem #42 / app #266) |
| qr_code | proven | Final band — FIXED broken generation (`<%= %>` ERB in the doc comment broke the Thor template generator → bare-Ruby examples); `role="img"` + required `alt`; `bg-white`→`bg-surface`. 0a (8) + app 0b/AAA (gem #42 / app #266) |
| chart | proven | Final band — text alternative (sr-only data `<table>` + `role="img"`/aria-label, WAI complex-image pattern); fail-loud `type`; OKLCH semantic series palette; Chart.js importmap pin. 0a (13) + app 0b/AAA (gem #42 / app #266) |
| resizable | proven | Final band — `focus-ring`; APG window-splitter keyboard resize (`role=separator` + aria-valuenow/orientation + arrow/Home/End in controller, was pointer-only); fail-loud `direction`; attr-clobber fix. 0a (14) + app 0b/AAA (gem #42 / app #266) |
| command | proven | Final band — APG combobox/listbox + `aria-activedescendant` (controller); raw `bg-black`→neutral; `focus-ring`; fail-loud `size`; attr-clobber fix. 0a (16) + app 0b/AAA (gem #42 / app #266) |
| input_otp | proven | Final band — FIXED broken paste (`window.clipboardData` `ReferenceError` in controller); `focus-ring`; `role=group` + per-digit i18n labels; `inputmode=numeric`/`autocomplete=one-time-code`; fail-loud `length`. 0a (16) + app 0b/AAA (gem #42 / app #266) |
| combobox | proven | Final band — APG combobox/listbox + `aria-activedescendant` (mirrors command); `focus-ring`; fail-loud `size`; attr-clobber fix. 0a (17) + app 0b/AAA (gem #42 / app #266) |
| calendar | proven | Final band — APG date grid (`role=grid/row/gridcell` via `display:contents` to keep the CSS grid) + roving-tabindex arrow nav (controller); date aria-labels; fail-loud `weekday_start`; outside-day `muted/50`→`muted` (the opacity dimmed AAA-muted below contrast). 0a (19) + app 0b/AAA (gem #42 / app #266) |
| date_picker | proven | Final band — disclosure aria (removed a false `aria-modal`); Escape/focus-return (controller); label + format hint; fail-loud `format`; renders the hardened `calendar`. 0a (17) + app 0b/AAA (gem #42 / app #266) |
| timepicker | proven | Final band — `role=spinbutton` hour/minute/AM-PM (chosen over listbox); `focus-ring` ×3; disclosure aria; fail-loud `format`; attr-clobber fix. 0a (23) + app 0b/AAA (gem #42 / app #266) |
| wysiwyg | proven | Rich-text field for forms that take no files (reworked 2026-12-30): works with Trix and Lexxy; an unknown `adapter` raises. With Trix, a `toolbar` of 44px buttons for the keyboard and a labelled box for a link's address, all in theme colours. With Lexxy, its own toolbar. Text typed in stays through a page refresh. 0a + browser lane with the real Trix; app 0b/AAA with both editors — app #2879. |
| toaster | proven | Stack of toasts, from the page or a `toaster:add` event (reworked 2026-12-30): the live regions are there first, and a toast goes in after them; tinted signal tokens; 44px dismiss button with `focus-ring`; an unknown `severity` raises. The reference app shows its flashes with `shared/_toasts` instead. 0a + browser lane; app 0b/AAA at every severity — app #2871. |
| form_draft | proven | encrypted localStorage form-draft recovery (notice partial + form-mounted controller). 0a render test; app 0b/AAA and keyboard — app #2810. |
| form_builder | proven | UI::FormBuilder (v0.10.0, B1): wrapped inputs wired to ActiveModel::Errors, aria-only required contract. Not a ViewComponent (render tests via the NOT_A_VIEWCOMPONENT carve-out). App still routes through its TailwindFormBuilder adapter (adoption handoff D1). App 0b/AAA and keyboard — app #2810. |
| error_summary | proven | focusable autofocused error summary (v0.10.0, B1 sibling); unlinked: opt-out + anchor contract (#121/#126). 0a render test; app 0b/AAA and keyboard — app #2810. |
| copy | proven | Copy-to-clipboard field (2026-09-01): readonly `input` value with a real label, `[:outline, :neutral]` trigger, polite (copied) + assertive (failed) regions present from first render, honest failure without `execCommand`, `data-state` + `copy:copied`/`copy:failed` hooks. 0a + browser lane; app 0b/AAA and keyboard — app #2810. |
| fieldset | proven | Native `<fieldset>` + `<legend>` (2026-12-22): blank legend and unknown `legend_size:` raise; hint and error linked by `aria-describedby`, error first; native `disabled`. 0a + browser lane; app 0b/AAA — app #2633. |
| field_group | proven | Spacing wrapper (2026-12-22): even space between fields, fieldsets and separators; no role. 0a; app 0b/AAA — app #2633. |
| input_group | proven | One border and focus outline around a control and its `leading`/`trailing` parts (2026-12-22): `input_attrs` links added text to the control; error and disabled states survive forced colors. 0a; app 0b/AAA and keyboard — app #2633. |
| link | proven | Underlined text link (2026-12-22): `external:` shows an icon, says "(opens in a new tab)" to screen readers and keeps the caller's `rel`; `focus-ring`; no 44px box, because inline links are exempt. 0a; app 0b/AAA — app #2633. |
| metadata_list | proven | Facts about one record (2026-12-22): real `<dl>` with each pair in a `<div>`; one column on a phone; an empty value shows a dash that reads as "None". 0a; app 0b/AAA — app #2633. |
| stat | proven | Headline number (2026-12-22): direction is a visible word and separate from sentiment; no heading element. Good and bad differ by icon and hidden word as well as color. 0a; app 0b/AAA — app #2633. |
| meter | proven | Amount in a range (2026-12-22): `role="meter"` named by its visible label; value always written out and clamped with the fill; system colors in forced colors mode. 0a; app 0b/AAA — app #2633. |
| sparkline | proven | Inline SVG trend (2026-12-22): named image with a `label:`, hidden without one; empty, single, equal, negative and very large values draw without NaN. 0a; app 0b/AAA — app #2633. |
| sensitive_input | proven | Masked field for a secret (2026-12-25): a real label or an `aria-label`; `type:` can't be overridden; no spelling check; `input` supplies the error state, the 44px height and `focus-ring`. 0a; app 0b/AAA and keyboard — app #2803. |
| tag_group | proven | Removable tags (2026-12-25): a named group with a real list; one hidden field per tag and one blank, so removing them all is saved; a blank label or value and a repeated value raise. 0a; app 0b/AAA and keyboard — app #2803. |
| autocomplete | proven | Text field with suggestions (2026-12-25): any text is sent, so there is no hidden value; an option with a value behind it raises and names `combobox`; `input` supplies the error state, the 44px height and `focus-ring`. 0a; app 0b/AAA and keyboard — app #2803. |
| toolbar | proven | Named group of controls (2026-12-25): `role="toolbar"` needs a label; blank label and unknown `orientation:` raise. One Tab stop that skips disabled and hidden controls and survives a refresh; arrows, Home and End move; a text box keeps its arrows until its edge. 0a + browser lane; app 0b/AAA and keyboard — app #2803. |
| tree | proven | Nested list (2026-12-25): `role="tree"` with level, position and set size on every item; ids come from the labels, so a refresh finds each item again; every item is there to read without JavaScript. The APG keys and type-ahead, one Tab stop, and what is open survives a refresh. 0a + browser lane; app 0b/AAA and keyboard — app #2803. |
| toast_trigger | proven | Button that shows a toast already in the page (2026-12-25): a `button` with the ids of a `<template>` and a region; blank ids and a button with no name raise. The toast stays through a page refresh. In development, a missing template or region is logged. 0a + browser lane; app 0b/AAA and keyboard — app #2803. |
| deferred | proven | Part of a page that loads later (2026-12-25): a Turbo Frame with a skeleton or your own placeholder; without JavaScript, a link to the address. Loading is said once; any failed or frameless answer shows a message and "Try again", which asks the first address; what loaded survives a refresh. 0a + browser lane; app 0b/AAA and keyboard — app #2803. |
| code_block | proven | Code to read, scroll and copy (2026-12-26): always escaped; a named group that is always a Tab stop, with `focus-ring`; left to right on any page; `nil` raises. 0a + browser lane; app 0b/AAA and keyboard — app #2817. |
| markdown | proven | Text from strangers (2026-12-26): CommonMarker's output is built again from our own list of elements, with no attribute copied; links are checked, images never load, limits stop slow text. Without the gem, escaped paragraphs. 0a + browser lane; app 0b/AAA and keyboard — app #2817. |
| quote | hardened | A passage people can quote in a comment or reply (2026-12-31): a button for the whole passage or the selected part, and one beside the selection for the mouse. Only text is taken, never HTML. Goes in a textarea, Trix or Lexxy; a blank `to:` or an empty passage raises. 0a + browser lane with the real Trix; Lexxy, contrast and placing need the app. |

**Hardening program COMPLETE** — every component but `quote`, which is new, is `proven` (0a + app 0b/AAA). The table has 105 rows; one is the `menubar_menu` sub-component, so the generator catalog itself is 104.

**Sibling templates to copy:** `alert` is the canonical Wave 1 reference. Copy its render test
(`test/render/alert_render_test.rb`), template-backed preview, and — for 0b — its preview-host
axe-AAA system spec shape (`spec/system/ui/alert_component_spec.rb` in the app: visit the preview
URL, scope axe to the component subtree by role, assert `axe_clean_in_both_themes?` with **no**
color-contrast exclude). `button` predates the preview-host 0b convention (its 0b was proven via
in-page adoption), so follow `alert` for the system-spec pattern, not `button`.
