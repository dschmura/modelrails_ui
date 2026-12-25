# frozen_string_literal: true

require "render_test_helper"
load_component "combobox", "combobox_component.rb.tt"

# STRUCTURE-only render specs. The combobox is an autocomplete select: the text
# input is a `role="combobox"` controlling a `role="listbox"` of `role="option"`
# items, with the chosen value mirrored into a hidden field for form submission.
# Per the WAI-ARIA APG combobox pattern DOM focus stays on the input and the
# highlighted option is tracked via `aria-activedescendant` — that part is the
# `combobox` Stimulus controller's job and is proven by the app 0b in a real
# browser. Here we assert the server-rendered scaffolding: the combobox/listbox/
# option roles + wiring, an accessible name, AAA focus-ring (no box-shadow ring),
# semantic-token surfaces, html_attrs passthrough, and the fail-loud size enum.
class ComboboxRenderTest < ViewComponent::TestCase
  # The dropdown renders inside a `hidden` panel (toggled open by the controller),
  # so assert against the full DOM, not just visible nodes.
  def setup
    @prev_ignore_hidden = Capybara.ignore_hidden_elements
    Capybara.ignore_hidden_elements = false
  end

  def teardown
    Capybara.ignore_hidden_elements = @prev_ignore_hidden
  end

  OPTIONS = [
    {value: "us", label: "United States"},
    {value: "ca", label: "Canada"},
    {value: "mx", label: "Mexico"}
  ].freeze

  def render_basic(**opts)
    render_inline(UI::ComboboxComponent.new(name: "country", options: OPTIONS, **opts))
  end

  # --- combobox + listbox roles -------------------------------------------

  # The listbox id used to be a shared constant, so two comboboxes on one page emitted
  # duplicate ids and `aria-controls` resolved to whichever rendered first. Assert the
  # WIRING rather than a literal id — the id is now per-instance.
  def test_input_is_a_combobox_controlling_the_listbox
    render_basic

    assert_selector "input[role='combobox'][aria-expanded='false'][aria-autocomplete='list']"
    listbox_id = page.find("[role='listbox']", visible: :all)[:id]

    assert_selector "input[role='combobox'][aria-controls='#{listbox_id}']"
  end

  def test_popup_is_a_named_listbox
    render_basic

    assert_selector "div[role='listbox'][aria-label][id]"
  end

  def test_options_are_listbox_options_with_aria_selected
    render_basic

    assert_selector "button[role='option'][aria-selected='false']", text: "United States"
    assert_selector "button[role='option'][aria-selected='false']", text: "Canada"
  end

  # A <button> is natively focusable, so this is what keeps Tab from walking the
  # listbox; options are reached through aria-activedescendant instead.
  def test_options_are_not_tab_stops
    render_basic

    assert_selector "button[role='option'][tabindex='-1']", count: 3
    assert_no_selector "button[role='option']:not([tabindex='-1'])"
  end

  # The focus-out dismissal and the pointer guard are one contract: the guard is what
  # stops a click being read as focus leaving the widget.
  def test_the_focus_contract_is_wired_on_the_root_and_the_options
    render_basic

    assert_selector "[data-controller='combobox'][data-action*='focusout->combobox#closeOnFocusOut']"
    assert_selector "button[role='option'][data-action*='mousedown->combobox#keepFocus']", count: 3
  end

  def test_preselected_value_marks_its_option_selected
    render_basic(value: "ca")

    assert_selector "button[role='option'][aria-selected='true']", text: "Canada"
    assert_selector "input[role='combobox'][value='Canada']"
    assert_selector "input[type='hidden'][name='country'][value='ca']", visible: false
  end

  # --- accessible name -----------------------------------------------------

  def test_combobox_has_an_i18n_default_accessible_name
    render_basic

    assert_selector "input[role='combobox'][aria-label='Search and select an option']"
  end

  def test_label_overrides_the_accessible_name
    render_basic(label: "Country")

    assert_selector "input[role='combobox'][aria-label='Country']"
    assert_selector "div[role='listbox'][aria-label='Country']"
  end

  def test_default_placeholder_is_i18n
    render_basic

    assert_selector "input[role='combobox'][placeholder='Select…']"
  end

  # --- wiring --------------------------------------------------------------

  def test_root_is_wired_to_the_combobox_controller
    render_basic

    assert_selector "div[data-controller='combobox']"
    assert_selector "input[data-combobox-target='input'][data-action*='combobox#navigate']"
    assert_selector "div[data-combobox-target='list']"
  end

  # The visible message is an i18n affordance, not the announcer — status_region is.
  # A live role here too would speak the same text twice.
  def test_empty_state_is_i18n_and_not_itself_a_live_region
    render_basic

    assert_selector "div[data-combobox-target='empty']", text: "No results found.", visible: false
    assert_no_selector "[data-combobox-target='empty'][role='status']", visible: :all
    assert_no_selector "[data-combobox-target='empty'][aria-live]", visible: :all
  end

  # A live region has to be in the accessibility tree before the text arrives, so it
  # renders empty and — crucially — OUTSIDE the panel, which ships hidden.
  def test_status_region_is_an_empty_live_region_outside_the_hidden_panel
    render_basic

    assert_selector "[data-combobox-target='status'][role='status'][aria-live='polite']", text: "", visible: :all
    assert_no_selector "[data-combobox-target='panel'] [data-combobox-target='status']", visible: :all
  end

  def test_status_region_carries_i18n_count_strings_for_the_controller
    render_basic

    assert_selector "[data-combobox-target='status'][data-results-one-text][data-results-other-text][data-empty-text]",
      visible: :all
  end

  # Structure, so re-nesting it cannot pass unnoticed: role=listbox admits only
  # options, and the message has to outlive the list being hidden at zero matches.
  def test_empty_state_is_a_sibling_of_the_listbox_not_a_child
    render_basic

    assert_no_selector "[role='listbox'] [data-combobox-target='empty']"
    assert_selector "[data-combobox-target='panel'] > [data-combobox-target='empty']"
  end

  # --- focus-ring (AAA) ----------------------------------------------------

  def test_input_and_options_carry_the_focus_ring
    render_basic

    assert_selector "input[role='combobox'].focus-ring"
    assert_selector "button[role='option'].focus-ring"
  end

  # Regression guard: the box-shadow ring / outline-none anti-pattern must not return.
  def test_no_box_shadow_ring_or_outline_none
    render_basic
    html = page.native.to_html

    refute_includes html, "focus-visible:ring-"
    refute_includes html, "focus:ring-"
    refute_includes html, "outline-none"
  end

  def test_every_option_is_at_least_44px_high
    render_basic

    assert_selector "[role=option].min-h-input", count: 3
  end

  # --- semantic tokens (no raw palette) -----------------------------------

  def test_renders_with_aaa_semantic_tokens
    render_basic

    assert_selector "div.bg-surface-overlay"
    assert_selector "input.text-text-body"
    # `aria-selected:` active-option styling reads off the surface ramp, not raw palette.
    assert_selector "button[class*='aria-selected:bg-surface-sunken']"
  end

  # An outline, because forced colors drop backgrounds.
  def test_the_option_the_keys_are_on_is_outlined
    render_basic

    assert_selector "button[class*='data-active:outline-2'][class*='data-active:outline-interactive-focus']"
  end

  # --- size enum -----------------------------------------------------------

  def test_default_size_is_md
    render_basic

    assert_selector "input[role='combobox'].h-11"
  end

  def test_size_lg_grows_the_input
    render_basic(size: :lg)

    assert_selector "input[role='combobox'].h-11"
  end

  def test_unknown_size_raises
    assert_raises(ArgumentError) do
      render_basic(size: :bogus)
    end
  end

  # --- html_attrs passthrough ---------------------------------------------

  # html_attrs pass through onto the root WITHOUT clobbering the controller wiring:
  # a caller `data:` is merged, so `data-controller='combobox'` survives.
  def test_passes_through_html_attrs_preserving_the_controller
    render_inline(
      UI::ComboboxComponent.new(name: "country", options: OPTIONS, id: "country-cb", data: {testid: "cb"})
    )

    assert_selector "div#country-cb[data-controller='combobox'][data-testid='cb']"
  end

  # A caller-supplied class merges onto the root without clobbering the relative anchor.
  def test_merges_caller_class_onto_the_root
    render_basic(class: "mt-4")

    assert_selector "div.mt-4.relative"
  end

  # --- the text input's own id (#202) --------------------------------------

  # The caller's `id:` lands on the WRAPPER, so without an id of its own the text
  # input has no locator `fill_in` or a `<label for>` can reach — only its
  # aria-label, which Capybara ignores unless the host enables aria-label matching.
  def test_text_input_id_is_derived_from_the_wrapper_id
    render_basic(id: "country-cb")

    assert_selector "input[role=combobox]#country-cb-input"
  end

  # Two comboboxes on one page must not collide: the derived id inherits the
  # wrapper's per-instance uniqueness.
  def test_text_input_ids_are_unique_across_two_instances
    render_basic
    first = page.find("input[role=combobox]")[:id]
    render_basic
    second = page.find("input[role=combobox]")[:id]

    refute_empty first
    refute_equal first, second
  end

  # A host that wires its own `<label for>` needs to name the input itself.
  def test_caller_can_override_the_text_input_id
    render_basic(id: "country-cb", input_id: "chosen-country")

    assert_selector "input[role=combobox]#chosen-country"
    assert_no_selector "input[role=combobox]#country-cb-input"
  end

  # The hidden input is what the form submits. The visible input stays nameless on
  # purpose: a `name` there would post the typed LABEL alongside the real value.
  def test_text_input_carries_no_name
    render_basic(id: "country-cb")

    assert_selector "input[type=hidden][name=country]"
    assert_no_selector "input[role=combobox][name]"
  end
end
