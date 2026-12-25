# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"

class ButtonRenderTest < ViewComponent::TestCase
  def test_primary_renders_correct_tag_and_text
    render_inline(UI::ButtonComponent.new("Save changes", variant: :solid, tone: :primary))

    assert_selector "button[type='button']", text: "Save changes"
  end

  # The component selects a canonical .btn-* class; the stylesheet owns what that class
  # looks like. Asserting the utilities behind it here is what allowed COMBOS and the CSS
  # to drift apart (#101), so these assert the class the component chose.
  def test_primary_renders_the_canonical_button_class
    render_inline(UI::ButtonComponent.new("Save changes", variant: :solid, tone: :primary))

    assert_selector "button.btn-primary"
  end

  def test_href_renders_anchor
    render_inline(UI::ButtonComponent.new("Home", href: "/", variant: :solid, tone: :primary))

    assert_selector "a[href='/']", text: "Home"
  end

  def test_unknown_variant_raises
    assert_raises(ArgumentError) do
      render_inline(UI::ButtonComponent.new("X", variant: :bogus))
    end
  end

  # --- Variant and tone, and the :icon size ---

  {
    primary: "variant: :solid, tone: :primary",
    secondary: "variant: :outline, tone: :neutral",
    danger: "variant: :solid, tone: :danger",
    destructive: "variant: :solid, tone: :danger",
    text_interactive: "variant: :text, tone: :primary",
    text_danger: "variant: :text, tone: :danger"
  }.each do |old, replacement|
    define_method("test_the_old_name_#{old}_raises_and_names_its_replacement") do
      error = assert_raises(ArgumentError) { UI::ButtonComponent.new("Go", variant: old) }

      assert_equal "button: use #{replacement} instead of variant: :#{old}", error.message
    end
  end

  def test_an_old_name_raises_in_production_too
    as_production do
      assert_raises(ArgumentError) { UI::ButtonComponent.new("Go", variant: "danger") }
    end
  end

  def test_text_alone_is_still_a_link_styled_button
    render_inline(UI::ButtonComponent.new("Go", variant: :text))

    assert_selector "button.btn-text-interactive"
  end

  # It used to show as `:primary`. Falling back to a filled button would be a silent change.
  def test_text_with_a_tone_it_never_had_raises_in_production_too
    as_production do
      error = assert_raises(ArgumentError) { UI::ButtonComponent.new("Go", variant: :text, tone: :neutral) }

      assert_equal "button: use variant: :text, tone: :primary instead of variant: :text, tone: :neutral", error.message
    end
  end

  def test_solid_primary
    render_inline(UI::ButtonComponent.new("Go", variant: :solid, tone: :primary))

    assert_selector "button.btn-primary"
  end

  def test_text_danger
    render_inline(UI::ButtonComponent.new("Go", variant: :text, tone: :danger))

    assert_selector "button.btn-text-danger"
  end

  def test_outline_neutral
    render_inline(UI::ButtonComponent.new("Go", variant: :outline, tone: :neutral))

    assert_selector "button.btn-secondary"
  end

  # Unproven (variant, tone) cell — raises in dev/test (the AAA combo-guard:
  # a new fill is an untested text-on-* pairing).
  def test_unproven_cell_raises_in_dev
    assert_raises(ArgumentError) do
      render_inline(UI::ButtonComponent.new("Go", variant: :solid, tone: :neutral))
    end
  end

  # A8: `size: :icon` is a 44×44 square (drop horizontal padding, add min-w; min-h
  # is already carried by the .btn-* classes).
  def test_size_icon_is_a_44px_square
    render_inline(UI::ButtonComponent.new(variant: :solid, tone: :primary, size: :icon))

    assert_selector "button.px-0"
    assert_selector 'button.min-w-\\[var\\(--form-input-height\\)\\]'
  end

  # Behavioral proof of the tailwind_merge-backed `cn`: a `class:` passthrough
  # must OVERRIDE a conflicting base utility. The filled base is `rounded-md`;
  # passing `class: "rounded-full"` must win, and `rounded-md` must be dropped.
  def test_class_passthrough_overrides_conflicting_base_utility
    render_inline(UI::ButtonComponent.new("X", variant: :solid, tone: :primary, class: "rounded-full"))

    assert_selector "button.rounded-full"
    refute_selector "button.rounded-md"
  end
end
