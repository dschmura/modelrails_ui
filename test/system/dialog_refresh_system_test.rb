# frozen_string_literal: true

require "system_test_helper"
load_component "dialog", "modal_chrome.rb.tt"
load_component "dialog", "dialog_component.rb.tt"
load_component "sheet", "sheet_component.rb.tt"
load_component "drawer", "drawer_component.rb.tt"

{"dialog" => :DialogComponent, "sheet" => :SheetComponent, "drawer" => :DrawerComponent}.each do |name, component|
  BrowserHarness.refreshing_scenario("refresh/#{name}", controllers: %w[modal drawer-drag]) do
    view = ActionController::Base.new.view_context
    state = {id: "edit", text: "Server text one", shown: true, open: false, **BrowserHarness.server_state.to_h}
    behind = view.tag.button("Behind", id: "behind", type: "button", onclick: "this.dataset.clicked = 'yes'")
    modal = UI.const_get(component).new(title: "Edit project", id: state[:id], body_id: "body", open: state[:open]).render_in(view) do |c|
      c.with_trigger { view.tag.button("Open", type: "button") }
      view.safe_join([
        view.tag.p(state[:text]),
        view.tag.button("Inside", id: "inside", type: "button"),
        view.tag.form(view.tag.button("Save"), action: "/save/#{state[:path] || "refresh/#{name}"}", method: "post"),
        view.tag.public_send(:"turbo-frame", id: "step") do
          view.tag.form(view.tag.button("Next step"), action: "/save/refresh/#{name}", method: "post")
        end
      ])
    end
    view.safe_join([view.tag.section(id: "above"), behind, (modal if state[:shown])].compact)
  end
end

class DialogRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_modal(name = "dialog")
    @path = "refresh/#{name}#{guarded}"
    visit_scenario(@path)
    click_button "Open"
    find("dialog[open]")
    page.execute_script(%(document.querySelector("#inside").focus()))
  end

  def dialog_state
    page.evaluate_script(<<~JS)
      (() => {
        const dialog = document.querySelector("dialog")
        const panel = dialog.querySelector("[data-modal-target=panel]")
        return [dialog.open, dialog.matches(":modal"), panel.style.opacity, document.activeElement.id]
      })()
    JS
  end

  %w[dialog sheet drawer].each do |name|
    define_method(:"test_an_open_#{name}_stays_open_and_takes_new_content") do
      open_modal(name)
      sleep 0.3 # the opening animation
      refresh_page(text: "Server text two")

      assert_text "Server text two"
      assert_equal [true, true, "1", "inside"], dialog_state
    end
  end

  def test_the_page_is_usable_after_closing_a_dialog_that_was_refreshed
    open_modal
    refresh_page
    press(:Escape)

    assert_page_usable
  end

  def test_a_dialog_the_visitor_closed_stays_closed
    open_modal
    press(:Escape)

    assert_no_selector "dialog[open]", visible: :all
    refresh_page

    assert_page_usable
  end

  def test_a_dialog_closing_during_the_refresh_still_closes
    open_modal
    press(:Escape)
    refresh_page

    assert_page_usable
  end

  def test_the_page_is_usable_when_the_server_removes_the_dialog
    open_modal
    refresh_page(shown: false)

    assert_no_selector "dialog", visible: :all
    assert_equal "MAIN", page.evaluate_script("document.activeElement.tagName")
    assert_page_usable
  end

  def test_a_replaced_dialog_leaves_the_page_usable_and_still_closes_from_its_backdrop
    open_modal
    refresh_page(id: "other")

    assert_page_usable

    click_button "Open"
    page.execute_script(%(document.querySelector("dialog").click()))

    assert_no_selector "dialog[open]"
  end

  def test_a_dialog_the_server_opened_is_not_opened_again_by_a_refresh
    BrowserHarness.server_state = {open: true}
    visit_scenario("refresh/dialog#{guarded}")
    find("dialog[open]")
    press(:Escape)

    assert_no_selector "dialog[open]", visible: :all
    refresh_page(open: true, text: "Server text two")

    assert_page_usable
  end

  def test_a_dialog_the_visitor_closed_stays_closed_when_it_moves
    BrowserHarness.server_state = {open: true}
    visit_scenario("refresh/dialog#{guarded}")
    # Not Escape: Chrome closes at once for it, and the closing timer would hide a dialog that reopened.
    find("button[aria-label='Close']").click

    assert_no_selector "dialog[open]", visible: :all
    move_the_dialog

    assert_page_usable
  end

  # Moving a node takes a dialog out of the top layer, and Stimulus reconnects its controller.
  def test_an_open_dialog_moved_in_the_page_stays_modal
    open_modal
    move_the_dialog

    assert_selector "dialog:modal"
    press(:Escape)

    assert_page_usable
  end

  def test_the_visitors_own_save_closes_the_dialog
    BrowserHarness.server_state = {path: "refresh/dialog#{guarded}"}
    open_modal
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_page_usable
  end

  def test_a_save_inside_a_frame_leaves_the_dialog_open
    open_modal
    page.execute_script(<<~JS)
      document.addEventListener("turbo:frame-load", () => { document.body.dataset.stepped = "yes" })
    JS
    click_button "Next step"

    assert_selector "body[data-stepped=yes]"
    sleep 0.3 # longer than the closing animation

    assert_equal [true, true, "1"], dialog_state.first(3)
  end

  def test_a_save_answered_by_a_redirected_stream_leaves_the_dialog_open
    BrowserHarness.server_state = {path: "stream"}
    open_modal
    click_button "Save"

    assert_selector "main > p", text: "One more", visible: :all
    sleep 0.3 # longer than the closing animation

    assert_equal [true, true, "1"], dialog_state.first(3)
  end

  def test_a_save_closes_the_dialog_even_when_the_new_page_renders_it_open
    BrowserHarness.server_state = {path: "refresh/dialog#{guarded}"}
    open_modal
    BrowserHarness.server_state = {open: true}
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_page_usable
  end

  private

  def move_the_dialog
    page.execute_script(<<~JS)
      const wrapper = document.querySelector("[data-controller=modal]")
      wrapper.parentElement.insertBefore(wrapper, document.getElementById("above"))
    JS
    page.evaluate_async_script("requestAnimationFrame(() => requestAnimationFrame(arguments[0]))")
  end

  def assert_page_usable
    assert_no_selector "dialog[open]", visible: :all
    find_by_id("behind").click

    assert_equal "yes", find_by_id("behind")["data-clicked"]
    assert_no_stimulus_errors
  end
end

class DialogRefreshBesideAGuardSystemTest < DialogRefreshSystemTest
  def guarded = "/guarded"
end
