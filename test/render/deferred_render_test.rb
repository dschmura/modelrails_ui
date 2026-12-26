# frozen_string_literal: true

require "render_test_helper"
load_component "skeleton", "skeleton_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "deferred", "deferred_component.rb.tt"

class DeferredRenderTest < ViewComponent::TestCase
  def render_deferred(**opts, &block)
    render_inline(UI::DeferredComponent.new(id: "visits", src: "/visits", **opts), &block)
  end

  def test_it_is_a_turbo_frame_that_loads_when_it_scrolls_into_view
    render_deferred

    assert_selector "turbo-frame#visits[src='/visits'][loading='lazy']", count: 1
  end

  def test_it_can_load_with_the_page
    render_deferred(loading: :eager)

    assert_selector "turbo-frame[loading='eager']"
  end

  def test_a_skeleton_holds_the_place_until_the_caller_gives_another
    render_deferred

    assert_selector "turbo-frame > [aria-hidden='true'].bg-surface-sunken", visible: :all
    render_deferred { "Counting visits" }

    assert_selector "turbo-frame", exact_text: "Counting visits"
    assert_no_selector "turbo-frame > *"
  end

  # An answer that brings this back hasn't loaded anything.
  def test_the_placeholder_is_marked_whoever_wrote_it
    [nil, proc { "Counting visits" }].each do |placeholder|
      render_deferred(&placeholder)

      assert_equal "deferred-placeholder", page.find("turbo-frame").native.children.first.text
    end
  end

  # A live region only speaks when it was there, empty, before the text came.
  def test_both_live_regions_are_there_and_empty_from_the_start
    render_deferred

    assert_selector "p.sr-only[role='status']", exact_text: "", visible: :all
    assert_selector "p[role='alert']", exact_text: "", visible: :all
  end

  def test_the_try_again_button_waits_out_of_sight
    render_deferred

    assert_selector "button[type='button'][hidden][data-action='deferred#retry']", exact_text: "Try again", visible: :all
    assert_no_selector "button", visible: true
  end

  # Without JavaScript the frame never loads.
  def test_a_page_without_javascript_links_to_the_address
    render_deferred

    assert_selector "noscript a[href='/visits']", exact_text: "Open this section"
  end

  def test_a_blank_id_or_address_raises
    {id: " ", src: nil}.each do |option, blank|
      error = assert_raises(ArgumentError) { render_deferred(option => blank) }

      assert_match(/#{option}: can't be blank/, error.message)
    end
  end

  def test_an_unknown_loading_raises_and_names_the_choices
    error = assert_raises(ArgumentError) { render_deferred(loading: :later) }

    assert_match(/:lazy, :eager/, error.message)
  end

  def test_the_callers_attributes_reach_the_wrapper
    render_deferred(class: "mt-4", data: {test: "visits"})

    assert_selector "div.mt-4[data-test='visits'] > turbo-frame"
  end

  def test_the_callers_data_runs_beside_the_wiring
    render_deferred(data: {controller: "shop", action: "turbo:frame-load->shop#count"})
    wrapper = page.find("[data-controller]")

    assert_equal %w[deferred shop], wrapper["data-controller"].split
    assert_equal "turbo:frame-load->shop#count", wrapper["data-action"].split.last
    assert_includes wrapper["data-action"], "turbo:frame-load->deferred#loaded"
  end
end
