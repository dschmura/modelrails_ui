# frozen_string_literal: true

require "system_test_helper"
load_component "markdown", "markdown_component.rb.tt"

BrowserHarness.refreshing_scenario("markdown/prefetch", controllers: []) do
  markdown = UI::MarkdownComponent.new(text: "[typed](/typed)").render_in(ActionController::Base.new.view_context)
  %(#{markdown}<a href="/ours">ours</a>).html_safe
end

class MarkdownPrefetchSystemTest < BrowserTestCase
  FETCHED = 'performance.getEntriesByType("resource").map((entry) => new URL(entry.name).pathname)'

  def fetched = page.evaluate_script(FETCHED)

  # Our own link comes last and is fetched, so the first one had its time.
  def test_resting_on_a_typed_link_does_not_ask_the_site_for_it
    visit_scenario("markdown/prefetch")
    find("a", text: "typed").hover
    sleep 0.5
    find("a", text: "ours").hover
    Timeout.timeout(5) { sleep 0.02 until fetched.include?("/ours") }

    refute_includes fetched, "/typed"
  end
end
