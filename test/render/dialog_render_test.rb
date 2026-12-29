# frozen_string_literal: true

require "render_test_helper"
require "securerandom"
load_component "dialog", "modal_chrome.rb.tt"
load_component "dialog", "dialog_component.rb.tt"

# STRUCTURE-only render specs. The modal Stimulus controller's BEHAVIOR (showModal
# on trigger, Escape/backdrop close, focus trap + restore) is verified by the
# preview-host browser spec (spec/system/ui/dialog_component_spec.rb in the app) —
# the render harness CANNOT exercise JS, so here we assert the static <dialog>
# scaffolding the controller relies on (a closed native dialog with full ARIA).
class DialogRenderTest < ViewComponent::TestCase
  def test_renders_a_native_dialog_with_modal_semantics
    render_inline(UI::DialogComponent.new(title: "Edit profile", id: "d-native"))

    assert_selector "dialog[role='dialog'][aria-modal='true']", visible: :all
  end

  # 100vh counts the mobile browser bars, which would put a tall panel's footer behind them.
  def test_caps_its_height_by_the_visible_viewport
    render_inline(UI::DialogComponent.new(title: "Edit profile", id: "d-dvh"))

    panel = page.find("dialog > [class*='max-h-']", visible: :all)

    assert_includes panel[:class], "100dvh"
    refute_match(/\b100vh\b/, panel[:class])
  end

  # ModalChrome's wrapper used to lose its whole data hash to a caller's `data:`,
  # taking data-controller="modal" with it — the dialog silently never opened.
  # Covers sheet and drawer too, which share this wrapper.
  def test_caller_data_does_not_displace_the_modal_controller
    render_inline(UI::DialogComponent.new(title: "Edit profile", id: "d1", data: {testid: "edit-dialog"}))

    assert_selector "[data-controller=modal][data-testid='edit-dialog']", visible: :all
  end

  def test_title_is_the_accessible_name_via_aria_labelledby
    render_inline(UI::DialogComponent.new(title: "Edit profile", id: "m1"))

    assert_selector "dialog[aria-labelledby='m1-title']", visible: :all
    assert_selector "h2#m1-title", text: "Edit profile", visible: :all
  end

  def test_description_wires_aria_describedby
    render_inline(UI::DialogComponent.new(title: "T", id: "m2", description: "Sub text"))

    assert_selector "dialog[aria-describedby='m2-description']", visible: :all
    assert_selector "p#m2-description", text: "Sub text", visible: :all
  end

  def test_omits_aria_describedby_without_a_description
    render_inline(UI::DialogComponent.new(title: "T", id: "m3"))

    assert_no_selector "dialog[aria-describedby]", visible: :all
  end

  def test_renders_an_accessible_close_button_wired_to_the_controller
    render_inline(UI::DialogComponent.new(title: "T", id: "d-close"))

    assert_selector "button[type='button'][aria-label='Close'][data-action~='click->modal#close']", visible: :all
  end

  # AAA semantic tokens (the design-token guarantee), not raw Tailwind:
  def test_renders_with_aaa_tokens
    render_inline(UI::DialogComponent.new(title: "T", id: "d-aaa"))

    assert_selector "[data-modal-target='panel'].bg-surface-overlay", visible: :all
    assert_selector "h2.text-text-heading", visible: :all
  end

  def test_wrapper_renders_the_modal_controller_and_trigger_action
    render_inline(UI::DialogComponent.new(title: "T", id: "d-wrapper")) do |dialog|
      dialog.with_trigger { "Open" }
    end

    assert_selector "div[data-controller='modal']", visible: :all
    assert_selector "span[data-action~='click->modal#open']", text: "Open", visible: :all
  end

  def test_wrapper_false_renders_only_the_dialog
    render_inline(UI::DialogComponent.new(title: "T", wrapper: false))

    assert_no_selector "[data-controller='modal']", visible: :all
    assert_selector "dialog[role='dialog']", visible: :all
  end

  def test_size_maps_to_a_max_width_on_the_panel
    render_inline(UI::DialogComponent.new(title: "T", id: "d-size", size: :lg))

    assert_selector "[data-modal-target='panel'].max-w-2xl", visible: :all
  end

  def test_footer_slot_renders_in_a_footer_area
    render_inline(UI::DialogComponent.new(title: "T", id: "d-footer")) do |dialog|
      dialog.with_footer { "Footer actions" }
    end

    assert_text "Footer actions"
  end

  # Key migration (#116): templates read the namespaced key first, fall back to
  # the legacy key a host may already translate, then to inline English.
  def test_close_label_prefers_the_namespaced_key
    with_translations(modelrails_ui: {modal: {close: "Shut it"}}) do
      render_inline(UI::DialogComponent.new(title: "T", id: "d-label-ns")) { "body" }

      assert_selector "button[aria-label='Shut it']", visible: :all
    end
  end

  def test_close_label_falls_back_to_a_legacy_host_translation
    with_translations(modals: {close: "Fermer"}) do
      render_inline(UI::DialogComponent.new(title: "T", id: "d-label-legacy")) { "body" }

      assert_selector "button[aria-label='Fermer']", visible: :all
    end
  end

  def test_close_label_defaults_to_english_with_no_translations
    render_inline(UI::DialogComponent.new(title: "T", id: "d-label-default")) { "body" }

    assert_selector "button[aria-label='Close']", visible: :all
  end

  def test_role_alertdialog_reproduces_the_alert_dialog_contract
    render_inline(UI::DialogComponent.new(title: "Sure?", id: "d1", role: :alertdialog)) { "body" }

    assert_selector "dialog[role='alertdialog']"
    assert_selector "dialog [data-modal-target='panel'][class*='max-w-md']"
  end

  def test_role_defaults_to_dialog_and_unknown_roles_fail_loud
    render_inline(UI::DialogComponent.new(title: "T", id: "d2")) { "body" }

    assert_selector "dialog[role='dialog']"
    assert_raises(ArgumentError) { UI::DialogComponent.new(title: "T", id: "d3", role: :banana) }
  end

  def test_chrome_carries_data_slot_roles
    render_inline(UI::DialogComponent.new(title: "T", id: "d4")) { "body" }

    assert_selector "header[data-slot='header']"
    assert_selector "[data-slot='body']#d4-body"
    assert_selector "button[data-slot='close']"
  end

  def test_footer_slot_carries_its_role
    render_inline(UI::DialogComponent.new(title: "T", id: "d5")) do |d|
      d.with_footer { "F" }
      "body"
    end

    assert_selector "[data-slot='footer']", text: "F"
  end

  def test_the_shared_modal_opens_as_an_alert_dialog_when_asked
    assert shared_modal(role: :alertdialog).has_css?("dialog[role=alertdialog]", visible: :all)
    assert shared_modal(role: :alertdialog, trigger: "Delete").has_css?("dialog[role=alertdialog]", visible: :all)
  end

  def test_the_shared_modal_is_a_plain_dialog_by_default
    assert shared_modal.has_css?("dialog[role=dialog]", visible: :all)
  end

  private

  def with_translations(hash)
    I18n.backend.store_translations(:en, hash)
    yield
  ensure
    I18n.backend.reload!
  end

  def shared_modal(**locals)
    view = ActionController::Base.new.view_context
    view.lookup_context.prepend_view_paths([File.expand_path("../../lib/generators/modelrails_ui/add/templates", __dir__)])
    Capybara.string(view.render(partial: "dialog/modal", locals: {title: "Delete it?", id: "gone", **locals}))
  end
end
