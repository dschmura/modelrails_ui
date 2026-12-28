# frozen_string_literal: true

require "system_test_helper"
load_component "gallery", "gallery_component.rb.tt"

BrowserHarness.scenario("gallery/names", controllers: %w[gallery modal]) do
  picture = "data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg'/>"
  UI::GalleryComponent.new.render_in(ActionController::Base.new.view_context) do |g|
    g.with_image(src: picture, alt: "Forest canopy")
    g.with_image(src: picture, alt: "City street", caption: "Downtown")
    g.with_image(src: picture, alt: "Mountain lake", caption: "Mountain lake")
    g.with_image(src: picture, alt: "Harbour", caption: 2024)
  end
end

# WCAG 2.5.3: someone who speaks the words they see has to reach the button.
class GalleryNameSystemTest < BrowserTestCase
  def test_a_pictures_name_has_its_caption_in_it_once
    visit_scenario("gallery/names")

    assert_equal ["Enlarge Forest canopy", "Enlarge City street, Downtown", "Enlarge Mountain lake", "Enlarge Harbour, 2024"],
      accessible_names("button")
    assert_axe_settled("label-content-name-mismatch")
  end

  def test_the_open_picture_window_has_a_name
    visit_scenario("gallery/names")
    find("button[aria-label='Enlarge Forest canopy']").click

    assert_selector "dialog:modal"
    assert_equal ["Enlarged image"], accessible_names("dialog")
  end
end
