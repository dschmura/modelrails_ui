# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.32.0] - 2027-01-01

Drafts for forms: one setting turns them on, and a draft is no longer lost when someone's session ended before they sent the form. Nothing breaks. If you have `form_draft`, take its new copy:

```bash
rails g modelrails_ui:add form_draft
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit. Then add the short concern from [its page](docs/components/form_draft.md#when-your-app-sends-someone-elsewhere-first), which the lost-draft fix needs.

### Added

- `form_draft`: one setting turns drafts on for a form, `data: form_draft`, in place of the list of actions. Forms that have the list keep working.

### Fixed

- `form_draft`: a draft is kept when someone's session ended before they sent the form. It was deleted, and what they wrote was lost.

## [0.31.0] - 2026-12-31

A new component, `quote`. A file input can show the chosen images and take a pasted file, and a hover card can load its content when it opens. Nothing breaks, but every hover card now waits a moment before the mouse opens it. Take the new copies of the ones you have:

```bash
rails g modelrails_ui:add autocomplete command deferred file_input hover_card popover tooltip wysiwyg
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit. To get the new component:

```bash
rails g modelrails_ui:add quote
```

### Added

- `quote`: people can quote a text, or the part they selected, in a field on the same page. It works with a `<textarea>`, Trix and Lexxy.
- `file_input`: `preview: true` shows each chosen image, with a button to remove it. If your app has a content security policy, allow `:blob` in `img_src`.
- `file_input`: `paste: true` takes a pasted file, such as a screenshot.
- `hover_card`: `src:` loads the content when the card first opens. It uses `deferred`, `skeleton` and `button`, and `add` copies the ones you don't have.

### Changed

- `hover_card`: the mouse has to rest on the trigger for 300 ms before the card opens, so cards don't flash as it crosses a list. The keyboard still opens it at once.
- `wysiwyg`: the buttons of the Trix toolbar follow `--form-input-height`. They were always 44px high, which is still the default.

### Fixed

- `deferred`: a part that the server refused could say "loading" forever. It now shows its message and "Try again".
- `autocomplete`: with a list long enough to scroll, one Tab leaves the field. It took two.
- `command`: in Firefox, a list long enough to scroll is no longer a Tab stop of its own.
- `hover_card`: in Firefox, the card could close while focus was in it, after Escape closed a popover inside it.

## [0.30.1] - 2026-12-30

Two fixes for `wysiwyg` with Trix. Nothing breaks, and Lexxy isn't affected. Take the new copy if you have it:

```bash
rails g modelrails_ui:add wysiwyg
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit.

### Fixed

- `wysiwyg`: in a dark theme, a wrong link address and the words a link is for can be read. The placeholder can be read in both themes.
- `wysiwyg`: lists show their bullets and numbers in the editor, and links are underlined.

## [0.30.0] - 2026-12-30

`wysiwyg` works with Lexxy and Trix, and its Trix toolbar works from the keyboard. It no longer works with Quill. If you don't use `wysiwyg`, nothing breaks. Take the new copies of the ones you have:

```bash
rails g modelrails_ui:add toaster wysiwyg
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit.

### Breaking

Your copies keep working until you run `add` again.

- `wysiwyg`: `adapter: :quill` is gone, and `height:`, which only Quill used, went with it. Both raise `ArgumentError`. Use `adapter: :lexxy` or `:trix`. Quill saves every list as an `<ol>`, with the kind in `data-list`, so check saved bullet lists before you switch.
- `wysiwyg`: `id:` goes on the editor, so a `<label for>` finds it. It went on the wrapper `<div>`.

### Added

- `wysiwyg`: `adapter: :lexxy`, for the `lexxy` gem.
- `wysiwyg`: `describedby:`, `invalid:` and `required:`, so `**f.input_attrs` from `form_field` works as it does with other fields.

### Changed

- `wysiwyg`: with Trix, it needs `toolbar`, `button`, `input` and `label`. `add` copies them too.
- `wysiwyg`: it refuses files. A dropped file used to look attached but was never sent. When people need to add files, use Rails' `rich_text_area`.

### Fixed

- `wysiwyg`, with Trix:
  - The formatting buttons work with Enter and Space, and with the usual shortcuts. The toolbar is one Tab stop, and the arrow keys move inside it.
  - Each button says whether it is on. They always said they were off.
  - The link button asks for an address. It had nowhere to type one.
  - `toolbar: false` leaves out Trix's own toolbar too.
  - What someone has typed stays when the page refreshes itself.
  - The buttons are at least 44px. They were 36px.
- `toaster`: toasts that a page arrives with join the live region after it loads, because screen readers read what is added to one, not what it arrives with.
- `toaster`: a toast added with `toaster:add` has its icon, and its "Dismiss" button is translated.

## [0.29.4] - 2026-12-29

Fixes for eight components, and a clearer promise about constants. Nothing breaks. Take the new copies of the ones you have:

```bash
rails g modelrails_ui:add carousel chart command deferred dialog embed mega_menu scroll_area
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit. In `alert`, `badge`, `button` and `toggle` only comments changed.

### Added

- `dialog`: the shared `_modal` partial takes `role: :alertdialog`.

### Changed

- `chart` and `embed`: the legend's buttons and the link to a post follow `--form-input-height`, like your other controls. The default height is the same.
- `command`: the search row draws its outline with `focus-within`. It looks the same.
- `chart`: the setup advice is now `bin/importmap pin chart.js`. A strict Content Security Policy blocks the CDN address it named before.
- The [versioning promise](docs/versioning.md#constants-you-can-use) covers the constants our pages show, such as `UI::TableComponent::TH`. Renaming or removing one is a breaking change.

### Fixed

- `carousel`: moving focus to a control near the edge no longer slides the row out of line.
- `deferred`: a section no longer stays blank when the app answers with the page itself before the controller has started. It shows its message and "Try again".
- `mega_menu`: links are at least 44px tall. One with only a title was shorter.
- `scroll_area`: a visually hidden label inside it no longer makes the page scroll sideways.

## [0.29.3] - 2026-12-28

Two fixes for `gallery`. Nothing breaks. Take the new copy:

```bash
rails g modelrails_ui:add gallery
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit.

### Fixed

- `gallery`: the window with the enlarged picture has a name for screen readers, "Enlarged image". Translate it as `ui.gallery.lightbox`, or pass `label:` when you render `LightboxComponent` yourself.
- `gallery`: the lightbox's close, previous and next icons show in dark mode. They were black on a dark surface.

## [0.29.2] - 2026-12-27

`form_draft` keeps an earlier draft until the person decides what to do with it. Nothing breaks. Take the new copy:

```bash
rails g modelrails_ui:add form_draft
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit. There is nothing to change in your forms.

### Changed

- `form_draft`: a draft on offer stays until the person picks Recover or Discard, even if they start typing first. Typing used to replace it while the notice still offered it, so Recover gave back the new words. Until they pick, what they type is not backed up. Discard then starts backing it up, and a form the server refuses goes on offering the draft.

### Fixed

- `form_draft`: when a page refreshes itself and the app keeps the form as it is, the notice no longer appears to offer the words the form already shows.

## [0.29.1] - 2026-12-26

A fix for `form_draft`. Take the new copy:

```bash
rails g modelrails_ui:add form_draft
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit.

Then mark the fields people write in, on each form that starts empty and has choices to make, such as a role:

```erb
<%= form.text_area :note, data: { form_draft_content: "" } %>
```

Mark all of them, because words in a field without the mark are not kept on their own. A form without marks works as before, and still has the problems below.

### Fixed

- `form_draft`: a form with nothing written keeps no draft. Making a choice on an empty form was enough to offer a draft with nothing in it.
- `form_draft`: making a choice while a draft is on offer leaves the draft alone. It used to store the empty form over what people had written. Typing still replaces the draft.

## [0.29.0] - 2026-12-26

Two new components, `code_block` and `markdown`, and a fix for `error_summary`. Nothing breaks.

If you have `error_summary`, take the new copy:

