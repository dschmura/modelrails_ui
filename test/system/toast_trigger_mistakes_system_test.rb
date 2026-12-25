# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "toast_trigger", "toast_trigger_component.rb.tt"

# server_state is the environment the page is served from.
BrowserHarness.scenario("toast_trigger/mistakes", controllers: %w[toast-trigger]) do
  view = ActionController::Base.new.view_context
  usual, Rails.env = Rails.env, BrowserHarness.server_state
  buttons = {"No template" => %w[gone notes], "Not a template" => %w[notes notes], "No region" => %w[tour-toast gone],
             "Silent region" => %w[tour-toast silent], "Switched off" => %w[tour-toast off],
             "All there" => %w[tour-toast notes]}.map do |text, (template, region)|
    UI::ToastTriggerComponent.new(template: template, region: region).render_in(view) { text }
  end
  view.safe_join(buttons) + <<~HTML.html_safe
    <div id="notes" role="status"></div><div id="silent"></div><div id="off" aria-live="off"></div>
    <template id="tour-toast"><p>The tour starts on Monday</p></template>
    <script>window.logged = []; console.error = (message) => window.logged.push(message)</script>
  HTML
ensure
  Rails.env = usual
end

class ToastTriggerMistakesSystemTest < BrowserTestCase
  def log_after(button, environment: "development")
    BrowserHarness.server_state = environment
    visit_scenario("toast_trigger/mistakes")
    click_button button
    page.evaluate_script("window.logged")
  end

  def test_a_missing_template_is_logged
    assert_equal ["toast_trigger: no <template> has the id \"gone\""], log_after("No template")
    assert_equal ["toast_trigger: no <template> has the id \"notes\""], log_after("Not a template")
  end

  def test_a_missing_region_is_logged
    assert_equal ["toast_trigger: no region has the id \"gone\""], log_after("No region")
  end

  def test_a_region_screen_readers_dont_follow_is_logged_and_still_used
    assert_equal ["toast_trigger: the region \"silent\" needs role=\"status\", or screen readers won't read the toast"],
      log_after("Silent region")
    assert_selector "#silent > p"
    assert_match(/the region "off" needs role="status"/, log_after("Switched off").first)
  end

  def test_nothing_is_logged_when_all_is_there
    assert_empty log_after("All there")
    assert_selector "#notes > p"
  end

  def test_nothing_is_logged_in_production
    assert_empty log_after("No template", environment: "production")
    assert_empty log_after("No region", environment: "production")
    assert_no_stimulus_errors
  end
end
