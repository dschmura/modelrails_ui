# frozen_string_literal: true

require "system_test_helper"
load_component "label", "label_component.rb.tt"
load_component "form_field", "form_field_component.rb.tt"
load_component "switch", "switch_component.rb.tt"

BrowserHarness.scenario("switch/names") do
  view = ActionController::Base.new.view_context
  field = UI::FormFieldComponent.new(label: "Weekly digest", hint: "Sent on Mondays", id: "digest")

  view.safe_join([
    view.render(UI::SwitchComponent.new(name: "news", label: "Product news")),
    view.render(UI::SwitchComponent.new(name: "dark", "aria-label": "Dark mode")),
    view.render(field) { view.render(UI::SwitchComponent.new(name: "digest", **field.input_attrs)) },
    view.render(UI::SwitchComponent.new(name: "beta", label: "Beta features", disabled: true))
  ])
end

BrowserHarness.scenario("switch/same_name_twice") do
  view = ActionController::Base.new.view_context
  view.safe_join(["First", "Second"].map { |label|
    view.render(UI::SwitchComponent.new(name: "active", label: label))
  })
end

class SwitchSystemTest < BrowserTestCase
  def test_each_way_of_naming_a_switch_gives_exactly_that_name
    visit_scenario("switch/names")

    assert_equal ["Product news", "Dark mode", "Weekly digest", "Beta features"], accessible_names("switch")
  end

  def test_axe_has_nothing_left_to_review
    visit_scenario("switch/names")

    assert_axe_settled "form-field-multiple-labels", "label", "aria-prohibited-attr"
    assert_axe_clean
  end

  def test_clicking_the_text_toggles_the_switch_once
    visit_scenario("switch/names")

    find("span", exact_text: "Product news").click

    assert on?("news")
  end

  def test_clicking_a_disabled_switch_does_nothing
    visit_scenario("switch/names")

    find("span", exact_text: "Beta features").click

    refute on?("beta")
  end

  def test_the_space_key_toggles_the_switch
    visit_scenario("switch/names")

    page.execute_script(%{document.querySelector("input[name='dark']").focus()})
    press(:Space)

    assert on?("dark")
  end

  # Two rows of a list can share a name, and so an id.
  def test_the_text_toggles_its_own_switch_when_two_share_an_id
    visit_scenario("switch/same_name_twice")

    find("span", exact_text: "Second").click

    assert_equal [false, true],
      page.evaluate_script(%{Array.from(document.querySelectorAll("input"), (input) => input.checked)})
  end

  private

  def on?(name)
    page.evaluate_script(%{document.querySelector("input[name='#{name}']").checked})
  end
end