```bash
rails g modelrails_ui:add error_summary
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit.

### Added

- `code_block`: code that people can read, scroll with the keyboard and copy exactly as it was written. Add the `rouge` gem for colors; without it the code is plain.
- `markdown`: text that people typed, such as a comment or a description, also from people you don't know. HTML shows as text, images never load, and a link can't run a script. Add the `commonmarker` gem (1.1 or newer) for headings, lists, links, tables and code; without it people see the text as they typed it. A very long text also shows as typed, so limit the length when you save. The limits are in `docs/components/markdown.md`.
- Neither gem is a dependency of ours. `add` tells you about them. Put them outside your `development` group, or production goes without.
- `add` knows more names: `code`, `highlight`, `pre`, `snippet`, `syntax_highlight` and `syntax_highlighter` add `code_block`; `formatted_text`, `md`, `prose`, `rich_text` and `typography` add `markdown`.
- `modelrails_ui.en.yml` has new strings for `code_block` and `markdown`. An app with its own copy of the file shows the English defaults until it adds them.

### Fixed

- `error_summary`: following an error moves the focus to its field and keeps what people typed. With Turbo 8.0.23 it loaded the page again, so the form came back empty and without its errors. Your own links to a place on the same page, such as "Skip to content", can have the same problem: give them `data-turbo="false"`.

## [0.28.1] - 2026-12-26

Three fixes. Take the new copies:

```bash
rails g modelrails_ui:add combobox date_picker deferred
```

`add` replaces your copy of each file. If you changed one, look at the diff before you commit.

### Fixed

- `deferred`: a part that the server sends back to the page it is on now says it couldn't load, with "Try again". Many apps do that for "not found" or "not allowed". It used to show its placeholder for ever, or put it over what had loaded. Take the component and its controller together, and don't strip HTML comments: the part knows its placeholder by one.
- `deferred`: a form in the part that leads back to the page now says "We can't tell if that worked", also after a save that did. Redirect to the part's own address after a save.
- `date_picker`: a date typed in a picker without an `id:` stays in the text field after a refused save, when the page refreshes itself. The field showed the old date and the form sent the new one.
- `combobox`: Tab closes the list and goes to the next field, also when the list scrolls. It used to stop on the list.

## [0.28.0] - 2026-12-25

Seven new components, 44px menu items, and one name for each option.

### Breaking

Your copies keep working until you run `add` again.

- `button`, `badge`, `alert`, `toaster`, `indicator` and `timeline` no longer take their old option names. Each raises `ArgumentError` in every environment and says what to write instead.
- `banner`: `variant: :destructive` is now `variant: :danger`, like the other components. The old name raises too.
- A `toaster:add` event with `variant` or `"destructive"` shows no toast, and logs what to write in the browser's console.
- `form_builder`: `f.password_field` starts empty, as Rails' own does. It no longer sends back a refused password or a saved secret. **A form that uses it for a saved token now shows a blank field, and saving it could overwrite the token.** Skip blank values when you save, or pass `value:`.

| Component | Old | New |
|---|---|---|
| `button` | `variant: :primary` | `variant: :solid, tone: :primary` |
| | `variant: :secondary` | `variant: :outline, tone: :neutral` |
| | `variant: :danger`, `variant: :destructive` | `variant: :solid, tone: :danger` |
| | `variant: :text_interactive` | `variant: :text, tone: :primary` |
| | `variant: :text_danger` | `variant: :text, tone: :danger` |
| `badge` | `variant: :default` | `variant: :solid, tone: :primary` |
| | `variant: :secondary` | `variant: :soft, tone: :primary` |
| | `variant: :info`, `:success`, `:warning` | `variant: :soft`, with `tone: :info`, `:success`, `:warning` |
| | `variant: :danger`, `variant: :destructive` | `variant: :soft, tone: :danger` |
| | `variant: :outline` with no tone | `variant: :outline, tone: :neutral` |
| | `variant: :ghost` with no tone | `variant: :ghost, tone: :neutral` |
| `alert` | `variant: :default` | `tone: :neutral` |
| | `variant: :info`, `:success`, `:warning`, `:danger` | `tone:` with the same value |
| | `variant: :destructive` | `tone: :danger` |
| `toaster` (a toast) | `variant:` with any value | `severity:` with the same value |
| | `severity: :destructive`, `variant: :destructive` | `severity: :danger` |
| `toaster:add` event | `variant`, `"destructive"` | `severity`, `"danger"` |
| `indicator` | `variant: :destructive` | `variant: :danger` |
| `timeline` (an item) | `variant: :destructive` | `variant: :danger` |
| `banner` | `variant: :destructive` | `variant: :danger`, new in this version |

### Upgrade

- **`banner`:** take the new copy and change its calls in the same commit. An older banner doesn't know `danger`.
- **The other six:** the new names have worked since 0.3.0. Change your calls first, and take the new copies afterwards.

The errors are raised in production too, so a call you miss breaks its page there. That includes:

- a shape with a tone it never had, such as `variant: :outline, tone: :danger` on a badge or `variant: :text, tone: :neutral` on a button. The tone used to be ignored.
- any `variant:` on an alert or a toast, even `nil` or a value that never existed.

Find the calls to change:

```bash
grep -rnwE 'variant|destructive' app lib test spec --exclude='*.css' | grep -vE 'variant: :(solid, tone: :(primary|danger)|outline, tone: :neutral|ghost, tone: :neutral|link, tone: :primary|text, tone: :(primary|danger)|soft, tone: :[a-z]+)\b'
```

- Add your other folders after `spec`: `config`, `engines`, or wherever else you have Ruby or views.
- The second half hides calls that are already right. It also hides a line with a right call and an old one. Run the first half alone to see every line.
- It can't show a name that comes from a YAML file or the database. Check those by hand.
- When a call takes two lines, look above for the component's name.
- Skip hits inside our own components in `app/components/ui/`, and calls to `empty_state`, `device_mockup` and `list_group_item`. Their `variant:` has no old names.

Then take the new copies; leave out the ones you don't have:

```bash
rails g modelrails_ui:add button badge alert toaster indicator timeline banner form_builder command speed_dial navigation_menu navbar popover tooltip hover_card dropdown_menu context_menu menubar combobox calendar date_picker rating_input form_draft
```

`form_builder` installs `sensitive_input` too.

`add` replaces your copy of each file. If you changed one, look at the diff before you commit.

Our Lookbook previews use the old names too. If you never changed them, run the Lookbook generator again. If you did, change the names by hand: the generator also replaces your own scenarios, `component_preview.html.erb` and the Lookbook initializer.

### Added

- `sensitive_input`: a masked field for a password, a token or an API key, with a button that shows what is in it. `copyable: true` adds a button that copies the value without showing it. The field is masked again when its form is sent and when the person leaves the page, and what was typed is gone after the Back button. A `form_draft` never keeps a secret, even one on the screen.
- `form_builder`: `f.password_field :password, reveal: true` adds the Show button. The page never gets a password back, saved or refused, and `value:` raises `ArgumentError`.
- `tag_group`: what is chosen already, as a list of tags with a Remove button each. Each tag sends its value in a hidden `name[]` field. The group also sends one blank value, so that removing every tag is saved; drop the blank one unless you assign to `*_ids=`. Removing a tag sends `change` and `tag-group:removed`.
- `autocomplete`: a text field that suggests answers and accepts any text. Use `combobox` when the answer must come from the list.
- `toolbar`: a named group of buttons, toggles and inputs. It is one Tab stop, with arrow keys inside.
- `tree`: a nested list for things like folders and pages, with arrow keys and type-ahead. What someone opened stays open when the page refreshes itself, even when a label changes. Without JavaScript everything is open.
- `deferred`: a part of a page that loads after the rest. It announces that it is loading, and shows a message and a "Try again" button when it can't. What someone typed in it stays when the page refreshes itself, until they save it.
- `toast_trigger`: a button that shows a toast already written in the page, in `toaster` or in your own live region.
- `modelrails_ui.en.yml` has new strings for `sensitive_input`, `tag_group`, `autocomplete` and `deferred`. An app with its own copy of the file shows the English defaults until it adds them.

### Changed

These fixes change how something looks or behaves. Check them after you upgrade:

- `dropdown_menu`, `context_menu` and `menubar`: items are at least 44px high, and so are the buttons on a menubar. They were 32px, so a menu is about a third longer. One that doesn't fit in the window scrolls.
- `command` and `combobox`: items and options are at least 44px high; they were 32px. The lists keep their height, so fewer show at once. If you wrote your own classes for the palette's items, add `min-h-input`.
- `dropdown_menu`, `context_menu`, `menubar` and `command`: a `min-h-*` class of yours on an item no longer changes its height. Use `h-*` for a taller one.
- `command`: the search field is 44px high, so its row is about 5px taller.
- `speed_dial`: the actions are at least 44px high; they were 38px. A long label that wraps starts at the same edge in a link and in a button.
- `dropdown_menu`, `context_menu` and `menubar`: a `controller` or `action` in the `data:` you pass to the menu, the bar or one of its menus runs after the component's own. It used to replace it. If you replaced it to keep a menu open on a click outside, that menu closes again.
- The Lookbook scenarios have the new names: alert `destructive` is `danger`, button `secondary` is `outline`, and button `text_interactive` is `text`. Badge `destructive` is gone. Change the address in a test that visits one.

### Fixed

- `popover`, `tooltip` and `hover_card`: a `controller` or `action` in the `data:` you pass runs after the component's own. It was dropped, and a `"data-action"` attribute broke the component.
- `dropdown_menu`, `context_menu`, `menubar` and `popover`: Escape closes one layer at a time, wherever focus is: a submenu, the menu or popover, then the dialog around it.
- `dropdown_menu`, `context_menu` and `menubar`: Escape dismisses a tooltip under the mouse and leaves the menu open. Take `menu_controller.js` and `submenu_controller.js` together.
- `dropdown_menu`: a submenu the mouse opened closes when focus moves to another item.
- `dropdown_menu`, `context_menu` and `menubar`: a long menu stays in the window and scrolls, near the window's edges too. It used to be cut off. Scrolling past its end doesn't scroll the page.
- `dropdown_menu`: a long submenu scrolls, and opens upwards when there is more room there. In a narrow window with no room beside the menu it is still cut off. In a browser without CSS anchor positioning it opens under its item; the menu used to hide it.
- `command` and `combobox`: the last item can be reached in a short window.
- `navbar`: Escape closes a tooltip under the mouse or a dialog on top before the mobile menu.
- `navigation_menu`: the first click below an open flyout works in browsers without CSS anchor positioning.
- `hover_card`: the card stays while a popover, menu or picker opened in it is open.
- `combobox`: Escape closes only the list, not the dialog, popover or flyout around it. The option the arrow keys are on has an outline. Holding Enter picks an option and doesn't send the form.
- `combobox`: typing after a choice opens the list again. It stayed closed, so the matches were hidden.
- `calendar`, `date_picker` and `rating_input`: a choice made while the form is saving, or refused with errors, stays when the page refreshes itself. Inside a `<turbo-frame>` it is still lost.
- `form_draft`: drafts are still kept after a form saves and stays on the page.
- The button examples on six pages raised an error when you copied them.

## [0.27.2] - 2026-12-24

Fixes for using components from the keyboard, and for pages that refresh themselves.

An app that upgrades keeps its own copies until it copies them again. This copies every component fixed below; leave out the ones you don't have:

```bash
rails g modelrails_ui:add dropdown_menu context_menu menubar command navigation_menu mega_menu navbar speed_dial popover tooltip hover_card date_picker calendar timepicker carousel gallery chart embed toaster banner rating_input wysiwyg file_input
```

### Changed

These fixes change how something looks or behaves. Check them after you upgrade:

- `dropdown_menu`, `context_menu` and `menubar`: an action you give an item runs after the menu's own, so the menu closes. If you replaced it to keep the menu open, add `:capture:stop` to your action.
- `gallery`: with `lightbox: false`, captions always show, over the bottom of the picture. A picture's button is named with its caption too, "Enlarge City street, Downtown". Update a test that finds it by its whole name.
- `chart`: the legend is a row of real buttons that hide and show a series from the keyboard. One row makes a chart 48px taller, and each further row 44px. In a fixed height the drawing gets smaller, to three fifths at least, and a longer legend scrolls. A legend with settings beyond `display` and a top or bottom position stays as Chart.js draws it, for the mouse only.
- `chart`: `sr-only` is on a box around the hidden table. Look for `.sr-only > table` in a test that looked for `table.sr-only`.
- `speed_dial`: its actions stay on the screen at every position, and a long label wraps. At `:bottom_center` they are centred over the button.
- `mega_menu`: its button no longer has `aria-haspopup`, which announced a menu. A test that finds the button by it needs `aria-expanded` instead.
- `wysiwyg` with `adapter: :quill`: Tab and Shift+Tab leave the editor. They no longer indent; the toolbar has two new buttons for lists. With `toolbar: false` there is no way to indent.

### Fixed

- `dropdown_menu`: choosing a submenu item closes the whole menu and returns focus to its button. Home, End and typing a letter move in the submenu that has focus. A `data:` on a submenu's entry or its items is kept.
- `dropdown_menu`, `context_menu` and `menubar`: Space follows an item that is a link.
- `context_menu`: Enter, Space, Down and Up open the menu at its region, and it stays inside the window, also after a right-click near the edge.
- `menubar`: Tab still reaches the bar after a Turbo Stream replaces or removes a menu.
- `command`: Ctrl+K or Cmd+K opens one palette when a page has several. Tab stays in the open palette, closing it returns focus to what had it before, and its search field shows a focus outline. Escape closes one layer at a time when a palette and a dialog are both open.
- `command`: the documented example has the `data-command-value` that searching needs. If you copied the example, add it to your items.
- `mega_menu`, `speed_dial` and `timepicker`: Escape closes them.
- `mega_menu`, `speed_dial`, `navbar`, `popover`, `date_picker` and `timepicker`: tabbing out closes them.
- `popover` and `date_picker`: one Escape closes only them, not the flyout or dialog they are in.
- `popover`: clicking away leaves focus where the click put it, and a click in a dialog on top leaves the popover open.
- `tooltip` and `hover_card`: Escape closes one the mouse opened, wherever focus is.
- `hover_card`: the mouse passing over it no longer closes it while it is in use from the keyboard.
- `speed_dial`: Tab goes from the button into its actions, which now come after the button in the markup.
- `timepicker`: its popover no longer has `aria-modal`, because the page behind it stays usable.
- `navigation_menu`: a flyout still closes when the mouse or focus moves away after an open dialog in it was removed from the page.
- `carousel`: Pause holds until Play is pressed, and autoplay stays stopped while the mouse is over it or focus is inside it. With Reduce Motion on, the button says Play and plays the slides; it said Pause and did nothing.
- `carousel`: Tab and screen readers reach only the slides in view. After the Back button, the position agrees with the slide shown.
- `gallery`: a caption shows on keyboard focus as on hover, and the lightbox shows the caption of a single picture. If you render `LightboxComponent` yourself for one picture, pass `caption: true`.
- `chart`: a page that refreshes itself moves the drawing to the new numbers and keeps hidden series hidden. A chart in a fixed height no longer goes blank.
- `chart`: with Reduce Motion on, the drawing and the tooltip appear at once. This overrides your own `animation` options for those readers.
- `chart`: the hidden table no longer makes a narrow page scroll sideways when there are many series.
- `embed`: an X post's link says "Post on X", or your `title:`, until X's script draws the post.
- `wysiwyg` with `adapter: :quill`: a saved `<ul>` list loads. With Quill 2 it loaded as an empty editor, and typing replaced it.
- `toaster`: a toast stays while the mouse, a finger or focus is on it. Dismissing one with the keyboard moves focus to the next one, or back to where it was. One that arrives when the page refreshes itself shows.
- `banner`: dismissing it with the keyboard keeps your place, so Tab goes on to what comes after it.
- `rating_input`: choosing with Enter or Space fills the stars and marks the chosen one. A rating chosen but not saved stays when the page refreshes itself. Take the component and the controller together.
- `file_input` with `show_selection: true`: the names of chosen files stay when the page refreshes itself.
- `calendar` with `name:`: a picked date stays when the page refreshes itself, until its form is sent or `min:` or `max:` rule it out.
- `date_picker`: a date typed or picked but not saved stays when the page refreshes itself, by the same rule. Before, the server's date replaced it.
- `date_picker`: a form's Reset button also puts back the date the form sends, not only the text.
- The `dialog`, `drawer` and `sheet` pages name the controller they share, `modal_controller.js`.

## [0.27.1] - 2026-12-23

Fixes for pages that refresh themselves, the Back button, the keyboard and focus outlines.

An app that upgrades keeps its own copies until it copies them again. This copies every component fixed below; leave out the ones you don't have:

```bash
rails g modelrails_ui:add dialog sheet drawer gallery calendar date_picker timepicker data_table combobox carousel banner popover dropdown_menu context_menu menubar navbar speed_dial navigation_menu mega_menu hover_card list_group table resizable form_draft
```

### Added

- `docs/versioning.md` says what counts as a breaking change, what each kind of release may contain, and how to update a component you have copied.

### Changed

- The README's install line names the current version. It still said v0.16.0.
- The examples in `docs/customization.md` match the components and tokens as they are now.

### Fixed

- `dialog`, `sheet` and `drawer`: an open one with a fixed `id:` stays open, with focus where it was. Before, it vanished and left the whole page dead to clicks and keys. It closes when a form inside it saves and redirects the page. Copy `gallery` again too: it shares their controller, and without its update a refresh leaves an open lightbox blank.
- `gallery`: an open lightbox keeps its picture, caption and counter. If that picture is gone, the next one shows; if none are left, it closes.
- `calendar`: the month you turned to stays, and the days, their names and the pressed day agree.
- `calendar`: focus on a day that becomes disabled moves to one you can pick, or to the button that leads back to one. It was lost.
- `calendar`: a `data:` of your own adds to its controller and can't replace its month or selection.
- `date_picker`: the pressed day follows the field when you type or clear a date, with or without a refresh.
- `date_picker`: the calendar opens on the month of its date, typed or picked. Without one it opens on the nearest month `min:` and `max:` allow. It always opened on the current month.
- `date_picker` and `timepicker`: one click opens a popover that a refresh closed. It took two. The new `date_picker` needs the new `calendar`.
- `data_table`: the sort, the search text and the page stay, and new rows are sorted and filtered in. A third click on a sorted column now returns the rows to their original order.
- `combobox`: an open list stays open with the typed text and the active option, and the text, the marked option and the submitted value agree.
- `carousel`: the slide, the dots, the pause button and the spoken position stay in step.
- `banner`: a dismissed one stays dismissed until its message changes. It is now hidden, not removed from the page.
- `popover`, `dropdown_menu`, `context_menu` and `menubar`: one click opens a panel that a refresh closed, in an app that keeps browser-changed attributes through a refresh. It took two, and the button still said open.
- `popover`, `dropdown_menu`, `context_menu` and `menubar`: one that an app keeps open through a refresh closes again with Escape or a click elsewhere. It could stay open for good.
- `menubar`: Tab still reaches it after a refresh. It dropped out of the tab order.
- `navbar`, `speed_dial` and `navigation_menu`: the button says its panel is closed after a refresh closed it, in an app that keeps browser-changed attributes. It still said open.
- `popover`, `dropdown_menu`, `context_menu`, `menubar`, `mega_menu`, `navigation_menu`, `date_picker` and `timepicker`: a panel left open by leaving the page is closed when you come back with the Back button, and opens again in one go. It was invisible while its button said open.
- `hover_card`: one no longer comes back open with the Back button.
- `navigation_menu`: the keyboard can open a flyout. Enter, Space and a click or tap open and close it, Tab goes into its links, Escape closes it from anywhere on the page, after any dialog or `dropdown_menu` open on top, and moving focus away closes it. It opened only on hover. Opening one closes any other, except one behind an open dialog. Take the component and the controller together. If you changed either file, merge the new version into yours: with only one of the two, a flyout still opens on hover but not with the keyboard, and a tap may not hold it open.
- `navigation_menu`: the flyout button no longer has `aria-haspopup`, which announced a menu that isn't there. Update any test that looks for it.
- `navigation_menu`: a `data:` on an entry with a flyout adds to its button's wiring and can't replace it.
- `list_group`: a focused row shows its whole outline. The group cut it off, and a group with one row showed almost none. Something of yours that fills a row to its edge now has to round its own corners.
- `table`, `data_table`, `carousel` and `resizable`: the focus outline shows whole on a table's sideways scroll area and header links, a sort button, a slide's dot and the resize handle. It was cut off, and the scroll area showed none.
- `form_draft`: Recover and Discard keep focus in the form when it has no ordinary field, such as one with only a rich-text editor. It was lost.
- `add menubar` also installs the `menu` controller its menus need. Alone, it left them unable to open. Nothing to copy again if your menus open.
- `add date_picker` also installs `calendar`, and `add form_field` also installs `label`, which they need to render. One you already have is left alone, so nothing to copy again.

### Removed

- `ROADMAP.md` and `MODELRAILS_STATUS.md`, which were out of date. `COMPONENT_STATUS.md` lists every component and how far it has been tested.

## [0.27.0] - 2026-12-23

Eight new components, and a way to build or request one that is missing. An app
that upgrades keeps the components it has until it runs `modelrails_ui:add` again.

### Added

- `link`: an underlined text link that can open a new tab, with an icon and hidden text that say so.
- `metadata_list`: labels and values about one thing, in a real `<dl>`.
- `stat`: a headline number, with how it changed written in words.
- `meter`: an amount within a range, such as storage used.
- `sparkline`: a small trend line in inline SVG, with no JavaScript.
- `add`, `list` and the gem's own `ui()` know other libraries' names for our components: `field` points you to `form_field`.
- `rails g modelrails_ui:new_component price_tag` starts a component of your own: the component, a Lookbook preview, a component spec and a system spec.
- `CONTRIBUTING.md` says how to build a component, and a new issue form requests one.
- `fieldset`, `field_group` and `input_group`: a named group of fields, even spacing between fields, and a control with text, an icon or a button attached.
- `separator` takes `label:`, for a divider with text in the middle.
- The form builder wraps `time_field` and `datetime_field` (also `datetime_local_field`). They show hours and minutes, and seconds only when the value has some; `include_seconds:` decides it for you.

### Changed

- An unknown component name now gets another name for it, a spelling guess with links to request or build it, or the links alone. `add` no longer prints every supported name.
- The `ui` helper that `install` writes now says what to do about an unknown name. It still raises `NameError`. `install` keeps an existing `app/helpers/ui_helper.rb`, so an installed app keeps its old one.

### Fixed

- `switch` renders one label, not two. The label now wraps the switch and its text, and has no `for`. A switch without `label:` renders no `<label>`, so a `form_field` label or an `aria-label` is its only name. In forced colors, on and off no longer look the same: the thumb shows, and the track fills when on. Run `rails g modelrails_ui:add switch` again to get the fix. (#281)
- `chip_group` puts `aria_label:` on the checkbox. It was on the visible text, where ARIA does not allow a name and a screen reader may ignore it. Run `rails g modelrails_ui:add chip_group` again to get the fix. (#280)
- `calendar` with `weekday_start: :monday` puts each date under its own weekday. Once its JavaScript ran, dates sat one column out. Run `rails g modelrails_ui:add calendar` again to get the fix.
- `calendar` moves its disabled days, its selected day's colour, today's outline and the muted days outside the month with the dates. After you turned the month they stayed in the same squares, so allowed days could not be picked, and the colour did not move to a newly picked day. The keyboard now stays within `min:` and `max:`. `date_picker` had this too. Run `rails g modelrails_ui:add calendar` again to get the fix.
- `calendar` with `name:` and no `selected:` submits the day picked, and a blank value until then. It submitted nothing before. Run `rails g modelrails_ui:add calendar` again to get the fix.

### Removed

- The `pagination` template and its preview, which our docs already said not to use. Use Pagy's `@pagy.series_nav`; `add pagination` now says so. A copy already in your app stays there and keeps working, but it draws focus with a ring that forced colors hides. (#270)

## [0.26.0] - 2026-11-20

A security release. No component changes how it looks or behaves, but two
requirements tighten: the gem needs Ruby 3.3 or later and ViewComponent 4.14 or
later. An app on Ruby 3.2 or an older ViewComponent upgrades those first.

### Removed

- **Ruby 3.2 is no longer supported.** It reached end of life on 2026-04-01 and gets no more security fixes. The gem now requires Ruby 3.3 or later (`required_ruby_version >= 3.3.0`), CI tests 3.3, 3.4 and 4.0, and RuboCop targets 3.3. An app still on Ruby 3.2 should stay on 0.25.x until it upgrades Ruby.

### Changed

- **Development and CI run on Ruby 4.0.10, the newest 4.0 patch release.** `.ruby-version` and `mise.toml` move from 4.0.5 to 4.0.10. The Appraisal CI jobs now ask for `"4.0"` rather than an exact version, so like the main matrix they pick up each new patch release without an edit here.
- **The gem requires ViewComponent 4.14 or later.** Earlier 4.x releases can leak slot and `with_content` state between reused component instances (GHSA-8qw7-6phv-7q6p, an incomplete fix for CVE-2026-54497), and every component here renders through ViewComponent. The runtime dependency moves from `>= 4.0` to `>= 4.14`, so Bundler will not resolve this gem alongside an affected version. An app on an older ViewComponent upgrades it when it updates this gem.

### Security

- **The development lockfile clears every known advisory.** `bundle audit` reported advisories against Rails 8.1.3.1 (one critical, in Active Storage), Rack 3.2.6, Nokogiri, Loofah, rails-html-sanitizer, Addressable, Crass and ViewComponent 4.12.0. Each moves to its patched release, Rails to 8.1.4.1. These versions only affect the gem's own development and CI. An app that uses the gem resolves its own versions and should run `bundle audit` itself.

## [0.25.0] - 2026-10-20

### Fixed

- **A time picker showing a time is named with that time.** The trigger showed "14:45" but was named only "Meeting time", which axe-core 4.14's `label-content-name-mismatch` (WCAG 2.5.3 Label in Name) now fails, and which leaves a speech-control user nothing to say. The name is now "Meeting time, 14:45", rendered and renewed by the controller on each commit. Vendored copies: re-copy `timepicker_component.rb` and `timepicker_controller.js`.
- **The sidebar stops sliding under Reduce Motion.** Its rail animated `transition-[width]` and its labels `transition-[opacity,width]` with no guard, because the motion test only knew Tailwind's named transition utilities. The test now reads arbitrary `transition-[…]` lists and counts one as motion unless every property in it only repaints (colour, opacity, shadow), so an unknown property fails safe. It went red on exactly those two strings. The rail's width transition is now `motion-safe:`, and the labels keep their fade under Reduce Motion (`motion-reduce:transition-opacity`) without the width animation. Nothing changes for anyone without Reduce Motion set.
### Changed

- **Group labels read as sentences.** The sidebar's group labels and the mega menu's column headings were `text-xs uppercase tracking-wide`: 12px, with the word shapes that let a reader take a label in at a glance removed by the capitals. They are now `text-sm font-medium` in sentence case, the label style the ModelRails playbook settled on (`standards/frontend/components.md`). Write the label in sentence case in your call site (`with_group(label: "Recent projects")`); nothing transforms it. A host that already installed either component keeps its copy until it applies the change. Pinned by a render test on each component.
- **Step descriptions read at body size.** A vertical stepper's step description was `text-xs`, 12px reading copy. It is `text-sm` now, with the step label above it still set apart by `font-medium`. Pinned by a render test. A host that already installed the stepper keeps its copy until it applies the change.
- **Panels fit the visible viewport.** The dialog and drawer capped their height at `calc(100vh - 3rem)`, the sheet at `60vh` and the gallery's lightbox image at `90vh`. `vh` counts the browser bars a phone shows and hides, so a tall panel's footer and its actions could sit behind them. All four use `dvh` now. `test/test_templates_size_by_the_visible_viewport.rb` fails on any `vh` or `h-screen` in a template, and a render test on the dialog and drawer pins the cap. A host that already installed these components keeps its copies until it applies the change.

## [0.24.0] - 2026-09-30

Reduce Motion now reaches the components, and the accessibility claim now says
what it covers. Only the first changes what anyone sees, and only for people who
have asked their OS to reduce motion.

### Changed

- **Reduce Motion stops the components moving.** The stylesheet has always said its transitions run under `motion-safe:` so that users with `prefers-reduced-motion` get instant state changes. Almost none did: twenty-six class strings across sixteen components carried a transition covering transform with no guard. Among them were rotating chevrons, the switch thumb, the floating label, rising toasts and the progress bar, which is what WCAG 2.3.3 Animation from Interactions (AAA) is about. Every utility that can move something (bare `transition`, `transition-all`, `transition-transform` and every `animate-*`) is now written `motion-safe:`. Colour, opacity and shadow fades stay bare, because they are not motion. Carousel, gallery and skeleton move from the `motion-reduce:*-none` pairing to `motion-safe:`, so there is one convention and it can be checked token by token. The toast keeps a bare `transition-opacity` under `motion-safe:transition-all`, so under Reduce Motion it fades in place and `transitionend` still fires to remove it. The spinner is exempt: its spin is the busy signal. Enforced by `test/test_motion_respects_reduced_motion.rb`. Nothing changes for anyone without Reduce Motion set. (#266)
- **The accessibility claim says what it covers.** The README said "WCAG 2.2 AAA, proven", but what was proven was contrast. It now says the library is built to WCAG 2.2 AA and held to AAA wherever a component library controls the outcome. `docs/accessibility.md` gives each of the 31 AAA criteria a status: Checked (naming the test), Held, Your app, or Gap. The gaps it records are that the toaster's 4-second auto-dismiss with no pause fails 2.2.3 No Timing, that `data_table`'s search field and the `pagination` template still draw focus with a box-shadow ring, and that 2.4.12 Focus Not Obscured (Enhanced) has no check. (#267)
- **Every component doc says when to reach for it.** Thirty-one docs lacked "When to use" and "When not to use" sections, `button`, `input`, `avatar` and `list_group` among them. All 86 now have both, and each "use X instead" names a component that has a doc. `test/test_component_docs_say_when_to_use.rb` fails on a missing or empty section, or on a `UI::…Component` the gem does not ship. (#269)

### Added

- **The focus ring proves it can be seen.** `focus-ring` is pinned against WCAG 2.4.13 Focus Appearance (AAA): a solid outline of at least 2px in `--color-interactive-focus` with a positive offset, clearing 3:1 against every surface in both themes. Values resolve through the primitive layer, so a palette remap is measured rather than assumed. Today's floor is 6.86:1, so this is a guard rather than a fix. (#265)

### Fixed

- The tooltip doc's two contradictory "Placement" paragraphs are now one. The Wave 5 floating-overlays design notes that the anchor positioning it rejected shipped in Wave 5b (#21) behind a `supports-[position-area]` check with an `absolute` fallback. (#271)

## [0.23.1] - 2026-09-23

Two fixes, both found by adopting v0.23.0 in the reference app. One of them is
a regression v0.23.0 introduced.

### Fixed

- **A disabled switch fades again.** #259 replaced the track's old invalid ring by stripping the two class names out of that line and leaving the line itself behind, so the constant carried `"peer-peer-"`. Ruby concatenates adjacent string literals and the remnant had no trailing space, so the rendered attribute contained a single token — `peer-peer-peer-disabled:opacity-50` — and `peer-disabled:opacity-50` stopped existing. **v0.23.0 ships a switch with no disabled fade.** Verified by evaluating the constant rather than reading it. Nothing caught it: the forced-colors gate asks whether something structural changes on invalid, which the new border satisfies, and the render tests assert that expected classes are present, never that nothing nonsensical is — and a phantom class generates no CSS, so it is silent. Two guards now close that: a render test pinning the fade as a whole class of its own, and `test_no_truncated_class_tokens.rb`, which fails on any class token ending in a separator. That rule is deliberately narrow rather than a full utility grammar — it is exactly the shape a find/replace remnant leaves, which keeps it free of false positives across ~90 templates. Closes #263.

- **The draft serializer stops counting another control's internals.** `serializeForm` walked `form.querySelectorAll("[name]")`, which reaches *inside* other named controls — so a rich-text editor's own toolbar (Lexxy's code-language `<select>`) was saved as if it were one of the host form's fields. The restored-field count then read high: a user who filled two fields was told "3 fields updated" in the live region they rely on to know whether their work came back. A named control inside another named control now belongs to that control. In ordinary Rails markup the rule cannot fire — `input` is void and `select` contains `option`s, which carry no name. **The behavioural proof lives downstream**, as with every JS change here: this repo has no JavaScript harness, and modelrails_base drives this controller against a real Lexxy editor. Closes #262.

## [0.23.0] - 2026-09-22

Five fixes, all found by running the suite in the reference app rather than by
reading this library. Two change nothing a user sees; the rest change how every
form control's invalid state, every signal chip's edge and every dismiss
control are drawn, because none of them was doing the job it looked like it was
doing.

### Fixed

- **Dismiss controls tint on hover instead of fading.** The banner's and the toaster's close buttons used `hover:opacity-80`. Unlike the host-side controls this came from, these are **icon-only**, so they answer to the 3:1 non-text floor and never failed AAA — the honest distinction, and the reason this is the gem's half of the same report rather than the same bug. What applies is the rule already written beside `.btn-text-icon`: an opacity fade reads as **disabled**, which is the opposite of what a dismiss control does, and on a tinted chip it drags the icon toward the surface behind it — the one direction that loses contrast, on the control most likely to be clicked in a hurry. The hover is now a surface tint keyed by variant (banner) and severity (toaster), because the ground differs per tone. `test_dismiss_controls_tint.rb` pins that no template dims a control on hover and that the toaster's **two copies** — the server-rendered component and the client-built one — agree on the mapping, since they render the same control and have drifted before. Closes #256.

- **Signal chip borders carry the chip's edge.** A tinted chip — alert, banner, toast, badge, error summary — has a fill measuring **~1.06:1 against the page**, so the border is the only thing giving it a boundary. It measured **1.40&ndash;1.92:1** in light and **2.12&ndash;2.71:1** in dark, against a 3:1 non-text floor, in all four tones and both themes. The fill cannot rescue it: the darkest tint that still holds its text at 7:1 reaches only **1.09&ndash;1.29:1** against the page, so AAA text and a visible fill are mutually exclusive on a chip and the edge does it or nobody does. All eight `-border` values move — hue and chroma unchanged, lightness repositioned — each solved against the **worst ground in its theme** (`surface` in light, `surface-raised` in dark), landing at 3.10&ndash;3.12:1. Chips look outlined now rather than almost-borderless; nothing else moves, because #258 had already taken every load-bearing use of `-border` off it. `test_signal_border_contrast.rb` reads the values out of the shipped stylesheet and computes the ratios, because nothing else can see this: axe measures text only, and the render tests assert class names rather than values. Closes #257.

- **The invalid state survives forced-colors mode.** It was carried by `aria-invalid:ring-2 ring-danger` — a box-shadow, which is not painted in forced-colors/High-Contrast. This library already rules that way for FOCUS ("an offset outline, never a box-shadow ring … vanishes in forced-colors mode"); validity was never held to it. **`range` and `switch` showed no invalid state at all there**, and nine more degraded to `danger-border`, a ~red-300 edge measuring **1.92:1 on white** against a 3:1 non-text floor. Three components — `input`, `input_otp`, `textarea` — already did it right with `border-danger`, so the fix was an internal precedent, not a new idea. Every invalid state is now a **border width change** (`border-2 border-danger`). The width is the half that matters: forced-colors repaints every border, so a colour swap alone leaves valid and invalid identical there — which is why this is not simply "darken the token". `range` puts its edge on the track (its own box is transparent) and `switch` thickens the track's existing border. `test_invalid_ring_width.rb` is **replaced** by `test_invalid_state_survives_forced_colors.rb`: the old gate pinned that every invalid ring colour had a ring width — a real bug twice (#112, #122) — and can no longer fail now that no invalid state uses a ring. The new gate pins both that no ring carries the state and that something structural changes, and pins its own population so a component cannot pass by dropping its invalid styling instead of fixing it. Closes #258.

- Previews render their fixtures locally instead of fetching from four third parties. Six previews loaded a real Vimeo video, a real OpenStreetMap embed, a live QR generator and a live avatar service — and the generator vendors those into every consuming app, where a system spec audits each preview for accessibility. So every suite run in every downstream app, and every fork of it, reached out to four third-party hosts. Nothing declared that, and the suite could not run offline. Downstream it also made the iframe spec intermittently red, at **one failure in three runs** on an idle machine and every run under load. The mechanism is narrower than "the network is flaky": the fetch succeeds, and the consuming app's CSP is not involved (Lookbook previews do not carry it), but computing *visibility* across a loaded cross-origin document can error — so Capybara reports a node that matched the selector and not the visibility filter. The replacements are `data:` URIs: same document, no network, no cross-origin boundary. What each preview demonstrates is unchanged. **`EmbedComponent` is deliberately untouched** — it builds `player.vimeo.com` URLs from a caller-supplied id, which is the component doing its job, and its `?dnt=1` shows tracking was already considered. Closes #253.
- The library's own templates adopt `min-h-input`. `#142` registered the token, and the CSS shipped here says to prefer it over `min-h-11` and `min-h-[var(--form-input-height)]` "so the invariant has ONE spelling" — but the templates never followed: **32 sites across 26 files**, with adoption at zero. This is not tidying. `--form-input-height` is the documented retune knob, so a consumer who sets it to 48px moves every `min-h-input` and leaves every `min-h-11` at 44px, splitting the page into two control heights — the exact failure the token exists to prevent, on the one knob the docs invite people to turn. **Nothing renders differently today**: `--spacing` is not overridden, so all three spellings compute to 44px. A host re-vendoring will see class names change in its copies and no pixels move. Two comments keep the old spellings on purpose — the CSS token docblock and `test_shipped_stylesheet_completeness.rb` both name them as what *not* to write. Closes #252.

