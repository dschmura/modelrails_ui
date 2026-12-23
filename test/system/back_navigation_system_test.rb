# frozen_string_literal: true

require "system_test_helper"

BrowserHarness.refreshing_scenario("back_navigation/start", controllers: []) { "Where we started" }

class BackNavigationSystemTest < BrowserTestCase
  # A second Stimulus would answer every click twice.
  def test_coming_back_to_a_page_keeps_the_stimulus_that_was_running
    visit_scenario("back_navigation/start")
    page.execute_script("window.__stimulusErrors.push('from the first visit')")
    leave_and_come_back

    assert_text "Where we started"
    assert_equal ["from the first visit"], page.evaluate_script("window.__stimulusErrors")
  end
end
