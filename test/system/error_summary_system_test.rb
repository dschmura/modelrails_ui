# frozen_string_literal: true

require "system_test_helper"
load_component "error_summary", "error_summary_component.rb.tt"

BrowserHarness.refreshing_scenario("error_summary/form", controllers: []) do
  summary = UI::ErrorSummaryComponent.new(items: [{message: "Title can't be blank", href: "#title"}])
  %(#{summary.render_in(ActionController::Base.new.view_context)}<label>Title <input id="title"></label><label>Notes <input id="notes"></label>).html_safe
end

class ErrorSummarySystemTest < BrowserTestCase
  def focused = page.evaluate_script("document.activeElement.id")

  def test_an_error_leads_to_its_field_and_what_is_typed_stays
    visit_scenario("error_summary/form")
    find("#notes").set("Half a note")
    page.execute_script("addEventListener('turbo:load', () => { window.loadedAgain = true })")

    page.execute_script("document.querySelector('[data-slot=error-summary] a').focus()")
    page.driver.browser.keyboard.type(:enter)
    sleep 0.5

    assert_equal "title", focused
    assert_equal "Half a note", find("#notes").value
    refute page.evaluate_script("window.loadedAgain")
  end
end