## [0.22.0] - 2026-09-21

Two fixes, neither breaking an API — but **both change what a host renders**, so
read the notes before bumping. One makes a control taller to meet the AAA target
floor; the other changes generated ids for field names that contain brackets.
Both were found by adopting these components in the reference app rather than by
review, and one of them retires a divergence that app had been carrying locally.

### Fixed

- `radio_group` sanitises the `name:` into its generated ids, not just the item's value. A Rails field name is the ordinary case for this component and it is full of brackets, so `name: "workspace[join_policy]"` produced `id="workspace[join_policy]_invite"`. Brackets are legal in an HTML5 id and `label[for]` resolves them, so the rendered page was never broken — but `#workspace[join_policy]_invite` does not parse as a CSS id selector (it reads as `#workspace` plus an attribute condition), so every stylesheet rule, `querySelector` and test had to know to escape it. It surfaced as a Nokogiri **parse error** rather than an assertion failure, which is a confusing way to meet it. `chip_group` already collapsed brackets this way; the two siblings now answer the same question the same way, and the description id inherits the fix because it is derived from the input's. **The posted `name` is untouched** — Rails needs the brackets to parse the params. A host selecting the old bracketed ids must update, though such a selector could only ever have worked via escaping or an `[id='…']` attribute match, and the latter keeps working. Closes #247.
- `navigation_menu`'s flyout `PANEL_LINK` meets the 44px target floor. A link inside a flyout panel is a **navigation link**, not the interior of a `role="menuitem"` widget, so WCAG 2.5.5 applies to it exactly as it does to the bar's own `TRIGGER` and `LINK_CLS` — both of which already carried `h-11`. `p-2` plus one line of `text-sm` landed well under it. The fix is `min-h-11` rather than a fixed height, because this link stacks a title over an optional description and has to be able to grow, plus `justify-center` — the **main** axis here, since the container is `flex-col`; `items-center` would pull a two-line link off its left edge. **This makes single-line flyout links taller in every host that has vendored the component.** Proven in the reference app, whose copy had diverged to carry the fix locally; that divergence now retires. Closes #246.

