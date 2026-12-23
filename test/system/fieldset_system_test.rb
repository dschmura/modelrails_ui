# frozen_string_literal: true

require "system_test_helper"
load_component "input", "input_component.rb.tt"
load_component "fieldset", "fieldset_component.rb.tt"

BrowserHarness.scenario("fieldset/disabled") do
  view = ActionController::Base.new.view_context
  {open: false, closed: true}.map { |name, disabled|
    view.render(UI::FieldsetComponent.new(legend: name.to_s, hint: "Hint", disabled: disabled)) do
      view.render(UI::InputComponent.new(name: name, "aria-label": name))
    end
  }.join
end

# The control carries no `disabled` attribute, so only a browser can say it is disabled.
class FieldsetSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("fieldset/disabled")
  end

  def test_a_disabled_fieldset_disables_the_controls_inside
    assert disabled?("closed")
    refute disabled?("open")
  end

  def test_axe_is_clean
    assert_axe_clean
  end

  private

  def disabled?(name)
    page.evaluate_script(%{document.querySelector("input[name='#{name}']").matches(":disabled")})
  end
end
