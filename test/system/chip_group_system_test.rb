# frozen_string_literal: true

require "system_test_helper"
load_component "chip_group", "chip_group_component.rb.tt"

BrowserHarness.scenario("chip_group/names") do
  view = ActionController::Base.new.view_context
  UI::ChipGroupComponent.new(name: "prefs[days]", label: "Active days", items: [
    {value: "mon", label: "Mon", aria_label: "Monday"},
    {value: "weekend", label: "Weekend"}
  ]).render_in(view)
end

class ChipGroupSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("chip_group/names")
  end

  def test_a_chip_is_named_by_its_full_word_or_else_its_text
    assert_equal ["Monday", "Weekend"], accessible_names("checkbox")
  end

  def test_the_short_text_stays_visible
    assert_text "Mon"
    assert_no_text "Monday"
  end

  def test_axe_has_nothing_left_to_review
    assert_axe_settled "aria-prohibited-attr", "label", "form-field-multiple-labels", "label-content-name-mismatch"
    assert_axe_clean
  end
end
