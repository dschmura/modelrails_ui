# frozen_string_literal: true

require "system_test_helper"
load_component "embed", "embed_component.rb.tt"

# X's own script never loads here, as for a reader who blocks it: the tests hold it back.
{"embed/x" => nil, "embed/x_titled" => "Launch announcement"}.each do |name, title|
  BrowserHarness.scenario(name, controllers: %w[embed]) do
    UI::EmbedComponent.new(url: "https://x.com/jack/status/20", title: title).render_in(ActionController::Base.new.view_context)
  end
end

class EmbedSystemTest < BrowserTestCase
  def setup
    super
    page.driver.browser.page.command("Network.setBlockedURLs", urls: ["*twitter.com*"])
  end

  def test_an_x_post_is_a_link_with_a_name_when_the_script_is_blocked
    visit_scenario("embed/x")
    press(:Tab)

    assert_equal "https://twitter.com/i/status/20", page.evaluate_script("document.activeElement.href")
    assert_equal ["Post on X"], accessible_names("link")
    assert_axe_clean
    assert_no_stimulus_errors
  end

  def test_the_callers_title_names_the_link
    visit_scenario("embed/x_titled")

    assert_equal ["Launch announcement"], accessible_names("link")
  end
end
