# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"
load_component "toast_trigger", "toast_trigger_component.rb.tt"

class ToastTriggerRenderTest < ViewComponent::TestCase
  def render_trigger(text = "When is the tour?", **opts)
    render_inline(UI::ToastTriggerComponent.new(template: "tour-toast", region: "toasts", **opts)) { text }
  end

  def test_it_is_a_button_with_the_blocks_text
    render_trigger

    assert_selector "button[type='button'].btn-primary", exact_text: "When is the tour?"
  end

  def test_it_takes_the_options_of_a_button
    render_trigger(variant: :outline, tone: :neutral, type: "submit", id: "tour", class: "mt-4", data: {test: "tour"})

    assert_selector "button[type='submit'].btn-secondary.mt-4#tour[data-test='tour']"
  end

  def test_the_callers_data_does_not_replace_the_wiring
    render_trigger(data: {controller: "shop", action: "click->shop#count", toast_trigger_region_value: "shop"}, "data-action": "x")

    assert_selector "button[data-controller='toast-trigger shop'][data-toast-trigger-region-value='toasts']"
    assert_selector "button[data-action='toast-trigger#show click->shop#count'][data-toast-trigger-template-value='tour-toast']"
  end

  def test_a_blank_template_or_region_raises
    %i[template region].each do |option|
      error = assert_raises(ArgumentError) { render_trigger(option => " ") }

      assert_match(/#{option}: can't be blank/, error.message)
    end
  end

  def test_a_button_with_no_name_raises_unless_it_has_an_aria_label
    error = assert_raises(ArgumentError) { render_trigger(" ") }

    assert_match(/needs text/, error.message)
    render_trigger(" ", "aria-label": "Tour dates")

    assert_selector "button[aria-label='Tour dates']"
  end
end
