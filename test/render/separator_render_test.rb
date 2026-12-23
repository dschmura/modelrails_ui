# frozen_string_literal: true

require "render_test_helper"
load_component "separator", "separator_component.rb.tt"

class SeparatorRenderTest < ViewComponent::TestCase
  def test_decorative_by_default_uses_role_none
    render_inline(UI::SeparatorComponent.new)

    assert_selector "div[role='none']", visible: :all
  end

  # aria-orientation is invalid on role="none" — it must NOT be emitted on a
  # decorative separator.
  def test_decorative_omits_aria_orientation
    render_inline(UI::SeparatorComponent.new)

    assert_no_selector "div[aria-orientation]", visible: :all
  end

  def test_semantic_uses_role_separator_with_aria_orientation
    render_inline(UI::SeparatorComponent.new(decorative: false))

    assert_selector "div[role='separator'][aria-orientation='horizontal']", visible: :all
  end

  def test_vertical_semantic_announces_vertical_orientation
    render_inline(UI::SeparatorComponent.new(orientation: :vertical, decorative: false))

    assert_selector "div[role='separator'][aria-orientation='vertical']", visible: :all
  end

  def test_horizontal_orientation_classes
    render_inline(UI::SeparatorComponent.new)

    assert_selector "div.bg-border.h-px.w-full", visible: :all
  end

  def test_vertical_orientation_classes
    render_inline(UI::SeparatorComponent.new(orientation: :vertical))

    assert_selector "div.bg-border.h-full.w-px", visible: :all
  end

  def test_merges_caller_classes
    render_inline(UI::SeparatorComponent.new(class: "my-4"))

    assert_selector "div.my-4", visible: :all
  end

  # --- label ------------------------------------------------------------------

  def test_without_a_label_the_output_is_exactly_what_it_was
    {
      {} => '<div role="none" class="bg-border h-px w-full shrink-0"></div>',
      {label: nil} => '<div role="none" class="bg-border h-px w-full shrink-0"></div>',
      {label: ""} => '<div role="none" class="bg-border h-px w-full shrink-0"></div>',
      {orientation: :vertical, decorative: false, class: "my-4", id: "rule"} =>
        '<div role="separator" class="bg-border h-full w-px shrink-0 my-4" aria-orientation="vertical" id="rule"></div>'
    }.each do |options, html|
      assert_equal html, UI::SeparatorComponent.new(**options).render_in(vc_test_controller.view_context)
    end
  end

  def test_a_label_is_readable_text_between_two_decorative_lines
    render_inline(UI::SeparatorComponent.new(label: "or"))

    assert_equal ["", "or", ""], page.all("[data-slot='separator'] > *").map(&:text)
    assert_selector "div[role='none'].border-t.border-border.flex-1", count: 2, visible: :all
  end

  def test_a_label_is_not_hidden_from_screen_readers
    render_inline(UI::SeparatorComponent.new(label: "or"))

    assert_selector "span.text-text-muted", text: "or"
    assert_no_selector "[role='separator'], [aria-hidden], [aria-label], [data-slot][role]", visible: :all
  end

  def test_a_labelled_separator_takes_classes_and_attributes_on_its_wrapper
    render_inline(UI::SeparatorComponent.new(label: "or", class: "my-4", id: "or"))

    assert_selector "div#or.my-4.flex.w-full", text: "or"
  end

  # role="separator" hides its text from screen readers, so the label would be lost.
  def test_a_label_on_a_semantic_separator_raises
    error = assert_raises(ArgumentError) { UI::SeparatorComponent.new(label: "or", decorative: false) }

    assert_includes error.message, "decorative"
  end

  def test_a_label_on_a_vertical_separator_raises
    error = assert_raises(ArgumentError) { UI::SeparatorComponent.new(label: "or", orientation: :vertical) }

    assert_includes error.message, "horizontal"
  end
end
