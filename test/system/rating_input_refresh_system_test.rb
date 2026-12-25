# frozen_string_literal: true

require "system_test_helper"
load_component "rating_input", "rating_input_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/rating_input", controllers: %w[rating]) do
  view = ActionController::Base.new.view_context
  state = {value: 1, max: 5, name: "rating"}.merge(BrowserHarness.server_state || {})
  sleep state[:slow] if state[:slow]
  rating = UI::RatingInputComponent.new(**state.slice(:value, :max, :name, :url)).render_in(view)
  view.tag.form(view.safe_join([rating, view.tag.button("Save")]), action: "/save/#{state[:path]}", method: "post")
end

class RatingInputRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def wait_for_the_answer_from(url)
    traffic = page.driver.browser.network.traffic
    Timeout.timeout(5) { sleep 0.02 until traffic.any? { |exchange| exchange.url.to_s.end_with?(url) && exchange.finished? } }
  end

  def open_rating(**state)
    BrowserHarness.server_state = {path: "refresh/rating_input#{guarded}", **state}
    visit_scenario("refresh/rating_input#{guarded}")
  end

  def choose(index)
    press(:Tab) until page.evaluate_script("document.activeElement.ariaLabel") == "Rate #{index} of 5"
    press(:Enter)

    assert_selector "button[aria-label='Rate #{index} of 5'][aria-pressed=true]"
  end

  # Yields while the server is still answering.
  def save_slowly(**state)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(slow: 0.5, **state)
    expect_a_morph
    click_button "Save"

    assert_selector "form[aria-busy]"
    yield
    wait_for_the_morph
  end

  # The stars filled, the star said to be chosen, and what the form would send.
  def assert_rating(value)
    pressed = value.zero? ? [] : [value.to_s]

    assert_equal value, all("button.text-warning-icon", minimum: 0).size
    assert_equal value, all("svg[fill=currentColor]", minimum: 0).size
    assert_equal pressed, all("button[aria-pressed=true]", minimum: 0).map { |star| star["aria-label"][/\d/] }
    assert_equal value.to_s, find("input[name=rating]", visible: :all).value
    assert_no_stimulus_errors
  end

  def test_an_unsaved_choice_stays
    open_rating
    choose 4
    2.times { refresh_page }

    assert_rating 4
  end

  def test_an_unsaved_choice_stays_when_the_server_changes_its_own
    open_rating
    choose 4
    refresh_page(value: 2)

    assert_rating 4
  end

  def test_a_rating_nobody_touched_follows_the_server
    open_rating
    refresh_page(value: 3)

    assert_rating 3
  end

  def test_once_the_server_has_the_choice_it_can_change_it
    open_rating
    choose 4
    refresh_page(value: 4)
    refresh_page(value: 2)

    assert_rating 2
  end

  def test_a_choice_there_is_no_longer_a_star_for_gives_way_to_the_servers
    open_rating
    choose 4
    refresh_page(max: 3)

    assert_rating 1
  end

  # An "add another" form comes back blank after it saves.
  def test_saving_the_form_gives_the_rating_back_to_the_server
    open_rating(value: 0)
    choose 4
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_rating 0
  end

  def test_a_star_chosen_while_the_form_is_saving_stays
    open_rating
    choose 4
    save_slowly(value: 4) { choose 5 }

    assert_rating 5
    refresh_page(value: 4)

    assert_rating 5
  end

  def test_a_star_put_back_while_the_form_is_saving_stays_put_back
    open_rating
    choose 4
    save_slowly(value: 4) { choose 1 }

    assert_rating 1
  end

  # The refused form shows the rating it was sent, which isn't saved.
  def test_a_choice_stays_when_its_save_is_refused_and_someone_else_changes_the_page
    open_rating
    choose 4
    save_slowly(value: 4, refuse: true) { nil }

    assert_rating 4
    2.times { refresh_page(value: 2) }

    assert_rating 4
  end

  def test_a_star_put_back_during_a_refused_save_stays_put_back
    open_rating
    choose 4
    save_slowly(value: 4, refuse: true) { choose 1 }

    assert_rating 1
  end

  def test_a_choice_changed_and_changed_back_without_a_save_follows_the_server
    open_rating
    choose 4
    choose 1
    refresh_page(value: 2)

    assert_rating 2
  end

  # "/nowhere" answers 404 and "/stream" answers 200.
  {"/nowhere" => ["not_saved_stays", 4], "/stream" => ["saved_follows_the_server", 2]}.each do |url, (outcome, stars)|
    define_method(:"test_a_choice_that_was_sent_and_#{outcome}") do
      open_rating(name: nil, url: url)
      choose 4
      wait_for_the_answer_from url
      refresh_page(name: nil, url: url, value: 2)

      assert_selector "button.text-warning-icon", count: stars
      assert_selector "button[aria-label='Rate #{stars} of 5'][aria-pressed=true]"
    end
  end
end

class RatingInputRefreshBesideAGuardSystemTest < RatingInputRefreshSystemTest
  def guarded = "/guarded"
end
