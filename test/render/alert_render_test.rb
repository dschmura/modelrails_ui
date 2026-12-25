# frozen_string_literal: true

require "render_test_helper"
load_component "alert", "alert_component.rb.tt"

class AlertRenderTest < ViewComponent::TestCase
  def test_an_alert_is_a_polite_status_region
    render_inline(UI::AlertComponent.new(title: "Heads up"))

    assert_selector "div[role='status'][aria-live='polite']", text: "Heads up"
  end

  def test_tone_danger_is_an_assertive_alert_on_the_danger_surface
    render_inline(UI::AlertComponent.new(tone: :danger, title: "Couldn't save"))

    assert_selector "div[role='alert'][aria-live='assertive'].bg-danger-surface", text: "Couldn't save"
  end

  def test_tone_warning_is_a_polite_status_on_the_warning_surface
    render_inline(UI::AlertComponent.new(tone: :warning, title: "Heads up"))

    assert_selector "div[role='status'][aria-live='polite'].bg-warning-surface", text: "Heads up"
  end

  # AAA semantic tokens (the design-token guarantee), not raw Tailwind:
  def test_renders_with_aaa_tokens
    render_inline(UI::AlertComponent.new(title: "X"))

    assert_selector "div.bg-surface-raised"
    assert_selector "div.text-text-body"
  end

  def test_renders_title_and_description_slots
    render_inline(UI::AlertComponent.new(tone: :danger)) do |alert|
      alert.with_alert_title { "2 errors" }
      alert.with_alert_description { "Title can't be blank" }
    end

    assert_selector "h5", text: "2 errors"
    assert_selector "div[data-slot='alert-description']", text: "Title can't be blank"
    # AAA regression guard: danger uses text-danger (not text-danger/90).
    assert_selector "div.text-danger"
  end

  # html_attrs pass through onto the root, matching the sibling components.
  def test_passes_through_html_attrs_onto_the_root
    render_inline(UI::AlertComponent.new(title: "Heads up", id: "save-alert", data: {testid: "alert"}))

    assert_selector "div#save-alert[role='status'][data-testid='alert']"
  end

  # A caller-supplied class merges onto the root without clobbering the tone's tokens.
  def test_merges_caller_class_onto_the_root
    render_inline(UI::AlertComponent.new(title: "Heads up", class: "mt-4"))

    assert_selector "div.mt-4.bg-surface-raised"
  end

  # --- `variant:`, which is now `tone:` ---

  {default: :neutral, info: :info, success: :success, warning: :warning, danger: :danger, destructive: :danger}.each do |old, tone|
    define_method("test_variant_#{old}_raises_and_names_its_tone") do
      error = assert_raises(ArgumentError) { UI::AlertComponent.new(variant: old, title: "X") }

      assert_equal "alert: use tone: :#{tone} instead of variant: :#{old}", error.message
    end
  end

  def test_variant_raises_in_production_too
    as_production do
      assert_raises(ArgumentError) { UI::AlertComponent.new(variant: "danger", title: "X") }
    end
  end

  # Left alone, these would become a `variant` attribute on the alert, or be dropped without a word.
  def test_a_variant_it_never_had_raises_and_lists_the_tones
    [nil, :bogus].each do |value|
      error = assert_raises(ArgumentError) { UI::AlertComponent.new(variant: value, title: "X") }

      assert_equal "alert: use tone: instead of variant: #{value.inspect}. Tones: neutral, info, success, warning, danger", error.message
    end
  end

  def test_tone_neutral_is_a_polite_status_on_the_raised_surface
    render_inline(UI::AlertComponent.new(tone: :neutral, title: "X"))

    assert_selector "div[role='status'][aria-live='polite'].bg-surface-raised"
    assert_selector "div.text-text-body"
  end

  def test_unknown_tone_raises
    assert_raises(ArgumentError) do
      render_inline(UI::AlertComponent.new(tone: :bogus))
    end
  end

  # --- Severity icons ---

  # Each signal tone renders its severity glyph as a direct child of the live
  # region — a redundant, non-color severity cue (WCAG 1.4.1). Decorative
  # (aria-hidden): the region announces only the caller's text.
  %i[info success warning danger].each do |tone|
    define_method("test_tone_#{tone}_renders_a_decorative_severity_icon") do
      render_inline(UI::AlertComponent.new(tone: tone, title: "X"))

      assert_selector "div[role] > svg[aria-hidden='true']"
      assert_selector "svg path[d='#{UI::AlertComponent::ICONS.fetch(tone)}']"
    end
  end

  # The glyphs must stay distinct across tones — identical shapes would collapse
  # the non-color severity cue back into color-only signaling.
  def test_signal_tone_glyphs_are_distinct
    paths = UI::AlertComponent::ICONS.values.compact

    assert_equal paths.uniq, paths
  end

  # Neutral isn't a signal level — no glyph, and the grid keeps its no-icon layout.
  def test_neutral_tone_renders_no_icon
    render_inline(UI::AlertComponent.new(title: "X"))

    assert_no_selector "svg"
  end

  def test_icon_false_suppresses_the_severity_icon
    render_inline(UI::AlertComponent.new(tone: :danger, title: "X", icon: false))

    assert_selector "div[role='alert']", text: "X"
    assert_no_selector "svg"
  end

  # --- role: override ---

  # A role: override (e.g. :note for persistent context) replaces the tone's
  # role AND opts out of aria-live entirely — persistent context is NOT a live
  # region; re-announcing unchanged text on every Turbo re-render was the bug.
  def test_role_override_replaces_the_live_region_semantics
    render_inline(UI::AlertComponent.new(tone: :info, title: "Viewing as member", role: :note))

    assert_selector "div[role='note'].bg-info-surface", text: "Viewing as member"
    assert_no_selector "div[aria-live]"
  end

  # Without an override the tone's live-region pairing is untouched.
  def test_no_role_override_keeps_the_tone_live_region
    render_inline(UI::AlertComponent.new(tone: :info, title: "X"))

    assert_selector "div[role='status'][aria-live='polite'].bg-info-surface"
  end
end