## [0.21.0] - 2026-09-21

Two fixes and one API addition, all additive — nothing here is breaking. Each of
the three removes a reason for calling code to compensate: an `mb-*` workaround
at every call site that slots an empty-state icon, a panel width the caller had
to keep an eye on, and a per-option description that previously meant
hand-rolling radios and losing the group's accessibility contract to get.

### Added

- `collection_radio_buttons` takes a `description_method:` — the name of a method on each collection item supplying that option's supporting line. This is the collection-helper spelling of the per-item `description:` `radio_group` gained in 0.20.0, and it finishes #137: both surfaces can now explain an option without the call site hand-rolling radios and losing the group's accessibility contract. The line renders under the label, never inside it, for the same reason as the component's — inside, it joins the radio's accessible name and is announced *as* the option. The label keeps wrapping input + caption, so the row is still one ≥44px target (WCAG 2.5.5). Purely additive: an item whose method returns blank renders as an undescribed row, and passing the option when nothing describes an option produces byte-identical output to omitting it. Closes #137.

### Fixed

- Anchored panels cannot overflow the screen. `popover`, `hover_card`, `dropdown_menu`, `menubar`, `navigation_menu`, `date_picker` and `timepicker` gain `max-w-[calc(100vw-2rem)]`; `tooltip` and `sidebar`'s rail tooltip fold their existing ceiling into it with `min()`, since two `max-w-*` utilities on one element is a cascade race rather than a smaller-wins. `position-try-fallbacks` could never cover this case — flipping needs room on the other side, and a panel wider than the viewport has none. `combobox` and `mega_menu` are deliberately exempt: they size their panel with `anchor-size(width)`, so it is already bounded by the trigger, and capping it would make the panel narrower than the trigger it lines up with. Stated in `docs/anchored-panels.md` and enforced by `test/test_anchored_panel_viewport_cap.rb`, which derives the set from the placement machinery so a new anchored component cannot ship unbounded. Partly addresses #211 — the inline-axis fallback half was dropped on measurement, see the issue.
- `empty_state` spaces a slotted icon from the title. Tailwind preflight makes an `<svg>` a block, so with nothing between them the icon sat flush on the text — `BASE` centred, sized and tinted the slot but never gave it a gap. The margin goes on the svg rather than the title because it belongs to the **optional** element: on the title it would indent an icon-less empty state and still leave an icon + description pair flush. Callers that added their own `mb-*` to work around this can drop it. Closes #241.

## [0.20.0] - 2026-09-20

Two new components and two API additions, all additive — nothing here is breaking.
The one behaviour change is a fix: passing `data:` to a floating component no
longer deletes its Stimulus wiring.

### Added

- **`chip_group`** — a multi-select group of chips backed by real `<input type="checkbox">`, so the selection posts with the form natively and there is no client-side state that can disagree with what will be submitted. Resolves #169's design fork toward option B, on the evidence that the reference app had already built B by hand. Distinct from `toggle_group`, which is `aria-pressed` buttons and client state by design: if the choice survives a page reload it belongs here. Includes the empty sentinel by default, so unchecking every chip still submits the key rather than reading as "no change" server-side. Two corrections to the markup it was modelled on: chips sit on `bg-surface-raised` rather than `bg-surface` (the page colour), and focus is an offset outline rather than a ring. Closes #169.
- **`empty_state`** — the placeholder shown where a list, table or panel would be if it had anything in it: an optional icon slot, a title, an optional supporting line, and an optional action slot. Added on evidence rather than speculation: the reference app had hand-rolled it seven times, in three shapes, which is where the three variants come from — `dashed` (the default well), `outlined` (a filled card), `plain` (no chrome, for a no-results block inside an existing panel). The title renders as a `<p>`, never a heading: an empty state can appear anywhere on a page, so emitting an `<h2>`/`<h3>` would inject a heading at an arbitrary level and break the outline for anyone navigating by headings. Closes #135.
- `radio_group` items take a `description:` — a supporting line for that option, rendered beside the label and linked to the input with `aria-describedby`. Placement is the point: inside the `<label>` it would become part of the radio's accessible name and be announced *as* the option; as a sibling it is read after the name. Without this, a choice needing per-option explanation had to be hand-rolled, losing the group's whole accessibility contract. An undescribed row renders exactly as before, and the label keeps its 44px target floor. Partly closes #137 — the FormBuilder's `collection_radio_buttons` still lacks the equivalent; see below.
- `select` takes optgroups: `options: { "Group" => [[value, label], …] }`. A hash whose **values are arrays** renders `<optgroup>`; a hash of scalars stays the flat `{ value => label }` shape, so the two cannot be confused and no existing call site changes. Group members take the same shorthand as the flat array shape, `include_blank:` stays outside every group, and pair order remains `[value, label]` throughout — Rails' `grouped_options_for_select` uses `[label, value]`, but a caller grouping options they already wrote should not have to flip them. Closes #162.

### Fixed

- **Passing `data:` to `popover`, `tooltip`, `hover_card`, `dialog`, `sheet` or `drawer` no longer breaks the component.** The wrapper merged a caller's `**html_attrs` flat over its own `data:`, so any caller `data:` replaced the whole hash and took `data-controller` with it — the component silently stopped working, with no error and nothing to explain it. #204 fixed exactly this for popover's `trigger_attrs:` and left the wrapper, one merge site over, in six components. A caller's `data` is now merged one level deeper via a shared `merge_html_attrs` helper; the component's own keys win inside that merge, because they are its wiring rather than styling. `dropdown_menu` and `context_menu` already did this correctly and are unchanged.
- The render harness now loads the real `ApplicationComponent` from its install template instead of a hand-written copy annotated "mirrors … exactly". It had drifted: components rendered correctly in an app and raised `NoMethodError` only in that lane.

