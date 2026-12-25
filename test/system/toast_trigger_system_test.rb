# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "toaster", "toaster_component.rb.tt"
load_component "toast_trigger", "toast_trigger_component.rb.tt"

TOAST_TRIGGER = lambda do |region, **options|
  UI::ToastTriggerComponent.new(template: "tour-toast", region: region, **options)
    .render_in(ActionController::Base.new.view_context) { "When is the tour?" }
end

BrowserHarness.refreshing_scenario("toast_trigger/toaster", controllers: %w[toaster toast-trigger]) do
  view = ActionController::Base.new.view_context
  toast = UI::ToasterComponent::ToastComponent.new(message: "The tour starts on Monday", duration: 0).render_in(view)
  toaster = UI::ToasterComponent.new(id: "toasts").render_in(view) do |tray|
    tray.with_toast(message: BrowserHarness.server_state, duration: 0) if BrowserHarness.server_state
  end
  view.safe_join([toaster, view.tag.template(toast, id: "tour-toast"),
    TOAST_TRIGGER.call("toasts")])
end

BrowserHarness.scenario("toast_trigger/own_region", controllers: %w[toast-trigger]) do
  <<~HTML
    <div id="notes" role="status"></div>
    <template id="tour-toast"><p>The tour starts on Monday</p></template>
    #{TOAST_TRIGGER.call("notes", data: {action: "click->shop#count"})}
  HTML
end

class ToastTriggerSystemTest < BrowserTestCase
  def toast = "The tour starts on Monday"

  def test_enter_and_space_each_show_a_toast_and_focus_stays_on_the_button
    visit_scenario("toast_trigger/toaster")

    assert_no_text toast
    press(:Tab)
    press(:Enter)

    assert_selector "#toasts > [data-open=true]", text: toast, count: 1
    press(:Space)

    assert_selector "#toasts > [data-open=true]", text: toast, count: 2
    assert_equal "When is the tour?", page.evaluate_script("document.activeElement.textContent.trim()")
    assert_axe_clean
    assert_no_stimulus_errors
  end

  def test_a_shown_toast_can_be_dismissed_and_shown_again
    visit_scenario("toast_trigger/toaster")
    click_button "When is the tour?"
    find("#toasts > [data-open=true]")
    find("button[aria-label=Dismiss]").click

    assert_selector "#toasts > [data-open=false]", visible: :all
    click_button "When is the tour?"

    assert_selector "#toasts > [data-open=true]", text: toast, count: 1
  end

  def test_it_copies_into_an_apps_own_region
    visit_scenario("toast_trigger/own_region")
    2.times { click_button "When is the tour?" }

    assert_selector "#notes[role=status] > p", text: toast, count: 2
    assert_axe_clean
  end

  def test_a_toast_someone_is_reading_stays_when_the_page_refreshes
    visit_scenario("toast_trigger/toaster")
    click_button "When is the tour?"
    find("#toasts > [data-open=true]")
    2.times { refresh_page }

    assert_selector "#toasts > [data-open=true]", text: toast, count: 1
    find("button[aria-label=Dismiss]").click

    assert_no_selector "#toasts > [data-open=true]"
  end

  def test_a_toast_the_server_sends_with_a_refresh_is_shown
    visit_scenario("toast_trigger/toaster")
    click_button "When is the tour?"
    find("#toasts > [data-open=true]")
    refresh_page("Saved")

    assert_selector "#toasts > [data-open=true]", text: "Saved"
  end

  def test_it_works_after_a_refresh_and_after_coming_back
    visit_scenario("toast_trigger/toaster")
    refresh_page
    leave_and_come_back
    click_button "When is the tour?"

    assert_selector "#toasts > [data-open=true]", text: toast, count: 1
  end
end
