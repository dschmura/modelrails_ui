# frozen_string_literal: true

require "system_test_helper"
load_component "gallery", "gallery_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/gallery", controllers: %w[gallery modal]) do
  view = ActionController::Base.new.view_context
  pictures = BrowserHarness.server_state.to_h.fetch(:pictures, %w[Ash Birch Cedar])
  UI::GalleryComponent.new.render_in(view) do |g|
    pictures.each do |name|
      svg = %(<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80"><title>#{name}</title></svg>)
      g.with_image(src: "data:image/svg+xml,#{ERB::Util.url_encode(svg)}", alt: name, caption: "A #{name} tree")
    end
  end
end

class GalleryRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_picture(name)
    visit_scenario("refresh/gallery#{guarded}")
    find("button[aria-label='Enlarge #{name}, A #{name} tree']").click
    find("dialog[open]")
  end

  # What the lightbox shows: the picture's own name, its alt, its caption and its place.
  def shown
    page.evaluate_script(<<~JS)
      (() => {
        const image = document.querySelector("[data-gallery-target=image]")
        const text = (name) => document.querySelector(`[data-gallery-target=${name}]`)?.textContent ?? "no " + name
        const title = decodeURIComponent(image.getAttribute("src") ?? "").match(/<title>(.*)<\\/title>/)?.[1] ?? "no picture"
        return [title, image.alt, text("caption"), text("count")]
      })()
    JS
  end

  def test_an_open_lightbox_keeps_its_picture
    open_picture("Birch")
    refresh_page

    assert_selector "dialog:modal"
    assert_equal ["Birch", "Birch", "A Birch tree", "2 / 3"], shown
  end

  def test_a_picture_still_showing_is_not_loaded_again
    open_picture("Birch")
    page.execute_script(<<~JS)
      window.__loads = 0
      document.querySelector("[data-gallery-target=image]").addEventListener("load", () => { window.__loads += 1 })
    JS
    refresh_page
    sleep 0.2 # time for a load to finish

    assert_equal 0, page.evaluate_script("window.__loads")
  end

  def test_the_picture_stays_when_others_arrive_before_it
    open_picture("Birch")
    refresh_page(pictures: %w[Alder Ash Birch Cedar])

    assert_equal ["Birch", "Birch", "A Birch tree", "3 / 4"], shown
    find("button[aria-label='Next image']").click

    assert_equal ["Cedar", "Cedar", "A Cedar tree", "4 / 4"], shown
  end

  def test_the_next_picture_takes_the_place_of_a_removed_one
    open_picture("Birch")
    refresh_page(pictures: %w[Ash Cedar])

    assert_equal ["Cedar", "Cedar", "A Cedar tree", "2 / 2"], shown
  end

  def test_the_last_picture_shows_when_the_one_at_the_end_is_removed
    open_picture("Cedar")
    refresh_page(pictures: %w[Ash Birch])

    assert_equal ["Birch", "Birch", "A Birch tree", "2 / 2"], shown
  end

  def test_the_counter_appears_when_a_single_picture_gets_company
    BrowserHarness.server_state = {pictures: %w[Birch]}
    open_picture("Birch")
    refresh_page(pictures: %w[Ash Birch])

    assert_equal ["Birch", "Birch", "A Birch tree", "2 / 2"], shown
  end

  def test_the_lightbox_closes_when_no_picture_is_left
    open_picture("Birch")
    refresh_page(pictures: [])

    assert_no_selector "dialog[open]"
    assert_equal "MAIN", page.evaluate_script("document.activeElement.tagName")
    assert_no_stimulus_errors
  end

  def test_the_host_hears_of_a_new_place_but_not_of_an_unchanged_one
    open_picture("Birch")
    page.execute_script(<<~JS)
      window.__places = []
      document.addEventListener("gallery:navigated", ({ detail }) => window.__places.push(detail.index))
    JS
    refresh_page

    assert_empty page.evaluate_script("window.__places")
    refresh_page(pictures: %w[Alder Ash Birch])

    assert_equal [2], page.evaluate_script("window.__places")
  end

  def test_a_closed_lightbox_stays_closed_and_leaves_focus_alone
    open_picture("Birch")
    press(:Escape)

    assert_no_selector "dialog[open]"
    page.execute_script(%(document.querySelector("button[aria-label='Enlarge Ash, A Ash tree']").focus()))
    refresh_page(pictures: %w[Ash])

    assert_equal "Enlarge Ash, A Ash tree", page.evaluate_script("document.activeElement.getAttribute('aria-label')")
    assert_no_selector "dialog[open]"
    assert_no_stimulus_errors
  end
end

class GalleryRefreshBesideAGuardSystemTest < GalleryRefreshSystemTest
  def guarded = "/guarded"
end
