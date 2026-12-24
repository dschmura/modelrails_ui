# frozen_string_literal: true

require "system_test_helper"
load_component "carousel", "carousel_component.rb.tt"

# The harness has no stylesheet, so each page writes out the layout it is about. The gem's
# own is `row`. A host can change it to show several slides at once, or not to clip.
CAROUSEL_LAYOUTS = {
  "row" => {slide: "100%", overflow: "hidden"},
  "two_at_once" => {slide: "50%", overflow: "hidden"},
  "unclipped" => {slide: "100%", overflow: "visible"},
  "sliding" => {slide: "100%", overflow: "hidden", move: "transform 1s"}
}.freeze

CAROUSEL_LAYOUTS.each do |name, layout|
  BrowserHarness.refreshing_scenario("carousel/#{name}", controllers: %w[carousel]) do
    view = ActionController::Base.new.view_context
    links = BrowserHarness.server_state.to_h.fetch(:links, %w[One Two Three])
    carousel = UI::CarouselComponent.new.render_in(view) do |c|
      links.each { |text| c.with_slide { view.tag.a(text, href: "##{text}") } }
    end
    css = "[data-controller=carousel] { width: 400px; overflow: #{layout[:overflow]} } " \
          "[data-carousel-target=track] { display: flex; transition: #{layout[:move] || "none"} } " \
          "[aria-roledescription=slide] { flex: 0 0 #{layout[:slide]} }"
    view.safe_join([view.tag.style(css), view.tag.button("Before", type: "button"), carousel])
  end
end

class CarouselSlidesSystemTest < BrowserTestCase
  def guarded = ""

  def open_carousel(layout)
    visit_scenario("carousel/#{layout}#{guarded}")
    settle
  end

  # The browser reports which slides are in view after it has painted.
  def settle = page.evaluate_async_script("requestAnimationFrame(() => requestAnimationFrame(() => setTimeout(arguments[0], 50)))")

  def next_slide
    find("button[aria-label='Next slide']").click
    settle
  end

  # The links Tab stops on, from the button before the carousel to the one that ends it.
  def links_reached
    find_button("Before").click
    reached = []
    Timeout.timeout(5) do
      press(:Tab)
      until page.evaluate_script("document.activeElement.tagName") == "BUTTON"
        reached << page.evaluate_script("document.activeElement.textContent")
        press(:Tab)
      end
    end
    reached
  end

  def slide_in_the_frame
    page.evaluate_script(<<~JS)
      (() => {
        const left = document.querySelector("[data-controller=carousel]").getBoundingClientRect().left
        return [...document.querySelectorAll("[aria-roledescription=slide]")]
          .findIndex((slide) => Math.abs(slide.getBoundingClientRect().left - left) < 1) + 1
      })()
    JS
  end

  def position = page.evaluate_script("document.querySelector('[data-carousel-target=status]').textContent")

  def test_tab_reaches_the_links_of_the_slide_in_view_only
    open_carousel("row")

    assert_equal ["One"], links_reached
    assert_equal [1, "1 / 3"], [slide_in_the_frame, position]
    next_slide

    assert_equal ["Two"], links_reached
    assert_equal [2, "2 / 3"], [slide_in_the_frame, position]
  end

  # A browser scrolls the frame to bring a link or a found word into view.
  def test_the_next_slide_lines_up_after_the_frame_was_scrolled
    open_carousel("row")
    page.execute_script(<<~JS) # the driver's own click would scroll it back
      document.querySelector("[data-controller=carousel]").scrollLeft = 150
      document.querySelector("button[aria-label='Next slide']").click()
    JS
    settle

    assert_equal [2, "2 / 3"], [slide_in_the_frame, position]
    assert_equal ["Two"], links_reached
  end

  def test_tab_during_a_move_lands_on_the_slide_coming_in_and_stays
    open_carousel("sliding")
    find_button("Before").click
    page.execute_script(%(document.querySelector("button[aria-label='Next slide']").click()))
    press(:Tab)

    assert_equal "Two", page.evaluate_script("document.activeElement.textContent")
    sleep 1.2 # the move is over

    assert_equal "Two", page.evaluate_script("document.activeElement.textContent")
  end

  def test_the_slide_in_view_can_be_reached_when_a_hidden_carousel_moved_and_then_shows
    open_carousel("row")
    page.execute_script(<<~JS)
      document.querySelector("[data-controller=carousel]").hidden = true
      document.querySelector("button[aria-label='Next slide']").click()
    JS
    settle
    page.execute_script("document.querySelector('[data-controller=carousel]').hidden = false")
    settle

    assert_equal ["Two"], links_reached
  end

  def test_tab_reaches_every_slide_that_shows
    open_carousel("two_at_once")

    assert_equal %w[One Two], links_reached
  end

  def test_tab_reaches_every_slide_when_nothing_is_cut_off
    open_carousel("unclipped")

    assert_equal %w[One Two Three], links_reached
  end

  def test_a_refresh_does_not_bring_back_the_links_out_of_view
    open_carousel("row")
    next_slide
    refresh_page(links: %w[One Two Three Four])
    settle

    assert_equal ["Two"], links_reached
    assert_equal [2, "2 / 4"], [slide_in_the_frame, position]
    assert_no_stimulus_errors
  end

  def test_the_back_button_returns_to_a_slide_whose_link_can_be_reached
    open_carousel("row")
    next_slide
    leave_and_come_back
    settle

    assert_equal ["Two"], links_reached
  end
end

class CarouselSlidesBesideAGuardSystemTest < CarouselSlidesSystemTest
  def guarded = "/guarded"
end
