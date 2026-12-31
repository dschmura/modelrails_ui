# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "quote", "quote_component.rb.tt"

BrowserHarness.refreshing_scenario("quote_beside", controllers: %w[quote]) do
  view = ActionController::Base.new.view_context
  # The placing and hiding that the component's classes do, which this page has no stylesheet for.
  style = view.tag.style("[data-controller=quote] { position: relative } [data-quote-target=shortcut] { position: absolute } [hidden] { display: none }")
  post = UI::QuoteComponent.new(to: "body", id: "post").render_in(view) { view.tag.p("The first day was long.", style: "margin: 0") }
  reply = UI::QuoteComponent.new(to: "body", id: "reply").render_in(view) { view.tag.p("I was there too.") }
  space = view.tag.div("", style: "height: 200px")
  view.safe_join([style, post, space, reply, view.tag.textarea(id: "body", rows: 12, "aria-label": "Comment")])
end

class QuoteBesideTheSelectionSystemTest < BrowserTestCase
  SHORTCUT = "[data-quote-target=shortcut]"
  private_constant :SHORTCUT

  def setup
    super
    visit_scenario("quote_beside")
  end

  def test_it_shows_while_text_in_the_passage_is_selected
    assert_no_selector SHORTCUT
    select_text("#reply p", 2, 11)

    assert_selector "#reply #{SHORTCUT}", text: "Quote", count: 1
    assert_no_selector "#post #{SHORTCUT}"
    page.execute_script("getSelection().removeAllRanges()")

    assert_no_selector SHORTCUT
  end

  def test_it_quotes_the_selection_and_goes
    select_text("#reply p", 2, 11)
    find("#reply #{SHORTCUT}").click

    assert_no_selector SHORTCUT
    assert_equal "> was there\n\n", page.evaluate_script("document.getElementById('body').value")
  end

  def test_a_press_that_clears_the_selection_still_quotes
    page.execute_script("document.addEventListener('pointerdown', () => setTimeout(() => getSelection().removeAllRanges()))")
    select_text("#reply p", 2, 11)
    x, y = find("#reply #{SHORTCUT}").evaluate_script("(({ x, y, width, height }) => [x + width / 2, y + height / 2])(this.getBoundingClientRect())")
    mouse = page.driver.browser.mouse
    mouse.move(x: x, y: y)
    mouse.down
    sleep 0.2 # as long as a finger stays down
    mouse.up

    assert_equal "> was there\n\n", page.evaluate_script("document.getElementById('body').value")
    assert_no_selector SHORTCUT
  end

  # The press ends elsewhere, so no click comes.
  def test_a_press_that_is_let_go_elsewhere_leaves_nothing_behind
    select_text("#reply p", 2, 11)
    find("#reply #{SHORTCUT}").execute_script("this.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }))")
    page.execute_script("getSelection().removeAllRanges(); document.dispatchEvent(new PointerEvent('pointerup', { bubbles: true }))")

    assert_no_selector SHORTCUT
  end

  def test_it_sits_above_the_selection
    select_text("#reply p", 2, 11)

    assert_operator place[:bottom], :<=, place[:text_top]
    assert_in_delta place[:text_middle], place[:middle], 1
  end

  def test_with_no_room_above_it_sits_below
    select_text("#post p", 4, 13)

    assert_operator place[:top], :>=, place[:text_bottom]
  end

  def test_at_the_edge_it_stays_inside_the_passage
    select_text("#reply p", 0, 1)

    assert_operator place[:left], :>=, place[:box_left]
  end

  def test_escape_hides_it
    select_text("#reply p", 2, 11)

    assert_selector SHORTCUT
    press :Escape

    assert_no_selector SHORTCUT
  end

  # The button under the passage does the same, so the keyboard doesn't meet both.
  def test_it_is_no_tab_stop
    select_text("#reply p", 2, 11)

    assert_equal "-1", find(SHORTCUT)["tabindex"]
    assert_axe_clean
  end

  def test_a_refresh_hides_it_and_a_new_selection_shows_it
    select_text("#reply p", 2, 11)
    refresh_page
    page.execute_script("getSelection().removeAllRanges()")
    select_text("#reply p", 2, 11)

    assert_selector "#reply #{SHORTCUT}"
    assert_no_stimulus_errors
  end

  private

  def place
    page.evaluate_script(<<~JS).transform_keys(&:to_sym)
      (() => {
        const button = document.querySelector("#{SHORTCUT}:not([hidden])").getBoundingClientRect()
        const text = getSelection().getRangeAt(0).getBoundingClientRect()
        const box = document.querySelector("#{SHORTCUT}:not([hidden])").parentElement.getBoundingClientRect()
        return { top: button.top, bottom: button.bottom, left: button.left, middle: button.left + button.width / 2,
                 text_top: text.top, text_bottom: text.bottom, text_middle: text.left + text.width / 2, box_left: box.left }
      })()
    JS
  end

  def select_text(selector, from, to)
    page.execute_script(<<~JS, selector, from, to)
      const text = document.querySelector(arguments[0]).firstChild
      getSelection().setBaseAndExtent(text, arguments[1], text, arguments[2])
    JS
    page.evaluate_async_script("requestAnimationFrame(() => requestAnimationFrame(arguments[0]))")
  end
end