## [0.19.0] - 2026-09-20

Four breaking changes, all of them DOM shape or i18n keys rather than API. A host
that selects into these components, or translates their strings, needs the
migration notes below; a host that only renders them does not.

### Changed

- **`combobox` DOM shape — the empty state moves out of the listbox.** `[data-combobox-target=empty]` was a child of `[role=listbox]`; it is now its sibling, directly under `[data-combobox-target=panel]`. It had to move before the listbox could be hidden at zero matches, since hiding a parent takes the message with it — and `role="listbox"` admits only options, so the nested `role="status"` was an `aria-required-children` violation the moment a zero-match filter revealed it. **A host with CSS or a test selecting the empty state as a descendant of the listbox will stop matching** — select it under the panel instead.
- **`form_draft` restore copy — one i18n key becomes four.** `form_draft.restored` is replaced by `form_draft.restored_one`, `restored_other`, `restored_partial` and `restored_none`, carried on the notice partial as `data-restored-one-text` and siblings. **A host that translated `form_draft.restored` must translate the four new keys**; the old key is no longer read, and an untranslated outcome announces an empty string.
- **The card family agrees on one surface — `bg-surface-raised`.** `list_group` and `table` moved off `bg-surface`, and `data_table`'s wrapper gained a surface where it previously had none, so a card, a list and a table side by side now read as the same kind of container. `bg-surface` is the **page**: a container painted with it is the same colour as the ground beneath it, and whether that looked deliberate depended entirely on the host's page background. **This changes the rendered appearance of `list_group`, `table` and `data_table` in every host that has vendored them** — and a host whose `<body>` is `bg-surface-raised` should move it to `bg-surface`, or every card-shaped container will flatten into the page. The rule is stated in `docs/design-tokens.md` and enforced by `test/test_container_surface.rb`, which scores every bordered container so a fourth answer cannot appear quietly. Closes #210.

### Added

- `combobox`: filtering announces how many results remain. A visually hidden `role="status"` region renders on the wrapper — outside the panel, so it is registered in the accessibility tree before any text arrives rather than being revealed with content already in it — and the controller writes the count on each filter pass. Three new i18n keys: `modelrails_ui.combobox.results_one`, `results_other`, and the existing `combobox.empty` reused for zero matches. Closes #166.

### Fixed

- `label`: the required mark hugs its caption. It rendered as a sibling flex item under the label's `gap-2`, so the asterisk sat a full 8px from the text — "Email address  *" reads as a typo rather than a marker. Caption and mark are now one baseline-aligned text run; an unrequired label's DOM is unchanged. Closes #164.
- `modelrails_ui:agent_rules` stamps the generated file with the producing gem version and how to refresh it. The host copy is git-excluded by design, so nothing else could reveal it had fallen behind — no PR diff, no sync conflict, no `git status` entry — and it is instruction text an agent reads and obeys, so a stale copy actively directs work. Closes #175.
- `list_group_item`: `active: true` without `href:` now raises in development and test, and falls back to `default` in production. It marked a row as the current page while leaving it a plain, non-focusable `<li>` wearing the solid `bg-interactive` fill — current to the eye, and silent to assistive technology, since `static_row` rightly declines `aria-current`. Same fail-loud-then-degrade posture as the existing unknown-variant guard. The basic usage example in `docs/components/list_group.md` demonstrated exactly this combination and no longer does. Closes #196.
- `list_group`: a static row no longer highlights on hover. `hover:bg-surface-sunken` lived on the `default` and `muted` colour variants, so a plain non-focusable `<li>` lit up full-width and promised a click target that does not exist — sharpest in the common shape where the row is static and only a small child is actionable. Hover now lives in a variant-keyed map applied only on the link branch. The `active` cell is deliberately empty: an active row already carries the solid `bg-interactive` fill, and hovering it to `bg-surface-sunken` while it keeps `text-text-on-interactive` would be white text on a near-white surface in the light theme. Closes #191 and #197.
- `combobox`: the APG focus contract, three behaviours that only work together. Options are `tabindex="-1"` — they ship as `<button>`, which is natively focusable, so Tab used to walk the whole listbox instead of leaving the widget. Focus leaving the widget now dismisses it. And an option's `mousedown` is cancelled, so a pointer selection keeps focus on the input: without it the click moved focus to the option button, `select()` hid the panel underneath it, and focus fell to `<body>`. Closes #217.
- `form_draft`: the restore announcement says what actually happened instead of always reporting a count. `serializeForm` uses `FormData`, which includes hidden inputs, while `recover()` refuses to write them back — so a draft key whose only fields are hidden (a rich-text editor's backing input) holds content that can never land, and the old message told a screen-reader user the draft came back whole. Now: nothing restored, a partial restore naming that some content could not be written back, or the count, with a singular form. A Rails checkbox hidden-`0` pair has a visible sibling and is correctly not treated as a partial restore. Closes #220.
- `combobox`: at zero matches the listbox is hidden outright rather than left in the tree as a container promising `role="option"` children it does not have. The status message, now a sibling, is what a reader reaches. Adds a browser-lane axe audit of the zero-match state, which the existing audit never saw — it runs with every option visible and the message hidden. Closes #218.
- `timepicker`: ↑/↓ step the hour and minute spinbuttons. Both fields already carried `role="spinbutton"` and the markup already wired `keydown->timepicker#hourKeydown`/`#minuteKeydown`, but the controller shipped neither method — so the component advertised the arrow contract on the two fields that ignored it, while AM/PM alone stepped. Routed through the existing up/down methods, so wrap-around, `step:` and the `aria-value*` sync cannot diverge from the ▲/▼ path. Closes #219.

## [0.18.0] - 2026-09-19

### Changed

- **Breaking — `error_summary` DOM shape.** `role="alert"` moves off the focused container onto an inner block, and the container is marked `data-slot="error-summary"`. When the focused element and the alert are the same element a reader can announce the summary twice, once as the alert and again as the newly focused element; GOV.UK's error-summary pattern splits them for that reason, and the component's own docs already described the split as the better shape. **A host with CSS or a test selecting `[role=alert]` on the outer container will silently stop matching** — select `[data-slot=error-summary]` for the container, or `[data-slot=error-summary] [role=alert]` for the alert. Verified against VoiceOver/Safari in the reference app (no double announcement, no silence); NVDA/Firefox is unverified for either shape.

### Fixed

- `error_summary`: link items carry `inline-flex min-h-11 items-center`, so each one meets the 44px AAA target-size floor. Each link sits alone in its list item rather than inside running text, so it is a target in its own right; bare, it rendered 17px tall and failed target-size at AA (24px) too. Proven by a live audit in the reference app, which the gem's CI cannot run. Closes #187.

## [0.17.0] - 2026-09-18

### Changed

- `date_picker`: a typeable text input is now the primary control and the calendar is the secondary one — a date you already know no longer requires walking the month grid, which was slower for everyone and a barrier with a screen reader or a switch. Typing commits on blur or Enter (Enter does not submit the surrounding form), accepts ISO / `M/D/YYYY` / `September 3, 2026` whatever `format:` says, is bound-checked against `min:`/`max:`, and is written back in the display format. A rejected value sets `aria-invalid`, announces why in a live region present and empty from first render, and leaves the stored value untouched. **Breaking for callers who styled internals:** the caption's `<label for>` now points at the text input rather than the trigger (a `<label for>` may only name a labelable element), the trigger is icon-only with its own name, and the `data-date-picker-target="label"` span is gone — the value lives in the input. Closes #199.

## [0.16.0] - 2026-09-18

### Changed

- Component templates now carry a three-line class comment pointing at `docs/components/<name>.md`; the "Use when", "Don't use when" and "Accessibility contract" prose moved into the docs as `## When to use`, `## When not to use` and `## Accessibility contract`. Host apps: rewrite vendored copies in place with `$(bundle show modelrails_ui)/bin/migrate-component-header --rewrite-only --root app/components/ui --docs $(bundle show modelrails_ui)/docs/components <names>`; do not regenerate.

### Added

- `table`: a server-rendered table primitive — the counterpart to `data_table`, for rows sorted, filtered and paged on the server. A required `caption:` (blank raises — a nameless table is the defect it prevents), toolbar/header/body/footer slots inside one bordered card, `size:` exposed as `data-size` for row partials, and `scroll: :horizontal` that wraps only the `<table>` so the toolbar's controls and the footer's pager stay reachable at phone width. Ported from the reference app. Closes #201.
- `popover`: a `trigger_attrs:` hash for attributes on the trigger button (`**html_attrs` go to the wrapper), so a popover standing in for one option of a control group can carry `aria-current`. Merged under the component's own contract, with `data:` merged one level deeper so a caller's hooks survive alongside the Stimulus wiring. Closes #204.
- `combobox`: the visible text input carries an `id` derived from the wrapper's (`my-combobox` → `my-combobox-input`), overridable with `input_id:`, so a `<label for>` can target it and `fill_in` can reach it without aria-label matching. Closes #202.
- `bin/prose-stats`, `bin/migrate-component-header` and `bin/header-fidelity` (the migration's nothing-lost audit), plus `ModelrailsUi::ComponentHeader` and `ModelrailsUi::ProseStats`, and `test/test_template_headers_are_pointers.rb`, the guard that keeps every template header a pointer.
- `test/test_lists_carry_the_list_role.rb`: a guard that derives the set of list-emitting templates from the templates themselves, so a new component cannot reopen the gap by not being on a list. Exemptions must name the utility that restores the marker, and are re-checked against the markup.
- The gem now packages `docs/` and the three migration scripts, so the host-app command above runs straight out of the installed gem.
- `bin/migrate-component-header --rewrite-only` gained a repeatable `--extra-doc PATH` for facts a fork's own doc already states. Its tripwire judges a line "stated in the doc" order-independently (bag-of-words: most of the line's own words occur anywhere in the doc), so a fact restated as prose or folded into a table row — including one whose columns reorder the header's own words — no longer aborts the rewrite; `bin/header-fidelity` stays on the stricter word-order-sensitive audit.

### Fixed

- Every list-emitting component now carries an explicit `role="list"` on its `<ul>`/`<ol>`: `list_group`, `timeline`, `stepper`, `breadcrumb`, `pagination`, `navigation_menu`, `mega_menu`, `footer` and `file_input`. Tailwind's preflight sets `list-style: none`, and Safari/VoiceOver drop the implicit list role once the marker is gone — no item count, no per-item set position, no rotor entry. `error_summary` keeps its marker (`list-disc list-inside`) and is the one documented exemption. WCAG 2.2 1.3.1. Closes #190. Closes #195.
- `list_group`, `timeline` and `stepper` normalize attribute keys before merging a caller's `**html_attrs`, so a `role:`/`"role"` override replaces the default instead of emitting a second `role` attribute (`content_tag` de-duplicates neither, and the winner is browser-dependent). For `stepper` this also applies to its default `aria-label`, which a caller could previously only duplicate.
- `combobox`: selecting an option dispatches a bubbling `change` event on the hidden input, so a form that submits on change hears the selection. Closes #203.
- `data_table`: both branches of the header cell emit `scope="col"`, so a data cell's header association is stated rather than left to the browser's heuristic. Closes #200.
- `select`: floor the width at 44px (`min-w-[var(--form-input-height)]`, the same spelling as the existing height floor). `w-full` pins nothing, so a select sharing a flex row with a submit button takes only the leftover space — a host app's inline role editor measured 29px at phone width and 43px in CI, failing WCAG 2.5.5 (AAA) target size on the width axis while its height was never at risk.

## [0.15.0] - 2026-09-01

### Added

- `copy`: copy-to-clipboard field — a readonly `input` value with a real label, a 44px `[:outline, :neutral]` trigger whose visible text never changes, polite (copied) and assertive (failed) regions present from first render, honest failure without `execCommand`, `data-state` + `copy:copied`/`copy:failed` hooks, and four `modelrails_ui.copy.*` strings. Closes #139.

### Fixed

- `add` generator: the "already exists — overwriting" message was false — Thor prompts on a differing file; the message now names the prompt and `--force`/`--skip`.
- `add` generator: a dependency of a requested component is copied only when missing — an already-installed (even customised) `button`/`input`/form-builder dependency is left alone, and only explicitly named components can prompt.
- `button` docs: variants, sizes and the API table now describe the shipped two-axis cells and `SIZES` (`default`, `icon`), and the Links example no longer uses the unshipped `:ghost` variant.

## [0.14.2] - 2026-08-30

### Fixed

- `form_builder`: a field for an attribute loaded from the database renders the reader's value, not `*_before_type_cast` — for an Active Record encrypted attribute that was the ciphertext. The raw pre-cast value is used only when the attribute came from the user this request (the guard ActionView's own field helpers apply), so a failed cast still re-renders what was typed.

## [0.14.1] - 2026-08-29

### Fixed

