# frozen_string_literal: true

require "system_test_helper"
load_component "gallery", "gallery_component.rb.tt"

{"captioned" => "The coast at dusk", "plain" => nil}.each do |name, caption|
  BrowserHarness.scenario("gallery/one_#{name}", controllers: %w[gallery modal]) do
    UI::GalleryComponent.new.render_in(ActionController::Base.new.view_context) do |g|
      g.with_image(src: "data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg'/>", alt: "Coast", caption: caption)
    end
  end
end

class GallerySinglePictureSystemTest < BrowserTestCase
  def open_with_the_keyboard(name)
    visit_scenario("gallery/one_#{name}")
    press(:Tab)
    press(:Enter)
    find("dialog:modal")
  end

  def test_the_lightbox_shows_the_caption_and_no_counter
    lightbox = open_with_the_keyboard("captioned")

    lightbox.assert_text "The coast at dusk"
    lightbox.assert_no_selector "[data-gallery-target=count]", visible: :all
    lightbox.assert_no_selector "button[aria-label='Next image']"

    assert_axe_clean(within: "dialog")
    assert_no_stimulus_errors
  end

  def test_a_picture_without_a_caption_gets_no_empty_bar
    lightbox = open_with_the_keyboard("plain")

    lightbox.assert_no_selector "[data-gallery-target=caption]", visible: :all

    assert_no_stimulus_errors
  end
end
