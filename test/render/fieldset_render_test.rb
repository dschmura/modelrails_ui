# frozen_string_literal: true

require "render_test_helper"
load_component "fieldset", "fieldset_component.rb.tt"

class FieldsetRenderTest < ViewComponent::TestCase
  def render_fieldset(legend: "Delivery address", **opts)
    render_inline(UI::FieldsetComponent.new(legend: legend, **opts)) { "Fields" }
  end

  def test_it_is_a_real_fieldset_whose_first_child_is_the_legend
    render_fieldset

    assert_selector "fieldset > legend:first-child", text: "Delivery address"
    assert_selector "fieldset > [data-slot='control']", text: "Fields"
    assert_no_selector "fieldset[role]"
  end

  def test_a_blank_legend_raises
    [nil, "", "  "].each do |blank|
      error = assert_raises(ArgumentError) { UI::FieldsetComponent.new(legend: blank) }

      assert_includes error.message, "legend"
    end
  end

  def test_the_label_size_matches_a_field_label
    render_fieldset(legend_size: :label)

    assert_selector "legend.text-sm.font-medium.text-text-body"
  end

  def test_the_default_size_is_larger_than_a_field_label
    render_fieldset

    assert_selector "legend.text-base.font-semibold.text-text-heading"
    assert_no_selector "legend.text-sm"
  end

  def test_an_unknown_legend_size_raises
    error = assert_raises(ArgumentError) { UI::FieldsetComponent.new(legend: "Address", legend_size: :huge) }

    assert_includes error.message, ":huge"
  end

  def test_the_hint_and_error_are_both_linked_error_first
    render_fieldset(hint: "Where we send the parcel.", error: "Add a street", id: "address")

    assert_selector "fieldset#address[aria-describedby='address-error address-hint']"
    assert_selector "p#address-hint.text-text-muted", text: "Where we send the parcel."
    assert_selector "p#address-error.text-danger", text: "Add a street"
  end

  def test_the_error_is_shown_after_the_hint_and_before_the_fields
    render_fieldset(hint: "Hint", error: "Error")

    assert_equal %w[Address Hint Error Fields], slots_text(legend: "Address", hint: "Hint", error: "Error")
  end

  def test_without_a_hint_or_error_there_is_nothing_to_point_at
    render_fieldset

    assert_no_selector "[aria-describedby]"
    assert_no_selector "p"
  end

  def test_ids_come_from_the_legend_when_no_id_is_given
    render_fieldset(hint: "Hint")

    assert_selector "fieldset:not([id])[aria-describedby='fieldset_delivery_address-hint']"
    assert_selector "p#fieldset_delivery_address-hint"
  end

  def test_a_legend_in_another_script_still_links_its_hint
    render_fieldset(legend: "配送先", hint: "Hint")

    assert_equal page.find("p")[:id], page.find("fieldset")["aria-describedby"]
    assert_equal "fieldset_配送先-hint", page.find("p")[:id]
  end

  def test_a_callers_describedby_joins_ours
    render_fieldset(:hint => "Hint", :id => "address", "aria-describedby" => "note")

    assert_selector "fieldset[aria-describedby='address-hint note']"
  end

  def test_disabled_uses_the_native_attribute
    render_fieldset(disabled: true)

    assert_selector "fieldset[disabled]"
    render_fieldset

    assert_no_selector "fieldset[disabled]"
  end

  def test_it_uses_the_form_field_rhythm
    render_fieldset

    classes = page.find("fieldset")[:class].split

    assert_includes classes, "[&>[data-slot=description]+[data-slot=description]]:mt-1"
    assert_includes classes, "[&>[data-slot]+[data-slot=control]]:mt-3"
  end

  def test_the_caller_can_add_classes_and_attributes
    render_fieldset(class: "max-w-md", data: {controller: "address"})

    assert_selector "fieldset.max-w-md.min-w-0[data-controller='address'][data-slot='fieldset']"
  end

  private

  def slots_text(**opts)
    render_inline(UI::FieldsetComponent.new(**opts)) { "Fields" }
    page.all("fieldset > [data-slot]").map(&:text)
  end
end
