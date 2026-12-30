# frozen_string_literal: true

require "system_test_helper"
load_component "toaster", "toaster_component.rb.tt"

I18n.backend.store_translations(:fr, modelrails_ui: {toaster: {dismiss: "Fermer"}})

BrowserHarness.scenario("toaster/added", controllers: %w[toaster]) do
  I18n.with_locale(:fr) do
    UI::ToasterComponent.new.render_in(ActionController::Base.new.view_context) do |stack|
      UI::ToasterComponent::ToastComponent::SEVERITIES.each_key do |severity|
        stack.with_toast(message: "Five <new> tours", title: "Saved", severity: severity, duration: 0)
        stack.with_toast(message: "Five <new> tours", severity: severity, duration: 0)
      end
    end
  end
end

# A toast added in the browser is the one the server would have sent.
class ToasterAddedSystemTest < BrowserTestCase
  SEVERITIES = %w[default info success warning danger].freeze

  def toasts = page.evaluate_script("[...document.querySelectorAll('[data-toaster-target=toast][data-open=true]')].map((toast) => toast.outerHTML)")

  def add(**detail)
    page.execute_script("window.dispatchEvent(new CustomEvent('toaster:add', { detail: arguments[0] }))", {duration: 0, **detail})
  end

  def test_each_severity_is_the_same_toast_the_server_sends
    visit_scenario("toaster/added")

    assert_selector "[data-toaster-target=toast][data-open=true]", count: 10
    from_the_server = toasts
    SEVERITIES.each do |severity|
      add(message: "Five <new> tours", title: "Saved", severity: severity)
      add(message: "Five <new> tours", severity: severity)
    end

    assert_selector "[data-toaster-target=toast][data-open=true]", count: 20
    assert_equal from_the_server, toasts.last(10)
    assert_no_stimulus_errors
  end

  def test_its_dismiss_button_is_named_in_the_apps_language
    visit_scenario("toaster/added")
    add(message: "Copied")

    assert_selector "[data-toaster-target=toast][data-open=true]", text: "Copied"
    assert_equal ["Fermer"], accessible_names("button").uniq
    assert_axe_clean
  end

  def test_a_severity_it_does_not_have_shows_the_default_toast
    visit_scenario("toaster/added")
    add(message: "Copied", severity: "purple")

    assert_selector "[data-toaster-target=toast][data-open=true][role=status].bg-surface-raised", text: "Copied"
  end
end