- `calendar`: arrow keys cross the month boundary — a target past the grid's edge pages to the adjacent month and lands on that date instead of dead-ending (APG date-grid). Paging renders synchronously so PageUp/PageDown focus the NEW grid, and a re-render keeps the roving stop on the focused day. (#177)
- `agent_rules` template: replace the phantom `bg-page` with `bg-surface`/`bg-surface-raised`; same phantom in the `bottom_nav` lookbook preview template.
- `agent_rules` template: the overlay-container rule keeps the live region on the container — the per-item-only shape it prescribed silences appended toasts.
- `agent_rules` template: point component docs at the gem's `docs/components/` path.
- `house-rules` template: system specs bypass CSP via Cuprite, not Playwright.

## [0.14.0] - 2026-08-25

### Added

- `keyboard/keyboard_nav.js` — a shared ES module holding the two movement algorithms the menu family had inlined four times: `TypeAhead` (buffer + APG idle reset + wrap-scan) and `nextActive` (ArrowDown/Up/Home/End over a visible set). Both are pure movement and never touch focus, aria, or the DOM; each controller keeps its own focus mechanics. Registered in `SHARED_JS` for dropdown_menu, context_menu, menubar, menubar_menu, combobox, and command — consumers need a `keyboard` importmap pin. Net −53/+27 across the four controllers. (#168)
- Theme-aware hue-ramp tokens: `--hue-initials-l`/`--hue-initials-c` for the fill and `--color-text-on-hue-initials` for its text, redefined under `.dark` the way `interactive` already is. (#144)
- Browser-lane coverage for menubar's bar-level keyboard contract — type-ahead match/wrap/multi-character-buffer/no-match, the menu-side `enabledItems` filter reached through the bar, and the ←/→ navigation that stays local. menubar previously had render-lane coverage only, and the render lane cannot run JS or Stimulus outlets. (#171, #168)
- `test_hue_ramp_contrast.rb` — AAA proven across all 360 hues in both themes, reading the shipped values out of the stylesheet and resolving the declared on-color rather than restating either. (#144)

### Fixed

- `command`: a caller-supplied `<hr>` is neutralized to `role="presentation"` + `aria-hidden` in `_tagOptions()`. An `<hr>`'s implicit `role="separator"` is an illegal child of `role="listbox"` (axe `aria-required-children`, critical) — and the component invited the markup, since `SEPARATOR` is an exposed constant and command.md's example places one inside the list. (#167)
- `command`: ArrowUp with no active option enters at the LAST item, matching `combobox`. Parity rather than a live path — `filter()` re-seeds the active option on every open and input — but it keeps the duplicated pair identical, which the #168 extraction depends on. (#167)
- `bg-hue-initials` participates in dark mode. It resolved to a fixed `oklch(0.35 0.2 var(--hue))` in both themes while `AvatarComponent` hardcoded `text-white` on it, so a hue disc stayed dark-with-white-text beside a `bg-interactive` sibling that flips to light-fill-with-dark-text. Dark is now L 0.80 / C 0.10 with `--neutral-900` text: 9.14:1 at the worst hue, and the only candidate that stays inside sRGB gamut at every hue — so that ratio is what renders rather than an estimate of the browser's gamut mapping. Light mode is unchanged (8.82:1 worst hue, verified). (#144)
- FormBuilder tolerates object-less forms (`form_with url:` sets the builder's object to FALSE, which survives safe navigation): `error_for` and `error_summary` guard with `respond_to?(:errors)`, so enhanced helpers render on model-less forms instead of raising. (#163)
- `dialog`: focus is restored on disconnect, and a detached opener is guarded. (#165)

### Changed

- `AvatarComponent#color_classes` pairs the hue fill with `text-text-on-hue-initials` instead of a hardcoded `text-white`. **Consumers with an app-side `text-white` on a `bg-hue-initials` element should remove it** — it defeats the adaptive on-color and leaves white text on a re-lit fill. (#144)

## [0.13.1] - 2026-08-23

### Fixed

- Switch off-state presence: the unchecked track carries `border-border-strong` (transparent again once checked) and the thumb gains `shadow-sm` — `bg-surface-sunken` barely separates from a raised card in either theme and the thumb was the card's own surface color, so an off switch rendered as a barely-visible oval. Caught in host-app browser review. (#161)
- Menu-family keyboard entry, two live bugs: `menu` ArrowUp with no focused item (the panel's `tabindex="-1"` catches padding/separator clicks) now enters at the LAST item instead of silently landing on `items[n-2]` — the one navigation path still missing the entry guard `command`/`combobox` already carry; `combobox` ArrowDown/ArrowUp after Escape on a zero-match filter now reopens the listbox (entering at first/last per APG) instead of locking the keyboard out until a printable keystroke. Browser-lane tests pin both, plus an invariant example pinning that `command` stays closed on ArrowUp after Escape (its parity branch is deliberately unreachable).

## [0.13.0] - 2026-08-23

### Added

- `min-h-input` is registered in `@theme inline` — the named 44px form-control floor (WCAG 2.2 AAA target size), resolving to `var(--form-input-height)`. customization.md documents it and deprecates the two legacy spellings (`min-h-11`, `min-h-[var(--form-input-height)]`); the consumer migration sweep stays tracked on the issue. (#142)
- Lookbook `@param` playgrounds for alert (tone/title/description/icon) and indicator (variant/count/position) — DoD item 10 backfill. (#19)
- Browser-lane coverage for form_draft: announce-after-disconnect, discard announcement, and a key-rotation test that decrypts the stored blob with the rotated key. (#74, #73)
- Guard tests pinning previously untested invariants: COMPONENT_STATUS.md row-set == `Components.supported` (#133); SHARED_RB/NON_COMPONENT_RB source disjointness + a real two-declarer `add dialog` → `add sheet` idempotency run (#132); no `Layout/LineLength` directives in shipped templates (#111); every `primary_path` producible from a shipped template (#75).

### Fixed

- FormBuilder: `required: true` in the `html_options` hash — the documented Rails signature — now converts to aria-only in `select` and in the collection checkbox/radio groups, instead of passing native `required` through to `super` and defeating the no-native-required contract. (#145)
- form_draft: `disconnect()` cancels the pending announce rAF/timer chain, so an announcement can no longer land on a detached node or a Turbo-cache-restored copy of the element. (#74)
- form_draft: the module-level key cache re-imports the key when the scope digest rotates; a digest change with no fresh key meta fails closed (feature off) rather than encrypting drafts no fresh page load could decrypt. (#73)
- `modelrails_ui:list` no longer misreports form_draft (partial-only) as not installed — `PRIMARY_PATHS` gains its notice-partial entry. (#75)
- Shipped templates no longer carry `rubocop:disable/enable Layout/LineLength` pairs (7 components) — the enable half re-activated a cop rubocop-rails-omakase turns off, surfacing unrelated long lines in every generated host file. (#111)

### Changed

- Badge Lookbook Examples demo the two-axis `variant:`/`tone:` API across all 10 shipped cells; `variant: :destructive` remains as the single, labeled legacy-shim demo. (#154)
- COMPONENT_STATUS.md reconciled with the generator catalog: form_builder and error_summary rows added as `gem-0a-proven / app-0b-pending`, counts corrected. (#133)
- Docs: alert.md documents the `**html_attrs` passthrough (#138); indicator.md synced to the shipped 5-tone set (`default/info/success/warning/danger`, `destructive` as alias) (#136).

## [0.12.1] - 2026-08-23

### Added

- Badge Lookbook preview gains a `neutral` scenario (`variant: :soft, tone: :neutral`), reachable at `.../badge_component/neutral`, so a consuming app's per-scenario 0b axe row can exercise the `[:soft, :neutral]` cell. (#146)

### Fixed

- Badge docs (docblock, badge.md, preview comment, test comment) no longer claim AAA proof for the `[:soft, :neutral]` cell — restores the review fix (25aa4b0) that missed the v0.12.0 merge: PR #152 landed at 4b78b30 before its follow-up commit was pushed, so the wording correction never shipped. Reworded to "9 AAA-proven, plus `soft`/`neutral` pending the consuming app's 0b axe row" throughout. (#146)

## [0.12.0] - 2026-08-23

### Added

- Badge emits stable `data-variant`/`data-tone` contract hooks so host specs can assert the two-axis contract instead of private class lists. (#149)
- Badge gains the `[:soft, :neutral]` cell (muted chip: `bg-surface text-text-muted border-border`) for draft-style pills; AAA proof lands with the consuming app's 0b axe row. badge.md rewritten for the two-axis API. (#146, #141)

### Changed

- Docs: _modal docblock reflects the fail-loud id contract; ModalChrome documents its includer interface (panel, dialog_attrs); dialog.md documents id/body_id/wrapper.
- BREAKING for hosts styling the list via `class:` — breadcrumb's `class:` now lands on the `<nav>` root like every other passthrough attribute; use the new `list_class:` to style the `<ol>`. (#148)

### Fixed

- Badge no longer ships `focus-ring` on non-focusable spans or an `aria-invalid` box-shadow ring; link badges (`href:`) keep `focus-ring` explicitly. (#147)

## [0.11.0] - 2026-08-22

### Added

- `UI::ModalChrome` — the eleven chrome methods shared by dialog, sheet and drawer (wrapper_attrs, header, close_button, body, footer_area, etc.) now live in one concern instead of three hand-copied sets; sheet and drawer adopt it, keeping only their variant-specific bits.
- Generator: `SHARED_RB` registry — a component template can now declare a shared Ruby module (alongside the existing `SHARED_JS`), copied once to `app/components/ui/`. First user: `modal_chrome.rb`.
- Dialog/sheet/drawer chrome now carries `data-slot` roles (`header`, `close`, `body`, `footer`) for host styling and test hooks.

### Changed

- **Breaking:** `UI::AlertDialogComponent` is gone — folded into dialog. Use `ui :dialog, role: :alertdialog` instead.
- **Breaking:** `wrapper: true` without an explicit `id:` or `body_id:` now raises `ArgumentError` in dev/test instead of minting a random body id whose Turbo Stream target silently no-ops in production.

### Fixed

- Sheet applied `extra_class` twice — once on the wrapper, once again on the panel — unlike its three siblings, which apply it once on the wrapper only.
- `body_id` derivation unified across dialog, sheet and drawer through `ModalChrome`'s shared `setup_modal_chrome`, instead of each template deriving it independently.

## [0.10.1] - 2026-08-22

### Fixed
- FormFieldComponent: with neither `id:` nor `label:` the field now renders unwired (no ids) instead of using a constant fallback id that collided when a page rendered two instances (caught by base's no-constant-DOM-ids guard).

## [0.10.0] - 2026-08-22

### Added

- Sidebar: the collapsed rail now explains its icons. Items show a hint bubble on hover or focus, `aria-hidden` by construction — the item's label is clipped to width 0 but stays in the accessibility tree, so the link already has its name and announcing the bubble too would name every item twice. It is `fixed` + anchor-positioned because the nav is `overflow-y-auto`, which makes its overflow-x non-visible as well and would clip an `absolute` bubble at the rail edge. (A5)

- Sidebar: `remember:` (default `true`) persists the collapse choice to a `sidebar_collapsed` cookie. A cookie rather than localStorage so the server can render the rail in the remembered shape on the first paint instead of painting it expanded and collapsing after; the component doc comment carries the one-line host helper. (A5)

- Drawer drag-to-dismiss. The component already rendered a grab handle that ignored the pointer. Drag starts from the handle only (dragging from the body would mean telling a drag from a scroll on every pointerdown, and getting that wrong breaks scrolling inside the drawer); the dismiss threshold is a fraction of the panel's own height rather than a fixed distance, because a bottom-anchored drawer has only its own height of travel below the handle. Drag is an addition — Escape and the close button are untouched, and the handle stays `aria-hidden` and unfocusable rather than advertising a control keyboard users cannot operate. (A8)

- Command palette fuzzy ranking. The filter was substring-only and preserved source order; it now scores with cmdk's scorer (vendored, MIT — full notice in the file header) and ranks matches within each group. `data-command-keywords` lets an item be found by a synonym it does not display. Group order is left alone deliberately: it is authored intent, and reordering groups between keystrokes moves the palette's shape under the reader. (A7)

- `test/test_shipped_stylesheet_completeness.rb` — guards both of the above: every custom class a template emits must be defined in the shipped stylesheet, and no shipped class may use a box-shadow focus ring. This bug class is invisible by construction, so it needs a test rather than a fix.

- Browser lane coverage for tabs, popover, combobox and checkbox — 38 tests over the behaviour the render lane cannot reach: arrow-key models, roving tabindex, filtering, `aria-activedescendant` resolving to a real option, runtime-minted ids staying unique across instances, and the `indeterminate` DOM property.
- Browser test lane (`rake test:system`). A real Chrome drives the gem's own controller templates through a real importmap, so behaviour that only exists once JS runs is provable here instead of only in a host app. Includes a structural axe audit (colour-contrast deliberately disabled — the stylesheet ships as Tailwind source, so a contrast pass here would be meaningless).

- Checkbox: `indeterminate:` for tri-state parents. Ships an `indeterminate` controller, since the property has no HTML attribute; deliberately does not also set `checked`.
- Collapsible: `disabled:` — `aria-disabled` + out of the tab order + pointer-inert, no JS. An already-open disclosure stays open.
- Breadcrumb: `max_items:` collapses the middle of a long trail behind an ellipsis, dropping the collapsed crumbs for every audience rather than hiding them from one.
- Avatar: initials now take over when the image FAILS to load, not only when `src` is nil. Wired only when both a `src` and a `fallback` are given, so src-only call sites keep their bare `<img>`.

- Tabs: `orientation: :vertical` (↑/↓ navigation, `aria-orientation`, restacked bar) and `activation: :manual` (arrows move the tab stop; Enter/Space reveals). Both default to the previous behaviour — horizontal and automatic — so existing call sites are unaffected.

- Generator: shared ES modules. A component can now ship a plain module alongside its Stimulus controller (`Components::SHARED_JS`), copied to `app/javascript/<namespace>/` with the importmap pin added automatically. Needed for behaviour that must be a SINGLE instance across components — a per-component controller copy cannot provide it. First user: `top_layer.js`.

- Overlays reach the browser top layer. `sticky`/`backdrop-blur` chrome establishes a stacking context that no z-index escapes from the inside; promoted panels paint above it. Promotion is gated on the panel already being `position: fixed`, because the top layer re-parents an element's containing block to the viewport — an `absolute`-placed panel would be torn off its trigger.
- Popover, combobox, date_picker, timepicker, navigation_menu and mega_menu now place with CSS anchor positioning (`anchor-name`/`position-anchor` + `position-area` + `position-try-fallbacks`), matching dropdown_menu and menubar_menu. Panels flip to stay on-screen where the old static offsets clipped. Width-tied panels (combobox, mega_menu) take their width from `anchor-size(width)`.
- DropdownMenu: checkable items (`checkbox:`/`radio:` → `menuitemcheckbox`/`menuitemradio` with `aria-checked`), which toggle in place and keep the menu open; `tone: :danger` for destructive actions; and nested submenus via `with_item(submenu: "…")`.

- `UI::FormBuilder` — generator-installed form builder rendering fields through FormFieldComponent, wired to ActiveModel::Errors; aria-required only, never native `required`.
- `UI::ErrorSummary` — focusable, autofocused form-level error panel; items link to fields; `heading_level:` option.
- Add generator: `NON_COMPONENT_RB` routing for non-component Ruby templates; transitive `DEPENDENCIES` installation.
- Install generator: consolidated `config/locales/modelrails_ui.en.yml`.
- `FormFieldComponent#html_input_attrs` — input_attrs translated to real ARIA attributes for native controls.

### Changed

- `ButtonComponent::COMBOS` now names the canonical `.btn-*` classes instead of re-listing their utilities. The stylesheet owns button appearance and the Ruby table is the typed accessor for it — previously the same rules existed in both languages and had already drifted. Rendered output is equivalent; `.btn-primary` carries exactly what the old utility string produced. (#101)

- **Breaking:** `FormFieldComponent` describedby order is now error-first; field-level error paragraphs are plain `<p>` (no `role="alert"`) — the focused ErrorSummary is the announcement mechanism.
- SelectComponent invalid state now paints its ring (`aria-invalid:ring-2` added) (#112).
- **Breaking:** railties floor raised to >= 8.0 — the form builder uses Rails 8's canonical checkbox helpers.

### Removed

- **`ModelrailsUi::ClassHelper` is gone.** It existed only as a test double for the structural lane's stubbed `ViewComponent::Base`, yet it lived in `lib/` and was required by the gem entrypoint, so it shipped as public API. Nothing in generated code used it — generated components get the real `cn` from `application_component.rb.tt`. Worse, it did **not** merge, so the structural lane was asserting class strings under different semantics than production. The stub now lives in the test lane, is tailwind_merge-backed, and a test pins that it merges.

- The shipped stylesheet no longer carries app-specific CSS: Markdowndocs prose styles, the Rouge syntax theme, workspace-branding overrides, Biscuit cookie-banner theming, and the development-only a11y-simulation filters. **1155 → 677 lines (−41%).** No component template referenced any of it. A fork using Markdowndocs or Biscuit now owns that styling — `modelrails_base` already does, in its own `_prose.css` and `_syntax.css`.

### Fixed
- Invalid-state ring now paints on all seven templates that set only its color (`aria-invalid:ring-2` added; structural gate pins the class); input/textarea keep the disabled affordance in the error state (#122).
- `error_summary` gains `unlinked:` to opt attributes out of derived-id anchors (custom ids, value-suffixed checkboxes, unrendered fields); the anchor contract is documented (#121).
- Legacy I18n keys (`ui.toaster.*`, `ui.resizable.*`, `modals.close`) migrated to the `modelrails_ui.*` namespace; old keys keep working as fallbacks for hosts that translated them (#116).

- FormFieldComponent: the no-`id:` fallback now derives a stable id from `label` (constant `form_field` when there's none) instead of `object_id`, which changed on every render and broke Turbo morphing. (#113)

- Sidebar: the toggle exposed no state to assistive technology. Collapse lived entirely in `data-collapsed`, which drives the CSS and is invisible to a screen reader — the button announced no state before, none after, and no indication anything had happened (WCAG 4.1.2). It now carries `aria-expanded` and `aria-controls` pointing at the nav it collapses, kept in step by the controller. (A5)

- Sidebar: a caller-supplied `id:` stopped reaching the root `<aside>` once `id:` became a named argument for the nav wiring. It is rendered on the root again, and derives the nav's id.

- `modal` warned "Stacked modals are not supported" and then called `showModal()` anyway. The browser has always supported it: a second `showModal()` puts that dialog above the first in the top layer, moves the focus trap, and gives it Escape. The warning is gone and browser tests hold the behaviour it was wrong about.

- **Escape never closed the command palette.** The component used `keydown.escape`, which is not in Stimulus's key-filter vocabulary — Stimulus throws "contains unknown key filter" and the action never runs. Every other floating component already used `keydown.esc`. Invisible to the structural and render lanes; found by the browser lane. A new test pins every `keydown.*` filter to one Stimulus recognises.

- `.btn-text` used a `focus-visible:ring-*` box-shadow ring, the same defect fixed in `.btn-*` earlier but with a different prefix — so text buttons would have lost their outline focus indicator when COMBOS switched to class names. Now `@apply focus-ring`, matching the reference app. The per-tone `focus-visible:ring-<colour>` declarations on `.btn-text-interactive`/`.btn-text-danger` existed only to colour that ring and are removed.

- `trigger_class:` on Popover and DropdownMenu **replaced** the trigger's classes instead of merging, so a caller restyling the trigger silently removed its focus indicator (WCAG 2.4.11) and 44px target-size floor (2.5.5 AAA) — from the one element the components document as "a real `<button>` trigger". Caller classes are now merged over a non-replaceable `TRIGGER_BASE`. Default rendering is unchanged. (#100)

- **The `focus-ring` utility now ships.** It is emitted by 47 component templates but was never defined in `modelrails_ui.css`, and Tailwind drops unresolvable classes silently — so in every install the design system's own AAA focus treatment (a 2px offset outline on `:focus-visible`) simply did not exist, and components fell back to the browser default. (#98)
- `.btn-primary`, `.btn-secondary`, `.btn-danger` and `.form-input` used a box-shadow focus ring (`focus:ring-*`), which the library's own rules forbid: a ring is clipped by any `overflow: hidden` ancestor and vanishes in forced-colors mode (WCAG 2.4.7). They now `@apply focus-ring`, matching the reference app. `.btn-*` also fired on `:focus` rather than `:focus-visible`, so the indicator appeared on mouse click. (#99)

- Avatar's image-error fallback never fired when the image failed FAST — a quick 404 or a cached failure beats ES-module loading, so the `error` event was dispatched before the controller connected and nothing was listening. The controller now also checks `complete && naturalWidth === 0` on connect. Found by the new browser lane on its first run.

- Avatar was absent from the accessibility tree after its image failed to load. The `<img>` carries the accessible name and is removed on failure, so the standby initials — hardcoded `aria-hidden` — left screen-reader users with nothing where sighted users saw initials. Both nodes are named now; `hidden` keeps only one exposed.
- A caller-supplied `data:` on Avatar clobbered the Stimulus wiring and silently disabled the image-error fallback. The wiring is merged over caller data now.
- A DropdownMenu submenu stayed open when its parent menu closed — `aria-expanded="true"` while the menu was shut, and already expanded on reopen. The parent now closes its submenus.

- Command emitted a constant listbox id, so two palettes on a page produced duplicate ids and the `aria-controls` pointing at one resolved to whichever rendered first. Ids are per-instance now — the same bug fixed in Combobox.
- Combobox and Command minted option ids from a hardcoded prefix with a per-instance counter, so two instances each produced `-option-0` and `aria-activedescendant` named an ambiguous node. Prefixes derive from the host element's id.

- Popover `side: :left`/`:right` rendered the panel ON its trigger instead of beside it. The old maps emitted both `left-0` and `right-full`, and CSS drops `right` when left, width and right are all set. Anchor positioning replaces the pair with one cell per placement, and every `side` × `align` cell is now covered by a test.
- Combobox emitted a hardcoded listbox id, so two comboboxes on a page produced duplicate ids and `aria-controls` resolved to whichever rendered first. Ids are now per-instance. **UI::Command still has this bug.**
- Generator no longer drops unrecognised template files silently — it says which file it skipped. A plain `.js` in a template directory used to vanish with no warning and no pin, leaving a bare-specifier import that throws at runtime.

- The two status files contradicted each other. README's "Known gaps" and `MODELRAILS_STATUS.md` both said `form_field`, `qr_code`, `input_otp` and `embed` were broken and must not be used, while `COMPONENT_STATUS.md` listed all 82 components as proven or hardened. The pessimistic pair was stale: all four generate and render, verified on Ruby 4.0.5 with 6, 8, 8 and 16 passing render tests.

- form_field docs: stale `view_primitives` generator name; corrected hint/error co-rendering claim (#114).

## [0.9.0] - 2026-08-16

### Added

- FileInput: opt-in `show_selection:` renders a pill per selected file name plus an always-present sr-only `aria-live` announcement — native `multiple` inputs only show a count, never which files. `selection_labels:` takes host-supplied strings (`one:`/`many:`/`none:`, literal `%{count}`/`%{names}` placeholders; i18n lives in the host). Default mode renders the bare input unchanged. Ships a component-own `file-input` Stimulus controller (auto-vendored alongside the component); pills reuse the proven badge soft/primary cell — no new AAA pairing.
- **Migration note:** Running `rails g modelrails_ui:add file_input` regenerates local copies and may overwrite your edits if you have drift. Diff before regenerating; manual integration of changes is safe.

## [0.8.0] - 2026-08-07

### Added

- Gallery: `full_src:` option lets the lightbox display a larger rendition than the grid thumbnail — lightbox previews auto-scale to fit the viewport while the full source remains clickable.
- Gallery: `LightboxComponent` extracted as a standalone, reusable view component (previously lightbox logic was inline within GalleryComponent). The lightbox now ships prev/next buttons, arrow-key navigation (← / →), and a caption + counter bar (e.g., "2 / 8") rendered only when 2+ images are present.
- Gallery: new `gallery:navigated` Stimulus event fired whenever the lightbox opens, moves to the previous image, or moves to the next image. Event detail includes `{index: N}` (0-based position in the gallery). Callers can listen to this event for analytics, logging, or coordinating with other UI.
- Gallery: trigger contract now includes `gallery-index-param` and `gallery-caption-param` to support the new caption + counter rendering in the lightbox.
- **Migration note:** Running `rails g modelrails_ui:add gallery` regenerates local copies and may overwrite your edits if you have drift. Diff before regenerating; manual integration of changes is safe.

### Fixed

- Gallery: the lightbox panel now carries a `min-h-32` floor. The prev/next buttons this release adds are vertically centered on the panel while the close button sits at `-top-2`; the two only clear each other once the panel is at least ~116px tall. A very short/wide framed image — or the instant right after `modal#open`, before the swapped `src` has decoded and `naturalHeight` is briefly 0 — could collapse the panel below that and overlap the close button with a nav button (WCAG 2.5.8). Found during downstream app integration.

## [0.7.1] - 2026-07-13

### Fixed

- form_draft controller: rename instance property `scope` → `scopeDigest` — it collided with Stimulus's reserved `scope` getter, throwing on connect and disabling recovery entirely. form_draft is non-functional in v0.6.0 and v0.7.0.
- form_draft controller: evaluateReveal hides an already-visible notice when a re-check finds no valid draft (expired drafts no longer leave a stale notice after a morph).
- form_draft notice partial: build the chip wrapper with tag.div so the conditional hidden attribute passes herb-lint (erb-no-output-in-attribute-name).

### Accessibility (follow-up review)

- **context_menu trigger honors `role="button"`.** v0.7.0 added
  `role="button"` (to satisfy axe `aria-allowed-attr`) but the trigger only
  opened on Shift+F10 — a name-role-value promise it didn't keep (WCAG
  4.1.2). It now wires `menu#triggerKeydown`, so Enter/Space/ArrowDown open
  the menu (anchored to the trigger); right-click still opens at the pointer.
- **range slider is a 44px hit box with a slim visible track.** v0.7.0's
  batch omitted `range`, leaving its 8px track failing 2.5.5. Rather than
  inflate the visible track to 44px (a fat pill), the input is now a
  transparent 44px interaction box with a slim track painted via
  `::-webkit-slider-runnable-track` / `::-moz-range-track` and a larger
  (20px) thumb.

## [0.7.0] - 2026-07-06

Fixes surfaced by MiClassrooms rooms work.

### Added
- Tooltip: `TooltipComponent.bubble_classes(side:)` public API for the documented "describe an existing interactive control" pattern — the caller puts `aria-describedby` on its own control, builds a `group/tooltip` wrapper, and reuses the bubble exactly instead of reaching into the component's constants.
- Tabs: `tablist_class:` kwarg merges extra classes onto the tablist bar for placement/styling cases (e.g. a tablist floated over a media stage); conflicts resolve in the caller's favor via `cn`.
- Alert: `role:` override (e.g. `:note`) for persistent context. Any override also drops `aria-live` entirely — persistent context is not a live region, and a banner that Turbo re-rendered with unchanged text was re-announced on every keystroke.

### Fixed
- Tooltip: the bubble's reveal variants use the **named** group `group/tooltip` (`group-hover/tooltip:` · `group-focus-within/tooltip:` · `group-data-[dismissed]/tooltip:`) instead of the bare `group-*:` forms. Tailwind's unnamed group variants match ANY `.group` ancestor — a tooltip nested inside a grouped `<details>` had every bubble raised whenever hover/focus sat anywhere inside that ancestor.
- Breadcrumb: a non-last item without `href` renders as plain text instead of an href-less `<a>` — "linked for some viewers, plain for others" crumbs (e.g. a policy-gated building link) are now expressible.

### Accessibility

- Target size (WCAG 2.5.5, Level AAA): interactive controls across ~18 components now guarantee the 44×44px minimum. `min-h-11`/`min-w-11` (or a bumped fixed height) was applied to tooltip, checkbox and radio_group labels, tabs triggers, breadcrumb links, context_menu trigger, navbar (brand, hamburger, mobile links), sidebar (nav items + collapse toggle now `size-11`), navigation_menu (triggers + links `h-11`), mega_menu trigger, combobox (all `sm`/`md`/`lg` sizes → `h-11`), timepicker trigger, collapsible summary, input_otp cells (`w-11`), banner dismiss button, and the badge link variant. The resizable separator now owns a real 44px-wide (or -tall) grab strip while the visible hairline is drawn with a centered `before:` pseudo-element — the operable target meets AAA without thickening the divider.
- Removed the `scale-95` rest class from the dialog, alert_dialog, and gallery panels and neutralized `scale` in `modal_controller.js` (on `connect` and at the top of `animateIn`). Under Tailwind 4, `scale-95` compiles to the standalone `scale:` property, which *composes* with — rather than overrides — the controller's inline `transform`, so any panel rendered already-open (a path that skips `animateIn`) rested permanently at 95%.
- Context menu: the trigger region gained `role="button"`. Carrying `aria-haspopup`/`aria-expanded` on a role-less `<div>` is an axe critical (`aria-allowed-attr`); the role makes the ARIA state legal.
- Carousel: the previous/next arrow plates go from 80% to 95% surface opacity for stronger contrast over slide images.
- Popover Lookbook preview: the account links are sized to the 44px target.

## [0.6.0] - 2026-07-06

### Added
- Component adoption manifest: a new `rake modelrails_ui:adoption` (and `:adoption:strict`) reports, per component, how the host app adopts it (`direct`/`adapter`/`utility-standin`/`transitive`/`none`) and its `N/M` audit-scenario coverage — leading with the "adopted-but-under-audited" blind-spot list. Adoption is read from host code (comments/strings stripped, so doc examples don't inflate); the audit denominator comes from the host's own live previews; a fork-owned `.modelrails_ui/adoption.yml` supplies adapter overrides and row suppression. A gem-internal completeness gate now fails the build if any shipped component lacks a real Lookbook preview or render test.
- form_draft: encrypted localStorage form-draft recovery (notice partial + form-mounted controller).

### Changed
- `COMPONENT_STATUS.md` drops its two machine-derivable columns (`Render test`, `App-adopted`) — those facts are now computed by `rake modelrails_ui:adoption`; the ledger is human judgment (Tier + Notes) only.

## [0.5.0] - 2026-07-05

### Added
- Alert: signal tones (`info` · `success` · `warning` · `danger`) now render a tone-matched severity icon automatically — the same Lucide-style glyphs as the toaster, so an alert and a toast at the same level share one glyph. Distinct shapes keep severity legible without relying on color alone (WCAG 1.4.1); the icon is `aria-hidden`, so screen readers still hear only the urgency-matched live region and the caller's title/description. `neutral` stays icon-free; the new `icon: false` kwarg opts out and restores the previous rendering exactly.

### Fixed
- Customizable Select: the styled base-select button dropped its picker-icon onto a second line (and let it drift as the picker opened), because `.form-field`/`.form-input` set `display: block`, overriding base-select's default flex button. The `@supports` block now restores `display: flex` on `.ui-select` and pins the picker-icon inline at the end.

## [0.4.0] - 2026-06-30

### Added
- Customizable Select: `UI::Select`'s native `<select>` picker now opts into `appearance: base-select` where supported (Chromium, Safari 26+), rendering a fully styled picker that matches the design system — the combobox's overlay/border/shadow, a brand-tinted checkmark on the selected row, roomy options, and a flipping picker-icon. Browsers without support fall back to the untouched native control. Pure CSS + one `ui-select` hook class; no JS, no markup change.

## [0.3.1] - 2026-06-15

### Fixed
- Calendar: a day that is both today and selected rendered low-contrast heading text on the selected fill (dark-mode AAA failure); today's text emphasis now yields to the selected on-color.

## [0.3.0] - 2026-06-11

### Added
- Optional `modelrails_ui:agent_rules` generator: writes design-system agent rules + seeded house rules, adds an idempotent `@`-import to `CLAUDE.md`/`AGENTS.md`, reports directive conflicts.
- Hardened the component library to the proven tier — 80 of 82 components proven (render tests + template-backed Lookbook previews; browser-axe AAA verification in the host app's CI) across display, dialog, floating, menu, navigation, and media bands. See `COMPONENT_STATUS.md`.
- One shared `modal` Stimulus controller drives the native-`<dialog>` family (dialog, alert_dialog, drawer, sheet, gallery lightbox); one shared `menu` controller (roving tabindex, type-ahead, dismissal) drives dropdown_menu, context_menu, and the menubar coordinator.
- CSS anchor positioning (`position-area`/`position-try`) for popover, tooltip, and hover_card.
- Lookbook teaching catalog: choosing/decision pages, form-control playgrounds, Related cross-link graphs, and per-preview backgrounds.

### Changed
- Two-axis component API: `button` and `badge` take `variant:` (shape) × `tone:` (signal); old flat values still work via a deprecation shim.
- Unified signal vocabulary to a canonical `info·success·warning·danger` ladder across alert/badge/button/indicator (`destructive` kept as a non-breaking alias for `danger`). Alert gains all four tinted signal levels; badge signal chips move from solid base-token fills to tinted surfaces (`bg-*-surface` + `text-*` + `*-border`), since the base tokens are TEXT colors and rendered as muddy dark chips when used as fills.
- Focus indicators standardized on the `focus-ring` offset-outline utility (never `focus:ring-*` box-shadows, which vanish in forced-colors mode).

### Fixed
- Indicator `warning` count text used the non-adaptive `text-text-heading` (low-contrast on the fill in both themes); now uses the adaptive `text-text-on-interactive`.

## [0.2.0] - 2026-05-30

### Added
- Lookbook living documentation. `rails g modelrails_ui:lookbook` installs a dev-only preview
  layout (loads the host's compiled Tailwind + importmap so previews render styled and
  interactive), a config initializer, and `ViewComponent::Preview` classes for the six solid
  components (button, input, textarea, file_input, dialog, avatar). Mount `Lookbook::Engine` and
  visit `/lookbook` for a navigable, shareable component explorer.

## [0.1.0] - 2026-05-30

First release of **modelrails_ui** — a hardened fork of view_primitives 0.1.0 (see the upstream
baseline entry below), re-themed and extended to meet modelrails_base standards: WCAG 2.2 AAA,
I18n, OKLCH semantic tokens, and form_builder integration. All upstream components are included.
See `MODELRAILS_STATUS.md` for the per-component maturity record.

### Added
- Self-contained install: generates an `ApplicationComponent` with an inlined `cn` helper and a
  `UI` inflection initializer, so adopting apps carry **no runtime dependency** on the gem.
- Ships the full AAA OKLCH design system via the install generator (tokens, `@theme inline`,
  class-based dark mode, `.btn-*`/`.bg-hue-*`); the installer skips it when the host already owns
  the tokens.
- Gem-side WCAG 2.2 AAA contrast test (`test/test_aaa_contrast.rb`): OKLCH→luminance contrast for
  the core token pairs, asserted ≥ 7:1 in light and dark.

### Changed
- All component templates re-themed from shadcn tokens to AAA semantic tokens
  (`surface*`, `interactive*`, `danger*`, `text-*`, `border*`); `dark:` variants dropped
  (tokens auto-flip via `.dark`).
- `Input` / `Textarea` / `FileInput`: first-class `required`/`invalid`/`describedby` → ARIA;
  styling matches the app's form-field constants; dual-mode (form-builder + standalone).
- `Dialog`: rewritten onto the native `<dialog>` + `showModal` pattern (focus trap/restore,
  native Escape, `::backdrop`); ships `modal_controller.js`; adds `wrapper:` and `body_id:`.
- `Button`: app `.btn-*` taxonomy (primary/secondary/danger + text family).
- `Avatar`: app `AVATAR_SIZES`, rounded-full, hue-tinted initials, role=img/aria-hidden.

### Fixed
- `add` generator: `source_root` instance-method bug; public `template`/`copy_file` wrapped in
  `no_commands`.
- Install generator: skips token CSS when the host already owns the tokens; robust
  `@import "tailwindcss"` anchor (with or without the trailing semicolon).

### Known issues
- Templates that don't generate: `form_field`, `qr_code` (SyntaxError), `input_otp` (undefined helper).
- `embed` calls `CGI.parse` without `require "cgi"` (breaks on Ruby 4.0).

---

_The entry below is from the upstream view_primitives project, retained for provenance._


## view_primitives 0.1.0 (upstream baseline) - 2026-05-30

### Added

**Generators**
- `rails g view_primitives:install` — copies `ApplicationComponent`, CSS variables, prints Tailwind config
- `rails g view_primitives:add <component>` — copies component files into `app/components/ui/`; warns before overwriting
- `rails g view_primitives:list` — shows all available components with installed status
- `ui` helper available in controllers, views, and Action Mailer views
- Install generator checks `UI` inflection and detects existing Tailwind entry point

**Phase 1 — Foundation**
- Button — 6 variants, 4 sizes, defaults to `type="button"` inside forms
- Alert — informational banner with title/description slots and destructive variant
- Accordion — collapsible `<details>` sections; optional `exclusive:` Stimulus mode

**Phase 2 — Display**
- Badge, Avatar, Card, Separator, Label, Skeleton, Progress, Aspect Ratio, Spinner, KBD
- Rating — read-only star display
- Rating Input — interactive star rating with form/AJAX submission
- Indicator — status dot/count badge overlaid on an element
- List Group — bordered list with optional links and active state
- Banner — announcement strip with variants
- Button Group — visually joined row of buttons

**Phase 3 — Forms**
- Input, Textarea, Checkbox, Radio Group, Select, Switch, Toggle, Toggle Group
- Form Field — label + input + hint + error layout wrapper
- File Input, Search Input, Number Input, Range, Floating Label

**Phase 4 — Navigation**
- Tabs — array API + Stimulus slot API
- Breadcrumb, Pagination, Stepper, Bottom Navigation, Footer
- Navbar — responsive top bar with hamburger
- Navigation Menu — top-level nav with dropdown flyouts
- Mega Menu — full-width dropdown with grouped links and images

**Phase 5 — Overlays**
- Dialog, Alert Dialog, Sheet, Drawer, Popover, Tooltip, Hover Card

**Phase 6 — Menus**
- Dropdown Menu, Context Menu, Menubar, Command, Combobox

**Phase 7 — Complex**
- Calendar, Date Picker, Timepicker, Carousel, Data Table, Sidebar, Input OTP
- Collapsible, Scroll Area, Resizable
- Gallery — responsive image grid with optional lightbox
- Chat Bubble, Speed Dial, Device Mockup, QR Code

**Phase 8 — Advanced**
- Chart — Chart.js adapter (bar, line, pie, doughnut, radar, polar area)
- Toaster — stacked toast notifications (Sonner-style)
- Timeline — vertical timeline with event items
- WYSIWYG — rich-text editor with Trix (default) or Quill adapter

**Phase 9 — Media & Semantic HTML**
- Picture — `<picture>` + `<source>` for art direction and modern formats (AVIF/WebP)
- Video — `<video>` + `<source>` with poster, controls, and `<track>` captions
- Figure — `<figure>` + `<figcaption>` wrapper
- Image — responsive `<img>` with `srcset` / `sizes`
- Audio — `<audio>` + `<source>` with optional transcript link
- Iframe — sandboxed embed wrapper with required `title` and lazy loading
- Map / Area — image map with clickable `<area>` regions
- Embed — third-party embeds with automatic provider detection from URL; supports YouTube, Vimeo, Spotify, Google Maps, Yandex Maps, Loom, SoundCloud, X (Twitter), Telegram, Facebook

### Changed

- Removed public `component` helper — use `ui` for primitives, `render` for other namespaces
- `AddGenerator` copies files from template directories automatically (no per-component methods)
- `Components.supported` is derived from template directories, not a duplicated list
- Simplified `Detector` and `ComponentHelper`
- `view_primitives:add` exits with status 1 on unknown components; prints copy summary
- Requires `view_component >= 4.0` and Rails `>= 7.1`

[0.1.0]: https://github.com/alec-c4/view_primitives/releases/tag/v0.1.0
