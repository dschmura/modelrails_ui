# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "quote", "quote_component.rb.tt"

BrowserHarness.refreshing_scenario("quote", controllers: %w[quote]) do
  view = ActionController::Base.new.view_context
  post = UI::QuoteComponent.new(to: "body", author: "Ana", id: "post").render_in(view) do
    view.safe_join([view.tag.p("The first day was long."), view.tag.p("The second was <b>short</b>.", id: "last")])
  end
  reply = UI::QuoteComponent.new(to: "body", id: "reply").render_in(view) { view.tag.p("I was there too.") }
  form = view.tag.form(view.tag.label("Comment", for: "body") + view.tag.textarea(id: "body", name: "body", rows: 12))
  view.safe_join([post, reply, form])
end

class QuoteSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("quote")
  end

  def test_with_nothing_selected_the_whole_passage_is_quoted
    quote_button("post").click

    assert_equal "Ana wrote:\n\n> The first day was long.\n>\n> The second was <b>short</b>.\n\n", field_value
  end

  def test_the_selected_part_alone_is_quoted
    select_text("#post p", 4, 13)
    quote_button("post").click

    assert_equal "Ana wrote:\n\n> first day\n\n", field_value
  end

  def test_without_an_author_the_quote_stands_alone
    quote_button("reply").click

    assert_equal "> I was there too.\n\n", field_value
  end

  def test_a_quote_goes_after_what_is_typed
    fill_in "Comment", with: "I agree.\n"
    quote_button("reply").click

    assert_equal "I agree.\n\n> I was there too.\n\n", field_value
  end

  def test_the_cursor_waits_below_the_quote
    quote_button("reply").click
    page.driver.browser.keyboard.type("So was I.")

    assert_equal "> I was there too.\n\nSo was I.", field_value
  end

  def test_the_page_hears_of_the_change
    page.execute_script("document.querySelector('form').addEventListener('input', () => { window.heard = document.getElementById('body').value })")
    quote_button("reply").click

    assert_equal "> I was there too.\n\n", page.evaluate_script("window.heard")
  end

  def test_the_keyboard_quotes_what_is_selected
    select_text("#post p", 4, 13)
    quote_button("post").execute_script("this.focus()")
    press :Enter

    assert_equal "Ana wrote:\n\n> first day\n\n", field_value
  end

  # Safari clears the selection as the keyboard reaches a button.
  def test_the_keyboard_quotes_a_selection_that_went_as_it_reached_the_button
    select_text("#post p", 4, 13)
    quote_button("post").execute_script("this.focus()")
    clear_the_selection
    press :Enter

    assert_equal "Ana wrote:\n\n> first day\n\n", field_value
  end

  def test_a_selection_that_went_is_forgotten_when_the_keyboard_moves_on
    focus_the_page
    select_text("#post p", 4, 13)
    quote_button("post").execute_script("this.focus()")
    clear_the_selection
    quote_button("post").execute_script("this.blur(); this.focus()")
    press :Enter

    assert_match(/The second was/, field_value)
  end

  def test_the_keyboard_quotes_the_whole_passage_when_the_selection_went_before
    select_text("#post p", 4, 13)
    clear_the_selection
    quote_button("post").execute_script("this.focus()")
    press :Enter

    assert_match(/The second was/, field_value)
  end

  # A press can clear the selection before the click arrives, as on a phone.
  def test_a_selection_the_press_clears_is_still_quoted
    page.execute_script("document.addEventListener('pointerup', () => getSelection().removeAllRanges(), true)")
    select_text("#post p", 4, 13)
    quote_button("post").click

    assert_equal "Ana wrote:\n\n> first day\n\n", field_value
  end

  def test_a_selection_in_another_passage_is_not_quoted
    select_text("#post p", 4, 13)
    quote_button("reply").click

    assert_equal "> I was there too.\n\n", field_value
  end

  # In Chrome, three clicks on the last paragraph select up to the start of the button after the passage.
  def test_a_selection_that_ends_right_after_the_passage_is_quoted
    page.execute_script(<<~JS)
      getSelection().setBaseAndExtent(document.querySelector("#last").firstChild, 0, document.querySelector("#post button:last-child"), 0)
    JS
    quote_button("post").click

    assert_equal "Ana wrote:\n\n> The second was <b>short</b>.\n\n", field_value
  end

  def test_a_selection_over_two_passages_quotes_the_whole_of_the_one_pressed
    page.execute_script(<<~JS)
      getSelection().setBaseAndExtent(document.querySelector("#last").firstChild, 0, document.querySelector("#reply p").firstChild, 5)
    JS
    quote_button("reply").click

    assert_equal "> I was there too.\n\n", field_value
  end

  def test_axe_is_clean
    assert_axe_clean
    assert_no_stimulus_errors
  end

  private

  def quote_button(id) = find("##{id} button:not([tabindex='-1'])", text: "Quote")

  def field_value = page.evaluate_script("document.getElementById('body').value")

  def select_text(selector, from, to)
    page.execute_script(<<~JS, selector, from, to)
      const text = document.querySelector(arguments[0]).firstChild
      getSelection().setBaseAndExtent(text, arguments[1], text, arguments[2])
    JS
  end

  # The page hears of it a moment later.
  def clear_the_selection
    page.evaluate_async_script("document.addEventListener('selectionchange', () => setTimeout(arguments[0]), { once: true }); getSelection().removeAllRanges()")
  end
end
