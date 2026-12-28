# frozen_string_literal: true

require "system_test_helper"
load_component "gallery", "gallery_component.rb.tt"

BrowserHarness.scenario("gallery/icons", controllers: %w[gallery modal]) do
  picture = "data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg'/>"
  gallery = UI::GalleryComponent.new.render_in(ActionController::Base.new.view_context) do |g|
    g.with_image(src: picture, alt: "Forest canopy")
    g.with_image(src: picture, alt: "City street")
  end
  "<style>button { color: inherit } .text-text-body { color: rgb(200, 210, 220) }</style>#{gallery}".html_safe
end

# A dialog doesn't take the page's text color: the browser gives it black, which dark mode's surface hides.
class GalleryIconsSystemTest < BrowserTestCase
  def test_the_icons_have_the_counters_color
    visit_scenario("gallery/icons")
    find("button[aria-label='Enlarge Forest canopy']").click

    assert_selector "dialog:modal svg", count: 3
    assert_equal ["rgb(200, 210, 220)"], colors_of("dialog [data-gallery-target=count]")
    assert_equal ["rgb(200, 210, 220)"], colors_of("dialog button svg")
  end

  private

  def colors_of(selector)
    page.evaluate_script("[...document.querySelectorAll(arguments[0])].map((node) => getComputedStyle(node).color)", selector).uniq
  end
end
